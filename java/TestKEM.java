import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import javax.crypto.KEM;
import javax.crypto.SecretKey;

// ML-KEM-768 through the standard javax.crypto.KEM API (Java 21 and later; on 17 the class does
// not exist, so the runner reports N/A and does not start this file).
//   java TestKEM.java
// Neither the keys nor the shared secrets are printed.
public class TestKEM
{
  public static void main(String[] args)
  {
    try
    {
      KeyPairGenerator generator = KeyPairGenerator.getInstance("ML-KEM-768");
      KeyPair pair = generator.generateKeyPair();
      System.out.println("key generation=" + generator.getProvider().getName());

      KEM kem = KEM.getInstance("ML-KEM");
      KEM.Encapsulated encapsulated = kem.newEncapsulator(pair.getPublic()).encapsulate();
      System.out.println("encapsulation: ciphertext bytes=" + encapsulated.encapsulation().length);

      SecretKey received = kem.newDecapsulator(pair.getPrivate()).decapsulate(encapsulated.encapsulation());
      boolean same = MessageDigest.isEqual(encapsulated.key().getEncoded(), received.getEncoded());

      System.out.println("both sides have the same shared secret=" + same);
      System.out.println("note=" + (same ? "encapsulation and decapsulation agree" : "the shared secrets differ"));
      System.out.println("RESULT=" + (same ? "YES" : "ERROR"));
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
