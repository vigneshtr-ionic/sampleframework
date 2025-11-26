using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class PasswordEncryptedAuthManager : IAuthManager
    {
        public AuthResponse doAuthenticate(LoginRequestModel authRequest)
        {
            AuthResponse response = new AuthResponse
            {
                //authFailureReasonCode = 0,
                authResult = false
            };

            var keybytes = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzKeyBytes20));
            var iv = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzIVBytes201));

            //DECRYPT FROM CRIPTOJS
            var encrypted = Convert.FromBase64String(authRequest.Password);
            var decryptedFromJavascript = DecryptStringFromBytes(encrypted, keybytes, iv);
            authRequest.Password = decryptedFromJavascript;
            return DBEntityHelper.validateUser(authRequest, response);
        }

        public string GetDecryptText(string encryptedMsg)
        {
            var keybytes = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzKeyBytes20));
            var iv = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzIVBytes201));

            //DECRYPT FROM CRIPTOJS
            var encrypted = Convert.FromBase64String(encryptedMsg);
            var decryptedFromJavascript = DecryptStringFromBytes(encrypted, keybytes, iv);
            return decryptedFromJavascript;
        }

        private static string DecryptStringFromBytes(byte[] cipherText, byte[] key, byte[] iv)
        {
            // Check arguments.
            if (cipherText == null || cipherText.Length <= 0)
            {
                throw new ArgumentNullException("cipherText");
            }
            if (key == null || key.Length <= 0)
            {
                throw new ArgumentNullException("key");
            }
            if (iv == null || iv.Length <= 0)
            {
                throw new ArgumentNullException("key");
            }

            // Declare the string used to hold
            // the decrypted text.
            string plaintext = null;

            // Create an RijndaelManaged object
            // with the specified key and IV.
            using (var rijAlg = new RijndaelManaged())
            {
                //Settings
                rijAlg.Mode = CipherMode.CBC;
                rijAlg.Padding = PaddingMode.Zeros;
                rijAlg.FeedbackSize = 128 /8;

                rijAlg.Key = key;
                rijAlg.IV = iv;

                // Create a decrytor to perform the stream transform.
                var decryptor = rijAlg.CreateDecryptor(rijAlg.Key, rijAlg.IV);

                // Create the streams used for decryption.
                using (var msDecrypt = new MemoryStream(cipherText))
                {
                    msDecrypt.Seek(0, SeekOrigin.Begin);
                    using (var csDecrypt = new CryptoStream(msDecrypt, decryptor, CryptoStreamMode.Read))
                    {
                        using (var srDecrypt = new StreamReader(csDecrypt))
                        {
                            // Read the decrypted bytes from the decrypting stream
                            // and place them in a string.
                            plaintext = srDecrypt.ReadToEnd();
                        }
                    }
                }
            }

            return plaintext.Replace("\0",""); // Had to remove the padding
        }

        public string GetEncryptedText(string textToEncrypt)
        {
            var keybytes = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzKeyBytes20));
            var iv = Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzIVBytes201));

            var encryptedFromJavascript = EncryptStringFromBytes(textToEncrypt, keybytes, iv);
            return encryptedFromJavascript;
        }

        private static string EncryptStringFromBytes(string cipherText, byte[] key, byte[] iv)
        {
            // Check arguments.
            if (cipherText == null || cipherText.Length <= 0)
            {
                throw new ArgumentNullException("cipherText");
            }
            if (key == null || key.Length <= 0)
            {
                throw new ArgumentNullException("key");
            }
            if (iv == null || iv.Length <= 0)
            {
                throw new ArgumentNullException("key");
            }

            // Declare the string used to hold the encrypted text.
            string encryptedText = null;

            using (Aes aesAlg = Aes.Create())
            {
                // Settings
                aesAlg.Mode = CipherMode.CBC;
                aesAlg.Padding = PaddingMode.Zeros;
                aesAlg.FeedbackSize = 128 / 8;

                aesAlg.Key = key;
                aesAlg.IV = iv;

                ICryptoTransform encryptor = aesAlg.CreateEncryptor(aesAlg.Key, aesAlg.IV);

                using (MemoryStream msEncrypt = new MemoryStream())
                {
                    using (CryptoStream csEncrypt = new CryptoStream(msEncrypt, encryptor, CryptoStreamMode.Write))
                    {
                        using (StreamWriter swEncrypt = new StreamWriter(csEncrypt))
                        {
                            swEncrypt.Write(cipherText);
                        }
                    }

                    encryptedText = Convert.ToBase64String(msEncrypt.ToArray());
                }
            }

            return encryptedText;
        }
    }

}