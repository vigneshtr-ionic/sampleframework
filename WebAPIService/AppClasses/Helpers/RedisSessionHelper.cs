using System.Collections.Generic;
using System.Linq;
using Newtonsoft.Json;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Helpers
{
    public static class RedisSessionHelper
    {

        public static void createUserIdentity(UserSessionIdentity userIdentity, string sessionId, int allowedSessions)
        {
            string cacheString;
            List<string> keys;
            if (allowedSessions > 0)
            {
                cacheString = RedisHelper.getItem($"{userIdentity.User.UserId}-{userIdentity.User.dbPointer}");
                if (!string.IsNullOrEmpty(cacheString))
                {
                    keys = JsonConvert.DeserializeObject<List<string>>(cacheString);
                    if (keys.Count >= allowedSessions)
                    {
                        // if the setting is changed from a higher value to lower value there may be more than the allowed no of keys
                        foreach (var key in keys.ToList())
                        {
                            if (keys.Count >= allowedSessions)
                            {
                                RedisHelper.removeItem(key);
                                keys.Remove(key);
                            }
                            else
                            {
                                break;
                            }
                        }

                    }
                }
                else
                {
                    keys = new List<string>();
                }
                // if the user refreshes the screen the session id might exist already. we should not add duplicate items
                if (!keys.Contains(sessionId))
                {
                    keys.Add(sessionId);
                }
                RedisHelper.saveItem($"{userIdentity.User.UserId}-{userIdentity.User.dbPointer}",
                    JsonConvert.SerializeObject(keys));
            }

            RedisHelper.saveItem(sessionId, JsonConvert.SerializeObject(userIdentity));
        }

        public static UserSessionIdentity getUserIdentity(string sessionIdentifer)
        {
            UserSessionIdentity identity = null;
            var identityString = RedisHelper.getItem(sessionIdentifer);
            if (!string.IsNullOrEmpty(identityString))
            {
                return JsonConvert.DeserializeObject<UserSessionIdentity>(identityString);
            }
            return identity;
        }

        public static bool removeUserIdentity(string sessionIdentifier)
        {
            return RedisHelper.removeItem(sessionIdentifier);
        }

        public static void updateUserProfileFromUserSessionIdentity(UserSessionIdentity userSessionIdentity,
            string sessionIdentifier)
        {
            RedisHelper.saveItem(sessionIdentifier, JsonConvert.SerializeObject(userSessionIdentity));
        }
    }
}