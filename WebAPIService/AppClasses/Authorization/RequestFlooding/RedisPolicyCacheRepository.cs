using System;
using System.Configuration;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using StackExchange.Redis;
using WebApiService.AppClasses.Helpers;
using WebApiThrottle;

namespace WebApiService.AppClasses.Authorization.RequestFlooding
{
    public class RedisPolicyCacheRepository : IPolicyRepository
    {
        public ThrottlePolicy FirstOrDefault(string id)
        {

            var policy = RedisHelper.getItem(id);
            if (!string.IsNullOrEmpty(policy))
            {
                return JsonConvert.DeserializeObject<ThrottlePolicy>(policy.ToString());
            }
            return null;
        }

        public void Remove(string id)
        {
            RedisHelper.removeItem(id);
        }

        public void Save(string id, ThrottlePolicy policy)
        {
            RedisHelper.saveItem(id, JsonConvert.SerializeObject(policy));
        }
        
    }
}