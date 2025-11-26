namespace WebApiService.AppClasses.Constants
{
    /// <summary>
    /// Constants key value for in-memory cache
    /// </summary>
    public class CacheKeyContants
    {
        /// <summary>
        /// Key name for the database write setting
        /// </summary>
        public static string Db_Write_Config = "DatabaseWriteConfig";

        /// <summary>
        /// Key name for the authendication service jwt token to access service discovery
        /// </summary>
        public static string Auth_JWT_Token = "AuthJwtToken";

        /// <summary>
        /// Key name for the application settings cache
        /// </summary>
        public static string Application_Setting_Config = "ApplicationSettingConfig";

        /// <summary>
        /// Key name for the application settings secrets like connnection strings
        /// </summary>
        public static string Application_Setting_Secrets = "ApplicationSettingSecrets";

    }
}