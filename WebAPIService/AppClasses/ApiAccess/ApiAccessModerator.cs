using System;
using System.ComponentModel.Composition.Primitives;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.ApiAccess
{
    public class ApiAccessModerator
    {
        public static readonly string DELIMITER = "!~";

        private static string[] parseApiKeyOrToken(String keyOrToken)
        {
            var decryptedApiKey = CryptoHelper.Decrpt(keyOrToken);

            // API Key format is DBPOINTER!~CREATEDON
            var parts = decryptedApiKey.Split(new[] { DELIMITER }, StringSplitOptions.None);
            return parts;
        }

        public static bool isApiKeyValid(String apiKey)
        {
            DateTime n;
            var parts = parseApiKeyOrToken(apiKey);
            return parts.Length == 2 && DateTime.TryParse(parts[1], out n);
        }

        public static string generateApiKey(String dbPointer)
        {
            var createdOn = DateTime.UtcNow.ToString("O"); // standard format specifier for "yyyy'-'MM'-'dd'T'HH':'mm':'ss'.'fffffffK" format
            var apiKeyFormat = String.Join(ApiAccessModerator.DELIMITER, new[] { dbPointer, createdOn });
            var encryptedApiKey = CryptoHelper.Encrypt(apiKeyFormat, "");
            return encryptedApiKey;
        }



        public static AccessTokenObject generateAccessToken(String apiKey)
        {
            var parts = parseApiKeyOrToken(apiKey);
            var accessToken = new AccessTokenObject(parts[0]);
            return accessToken;
        }
        public static AccessTokenObject generateAccessToken(String apiKey, string region)
        {
            var parts = parseApiKeyOrToken(apiKey);
            var accessToken = new AccessTokenObject(parts[0], region);
            return accessToken;
        }
        public static bool isApiAccessTokenValid(string apiAccessToken)
        {
            DateTime n;
            long m;
            var parts = parseApiKeyOrToken(apiAccessToken);
            return parts.Length == 3 && DateTime.TryParse(parts[1], out n) && long.TryParse(parts[2], out m);
        }

        public static string getDBPointerFromApiKeyOrToken(String apiAccessToken)
        {
            var parts = parseApiKeyOrToken(apiAccessToken);
            return parts[0];
        }

        public static string  GenerateAccessToken(string region, string dbPointer, int userId,bool isSystemLogin =  true,int expiry = 5)
        {
            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                isSystemLogin = isSystemLogin,
                expiry = expiry,
                dbPointer = dbPointer,
                userId = userId,
                region = region
            };
            return CryptoHelper.Encrypt(accessToken);
        }
    }


    public class AccessTokenObject
    {
        private static readonly int DEFAULT_EXPIRY_DURATION = 30 * 60 * 1000; // 30 mins in ms

        public AccessTokenObject(string dbPointer)
        {
            this.dbPointer = dbPointer;

            // Access token format is MFLP~!CreatedOn~!Expiry
            var createdOn = DateTime.UtcNow.ToString("O"); // standard format specifier for "yyyy'-'MM'-'dd'T'HH':'mm':'ss'.'fffffffK" format
            var expiry = DEFAULT_EXPIRY_DURATION.ToString();
            var accessTokenFormat = String.Join(ApiAccessModerator.DELIMITER, new[] { dbPointer, createdOn, expiry });
            this.accessToken = CryptoHelper.Encrypt(accessTokenFormat, "");
        }

        public AccessTokenObject(string dbPointer, string region)
        {
            this.dbPointer = dbPointer;

            // Access token format is MFLP~!CreatedOn~!Expiry
            var createdOn = DateTime.UtcNow.ToString("O"); // standard format specifier for "yyyy'-'MM'-'dd'T'HH':'mm':'ss'.'fffffffK" format
            var expiry = DEFAULT_EXPIRY_DURATION.ToString();
            var accessTokenFormat = String.Join(ApiAccessModerator.DELIMITER, new[] { dbPointer, createdOn, expiry, region });
            this.accessToken = CryptoHelper.Encrypt(accessTokenFormat, "");
        }

        public string dbPointer { get; set; }
        public string accessToken { get; set; }
    }
}