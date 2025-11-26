using System;
using System.Configuration;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using StackExchange.Redis;
using WebApiService.AppClasses.Helpers;
using WebApiThrottle;

namespace WebApiService.AppClasses.Authorization.RequestFlooding
{
    public class RedisCacheRepository : IThrottleRepository
    {
        public bool Any(string id)
        {
            return RedisHelper.hasKeys(id);
        }

        public ThrottleCounter? FirstOrDefault(string id)
        {
            var throttleCounter = RedisHelper.getItem(id);
            if (!string.IsNullOrEmpty(throttleCounter))
            {
                return JsonConvert.DeserializeObject<ThrottleCounter>(throttleCounter);
            }
            return null;
         
        }

        public void Save(string id, ThrottleCounter throttleCounter, TimeSpan expirationTime)
        {
            RedisHelper.saveItem(id, JsonConvert.SerializeObject(throttleCounter), new TimeSpan(0, (int)expirationTime.TotalMinutes, 0));
        }

        public void Remove(string id)
        {
            RedisHelper.removeItem(id);
        }

        public void Clear()
        {
            //do nothing
        }
    }
}