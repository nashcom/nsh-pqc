import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.NoSuchAlgorithmException;
import java.security.Provider;
import java.security.Security;
import java.security.Signature;

// ML-DSA-65 through the standard Signature API. Runs on Java 17 and later: the algorithm is only
// a name here, so a runtime without it answers NoSuchAlgorithmException (RESULT=NO), not an error.
//   java TestSig.java
// No keys are printed.
public class TestSig
{
  public static void main(String[] args)
  {
    StringBuilder providers = new StringBuilder();

    for (Provider p : Security.getProviders())
    {
      providers.append(providers.length() > 0 ? ", " : "").append(p.getName());
    }

    System.out.println("providers=" + providers);

    try
    {
      byte[] message = "post-quantum test message".getBytes(StandardCharsets.UTF_8);
      byte[] changed = "post-quantum test messagE".getBytes(StandardCharsets.UTF_8);

      KeyPairGenerator generator = KeyPairGenerator.getInstance("ML-DSA-65");
      KeyPair pair = generator.generateKeyPair();
      System.out.println("key generation=" + generator.getProvider().getName());

      Signature signer = Signature.getInstance("ML-DSA-65");
      signer.initSign(pair.getPrivate());
      signer.update(message);
      byte[] signature = signer.sign();
      System.out.println("signing=" + signer.getProvider().getName() + ", signature bytes=" + signature.length);

      Signature verifier = Signature.getInstance("ML-DSA-65");
      verifier.initVerify(pair.getPublic());
      verifier.update(message);
      boolean good = verifier.verify(signature);

      verifier.initVerify(pair.getPublic());
      verifier.update(changed);
      boolean bad = verifier.verify(signature);

      System.out.println("verify original=" + good + ", verify changed message=" + bad);
      System.out.println("note=" + (good && !bad ? "signature accepted, changed message rejected" : "unexpected verification result"));
      System.out.println("RESULT=" + (good && !bad ? "YES" : "ERROR"));
    }
    catch (NoSuchAlgorithmException e)
    {
      System.out.println("note=" + e.getMessage());
      System.out.println("RESULT=NO");
    }
    catch (Exception e)
    {
      System.out.println("error=" + e);
      e.printStackTrace();
      System.out.println("RESULT=ERROR");
    }
  }
}
