using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using StackExchange.Redis;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using WebApiService.DTOs.Admin;

namespace WebApiService.AppClasses.Helpers
{
    public static class RedisHelper
    {
        public static void saveItem(string key, string value, TimeSpan timeSpanToFlush = default(TimeSpan))
        {
            try
            {
                if(timeSpanToFlush == TimeSpan.Zero)
                {
                    timeSpanToFlush = new TimeSpan(1, 0, 0, 0);
                }
                IDatabase cache = lazyConnection.Value.GetDatabase();
                cache.StringSet(key, value, timeSpanToFlush);//setting the expiry to 1 day
            }
            catch (RedisTimeoutException ex)
            {
                LogHelper.logError("Redis timeout error during save ", ex, key,null, true);
                throw ex;
            }
           catch(Exception ex)
            {
                LogHelper.logError("Error during redis save ", ex, key, null, true);
                throw;
            }
        }
        public static bool hasKeys(string id)
        {
            IDatabase cache = lazyConnection.Value.GetDatabase();
            var keys = cache.HashKeys("id");
            return keys.Length > 0;
        }
        public static string getItem(string key)
        {
            try
            {
                IDatabase cache = lazyConnection.Value.GetDatabase();
                string response = cache.StringGet(key);
                
                return response;
            } 
            catch (RedisTimeoutException ex)
            {
                LogHelper.logError("Timed out reading item from Redis", ex, key, null, true);
                throw ex;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error during redis get ", ex, key, null, true);
                throw ex;
            }
        }


