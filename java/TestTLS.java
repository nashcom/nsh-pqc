import java.io.ByteArrayOutputStream;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLException;
import javax.net.ssl.SSLParameters;
import javax.net.ssl.SSLSocket;
import javax.net.ssl.SSLSocketFactory;
import javax.net.ssl.TrustManagerFactory;

// TLS test for any Java from 17 on, standard APIs only. Start it from the source file:
//   java [-Djdk.tls.namedGroups=...] TestTLS.java SCENARIO HOST PORT TRUSTFILE [VERIFYNAME]
// SCENARIO: baseline, hybrid-default, hybrid-forced or mldsa. The last line says RESULT=YES, NO or ERROR:
//   YES    the feature works (hybrid group negotiated, ML-DSA certificate verified)
//   NO     the server was reached, the runtime cannot do it
//   ERROR  the test itself did not work (server not reachable, baseline failed)
// The certificate and the host name are always verified. The group is what the SERVER reports.
public class TestTLS
{
  static final String HYBRID = "X25519MLKEM768";

  public static void main(String[] args)
  {
    String scenario = args[0];
    String host = args[1];
    int port = Integer.parseInt(args[2]);
    String trustFile = args[3];
    String verifyName = args.length > 4 ? args[4] : "localhost";

    System.out.println("scenario=" + scenario);
    System.out.println("java.version=" + System.getProperty("java.runtime.version"));
    System.out.println("namedGroups=" + System.getProperty("jdk.tls.namedGroups", "(runtime default)"));

    SSLSocketFactory factory = null;

    try
    {
      factory = factory(trustFile);
    }
    catch (Exception e)
    {
      // An ML-DSA certificate that this runtime cannot even read is an answer; for the others it is a test error
      System.out.println("trust=" + e);
      finish(scenario.equals("mldsa") ? "NO" : "ERROR", "the runtime cannot load the certificate");
      return;
    }

    boolean connected = false;

    try (Socket raw = new Socket())
    {
      raw.connect(new InetSocketAddress(host, port), 5000);
      connected = true;
      raw.setSoTimeout(10000);

      // The socket connects to the container name; the name that is verified is the one in the certificate
      try (SSLSocket socket = (SSLSocket) factory.createSocket(raw, verifyName, port, true))
      {
        SSLParameters parameters = socket.getSSLParameters();
        parameters.setEndpointIdentificationAlgorithm("HTTPS");
        socket.setSSLParameters(parameters);
        socket.startHandshake();

        Certificate peer = socket.getSession().getPeerCertificates()[0];
        String group = serverGroup(socket);

        System.out.println("protocol=" + socket.getSession().getProtocol());
        System.out.println("cipher=" + socket.getSession().getCipherSuite());
        System.out.println("peer_key=" + peer.getPublicKey().getAlgorithm());
        System.out.println("cert_signature=" + ((X509Certificate) peer).getSigAlgName());
        System.out.println("verified=yes");
        System.out.println("server_group=" + group);

        evaluate(scenario, group, peer);
      }
    }
    catch (SSLException e)
    {
      // The server answered, the handshake was refused or failed
      System.out.println("handshake=" + e);
      finish(scenario.equals("baseline") ? "ERROR" : "NO", "the handshake failed");
    }
    catch (IOException e)
    {
      System.out.println("error=" + e);
      e.printStackTrace();

      if (connected && !scenario.equals("baseline"))
      {
        // The server was reached and the connection broke during the handshake (for example a reset after
        // an alert): the server refused what this runtime offered
        finish("NO", "the connection failed during the handshake: " + e.getClass().getName());
      }
      else
      {
        // Connection refused, timeout, unknown host: the test never got to the runtime
        finish("ERROR", "the server was not reached");
      }
    }
    catch (Throwable e)
    {
      // Anything else, for example a setting the runtime rejects: after the connect it is the answer of
      // the runtime (it cannot do what was asked), before it a problem of the test. It is a Throwable
      // on purpose: a runtime that does not know the group in -Djdk.tls.namedGroups fails with an
      // ExceptionInInitializerError, which is an Error and not an Exception.
      Throwable cause = e.getCause() != null ? e.getCause() : e;
      System.out.println("error=" + e);
      e.printStackTrace();

      if (connected && !scenario.equals("baseline"))
      {
        finish("NO", "the runtime rejected the request: " + cause.getMessage());
      }
      else
      {
        finish("ERROR", "unexpected exception in the runtime: " + e.getClass().getName());
      }
    }
  }


  static void evaluate(String scenario, String group, Certificate peer)
  {
    String keyAlgorithm = peer.getPublicKey().getAlgorithm();

    switch (scenario)
    {
      case "baseline":
        finish("YES", "TLS 1.3 with a verified ECDSA certificate");
        break;

      case "hybrid-default":
      case "hybrid-forced":
        finish(HYBRID.equals(group) ? "YES" : "NO", "negotiated group: " + group);
        break;

      case "mldsa":
        finish(keyAlgorithm.toUpperCase().startsWith("ML-DSA") ? "YES" : "NO", "certificate key: " + keyAlgorithm);
        break;

      default:
        finish("ERROR", "unknown scenario " + scenario);
    }
  }


  static void finish(String result, String note)
  {
    System.out.println("note=" + note);
    System.out.println("RESULT=" + result);
  }


  // Trust only the one certificate of the test server (it is self-signed)
  static SSLSocketFactory factory(String trustFile) throws Exception
  {
    X509Certificate cert;

    try (InputStream in = new FileInputStream(trustFile))
    {
      cert = (X509Certificate) CertificateFactory.getInstance("X.509").generateCertificate(in);
    }

    KeyStore store = KeyStore.getInstance(KeyStore.getDefaultType());
    store.load(null, null);
    store.setCertificateEntry("test", cert);

    TrustManagerFactory manager = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
    manager.init(store);

    SSLContext context = SSLContext.getInstance("TLSv1.3");
    context.init(null, manager.getTrustManagers(), null);
    return context.getSocketFactory();
  }


  // One HTTP request; the server writes the negotiated group into the body ("Group: ...")
  static String serverGroup(SSLSocket socket) throws Exception
  {
    OutputStream out = socket.getOutputStream();
    out.write("GET / HTTP/1.0\r\nHost: localhost\r\n\r\n".getBytes(StandardCharsets.US_ASCII));
    out.flush();

    ByteArrayOutputStream body = new ByteArrayOutputStream();
    InputStream in = socket.getInputStream();
    byte[] buffer = new byte[1024];
    int count;

    while ((count = in.read(buffer)) > 0)
    {
      body.write(buffer, 0, count);
    }

    for (String line : body.toString("US-ASCII").split("\r?\n"))
    {
      if (line.startsWith("Group: "))
      {
        return line.substring(7).trim();
      }
    }

    return "(not reported)";
  }
}
