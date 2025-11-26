using System;
using System.Security.Cryptography;
using System.Text;
using Newtonsoft.Json;

namespace WebApiService.AppClasses.Helpers
{
    public static class CryptoHelper
    {
        public static string Encrypt(string strintoEncrypt, string salt)
        {
            if (string.IsNullOrEmpty(salt))
            {
                return CryptorEngine.Encrypt(strintoEncrypt, true);
            }
            else
            {
                byte[] passwordBytes = Encoding.UTF8.GetBytes(strintoEncrypt);
                byte[] saltBytes = Encoding.UTF8.GetBytes(salt);
                byte[] plainTextWithSaltBytes =
                    new byte[passwordBytes.Length + saltBytes.Length];

                for (int i = 0; i < passwordBytes.Length; i++)
                {
                    plainTextWithSaltBytes[i] = passwordBytes[i];
                }
                for (int i = 0; i < saltBytes.Length; i++)
                {
                    plainTextWithSaltBytes[passwordBytes.Length + i] = saltBytes[i];
                }
                HashAlgorithm algorithm = new SHA256Managed();

                byte[] hashBytes = algorithm.ComputeHash(plainTextWithSaltBytes);
                string hash = Convert.ToBase64String(hashBytes);
                return hash;
            }
        }

        public static string Decrpt(string encryptedString)
        {
            try
            {
                return CryptorEngine.Decrypt(encryptedString, true);
            }
            catch (Exception)
            {
                return "";
            }
        }

        public static string Encrypt<T>(T obj)
            where T : new()
        {
            return CryptorEngine.Encrypt(JsonConvert.SerializeObject(obj), true);
        }

        public static T Decrpt<T>(string encryptedString)
            where T : new()
        {
            try
            {
                var decryptedString = CryptorEngine.Decrypt(encryptedString, true);
                return JsonConvert.DeserializeObject<T>(decryptedString);
            }
            catch (Exception)
            {
                return default(T);
            }
        }
    }
}