        public static bool removeItem(string key)
        {
            try
            {
                IDatabase cache = lazyConnection.Value.GetDatabase();
                return cache.KeyDelete(key);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error during redis remove ", ex, key, null, true);
            }

            return false;
        }
        public static async Task<(string ProgressData, ConvertionStatus ConversionStatus, List<string> failedUsers)> UpdateUserImportProgressAtomicAsync(string progressedDataKey,
                                                                                                                     int incrementValueForImportedUsers,
                                                                                                                     int incrementValueForFailedUsers,
                                                                                                                     List<string> failedUserIds,
                                                                                                                     string processToken,
                                                                                                                     string dbPointer,
                                                                                                                     int processingTtlSeconds)
        {
            try
            {
                IDatabase db = lazyConnection.Value.GetDatabase();

                string luaScript = @"
                                    local progressedDataKey = KEYS[1]
                                    local processToken = ARGV[1]
                                    local importedIncrement = tonumber(ARGV[2])
                                    local failedIncrement = tonumber(ARGV[3])
                                    local processingTtlSeconds = tonumber(ARGV[5]) or 1800  -- Default 30 minutes
                                    
                                    -- Safely decode failed user IDs
                                    local failedUserIds = {}
                                    if ARGV[4] and ARGV[4] ~= '' and ARGV[4] ~= 'null' then
                                        local success, decoded = pcall(cjson.decode, ARGV[4])
                                        if success and type(decoded) == 'table' then
                                            failedUserIds = decoded
                                        end
                                    end
                                    
                                    -- Get total count
                                    local totalCount = tonumber(redis.call('HGET', progressedDataKey, 'TotalUsersCount'))
                                    if not totalCount then
                                        return cjson.encode({ error = 'Progress data not initialized' })
                                    end
                                    
                                    -- Atomic increment operations
                                    local importedCount = redis.call('HINCRBY', progressedDataKey, 'ImportedUsersCount', importedIncrement)
                                    local failedCount = redis.call('HINCRBY', progressedDataKey, 'FailedUsersCount', failedIncrement)
                                    
                                    -- Handle failed users atomically
                                    local failedUsersKey = progressedDataKey .. ':failed'
                                    for i = 1, #failedUserIds do
                                        redis.call('SADD', failedUsersKey, failedUserIds[i])
                                    end
                                    
                                    -- **FIRST CHUNK TTL REDUCTION with configurable processing TTL**
                                    if importedCount + failedCount == importedIncrement + failedIncrement then
                                        -- This is the first chunk - reduce TTL to configurable processing timeout
                                        redis.call('EXPIRE', progressedDataKey, processingTtlSeconds)
                                        redis.call('EXPIRE', processToken, processingTtlSeconds)
                                        redis.call('EXPIRE', failedUsersKey, processingTtlSeconds)
                                    end
                                    
                                    -- Get all failed users
                                    local allFailedUsers = redis.call('SMEMBERS', failedUsersKey)
                                    
                                    -- Simple completion check
                                    local processStatus = redis.call('GET', processToken) or '1'
                                    if totalCount <= importedCount + failedCount then
                                        processStatus = failedCount > 0 and '6' or '3'
                                        redis.call('SET', processToken, processStatus)
                                    end
                                    
                                    -- Build progress object
                                    local progressObj = {
                                        totalUsersCount = totalCount,
                                        importedUsersCount = importedCount,
                                        failedUsersCount = failedCount,
                                        failedUsers = allFailedUsers
                                    }
                                    
                                    return cjson.encode({ 
                                        progress = progressObj, 
                                        status = processStatus, 
                                        failedUsers = allFailedUsers,
                                        isComplete = (totalCount <= importedCount + failedCount)
                                    })";


                RedisResult result = await db.ScriptEvaluateAsync(
                    luaScript,
                    new RedisKey[] { progressedDataKey },
                    new RedisValue[]
                    {
                processToken,
                incrementValueForImportedUsers,
                incrementValueForFailedUsers,
                failedUserIds?.Any() == true ? JsonConvert.SerializeObject(failedUserIds) : "[]",
                processingTtlSeconds
                    });


                var jsonResponse = JsonConvert.DeserializeObject<Dictionary<string, object>>(result.ToString());

                string progressData = null;
                if (jsonResponse != null && jsonResponse.TryGetValue("progress", out var progressObj))
                {
                    progressData = progressObj?.ToString();
                }
                var failedUsers = new List<string>();
                if (jsonResponse != null && jsonResponse.TryGetValue("failedUsers", out var failedUsersObj) && failedUsersObj != null)
                {
                    try
                    {
                        // Handle different types returned by Redis/JSON
                        if (failedUsersObj is JArray jArray)
                        {
                            failedUsers = jArray.ToObject<List<string>>() ?? new List<string>();
                        }
                        else if (failedUsersObj is JObject jObject && jObject.Count == 0)
                        {
                            // Empty object {}
                            failedUsers = new List<string>();
                        }
                        else
                        {
                            // Try string conversion
                            var failedUsersStr = failedUsersObj.ToString();
                            if (failedUsersStr.StartsWith("["))
                            {
                                failedUsers = JsonConvert.DeserializeObject<List<string>>(failedUsersStr) ?? new List<string>();
                            }
                        }
                    }
                    catch (Exception jsonEx)
                    {
                        LogHelper.logError($"Failed to parse failed users JSON", jsonEx,
                            new { failedUsersJson = jsonResponse["failedUsers"]?.ToString() }, dbPointer);
                        failedUsers = new List<string>();
                    }
                }

                ConvertionStatus processStatus = ConvertionStatus.NOTSTARTED; // Default value
                if (jsonResponse != null && jsonResponse.TryGetValue("status", out var statusObj))
                {
                    string statusStr = statusObj?.ToString();
                    if (!string.IsNullOrEmpty(statusStr))
                    {
                        processStatus = (ConvertionStatus)Enum.Parse(typeof(ConvertionStatus), statusStr);
                    }
                }

                return (progressData, processStatus, failedUsers);
            }
            catch (RedisTimeoutException ex)
            {
                LogHelper.logError("Redis timeout in atomic progress update", ex,
                    new { progressedDataKey, incrementValueForImportedUsers, incrementValueForFailedUsers },
                    dbPointer);
                throw;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error in atomic progress update", ex,
                    new { progressedDataKey, incrementValueForImportedUsers, incrementValueForFailedUsers },
                    dbPointer);
                throw;
            }
        }
        public static async Task InitializeUserImportProgressAsync(
            string processToken,
            int totalUsers,
            string dbPointer)
        {
            var db = lazyConnection.Value.GetDatabase();
            var progressedDataKey = $"{processToken}-progressedData";

            string initScript = @"
                                local progressedDataKey = KEYS[1]
                                local processToken = ARGV[1] 
                                local totalUsers = tonumber(ARGV[2])
                                
                                -- Initialize progress hash
                                redis.call('HSET', progressedDataKey, 
                                    'TotalUsersCount', totalUsers,
                                    'ImportedUsersCount', 0,
                                    'FailedUsersCount', 0)
                                
                                -- Set initial status
                                redis.call('SET', processToken, '2') -- 2 = In Progress
                                
                                -- Set constant initial TTL (2 hours)
                                redis.call('EXPIRE', progressedDataKey, 7200)  -- 2 hours
                                redis.call('EXPIRE', processToken, 7200)       -- 2 hours
                                
                                return 'OK'";

            await db.ScriptEvaluateAsync(
                initScript,
                new RedisKey[] { progressedDataKey },
                new RedisValue[] { processToken, totalUsers });
        }
        /// <summary>
        /// Retrieves the current progress of a user import operation from Redis
        /// </summary>
        /// <param name="processToken">The token identifying the import process</param>
        /// <returns>A UserImportProgress object containing the current progress, or null if not found</returns>
        public static UserImportProgress GetUserImportProgress(string processToken)
        {
            try
            {
                var db = lazyConnection.Value.GetDatabase();
                var progressedDataKey = $"{processToken}-progressedData";
                var failedUsersKey = $"{progressedDataKey}:failed";

                // Get all progress data from hash
                var progressData = db.HashGetAll(progressedDataKey);
                if (!progressData.Any())
                    return null;

                // Get failed users from set
                var failedUsers = db.SetMembers(failedUsersKey);

                // Convert hash data to dictionary with string values
                var progressDict = progressData.ToDictionary(x => x.Name.ToString(), x => x.Value.ToString());

                // Safe value extraction with TryGetValue
                progressDict.TryGetValue("TotalUsersCount", out var totalStr);
                progressDict.TryGetValue("ImportedUsersCount", out var importedStr);
                progressDict.TryGetValue("FailedUsersCount", out var failedStr);
                progressDict.TryGetValue("FileUrl", out var fileUrl);

                return new UserImportProgress
                {
                    TotalUsersCount = int.TryParse(totalStr, out var total) ? total : 0,
                    ImportedUsersCount = int.TryParse(importedStr, out var imported) ? imported : 0,
                    FailedUsersCount = int.TryParse(failedStr, out var failed) ? failed : 0,
                    FileUrl = fileUrl,
                    FailedUsers = failedUsers?.Select(x => x.ToString()).ToList() ?? new List<string>(),
                    UniqueIdentifier = Guid.NewGuid()
                };
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error getting user import progress from Redis Hash", ex,
                    new { processToken }, null);
                return null;
            }
        }

        public static void RemoveUserImportProgress(string processToken)
        {
            try
            {
                var db = lazyConnection.Value.GetDatabase();
                var progressedDataKey = $"{processToken}-progressedData";
                var failedUsersKey = $"{progressedDataKey}:failed";

                // Remove hash data
                db.KeyDelete(progressedDataKey);

                // Remove failed users set
                db.KeyDelete(failedUsersKey);

                LogHelper.logInfo($"Removed user import progress data for process: {processToken}");
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error removing user import progress from Redis", ex,
                    new { processToken }, null);
            }
        }
        public static async Task SetProcessStatusWithPersistAsync(string processToken, ConvertionStatus status, string dbPointer = null)
        {
            try
            {
                var db = lazyConnection.Value.GetDatabase();
                var progressedDataKey = $"{processToken}-progressedData";
                var failedUsersKey = $"{progressedDataKey}:failed";

                // Set the process status
                await db.StringSetAsync(processToken, ((int)status).ToString());

                // Persist TTL for status 4 (ERROR) to prevent timeout during Excel generation
                if (status == ConvertionStatus.ERROR)
                {
                    await db.KeyPersistAsync(progressedDataKey);
                    await db.KeyPersistAsync(processToken);
                    await db.KeyPersistAsync(failedUsersKey);

                    LogHelper.logInfo($"Persisted TTL for process {processToken} with status {status}");
                }
            }
            catch (RedisTimeoutException ex)
            {
                LogHelper.logError("Redis timeout during setting process status with persist", ex, new { processToken, status }, dbPointer);
                throw ex;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error setting process status with persist", ex,
                    new { processToken, status }, dbPointer);
                throw;
            }
        }
        public static async Task AddFileUrlToUserImportProgressAsync(string processToken, string fileUrl, string dbPointer = null)
        {
            try
            {
                var db = lazyConnection.Value.GetDatabase();
                var progressedDataKey = $"{processToken}-progressedData";

                // Add file URL to the hash
                await db.HashSetAsync(progressedDataKey, "FileUrl", fileUrl);

                LogHelper.logInfo($"Added file URL to progress data for process: {processToken}");
            }
            catch (RedisTimeoutException ex)
            {
                LogHelper.logError("Redis timeout during error setting process status with persist", ex, new { processToken, fileUrl }, dbPointer);
                throw ex;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error adding file URL to user import progress", ex,
                    new { processToken, fileUrl }, dbPointer);
                throw;
            }
        }

        private static Lazy<ConnectionMultiplexer> lazyConnection = new Lazy<ConnectionMultiplexer>(() =>
        {
            string cacheConnection = CustomConfigurationProvider.AppSettings("redisConnectionString").ToString();
            ConnectionMultiplexer.SetFeatureFlag("preventthreadtheft", true);
            return ConnectionMultiplexer.Connect(cacheConnection);
        });

    }
}