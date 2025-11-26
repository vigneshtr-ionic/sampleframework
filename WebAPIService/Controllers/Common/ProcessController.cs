using Dapper;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DisprzLibrary.NetFramework.Filters;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Dynamic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.App_Start;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Corporate;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Admin;
using WebApiService.DTOs.Admin.Analytics;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;
using WebApiService.Models;
using WebGrease.Css.Extensions;

namespace WebApiService.Controllers.Common
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class ProcessController : AppApiController
    {
        private readonly List<string> trainerMethods = new List<string> { "exportassignmentparticipantresponse", "exportquizactivityanalyticsbyusers", "exportquizactivityanalytics", "exportvideoanalytics", "exportmoduleanalytics", "exportAssignmentAnalyticsByUser", "exportAssignmentAnalytics", "exportDocumentAnalyticsByUser", "exportUserDetails" };
        private readonly List<string> adminMethods = new List<string> { "exportactiveusersummary", "exportusercertificates", "exportUserDetails" };
        [HttpPost, Route("api/process/startProcess")]
        public HttpResponseMessage startProcess()
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            var processRequest = new LargeProcessRequest
            {
                methodName = HttpContext.Current.Request.Headers["methodName"],
                request = HttpContext.Current.Request.Headers["request"]
            };
            if (doesMethodRequiresAdminRights(processRequest.methodName) && !AccessHelper.doesUserHasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");

            }
            if (doesMethodRequiresTrainerRights(processRequest.methodName))
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                if (!currUser.isSkillMaster())
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have Trainer access.");
                }


            }
            return this.initiateProcess(processRequest);
        }

        [BypassFilter]
        [HtmlSanitizerFilter(bypassFilter:true, new string[] { "img" })]
        [HttpPost, Route("api/process/initiateProcess")]
        public HttpResponseMessage initiateProcess(LargeProcessRequest processRequest)
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            var methodName = processRequest.methodName;
            var request = HttpUtility.UrlDecode(processRequest.request);
            if (String.IsNullOrEmpty(methodName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "methodName is required in order to trigger a Process.");
            }
            if (doesMethodRequiresAdminRights(methodName) && !AccessHelper.doesUserHasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
            }
            var ioHelper = AppHelpers.getIoHelper();
            string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer, true);
            var folderPath = contentPaths[0];
            string contentPath = contentPaths[1];

            var exportParseMeta = new ExportParserMeta
            {
                outputFolderPath = folderPath,
                outputContentPath = contentPath,
                exportStatus = ConvertionStatus.NOTSTARTED,
                exportToken = Guid.NewGuid().ToString()
            };
            ioHelper.createQueue(exportParseMeta);

            MethodInfo methodToInvoke = this.GetType().GetMethod(methodName);
            if (methodToInvoke == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "method name does not exist.");
            }
            new Thread((context) =>
            {
                HttpContext.Current = (HttpContext)context;
                try
                {
                    methodToInvoke.Invoke(this, new object[] { request, exportParseMeta, dbPointer });
                }
                catch (Exception ex)
                {
                    exportParseMeta.errorMessage = ex.Message;
                    NotifyProcessError(exportParseMeta);
                }

            }).Start(HttpContext.Current);

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(exportParseMeta));
        }

        [HttpPost, Route("api/process/getStatus")]
        public ExportParserMeta getExportExcelStatus(ExportParserMeta request)
        {
            var response = AppHelpers.getIoHelper().getQueueProcessStatus<ExportParserMeta>(request);
            if (response.exportStatus == ConvertionStatus.COMPLETED || response.exportStatus == ConvertionStatus.ERROR)
            {
                AppHelpers.getIoHelper().deleteQueue(request.exportToken);
            }
            return response;
        }

        [IsCreateOrEditUserAccessEnabled]
        [HttpPost, Route("api/process/initiateGenericProcess")]
        public async Task<HttpResponseMessage> initiateGenericProcess(LargeProcessRequest largeProcessRequest)
        {
            if (largeProcessRequest.methodName.Equals("importUsers", StringComparison.InvariantCultureIgnoreCase))
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                if (!currUser.doesUserhasAdminRights())
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
                }
                
                await ImportUsersAsync(largeProcessRequest.request, dbPointer, largeProcessRequest.isDeltaUpdate, largeProcessRequest.isPermissionsUpdate);
                return Request.CreateResponse(HttpStatusCode.OK);
            }

            var ioHelper = AppHelpers.getIoHelper();
            QueueProcessMeta processMeta = new QueueProcessMeta()
            {
                exportStatus = ConvertionStatus.NOTSTARTED,
                exportToken = Guid.NewGuid().ToString(),
                errorMessage = "",
                statusMessage = ""
            };
            ioHelper.createQueue(processMeta);

            MethodInfo methodToInvoke = this.GetType().GetMethod(largeProcessRequest.methodName);
            if (methodToInvoke == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "method name does not exist.");
            }

            new Thread((context) =>
            {
                try
                {
                    HttpContext.Current = (HttpContext)context;
                    var requestObject =
                        methodToInvoke.Invoke(this, new object[] { largeProcessRequest.request, dbPointer, processMeta });
                }
                catch (Exception ex)
                {
                    processMeta.errorMessage = ex.Message;
                    NotifyProcessError(processMeta);
                }

            }).Start(HttpContext.Current);

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(processMeta));
        }

        [HttpPost, Route("api/process/initiateGenericProcess2")]
        public HttpResponseMessage initiateGenericProcess2(ProgressProcessMeta largeProcessRequest)
        {
            var ioHelper = AppHelpers.getIoHelper();

            var processToken = largeProcessRequest.operationKey + "-" + dbPointer;
            RedisProcessMeta processMeta = new RedisProcessMeta()
            {
                processStatus = ConvertionStatus.NOTSTARTED,
                processToken = processToken,
                errorMessage = "",
                statusMessage = ""
            };


            RedisHelper.saveItem(processToken, ((int)ConvertionStatus.NOTSTARTED).ToString(), new TimeSpan(3, 0, 0, 0));


            MethodInfo methodToInvoke = this.GetType().GetMethod(largeProcessRequest.methodName);
            if (methodToInvoke == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "method name does not exist.");
            }
            new Thread((context) =>
            {
                HttpContext.Current = (HttpContext)context;
                try
                {
                    var requestObject =
                    methodToInvoke.Invoke(this, new object[] { largeProcessRequest.request, processMeta, dbPointer });
                }
                catch (Exception ex)
                {
                    processMeta.statusMessage = ex.Message;
                    NotifyProgressProcessError(processMeta);
                }

            }).Start(HttpContext.Current);

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(processMeta));
        }

        [HttpPost, Route("api/process/getExcelUserImportStatus")]
        public QueueProcessMeta getExcelUserImportStatus(QueueProcessMeta request)
        {
            var response = AppHelpers.getIoHelper().getQueueProcessStatus(request);
            if (response.exportStatus == ConvertionStatus.COMPLETED || response.exportStatus == ConvertionStatus.ERROR)
            {
                AppHelpers.getIoHelper().deleteQueue(request.exportToken);
            }
            return response;
        }

        [HttpGet, Route("api/process/status")]
        public RedisProcessMeta getStatusProgress(string processKey)
        {
            var response = RedisHelper.getItem(processKey);
            if (response != null)
            {
                var processResult = JsonConvert.DeserializeObject<RedisProcessMeta>(response);
                if (processResult.processStatus == ConvertionStatus.ERROR || processResult.processStatus == ConvertionStatus.COMPLETED)
                    RedisHelper.removeItem(processKey);
                return processResult;
            }
            return null;

        }


        [HttpPost, Route("api/process/getProcessProgressStatus")]
        public RedisProcessMeta getProcessProgressStatus(RedisProcessMeta request)
        {
            var response = RedisHelper.getItem(request.processToken);
            var progressedDataKey = String.Format("{0}-{1}", request.processToken, "progressedData");
            var progressedData = RedisHelper.getItem(progressedDataKey);
            if (progressedData != null && progressedData != "")
            {
                request.progressedData = progressedData;
            }
            if (response == ((int)ConvertionStatus.COMPLETED).ToString() || response == ((int)ConvertionStatus.ERROR).ToString())
            {
                RemoveProcessDataFromRedis(request.processToken, progressedDataKey);
            }
            request.processStatus = (ConvertionStatus)Convert.ToInt32(response);
            return request;
        }
        [HttpPost, Route("api/process/getUserImportProgressStatus")]
        public UserImportProgressResponse GetUserImportProgressStatus(UserImportProgressRequest request)
        {
            try
            {
                // Get process status
                var processStatus = RedisHelper.getItem(request.ProcessToken);
                ConvertionStatus status = ConvertionStatus.NOTSTARTED;

                if (processStatus != null && Enum.TryParse<ConvertionStatus>(processStatus, out ConvertionStatus parsedStatus))
                {
                    status = parsedStatus;
                }

                // Get progress data from Hash
                var progressData = RedisHelper.GetUserImportProgress(request.ProcessToken);

                var response = new UserImportProgressResponse
                {
                    ProcessToken = request.ProcessToken,
                    ProcessStatus = status,
                    ProgressedData = progressData,
                    IsComplete = status == ConvertionStatus.COMPLETED
                };

                // Cleanup completed processes
                if (response.IsComplete)
                {
                    RedisHelper.RemoveUserImportProgress(request.ProcessToken);
                    RedisHelper.removeItem(request.ProcessToken);
                }

                return response;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error getting user import progress", ex, request);
                return new UserImportProgressResponse
                {
                    ProcessToken = request.ProcessToken,
                    ProcessStatus = ConvertionStatus.ERROR,
                    ErrorMessage = "Failed to retrieve progress status"
                };
            }
        }
        [HttpDelete, Route("api/process/removeUserImportProcessData")]
        public void RemoveUserImportProcessData([Microsoft.AspNetCore.Mvc.FromQuery] string processToken)
        {
            if (string.IsNullOrWhiteSpace(processToken)) return;
            var progressedDataKey = $"{processToken}-progressedData";
            RedisHelper.removeItem(processToken);
            RedisHelper.RemoveUserImportProgress(processToken);
        }

        private void RemoveProcessDataFromRedis(string processToken, string progressedDataKey)
        {
            RedisHelper.removeItem(processToken);
            RedisHelper.removeItem(progressedDataKey);
        }


        /// <summary>
        /// Publishes bulk user import messages
        /// </summary>
        /// <param name="request"></param>
        /// <param name="dbPointer"></param>
        /// <param name="isDeltaUpdate"></param>
        /// <param name="isPermissionsUpdate"></param>
        /// <returns></returns>
        public async Task ImportUsersAsync(string request, string dbPointer, bool isDeltaUpdate, bool isPermissionsUpdate)
        {
            if (string.IsNullOrWhiteSpace(request)) return;

            var importRequest = JsonConvert.DeserializeObject<UserImportRequest>(request);
            if (importRequest?.users == null || !importRequest.users.Any()) return;

            var processToken = $"{(isDeltaUpdate ? "BulkUserUpdate" : "BulkUserImport")}-{userId}-{dbPointer}";
            string progressedDataKey = $"{processToken}-progressedData";

            var userImportStatus = new UserImportStatus
            {
                TotalUsersCount = importRequest.users.Count,
                UniqueIdentifier = Guid.NewGuid()
            };

            RedisHelper.removeItem(processToken);
            RedisHelper.removeItem(progressedDataKey);

            var processLifetime = TimeSpan.FromHours(2);

            NotifyProgressProcessStarted(new RedisProcessMeta { processToken = processToken }, processLifetime);

            await RedisHelper.InitializeUserImportProgressAsync(processToken, importRequest.users.Count, dbPointer);

            const int defaultChunkSize = 50;

            int chunkSize = int.TryParse(CustomConfigurationProvider.AppSettings(
                DBEntityHelper.isColumnEncryptionEnabled(dbPointer)
                    ? "UserImportChunkSizeEncrypted"
                    : "UserImportChunkSize"), out var configChunkSize) && configChunkSize > 0
                ? configChunkSize
                : defaultChunkSize;

            try
            {
                bool shouldHash = AppHelpers.shouldHashPassword(new Skilltron_ClientConnection(dbPointer));

                var userChunks = AppHelpers.ListPartitionToChunks(importRequest.users, chunkSize);

                for (int i = 0; i < userChunks.Count; i++)
                {
                    await AppHelpers.PublishUserImportEventAsync(
                        userChunks[i],
                        importRequest.toAddInAllSkills,
                        importRequest.canUpdateSkillMapping,
                        isDeltaUpdate,
                        isPermissionsUpdate,
                        dbPointer,
                        userId,
                        currLanguage,
                        processToken,
                        shouldHash);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while pushing the user import message", ex, importRequest, dbPointer);
                RedisHelper.removeItem(processToken);
                RedisHelper.removeItem(progressedDataKey);
            }
        }


        public async Task importManagerMapping(string request, string dbPointer, QueueProcessMeta processMeta)
        {
            List<MapReporteeToManager> managerMappingList = new List<MapReporteeToManager>();
            ManagerMappingRequest importRequest = JsonConvert.DeserializeObject<ManagerMappingRequest>(request);

            managerMappingList = importRequest.managerMappingList;
            var userToMapManagerList = new List<User_Managers>();
            List<int> reporteeIds = new List<int>();
            foreach (var managerMappingItem in managerMappingList)
            {
                foreach (ManagerForUser manager in managerMappingItem.managers)
                {
                    if (!reporteeIds.Contains(managerMappingItem.userId))
                    {
                        reporteeIds.Add(managerMappingItem.userId);
                    }
                    userToMapManagerList.Add(new User_Managers
                    {
                        User_Id = managerMappingItem.userId,
                        Manager_Id = manager.managerUserId,
                        Manager_Type_Id = manager.managerTypeId
                    });

                }
            }
            
            NotifyProcessStarted(processMeta);

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                List<User_Managers> savedManager = new List<User_Managers>();
                try
                {
                    for (int index = 0; index < userToMapManagerList.Count; index += 1000)
                    {
                        var userManagerLimitedList = userToMapManagerList.Skip(index).Take(1000).ToList();
                        var savedData = DBEntityHelper.saveManagersToUsers(userManagerLimitedList, dbPointer);
                        savedManager.AddRange(userManagerLimitedList);
                        UpdateExcelImportCompletion(processMeta, savedManager.Count);

                        if(savedData.Count > 0)
                        {
                        var bulkChanges = savedData
                        .GroupBy(x => x.UserId)
                        .Select(g => new BulkUserManagerChange
                        {
                            UserId = g.Key,
                            OldManagers = g
                                .Where(x => x.OldManagerId != 0)
                                .Select(x => new DisprzCommonLibrary.Models.Users.UserManager
                                {
                                    ManagerId = x.OldManagerId,
                                    ManagerTypeId = x.ManagerTypeId
                                })
                                .ToList(),

                            NewManagers = g
                                .Where(x => x.NewManagerId != 0)
                                .Select(x => new DisprzCommonLibrary.Models.Users.UserManager
                                {
                                    ManagerId = x.NewManagerId,
                                    ManagerTypeId = x.ManagerTypeId
                                })
                                .ToList(),
                        })
                        .ToList();
                        // publishing event for bulk manager update
                        foreach (var chunk in  AppHelpers.ListPartitionToChunks(bulkChanges, 100))
                        {
                            await DBEntityHelper.PublishEventForUserManagerChangeBulkAsync(chunk.ToList(), dbPointer);
                        }
                        }
                    }   

                    // publishing event for manager update
                    foreach (var userWithUpdatedManagerType in userToMapManagerList.GroupBy(x => x.User_Id))
                    {
                        var updatedManagerTypes = userWithUpdatedManagerType.Select(x => x.Manager_Type_Id).Distinct().ToList();
                        await DBEntityHelper.PublishEventForUserManagerChangeAsync(userWithUpdatedManagerType.Key, updatedManagerTypes, dbPointer);
                        DBEntityHelper.AddNewManagersToSubmittedAssignmentAsEvaluator(userWithUpdatedManagerType.Key, dbPointer);

                    }

                    //AuditLog for Bulk manager mapping
                    var performedByUserInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                    var performedByUserName = performedByUserInfo.FirstName + (!string.IsNullOrWhiteSpace(performedByUserInfo.LastName) ? $" {performedByUserInfo.LastName}" : "");
                    var uniqueIdentifier = Guid.NewGuid();
                    var auditlogData = new
                    {
                        auditEvent = AuditLogEvents.BULKMANAGERMAPPING.ToString(),
                        auditLogInfo = new
                        {
                            actionDetail = $"{reporteeIds.Count} {(reporteeIds.Count > 1 ? "users" : "user")} mapped to managers"
                        },
                        performedBy = userId,
                        performedByName = performedByUserName,
                        performedOn = DateTime.UtcNow,
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditlogData, dbPointer);
                    List<List<int>> userIdChunks = AppHelpers.ListPartitionToChunks<int>(reporteeIds, 1000);
                    foreach (var userIdsToLog in userIdChunks)
                    {
                        var auditDetailedlogData = new
                        {
                            auditEvent = AuditLogEvents.BULKMANAGERMAPPING.ToString() + "_DETAILED",
                            auditLogInfo = new { userId = userIdsToLog },
                            dbPointer,
                            uniqueIdentifier
                        };
                        AppHelpers.pushtoAuditLogAsync(auditDetailedlogData, dbPointer);
                    }

                    NotifyProcessCompleted(processMeta);
                }
                catch (Exception ex)
                {
                    processMeta.errorMessage = ex.Message;
                    NotifyProcessError(processMeta, ex);
                }

            }

        }


        public async Task downloadContentEngagementSelfPacedModule(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ContentEngagementSPAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ContentEngagementSPAnalytics>(requestData);
                    }

                    var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
                    List<ContentEngagementDetailedSummaryExport> contentEngagementDetailedSummary = new List<ContentEngagementDetailedSummaryExport>();
                    var activityAnalyticsQuery = (from activityAnalytics in Db.getAdminRestrictedLearnerActivityAnalytics(userId)
                                                  join map in Db.Module_Activities_Mapping on activityAnalytics.Activity_Id equals map.Activity_ID
                                                  join module in Db.Modules on map.Module_ID equals module.Module_ID
                                                  where (activityAnalytics.Start_Time >= request.startTime && activityAnalytics.Start_Time <= request.endTime) &&
                                                      module.Module_Type == request.moduleType &&
                                                      activityAnalytics.Activities.Activity_Type_ID == request.activityType
                                                  orderby activityAnalytics.Start_Time descending
                                                  group activityAnalytics by new { activityAnalytics.Activity_Id, activityAnalytics.User_Id } into data
                                                  select new
                                                  {
                                                      activityStartTime = data.FirstOrDefault().Start_Time,
                                                      activityId = data.Key.Activity_Id,
                                                      activityName = data.FirstOrDefault().Activities.Activity_Name,
                                                      userId = data.Key.User_Id,
                                                      userName = data.FirstOrDefault().Users.User_Name,
                                                      userFullName = data.FirstOrDefault().Users.Display_Name
                                                  });

                    var ceDataQuery = (from activityAnalytics in activityAnalyticsQuery
                                       join activityCompletion in Db.Learner_Activity_Completion
                                            on new { activityId = activityAnalytics.activityId, userId = activityAnalytics.userId }
                                            equals new { activityId = activityCompletion.Activity_Id, userId = activityCompletion.User_Id }
                                            into activityCompletionData
                                       from activityCompletionRecord in activityCompletionData.DefaultIfEmpty()
                                       join map in Db.Module_Activities_Mapping on activityAnalytics.activityId equals map.Activity_ID
                                       join module in Db.Modules on map.Module_ID equals module.Module_ID
                                       join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                                       select new ContentEngagementDetailedSummaryExport
                                       {
                                           userID = activityAnalytics.userId,
                                           userName = activityAnalytics.userName,
                                           userFullName = activityAnalytics.userFullName,
                                           activityName = activityAnalytics.activityName,
                                           accessedOn = activityAnalytics.activityStartTime,
                                           isComplete = activityCompletionRecord != null && activityCompletionRecord.Is_Complete,
                                           completedOn = activityCompletionRecord != null ? activityCompletionRecord.Completed_On : null,
                                           moduleName = module.Module_Name,
                                           skillName = module.Skills.Skill_Name,
                                           programName = program.Program_Name
                                       });

                    Db.Database.CommandTimeout = 180;

                    var contentEngagementDetailedSummaryRecords = ceDataQuery.OrderBy(a => a.userName).ToList();
                    var totalCount = ceDataQuery.Count();
                    var uniqueUserIds = contentEngagementDetailedSummaryRecords.Select(data => data.userID).Distinct().ToList();
                    var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
                    contentEngagementDetailedSummaryRecords.ForEach(data =>
                    {
                        List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();
                        userDefinedFields.ForEach(userFields =>
                        {
                            var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                            userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                            userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                            userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping
                                .Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userID)
                                .Select(field => field.fieldValue).FirstOrDefault());
                            udfList.Add(userDefinedFieldsData);
                        });
                        data.accessedOn = AppHelpers.getDateInUTCFormatForClient(data.accessedOn);
                        data.userDefinedFields = udfList;
                        data.completedOn = AppHelpers.getDateInUTCFormatForClient(data.completedOn);
                    });
                    var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                    var metaDataDefinitions = Db.Organisation_Meta_Data_Definitions.ToList();
                    var fieldValues = new List<Dictionary<string, string>>();
                    foreach (var module in contentEngagementDetailedSummaryRecords)
                    {
                        var data = new System.Web.Routing.RouteValueDictionary(module);
                        dynamic userDefinedFieldsData = module.userDefinedFields;
                        data.Remove("userDefinedFields");
                        foreach (var field in userDefinedFieldsData)
                        {
                            data[metaDataDefinitions.Where(a => a.Field_ID == field.fieldId).FirstOrDefault().Field_Name] = field.fieldValue == null ? "" : field.fieldValue.ToString();
                        }
                        data.Remove("userId");
                        if (data["completedOn"] == null && data["accessedOn"] != null)
                        {
                            data["completedOn"] = "In Progress";
                        }
                        else if (data["completedOn"] == null)
                        {
                            data["completedOn"] = "Not Started";
                        }
                        else
                        {
                            data["completedOn"] = formatTimeToLocalTimeZone(data["completedOn"]);
                        }
                        data["accessedOn"] = formatTimeToLocalTimeZone(data["accessedOn"]);
                        fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                        {
                            if (d.Value == null)
                            {
                                return "";
                            }
                            return d.Value.ToString();
                        }));
                    }


                    var exportRequest = new ExportToExcelRequest();
                    exportRequest.excelFields = request.excelColumns;
                    exportRequest.workSheetName = request.workSheetName;
                    exportRequest.data = fieldValues;
                    exportRequest.summary = request.summary;
                    exportRequest.fileName = request.fileName;
                    var excelResponse = AppHelpers.generateExcelWithCustomFields(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task downloadContentEngagementLiveModule(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ContentEngagementLiveAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ContentEngagementLiveAnalytics>(requestData);
                    }

                    var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
                    //content analytics for modules self paced and class room 
                    List<LiveModuleDetailedSummaryExport> liveModuleDetailedSummary = new List<LiveModuleDetailedSummaryExport>();

                    var liveContentEngagementQuery = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                                      join programs in Db.Programs
                                                      on moduleAudience.Modules.Skills.Program_Id equals programs.Program_Id
                                                      where moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE &&
                                                      programs.Program_Id == request.programId &&
                                                       moduleAudience.Completed_On >= request.startTime && moduleAudience.Completed_On <= request.endTime
                                                      select new ContentEngagementAnalyticsModel
                                                      {
                                                          cumulativeTimeSpent = moduleAudience.Cumulative_Time_Spent,
                                                          programName = programs.Program_Name,
                                                          isComplete = moduleAudience.Is_Complete,
                                                          moduleName = moduleAudience.Modules.Module_Name,
                                                          skillName = moduleAudience.Modules.Skills.Skill_Name,
                                                          programId = programs.Program_Id,
                                                          moduleId = moduleAudience.Module_ID,
                                                          userId = moduleAudience.User_Id,
                                                          userName = moduleAudience.Users.User_Name,
                                                          userFullName = moduleAudience.Users.Display_Name
                                                      });


                    var liveModules = liveContentEngagementQuery.OrderBy(a => a.userName).ToList();

                    var uniqueUserIds = liveModules.Select(data => data.userId).Distinct().ToList();
                    var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
                    liveModules.ForEach(data =>
                    {
                        List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                        userDefinedFields.ForEach(userFields =>
                        {
                            var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                            userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                            userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                            userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userId).Select(field => field.fieldValue).FirstOrDefault());
                            udfList.Add(userDefinedFieldsData);
                        });
                        liveModuleDetailedSummary.Add(new LiveModuleDetailedSummaryExport
                        {
                            skillName = data.skillName,
                            isComplete = data.isComplete,
                            moduleName = data.moduleName,
                            userDefinedFields = udfList,
                            timeSpent = data.cumulativeTimeSpent,
                            userName = data.userName,
                            userFullName = data.userFullName
                        });
                    });
                    var metaDataDefinitions = Db.Organisation_Meta_Data_Definitions.ToList();
                    var fieldValues = new List<Dictionary<string, string>>();
                    foreach (var module in liveModuleDetailedSummary)
                    {
                        var data = new System.Web.Routing.RouteValueDictionary(module);
                        dynamic userDefinedFieldsData = module.userDefinedFields;
                        data.Remove("userDefinedFields");
                        foreach (var field in userDefinedFieldsData)
                        {
                            data[metaDataDefinitions.Where(a => a.Field_ID == field.fieldId).FirstOrDefault().Field_Name] = field.fieldValue == null ? "" : field.fieldValue.ToString();
                        }
                        data["timeSpent"] = string.Format("{0} minutes", data["timeSpent"]);
                        fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                        {
                            if (d.Value == null)
                            {
                                return "";
                            }
                            return d.Value.ToString();
                        }));
                    }


                    var exportRequest = new ExportToExcelRequest();
                    exportRequest.excelFields = request.excelColumns;
                    exportRequest.workSheetName = request.workSheetName;
                    exportRequest.data = fieldValues;
                    exportRequest.summary = request.summary;
                    exportRequest.fileName = request.fileName;
                    var excelResponse = AppHelpers.generateExcelWithCustomFields(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task downloadContentEngagementMoocModule(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ContentEngagementMoocAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ContentEngagementMoocAnalytics>(requestData);
                    }

                    var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
                    //content analytics for modules self paced and class room 
                    List<MOOCDetailedSummary> moocModuleDetailedSummary = new List<MOOCDetailedSummary>();

                    var moocModules = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                       join moocCourseCatalog in Db.MOOC_Course_Catalog
                                       on moduleAudience.Modules.Module_LessonId equals moocCourseCatalog.MOOC_Course_ID
                                       where moduleAudience.Modules.Module_Type == (int)ModuleTypes.MOOC &&
                                        moduleAudience.Updated_On >= request.startTime && moduleAudience.Updated_On <= request.endTime
                                        && moocCourseCatalog.Partner_ID == request.partnerId
                                       select new ContentEngagementAnalyticsModel
                                       {
                                           cumulativeTimeSpent = moduleAudience.Cumulative_Time_Spent,
                                           partnerId = moocCourseCatalog.Partner_ID,
                                           isComplete = moduleAudience.Is_Complete,
                                           partnerName = moocCourseCatalog.MOOC_Partners.Partner_Name,
                                           moduleId = moduleAudience.Module_ID,
                                           userId = moduleAudience.User_Id,
                                           programId = moduleAudience.Modules.Skills.Program_Id,
                                           moduleName = moduleAudience.Modules.Module_Name,
                                           skillName = moduleAudience.Modules.Skills.Skill_Name,
                                           completionPercentage = moduleAudience.Completion_Percentage,
                                           userName = moduleAudience.Users.User_Name,
                                           userFullName = moduleAudience.Users.Display_Name,
                                           programName = moocCourseCatalog.Course_Name
                                       }).ToList();

                    var uniqueUserIds = moocModules.Select(data => data.userId).Distinct().ToList();
                    var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
                    moocModules.ForEach(data =>
                    {
                        List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                        userDefinedFields.ForEach(userFields =>
                        {
                            var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                            userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                            userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                            userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userId).Select(field => field.fieldValue).FirstOrDefault());
                            udfList.Add(userDefinedFieldsData);
                        });
                        moocModuleDetailedSummary.Add(new MOOCDetailedSummary
                        {
                            programName = data.programName,
                            skillName = data.skillName,
                            moduleName = data.moduleName,
                            userDefinedFields = udfList,
                            userName = data.userName,
                            userFullName = data.userFullName
                        });
                    });
                    var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                    var metaDataDefinitions = Db.Organisation_Meta_Data_Definitions.ToList();
                    var fieldValues = new List<Dictionary<string, string>>();
                    foreach (var module in moocModuleDetailedSummary)
                    {
                        var data = new System.Web.Routing.RouteValueDictionary(module);
                        dynamic userDefinedFieldsData = module.userDefinedFields;
                        data.Remove("userDefinedFields");
                        foreach (var field in userDefinedFieldsData)
                        {
                            data[metaDataDefinitions.Where(a => a.Field_ID == field.fieldId).FirstOrDefault().Field_Name] = field.fieldValue == null ? "" : field.fieldValue.ToString();
                        }
                        fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                        {
                            if (d.Value == null)
                            {
                                return "";
                            }
                            return d.Value.ToString();
                        }));
                    }


                    var exportRequest = new ExportToExcelRequest();
                    exportRequest.excelFields = request.excelColumns;
                    exportRequest.workSheetName = request.workSheetName;
                    exportRequest.data = fieldValues;
                    exportRequest.summary = request.summary;
                    exportRequest.fileName = request.fileName;
                    var excelResponse = AppHelpers.generateExcelWithCustomFields(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportVideoAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                NotifyProcessStarted(exportMeta);
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    string sqlQuery = @"GetVideoAnalyticsDetails";
                    var request = new ExportVideoAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            request = JsonConvert.DeserializeObject<ExportVideoAnalytics>(requestData);
                            var ioHelper = AppHelpers.getIoHelper();

                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@activityId", request.activityId);
                            queryParameters.Add("@timezoneOffsetInMins", request.timezoneOffsetInMins);
                            queryParameters.Add("@offset", null);
                            queryParameters.Add("@fetchCount", null);
                            queryParameters.Add("@orderBy", null);
                            queryParameters.Add("@orderByType", null);
                            queryParameters.Add("@activityStatus", null);
                            queryParameters.Add("@isReport", true);

                            var videoAnalyticsDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                            if (videoAnalyticsDetails != null && videoAnalyticsDetails.Count > 0)
                            {
                                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                                {
                                    AppHelpers.DecodeEncryptedColumns<string>(videoAnalyticsDetails, new List<string> { "UserId" });
                                }
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = videoAnalyticsDetails;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.summary = request.summary;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }
          
        public async Task exportModuleAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportAudienceAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportAudienceAnalytics>(requestData);
                    }

                    var timezoneOffsetInMins = request.timezoneOffsetInMins;
                    var moduleRequest = new AudienceAnalyticsRequest
                    {
                        limit = request.analyticsRequest.limit,
                        details = true,
                        offset = request.analyticsRequest.offset,
                        moduleId = request.analyticsRequest.moduleId,
                        moduleType = request.analyticsRequest.moduleType,
                        completionStatus = (ModuleCompletionStates)Enum.Parse(typeof(ModuleCompletionStates), request.completionStatus),
                        order = request.analyticsRequest.order,
                        sortBy = request.analyticsRequest.sortBy,
                        userSearchRequest = request.userSearchRequest,
                        userStatus = request.userSearchRequest.userStatus
                    };
                    //get records from getModuleCompletionAnalytics_v2

                    var fieldValues = DBModuleEntityHelper.getExcelExportableModuleCompletionAnalytics(moduleRequest, request.moduleName, Db, userId, timezoneOffsetInMins, request.displayTime);
                    if (DBEntityHelper.isUserNameEncoded(dbPointer))
                    {
                        AppHelpers.DecodeEncryptedColumns<string>(fieldValues, new List<string> { "userName" });
                    }

                    var exportRequest = new ExportToExcelRequest
                    {
                        excelFields = request.excelColumns,
                        workSheetName = request.workSheetName,
                        data = fieldValues,
                        summary = request.summary,
                        fileName = request.fileName
                    };
                    exportRequest.fileName = Regex.Replace(Regex.Split(exportRequest.fileName, ".xlsx")[0], @"[^0-9a-zA-Z]+", "-") + ".xlsx"; //Removing special characters from file name and replacing it with '-'. 
                                                                                                                                              //TODO -- Needs to be done every  place where dynamaic excel name exist
                    var excelResponse = AppHelpers.generateExcelWithCustomFields(exportRequest, request.displayTime);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportModuleActivityAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = JsonConvert.DeserializeObject<ExportAudienceAnalytics>(requestData);

                    string sqlQuery = @"GetModuleActivityAnalytics";
                    DynamicParameters queryParameters = new DynamicParameters();
                    var connectionString = UnityConfig.GetService<IConnectionHelper>().GetConnectionString(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], true, true);

                    using (var sqlConnection = new SqlConnection(connectionString))
                    {
                        queryParameters.Add("@moduleId", request.analyticsRequest.moduleId);
                        queryParameters.Add("@userId", userId);
                        queryParameters.Add("@timezoneOffsetInMins", request.timezoneOffsetInMins);

                        if (request.contentLanguages?.Any() == true)
                        {
                            var languagesJson = JsonConvert.SerializeObject(request.contentLanguages);
                            queryParameters.Add("@contentLanguagesJson", languagesJson);
                        }

                        var moduleActivityAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 1800, commandType: CommandType.StoredProcedure)
                            .Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x))
                            .ToList();

                        if (DBEntityHelper.isUserNameEncoded(dbPointer))
                        {
                            AppHelpers.DecodeEncryptedColumns<string>(moduleActivityAnalytics, new List<string> { "User Id" });
                        }

                        var exportRequest = new ExportToExcelRequest
                        {
                            data = moduleActivityAnalytics,
                            workSheetName = request.workSheetName,
                            summary = request.summary,
                            fileName = request.fileName
                        };

                        var excelResponse = AppHelpers.GenerateExcel(exportRequest, request.displayTime);
                        Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                        exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                        NotifyProcessCompleted(exportMeta);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error in exportModuleActivityAnalytics", ex, new { requestData }, dbPointer);
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }


        public async Task publishSelfPacedModule(string requestData, RedisProcessMeta processMeta, string dbPointer)
        {
            try
            {
                NotifyProgressProcessStarted(processMeta);

                var request = new ModulePublishRequest();
                if (!String.IsNullOrEmpty(requestData))
                {
                    request = JsonConvert.DeserializeObject<ModulePublishRequest>(requestData);
                }

                await DBModuleEntityHelper.publishSelfpacedModule(request, dbPointer, accessTokenString);

                NotifyProgressProcessCompleted(processMeta);
            }
            catch (Exception ex)
            {
                processMeta.errorMessage = ex.Message;
                NotifyProgressProcessError(processMeta);
            }
        }

        public async Task addNewLearnersToModuleInThread(string requestData, RedisProcessMeta processMeta, string dbPointer)
        {
            try
            {

                NotifyProgressProcessStarted(processMeta);
                var request = new ModulePublishRequest();
                if (!String.IsNullOrEmpty(requestData))
                {
                    request = JsonConvert.DeserializeObject<ModulePublishRequest>(requestData);
                }
                await DBEntityHelper.addUsersToSelfpacedModule(dbPointer, request, accessTokenString);
                NotifyProgressProcessCompleted(processMeta);
            }
            catch (Exception ex)
            {
                processMeta.errorMessage = ex.Message;
                NotifyProgressProcessError(processMeta);
            }

        }
        /// <summary>
        /// Method to process bulk journey assignment for users
        /// </summary>
        /// <param name="requestData"></param>
        /// <param name="processMeta"></param>
        /// <param name="dbPointer"></param>
        /// <returns>Task</returns>
        public async Task assignJourneyToUsers(string requestData, RedisProcessMeta processMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var request = new JourneyAssignmentRequest();
                    var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<JourneyAssignmentRequest>(requestData);
                    }
                    var canAccessJourney = DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.MANAGE_LEARNERS, request.journeyId);
                    if (!canAccessJourney)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User doesn't have access to Manage Journey Users.");
                    }
                    NotifyProgressProcessStarted(processMeta, new TimeSpan(3, 0, 0, 0));
                    request.dbPointer = dbPointer;
                    var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                    if (currUser != null && isUserNameEncoded)
                    {
                        currUser.UserName = currUser.UserName.Decode();
                    }

                    var progressedData = new JourneyAssignmentStatus
                    {
                        totalProcessCount = request.selectedUsers.Count(),
                        processCompleted = 0
                    };
                    processMeta.progressedData = JsonConvert.SerializeObject(progressedData);
                    RedisHelper.saveItem(string.Format("{0}-{1}", processMeta.processToken, "progressedData"), JsonConvert.SerializeObject(progressedData), new TimeSpan(0, 2, 0, 0));

                    var usersToAssignJourney = request.selectedUsers.Select(x => new JourneyUserAssignmentRequest{ UserId = x.UserId, UserName = x.UserName, Email = x.Email }).ToList();
                    var chunkedUsersData = AppHelpers.ListPartitionToChunks(usersToAssignJourney, 50);
                    var journeyAssignmentTasks = new List<Task>();
                    chunkedUsersData.ForEach(usersChunk =>
                    {
                        journeyAssignmentTasks.Add(DBEntityHelper.PublishAssignJourneyToUsersEventAsync(request.journeyId, usersChunk, request.isUserTobeNotified, request.enrollmentType, request.logoIdentifier, processMeta.processToken, currUser));
                    });
                    await Task.WhenAll(journeyAssignmentTasks);
                }
            }
            catch (Exception ex)
            {
                processMeta.errorMessage = ex.Message;
                NotifyProgressProcessError(processMeta);
            }
        }

        public async Task triggerSkillMappingForUsers(string requestData, RedisProcessMeta processMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProgressProcessStarted(processMeta);

                    var request = new triggerMappingRequest();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<triggerMappingRequest>(requestData);
                    }


                    var result = DBEntityHelper.triggerSkillMappingForUsers(request.mappingId, request.assignPushModulesToAllLearners, Db, dbPointer, accessTokenString);
                    NotifyProgressProcessCompleted(processMeta);
                }
            }
            catch (Exception ex)
            {
                processMeta.errorMessage = ex.Message;
                NotifyProgressProcessError(processMeta);
            }
        }


        public async Task addNewLearnersToMoocModuleInThread(string requestData, RedisProcessMeta processMeta, string dbPointer)
        {
            try
            {
                NotifyProgressProcessStarted(processMeta);
                var request = new ModulePublishRequest();
                if (!String.IsNullOrEmpty(requestData))
                {
                    request = JsonConvert.DeserializeObject<ModulePublishRequest>(requestData);
                }
                await DBEntityHelper.publishMoocModuleToUsers(dbPointer, request, accessTokenString);
                NotifyProgressProcessCompleted(processMeta);
            }
            catch (Exception ex)
            {
                processMeta.errorMessage = ex.Message;
                NotifyProgressProcessError(processMeta);
            }

        }


        public async Task downloadCompletionRatioForModuleByUser(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new CompletionRatioForModuleByUser();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<CompletionRatioForModuleByUser>(requestData);
                    }
                    NotifyProcessStarted(exportMeta);

                    string sqlQuery = @"GetModuleCompletionDataForUser";

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@userId", userId);
                        queryParameters.Add("@programId", request.programId > 0 ? (object)request.programId : null);
                        queryParameters.Add("@skillId", request.skillId > 0 ? (object)request.skillId : null);
                        queryParameters.Add("@moduleType", request.moduleType > 0 ? (object)request.moduleType : null);
                        queryParameters.Add("@partnerId", null);
                        queryParameters.Add("@isComplete", request.isComplete > 0 ? (object)request.isComplete : null);
                        queryParameters.Add("@inProgress", request.inProgress > 0 ? (object)request.inProgress : null);
                        queryParameters.Add("@notStarted", request.notStarted > 0 ? (object)request.notStarted : null);
                        queryParameters.Add("@moduleUserId", !String.IsNullOrEmpty(request.moduleUserId) ? (object)request.moduleUserId : null);
                        queryParameters.Add("@fieldId", request.fieldId > 0 ? (object)request.fieldId : null);
                        queryParameters.Add("@fieldValue", request.fieldValue);
                        queryParameters.Add("@offset", null);
                        queryParameters.Add("@fetchCount", null);
                        queryParameters.Add("@orderBy", null);
                        queryParameters.Add("@orderByType", null);
                        queryParameters.Add("@getTotalUserCount", null);
                        queryParameters.Add("@returnRows", 1);
                        queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                        var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 3600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();

                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                        if (userDetails != null && userDetails.Count > 0)
                        {
                            foreach (var userDetail in userDetails)
                            {
                                foreach (KeyValuePair<string, string> entry in userDetail.ToArray())
                                {
                                    if (String.IsNullOrEmpty(entry.Value))
                                    {
                                        userDetail[entry.Key] = "-";
                                    }
                                }
                                userDetail["Enrolled On"] = formatTimeToLocalTimeZone(userDetail["Enrolled On"]);
                                userDetail["Completed On"] = formatTimeToLocalTimeZone(userDetail["Completed On"]);
                                userDetail["Started On"] = formatTimeToLocalTimeZone(userDetail["Started On"]);
                                userDetail["Completion Level"] = userDetail["Completion Level"] + " %";
                            }
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = userDetails;
                            exportRequest.workSheetName = "Completion Details";
                            exportRequest.summary = request.summary;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                        else
                        {
                            exportMeta.statusMessage = "No Records Found";
                            NotifyProcessCompleted(exportMeta);
                        }
                    }

                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }
        public async Task downloadCompletionRatioForUserDefined(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new CompletionRatioForUserDefined();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<CompletionRatioForUserDefined>(requestData);
                    }
                    string sqlQuery = @"GetCompletionDataForUDFField";

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@fieldId", request.fieldId);
                        queryParameters.Add("@userId", userId);
                        queryParameters.Add("@fieldValue", request.fieldValue);
                        queryParameters.Add("@offset", null);
                        queryParameters.Add("@fetchCount", null);
                        queryParameters.Add("@orderBy", null);
                        queryParameters.Add("@orderByType", null);
                        queryParameters.Add("@getTotalCount", null);
                        queryParameters.Add("@totalCount", null);

                        var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();


                        if (userDetails != null && userDetails.Count > 0)
                        {
                            foreach (var userDetail in userDetails)
                            {
                                foreach (KeyValuePair<string, string> entry in userDetail.ToArray())
                                {
                                    if (String.IsNullOrEmpty(entry.Value))
                                    {
                                        userDetail[entry.Key] = "-";
                                    }
                                }
                                userDetail["Completion Ratio"] = userDetail["Completion Ratio"] + " %";
                                userDetail["Completion Level"] = userDetail["Completion Level"] + " %";
                            }
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = userDetails;
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.summary = request.summary;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                        else
                        {
                            exportMeta.statusMessage = "No Records Found";
                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportQuizActivityAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportQuizAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportQuizAnalytics>(requestData);

                        string sqlQuery = @"GetQuizAnalyticsByUsersReport";
                        DynamicParameters queryParameters = new DynamicParameters();
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                            queryParameters.Add("@quizId", request.quizId);
                            queryParameters.Add("@adminUserId", userId);
                            var quizAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (DBEntityHelper.isUserNameEncoded(dbPointer))
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(quizAnalytics, new List<string> { "userName" });
                            }
                            foreach (var item in quizAnalytics)
                            {

                                var data = new Dictionary<string, string>();
                                var userResponse = item["participantAnswerData"];
                                var question = request.quizQuestions.Where(q => q.questionNo == Int32.Parse(item["questionNo"])).FirstOrDefault();
                                List<string> particpantAnswer = question.options.Where(q => userResponse.Contains(q.optionNo.ToString())).Select(op => op.optionText).ToList();
                                data["User Name"] = item["firstName"] + " " + item["lastName"];
                                data["User Id"] = item["userName"];
                                data["User Status"] = AppHelpers.getUserStatus(Int32.Parse(item["userStatus"]));
                                data["User Email"] = item["Email"];
                                data["Attempt Number"] = item["attemptNo"];
                                data["Question"] = question.questionText;
                                data["Section Name"] = question.sectionName;
                                data["Difficulty Level"] = question.difficultyLevel;
                                data["Correct Answer"] = question.correctAnswers;
                                data["Participant Answer"] = String.Join(";", particpantAnswer);

                                if (item["isCorrect"] == "Yes")
                                {
                                    data["IsCorrect"] = "Yes";
                                    data["Score"] = question.positivePoints;
                                }
                                else
                                {
                                    data["IsCorrect"] = "No";
                                    data["Score"] = question.negativePoints;
                                }

                                foreach (var udf in orgmeta)
                                {
                                    data[udf.fieldName] = item[udf.fieldName];
                                }

                                fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                                {
                                    if (d.Value == null)
                                    {
                                        return "";
                                    }
                                    return d.Value.ToString();
                                }));
                            }
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = fieldValues.OrderBy(s => s["User Name"]).ToList();
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.summary = request.summary;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportQuizActivityAnalyticsByUsers(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportQuizAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportQuizAnalytics>(requestData);
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                        string udfFilterJson = null;
                        string fieldValue = null;

                        if (request.isUDFFilterToBeApplied && request.metaDataId != null)
                        {
                            var metDataType = Db.Organisation_Meta_Data_Definitions.Where(obj => obj.Field_ID == request.metaDataId).Select(obj => obj.Field_Type).FirstOrDefault();

                            if (metDataType.ToLower() == "string")
                            {
                                fieldValue = request.fieldName;
                            }
                            else
                            {
                                fieldValue = request.fieldId;
                            }
                            List<dynamic> udfList = new List<dynamic>();
                            udfList.Add(new
                            {
                                fieldId = request.metaDataId,
                                fieldValue = !String.IsNullOrEmpty(fieldValue) ? fieldValue : null
                            });
                            udfFilterJson = JsonConvert.SerializeObject(udfList);
                        }
                        var activityIds = new List<int> { request.quizId };
                        var sameGroupActivities = new List<ModuleActivity>();
                        if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                        {
                            activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.quizId));
                        }
                        string sqlQuery = @"GetQuizAnalyticsByUser";
                        DynamicParameters queryParameters = new DynamicParameters();
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                            if (request.identityResultType != 0 && request.assessmentResultType != 0)
                            {
                                queryParameters.Add("@identityResultType", request.identityResultType);
                                queryParameters.Add("@assessmentResultType", request.assessmentResultType);
                            }
                            queryParameters.Add("@quizIds", string.Join(",", activityIds));
                            queryParameters.Add("@fetchParticipantAnswers", false);
                            queryParameters.Add("@isPaginated", false);
                            queryParameters.Add("@adminUserId", userId);
                            queryParameters.Add("@isUDFFilterToBeApplied", request.isUDFFilterToBeApplied);
                            queryParameters.Add("@udfFilterJson", udfFilterJson);
                            if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                            {
                                queryParameters.Add("@searchText", null, dbType: DbType.String, size: 150);
                                queryParameters.Add("@searchStringForEncryption", string.IsNullOrEmpty(request.searchText) ? null : request.searchText.ToLower(), dbType: DbType.String, size: 150);
                            }
                            else
                            {
                                queryParameters.Add("@searchText", string.IsNullOrEmpty(request.searchText) ? null : request.searchText);
                            }
                            var quizAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (DBEntityHelper.isUserNameEncoded(dbPointer))
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(quizAnalytics, new List<string> { "userName" });
                            }
                            var terminologyMaster = DBEntityHelper.initTerminology(Db);
                            var moduleNameText = terminologyMaster.curateText("{term_module_1}", "en") + " Resets";
                            foreach (var item in quizAnalytics)
                            {
                                var data = new Dictionary<string, string>();
                                data["User Name"] = item["firstName"] + " " + item["lastName"];
                                data["User Id"] = item["userName"];
                                data["User Status"] = AppHelpers.getUserStatus(Int32.Parse(item["userStatus"]));
                                data["User Email"] = item["Email"];
                                data["Date of attempt"] = formatTimeToLocalTimeZone(item["completionDate"]);
                                data["Time taken (in sec)"] = (Int32.Parse(item["timeSpent"]) / 1000).ToString();
                                data[$"Questions Right (Total:{item["totalQuestionCount"]})"] = item["correctQuestionCount"];
                                data[$"Score (Max: {item["totalScore"]})"] = item["score"];
                                data["Score Percentage"] = string.Format("{0}%", int.Parse(item["scorePercentage"]) < 0 ? 0 : int.Parse(item["scorePercentage"]));
                                if (request.isProctoredQuiz)
                                {
                                    data["Identity Score"] = item["identityResultScore"];
                                    data["Identity Result"] = item["identityResult"];
                                    data["Modified Results"] = item["modifiedResult"];
                                    data["Modified By"] = item["identityFullName"];
                                }
                                data["Quiz Result"] = item["quizCompletionStatus"];
                                data["# Attempts"] = item["attemptCount"];
                                data["# " + moduleNameText] = item["resetCount"];
                                if (request.contentLanguages.Any())
                                {
                                    var activityLanguage = request.contentLanguages.Where(a => a.lang == item["contentLanguage"]).FirstOrDefault();
                                    if (activityLanguage != null)
                                    {
                                        data["Language"] = activityLanguage.display;
                                    }
                                }

                                if (item.ContainsKey("instructorName"))
                                {
                                    data["Instructor Name"] = item["instructorName"];
                                }

                                if (item.ContainsKey("batchName"))
                                {
                                    data["Batch Name"] = item["batchName"];
                                }

                                foreach (var udf in orgmeta)
                                {
                                    data[udf.fieldName] = item[udf.fieldName];
                                }
                                fieldValues.Add(data);
                            }
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = fieldValues.OrderBy(s => s["User Name"]).ToList();
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.summary = request.summary;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportDetailedQuizActivityAnalyticsByUsers(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportQuizAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportQuizAnalytics>(requestData);
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                        string udfFilterJson = null;
                        string fieldValue = null;

                        var activityIds = new List<int> { request.quizId };
                        var sameGroupActivities = new List<ModuleActivity>();
                        if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                        {
                            activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.quizId));
                        }
                        string sqlQuery = @"GetDetailedQuizAnalyticsByUser";
                        DynamicParameters queryParameters = new DynamicParameters();
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                            queryParameters.Add("@quizIds", string.Join(",", activityIds));
                            queryParameters.Add("@fetchParticipantAnswers", false);
                            queryParameters.Add("@isPaginated", false);
                            queryParameters.Add("@adminUserId", userId);
                            queryParameters.Add("@isUDFFilterToBeApplied", request.isUDFFilterToBeApplied);
                            if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                            {
                                queryParameters.Add("@searchText", null, dbType: DbType.String, size: 150);
                                queryParameters.Add("@searchStringForEncryption", string.IsNullOrEmpty(request.searchText) ? null : request.searchText.ToLower(), dbType: DbType.String, size: 150);
                            }
                            else
                            {
                                queryParameters.Add("@searchText", string.IsNullOrEmpty(request.searchText) ? null : request.searchText);
                            }
                            queryParameters.Add("@udfFilterJson", udfFilterJson);
                            if (request.identityResultType != 0 && request.assessmentResultType != 0)
                            {
                                queryParameters.Add("@identityResultType", request.identityResultType);
                                queryParameters.Add("@assessmentResultType", request.assessmentResultType);
                            }
                            var quizAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (DBEntityHelper.isUserNameEncoded(dbPointer))
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(quizAnalytics, new List<string> { "userName" });
                            }
                            var terminologyMaster = DBEntityHelper.initTerminology(Db);
                            var moduleNameText = terminologyMaster.curateText("{term_module_1}", "en") + " Resets";
                            foreach (var item in quizAnalytics)
                            {
                                var data = new Dictionary<string, string>();
                                data["User Name"] = item["firstName"] + " " + item["lastName"];
                                data["User Id"] = item["userName"];
                                data["User Status"] = AppHelpers.getUserStatus(Int32.Parse(item["userStatus"]));
                                data["User Email"] = item["Email"];
                                data["Date of attempt"] = formatTimeToLocalTimeZone(item["completionDate"]);
                                data["Time taken (in sec)"] = (Int32.Parse(item["timeSpent"]) / 1000).ToString();
                                data[$"Questions Right (Total:{item["totalQuestionCount"]})"] = item["correctQuestionCount"];
                                data[$"Score (Max: {item["totalScore"]})"] = item["score"];
                                data["Score Percentage"] = string.Format("{0}%", int.Parse(item["scorePercentage"]) < 0 ? 0 : int.Parse(item["scorePercentage"]));
                                if (request.isProctoredQuiz)
                                {
                                    data["Identity Score"] = item["identityResultScore"];
                                    data["Identity Result"] = item["identityResult"];
                                    data["Modified Results"] = item["modifiedResult"];
                                    data["Modified By"] = item["identityFullName"];
                                }
                                data["Quiz Result"] = item["quizCompletionStatus"];
                                data["Attempt#"] = item["attemptCount"];
                                data["# " + moduleNameText] = item["resetCount"];

                                if (item.ContainsKey("instructorName"))
                                {
                                    data["Instructor Name"] = item["instructorName"];
                                }

                                if (item.ContainsKey("batchName"))
                                {
                                    data["Batch Name"] = item["batchName"];
                                }


                                if (request.contentLanguages.Any())
                                {
                                    var activityLanguage = request.contentLanguages.Where(a => a.lang == item["contentLanguage"]).FirstOrDefault();
                                    if (activityLanguage != null)
                                    {
                                        data["Language"] = activityLanguage.display;
                                    }
                                }

                                foreach (var udf in orgmeta)
                                {
                                    data[udf.fieldName] = item[udf.fieldName];
                                }
                                fieldValues.Add(data);
                            }
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = fieldValues.OrderBy(s => s["User Name"]).ToList();
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.summary = request.summary;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportAssignmentParticipantResponse(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                string sqlQuery = @"GetAssignmentParticipantResponses";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportAssignmentAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportAssignmentAnalytics>(requestData);
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@assignmentId", request.assignmentId);
                            queryParameters.Add("@adminUserId", userId);
                            var userResponses = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (userResponses != null && userResponses.Count > 0)
                            {
                                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                                {
                                    AppHelpers.DecodeEncryptedColumns<string>(userResponses, new List<string> { "User Id" });
                                }
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = userResponses;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.summary = request.summary;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }


        public async Task exportAssignmentAnalyticsByUser(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                string sqlQuery = @"GetAssignmentAnalyticsByUser";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportAssignmentAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportAssignmentAnalytics>(requestData);
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                            DynamicParameters queryParameters = this.getQueryParamsForAssignmentAnalyticsExport(request, isUserNameEncoded, false);
                            queryParameters.Add("@assignmentId", request.assignmentId);

                            var userResponses = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (isUserNameEncoded)
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(userResponses, new List<string> { "User Id" });
                            }
                            if (userResponses != null && userResponses.Count > 0)
                            {
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = userResponses;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.summary = request.summary;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportAssignmentAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                string sqlQuery = @"GetAssignmentAnalytics";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportAssignmentAnalytics();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportAssignmentAnalytics>(requestData);
                        var activityIds = new List<int> { request.assignmentId };
                        var sameGroupActivities = new List<ModuleActivity>();
                        if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                        {
                            activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.assignmentId));
                        }
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                            DynamicParameters queryParameters = this.getQueryParamsForAssignmentAnalyticsExport(request, isUserNameEncoded, true);
                            queryParameters.Add("@assignmentIds", string.Join(",", activityIds));

                            var userResponses = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (isUserNameEncoded)
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(userResponses, new List<string> { "User Id" });
                            }
                            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                            if (userResponses != null && userResponses.Count > 0)
                            {
                                foreach (var item in userResponses)
                                {
                                    item["Completed On"] = formatTimeToLocalTimeZone(item["Completed On"]);
                                    item["Enrolled On"] = formatTimeToLocalTimeZone(item["Enrolled On"]);
                                    item["Started On"] = formatTimeToLocalTimeZone(item["Started On"]);
                                }
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = userResponses;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.summary = request.summary;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportIltParticipantAttendance(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var summary = new Dictionary<string, string>();
                var moduleName = "";
                string sqlQuery = @"GetIltParticipantsAttendanceDetails";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportIltParticipantAttendance();
                    if (!string.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportIltParticipantAttendance>(requestData);
                        var batchRequest = request.requestData;
                        var instructorsDetails = request.instructorsDetails;

                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@isReport", true);
                        queryParameters.Add("@batchId", batchRequest.batchId);
                        queryParameters.Add("@moduleId", batchRequest.moduleId);
                        queryParameters.Add("@offset", batchRequest.offset > 0 ? (object)batchRequest.offset : null);
                        queryParameters.Add("@fetchCount", batchRequest.fetchCount > 0 ? (object)batchRequest.fetchCount : null);
                        queryParameters.Add("@orderBy", !string.IsNullOrEmpty(batchRequest.orderBy) ? (object)batchRequest.orderBy : null);
                        queryParameters.Add("@orderByType", !string.IsNullOrEmpty(batchRequest.orderByType) ? (object)batchRequest.orderByType : null);
                        queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                        queryParameters.Add("@userId", userId);

                        var participants = Db.Database.Connection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                        if (DBEntityHelper.isUserNameEncoded(dbPointer))
                        {
                            AppHelpers.DecodeEncryptedColumns<string>(participants, new List<string> { "User ID" });
                        }
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins, AppHelpers.getILTExportDateFormat(),true);

                        if (participants != null && participants.Count > 0)
                        {
                            foreach (var participant in participants)
                            {
                                if (participant.ContainsKey("Classroom Module Name"))
                                {
                                    moduleName = participant["Classroom Module Name"];
                                }
                                if (participant.ContainsKey("Session Start Date"))
                                {
                                    participant["Session Start Date"] = string.IsNullOrEmpty(participant["Session Start Date"])
                                                                        ? "-"
                                                                        : formatTimeToLocalTimeZone(participant["Session Start Date"]);
                                }
                                if (participant.ContainsKey("Session End Date"))
                                {
                                    participant["Session End Date"] = string.IsNullOrEmpty(participant["Session End Date"])
                                                                        ? "-"
                                                                        : formatTimeToLocalTimeZone(participant["Session End Date"]);
                                }
                                if (participant.ContainsKey("Session Name") && string.IsNullOrEmpty(participant["Session Name"]))
                                {
                                    participant["Session Name"] = "-";
                                }
                                if (participant.ContainsKey("Start Date"))
                                {
                                    participant["Start Date"] = formatTimeToLocalTimeZone(participant["Start Date"]);
                                }
                                if (participant.ContainsKey("End Date"))
                                {
                                    participant["End Date"] = formatTimeToLocalTimeZone(participant["End Date"]);
                                }
                                if (participant.ContainsKey("QR Code Scanned On"))
                                {
                                    participant["QR Code Scanned On"] = string.IsNullOrEmpty(participant["QR Code Scanned On"])
                                                                        ? "-"
                                                                        : formatTimeToLocalTimeZone(participant["QR Code Scanned On"]);
                                }
                                if (participant.ContainsKey("Classroom Module Name"))
                                {
                                    summary["Classroom Module Name"] = participant["Classroom Module Name"];
                                }
                                if (participant.ContainsKey("Classroom Module Description"))
                                {
                                    summary["Classroom Module Description"] = participant["Classroom Module Description"];
                                }

                                if (batchRequest.batchId != 0)
                                {
                                    if (participant.ContainsKey("Batch Name"))
                                    {
                                        summary["Batch Details"] = participant["Batch Name"];
                                    }
                                    if ((participant.ContainsKey("Start Date")
                                        && !string.IsNullOrEmpty(participant["Start Date"]))
                                        && (participant.ContainsKey("End Date")
                                        && !string.IsNullOrEmpty(participant["End Date"])))
                                    {
                                        try
                                        {
                                            string startDate = timeFormatConversion(participant["Start Date"], AppHelpers.getILTExportDateFormat());
                                            string endDate = timeFormatConversion(participant["End Date"], AppHelpers.getILTExportDateFormat());
                                            summary["Batch Dates"] = $"From {startDate} to {endDate}";
                                        }
                                        catch (Exception ex)
                                        {
                                            LogHelper.logError("Error on Date conversion", ex, participant, dbPointer);
                                        }
                                    }
                                    if (participant.ContainsKey("Batch Cost"))
                                    {
                                        summary["Batch Cost"] = participant["Batch Cost"];
                                    }
                                    participant.Remove("Batch Instructors");
                                    participant.Remove("Batch Instructor Ids");
                                    participant.Remove("Batch Cost");
                                    participant.Remove("Batch Dates");
                                    participant.Remove("Batch Name");
                                    participant.Remove("Start Date");
                                    participant.Remove("End Date");
                                }
                                else
                                {
                                    if (participant.ContainsKey("Batch Instructors") && participant.ContainsKey("Batch Id"))
                                    {
                                        participant["Batch Instructors"] = instructorsDetails.Find(i => i.batchId == int.Parse(participant["Batch Id"])).instructors;
                                    }
                                    if (participant.ContainsKey("Batch Instructor Ids") && participant.ContainsKey("Batch Id"))
                                    {
                                        participant["Batch Instructor Ids"] = instructorsDetails.Find(i => i.batchId == int.Parse(participant["Batch Id"])).instructorUserNames;
                                    }
                                }
                                if (request.summary.Count > 0)
                                {
                                    foreach (var kvp in request.summary)
                                    {
                                        summary[kvp.Key] = kvp.Value;
                                    }
                                }
                                participant.Remove("Batch Id");
                                participant.Remove("Classroom Module Name");
                                participant.Remove("Classroom Module Description");
                            }

                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = participants;
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.summary = summary;
                            exportRequest.fileName = $"{moduleName}-Attendance-Report-{DateTime.UtcNow.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)}.xlsx";
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                        else
                        {
                            exportMeta.statusMessage = "No Records Found";
                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }
        public async Task exportJourneyAnalyticsByUser(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                string sqlQuery = @"GetJourneyReportByUser";
                var request = new JourneyAnalyticsRequest();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    if (!string.IsNullOrEmpty(requestData))
                    {
                        var ioHelper = AppHelpers.getIoHelper();
                        request = JsonConvert.DeserializeObject<JourneyAnalyticsRequest>(requestData);
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@journeyId", request.journeyId);
                            queryParameters.Add("@takeCount", 0);
                            queryParameters.Add("@skipCount", 0);
                            queryParameters.Add("@totalUserCount", value: 0, dbType: DbType.Int32, direction: ParameterDirection.Output);
                            var reportByUser = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (ExpandoObject)AppHelpers.ToExpandoObject(x)).ToList();
                            if (reportByUser.Count > 0)
                            {
                                var fieldValues = new List<Dictionary<string, string>>();
                                foreach (var report in reportByUser)
                                {
                                    var data = new System.Web.Routing.RouteValueDictionary(report);

                                    data["User Id"] = data["userName"];
                                    data["User Name"] = data["userFullName"];
                                    data["Modules in Journey"] = data["journeyModuleCount"];
                                    data["Modules Assigned"] = data["ModuleCount"];
                                    data["Participation (%)"] = data["ParticipationCount"];
                                    data["Completion (%)"] = data["CompletionCount"];
                                    data["Assessment Count"] = data["AssesmentCount"];
                                    data["Pass (%)"] = data["PassCount"];
                                    data["Average Score(%)"] = data["AverageScore"];

                                    data.Remove("userId");
                                    data.Remove("userName");
                                    data.Remove("userFullName");
                                    data.Remove("ParticipationCount");
                                    data.Remove("CompletionCount");
                                    data.Remove("PassCount");
                                    data.Remove("journeyModuleCount");
                                    data.Remove("AverageScore");
                                    data.Remove("ModuleCount");
                                    data.Remove("SkillCount");
                                    data.Remove("AssesmentCount");
                                    data.Remove("AssesmentUserCount");


                                    fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                                    {
                                        if (d.Value == null)
                                        {
                                            return "";
                                        }
                                        return d.Value.ToString();
                                    }));
                                }

                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = fieldValues;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportJourneyAnalyticsByUserModule(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                string sqlQuery = @"GetJourneyUserModuleReport";
                var request = new JourneyAnalyticsRequest();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    if (!string.IsNullOrEmpty(requestData))
                    {
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        var ioHelper = AppHelpers.getIoHelper();
                        request = JsonConvert.DeserializeObject<JourneyAnalyticsRequest>(requestData);
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@journeyId", request.journeyId);
                            queryParameters.Add("@rowCount", 0);
                            queryParameters.Add("@offSet", 0);
                            queryParameters.Add("@totalUserCount", value: 0, dbType: DbType.Int32, direction: ParameterDirection.Output);
                            var reportByUser = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (ExpandoObject)AppHelpers.ToExpandoObject(x)).ToList();
                            if (reportByUser.Count > 0)
                            {
                                var fieldValues = new List<Dictionary<string, string>>();
                                foreach (var report in reportByUser)
                                {
                                    var data = new System.Web.Routing.RouteValueDictionary(report);
                                    data["User Id"] = data["userName"];
                                    data["User Name"] = data["userFullName"];
                                    data["Module Name"] = data["moduleName"];
                                    data["Skill Name"] = data["skillName"];
                                    data["Enrolled On"] = formatTimeToLocalTimeZone(data["enrolledOn"]);
                                    data["Module Type"] = DBEntityHelper.getModuleTypeText(terminologyMaster, int.Parse(data["moduleType"].ToString()));
                                    data["Completed On"] = formatTimeToLocalTimeZone(data["completedOn"]);
                                    data["Completion Level(%)"] = data["completionLevel"];

                                    data.Remove("userId");
                                    data.Remove("userName");
                                    data.Remove("userFullName");
                                    data.Remove("moduleName");
                                    data.Remove("moduleType");
                                    data.Remove("skillName");
                                    data.Remove("enrolledOn");
                                    data.Remove("metaInformation");
                                    data.Remove("lessonId");
                                    data.Remove("completionLevel");
                                    data.Remove("completedOn");
                                    data.Remove("state");
                                    data.Remove("moduleId");

                                    fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                                    {
                                        if (d.Value == null)
                                        {
                                            return "";
                                        }
                                        return d.Value.ToString();
                                    }));
                                }

                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = fieldValues;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportSurveyAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    ExportToExcelRequest exportToExcelRequest = JsonConvert.DeserializeObject<ExportToExcelRequest>(requestData);

                    string surveyId = string.Empty;
                    int moduleId = 0, batchId = 0;
                    exportToExcelRequest.data.ForEach(record =>
                    {
                        surveyId = record["surveyId"];
                        moduleId = int.Parse(record["moduleId"]);
                        batchId = int.Parse(record["batchId"]);
                    });
                    NotifyProcessStarted(exportMeta);
                    var batchResponse = DBModuleEntityHelper.getSurveyResponse(surveyId, moduleId, batchId, Db, userId, dbPointer);
                    var suveryDetailsFromToken = DBEntityHelper.getTypeForm(surveyId);
                    var surveyDetails = JsonConvert.DeserializeObject<ProviderSurveyRequest>(suveryDetailsFromToken);
                    var surveyQuestions = getQuestionDetails(surveyDetails.fields);

                    var userIds = new List<int>();
                    var batchIds = new List<int>();
                    batchResponse.items.ForEach(record =>
                    {
                        userIds.Add(int.Parse(record.webhookParams.userId.ToString()));
                        batchIds.Add(int.Parse(record.webhookParams.shareEntityId.ToString()));
                    });

                    var uniqueUserIds = userIds.Distinct().ToList();
                    var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
                    var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
                    var fieldValues = new List<Dictionary<string, string>>();

                    var isBatchDetailToBeIncluded = false;
                    var batchDetails = new List<ModuleBatchInfo>();
                    var module = Db.Modules.Find(moduleId);
                    if (module != null)
                    {
                        if (module.Module_Type == (int)ModuleTypes.CLASSROOM && batchId == 0)
                        {
                            isBatchDetailToBeIncluded = true;
                            batchDetails = DBEntityHelper.getBatchDetailsForBatchIds(batchIds.Distinct().ToList(), moduleId, Db);
                        }
                    }

                    var surveyDataList = new List<Dictionary<string, string>>();
                    var batchItems = batchResponse.items;
                    
                    var questionList = new Dictionary<string, int>();
                    foreach (var item in batchItems)
                    {
                        var data = new Dictionary<string, string>();

                        data.Add("userId", item.webhookParams.userId.ToString());
                        data.Add("userName", item.webhookParams.userName);
                        data.Add("userFullName", item.webhookParams.userFullName);

                        if (isBatchDetailToBeIncluded)
                        {
                            var batch = batchDetails.Find(x => x.batchId == int.Parse(item.webhookParams.shareEntityId.ToString()));
                            data.Add("Batch Name", batch.batchName);
                            data.Add("Instructors", batch.instructors);
                            data.Add("Batch Start Date", batch.batchStartDate.Value.ToString("MMM d, yyyy hh:mm tt"));
                            data.Add("Batch End Date", batch.batchEndDate.Value.ToString("MMM d, yyyy hh:mm tt"));
                        }
                       
                        foreach (var question in surveyQuestions)
                        {
                            data.Add(question.questionText, "-");
                        }
                        foreach (var answer in item.answers)
                        {
                            var questionId = answer.field.id.ToString();
                            var questionText = surveyQuestions.Find(x => x.questionId == questionId).questionText;
                            data[questionText] = getAnswerLabel(answer);
                        }
                        surveyDataList.Add(data);
                    }
                    surveyDataList.ForEach(rec =>
                    {
                        userDefinedFields.ForEach(userFields =>
                        {
                            rec[userFields.Field_Name] = userDefinedFieldsMapping
                                .Where(field => field.fieldId == userFields.Field_ID && field.userId == int.Parse(rec["userId"]))
                                .Select(field => field.fieldValue).FirstOrDefault();
                        });
                        rec.Remove("userId");
                    });
                    exportToExcelRequest.data = surveyDataList;
                    var exportRequest = new ExportToExcelRequest();
                    exportRequest.data = exportToExcelRequest.data;
                    exportRequest.summary = exportToExcelRequest.summary;
                    exportRequest.workSheetName = exportToExcelRequest.workSheetName;
                    exportRequest.fileName = exportToExcelRequest.fileName;
                    var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();
                    var ioHelper = AppHelpers.getIoHelper();
                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportUserCertificates(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {

            Dictionary<string, string> udfMap = new Dictionary<string, string>() { };
            List<Dictionary<string, object>> usersWithCertificates = new List<Dictionary<string, object>>();
            ExportToExcelRequest exportRequest = new ExportToExcelRequest();
            List<Dictionary<string, string>> exportData = new List<Dictionary<string, string>>();
            List<ExcelField> excelFields = new List<ExcelField>();
            var ioHelper = AppHelpers.getIoHelper();
            UserCertificateExportRequest exportRequestData = new UserCertificateExportRequest();
            if (!String.IsNullOrEmpty(requestData))
            {
                exportRequestData = JsonConvert.DeserializeObject<UserCertificateExportRequest>(requestData);
            }
            try
            {
                NotifyProcessStarted(exportMeta);

                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    List<OrganizationMetaFieldWithValuesSummary> udfDetails = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false);
                    foreach (OrganizationMetaFieldWithValuesSummary udf in udfDetails)
                    {
                        udfMap[udf.fieldId.ToString()] = udf.fieldName;
                    }
                    var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString);
                    if (sqlConnection.State == ConnectionState.Closed)
                    {
                        sqlConnection.Open();
                    }

                    var cmd = sqlConnection.CreateCommand();
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.CommandText = "GetUsersWithCertificates";
                    SqlParameter adminUserIdParam = new SqlParameter("@adminUserId", userId);
                    cmd.Parameters.Add(adminUserIdParam);
                    SqlParameter filterCriteriaParam = new SqlParameter("@udfFilterCriteria", exportRequestData.udfFilterCriteria);
                    cmd.Parameters.Add(filterCriteriaParam);
                    SqlParameter certificateTypesParam = new SqlParameter("@certificateTypes", exportRequestData.certificateType);
                    cmd.Parameters.Add(certificateTypesParam);
                    SqlParameter issuedByParam = new SqlParameter("@issuedBy", exportRequestData.issuedBy);
                    cmd.Parameters.Add(issuedByParam);
                    SqlParameter issuedOnParam = new SqlParameter("@issuedOn", exportRequestData.issuedOn);
                    cmd.Parameters.Add(issuedOnParam);
                    SqlParameter validUntilParam = new SqlParameter("@validUntil", exportRequestData.validUntil);
                    cmd.Parameters.Add(validUntilParam);
                    if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                    {
                        SqlParameter searchTextParam = new SqlParameter("@searchText", null);
                        searchTextParam.DbType = DbType.String;
                        searchTextParam.Size = 150;
                        cmd.Parameters.Add(searchTextParam);
                        SqlParameter emailSearchParam = new SqlParameter("@emailSearch", null);
                        emailSearchParam.DbType = DbType.String;
                        emailSearchParam.Size = 150;
                        cmd.Parameters.Add(emailSearchParam);
                        SqlParameter userNameSearchParam = new SqlParameter("@userIdSearch", null);
                        userNameSearchParam.DbType = DbType.String;
                        userNameSearchParam.Size = 150;
                        cmd.Parameters.Add(userNameSearchParam);
                        SqlParameter searchTextParamForEncryption = new SqlParameter("@searchStringForEncryption", !String.IsNullOrEmpty(exportRequestData.searchText) ? exportRequestData.searchText : null);
                        searchTextParamForEncryption.DbType = DbType.String;
                        searchTextParamForEncryption.Size = 150;
                        cmd.Parameters.Add(searchTextParamForEncryption);
                        SqlParameter emailSearchParamForEncryption = new SqlParameter("@emailForEncryption", !String.IsNullOrEmpty(exportRequestData.emailSearch) ? exportRequestData.emailSearch : null);
                        emailSearchParamForEncryption.DbType = DbType.String;
                        emailSearchParamForEncryption.Size = 150;
                        cmd.Parameters.Add(emailSearchParamForEncryption);
                        SqlParameter userNameSearchParamForEncryption = new SqlParameter("@userNameForEncryption", !String.IsNullOrEmpty(exportRequestData.userIdSearch) ? exportRequestData.userIdSearch : null);
                        userNameSearchParamForEncryption.DbType = DbType.String;
                        userNameSearchParamForEncryption.Size = 150;
                        cmd.Parameters.Add(userNameSearchParamForEncryption);
                    }
                    else
                    {
                        SqlParameter searchTextParam = new SqlParameter("@searchText", exportRequestData.searchText);
                        cmd.Parameters.Add(searchTextParam);
                        SqlParameter emailSearchParam = new SqlParameter("@emailSearch", exportRequestData.emailSearch);
                        cmd.Parameters.Add(emailSearchParam);
                        SqlParameter userNameSearchParam = new SqlParameter("@userIdSearch", exportRequestData.userIdSearch);
                        cmd.Parameters.Add(userNameSearchParam);
                    }
                    SqlParameter firstNameParam = new SqlParameter("@firstNameSearch", exportRequestData.firstNameSearch);
                    cmd.Parameters.Add(firstNameParam);
                    SqlParameter lastNameParam = new SqlParameter("@lastNameSearch", exportRequestData.lastNameSearch);
                    cmd.Parameters.Add(lastNameParam);
                    SqlParameter uniqueIdParam = new SqlParameter("@uniqueIdSearch", exportRequestData.uniqueIdSearch);
                    cmd.Parameters.Add(uniqueIdParam);
                    SqlParameter timeZoneOffsetParam = new SqlParameter("@timeZoneOffset", exportRequestData.timeZoneOffsetInMins);
                    cmd.Parameters.Add(timeZoneOffsetParam);
                    var reader = cmd.ExecuteReader();
                    reader.NextResult(); // Skipping filters for export which is first result set

                    if (reader.HasRows)
                    {
                        DataTable usersWithCertificatesTable = new DataTable();
                        usersWithCertificatesTable.Load(reader);
                        usersWithCertificates = usersWithCertificatesTable.AsEnumerable().Select(r => r.Table.Columns.Cast<DataColumn>()
                                .Select(c => new KeyValuePair<string, object>(c.ColumnName, r[c.Ordinal])
                               ).ToDictionary(z => z.Key, z => z.Value)
                        ).ToList();
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)0);
                        var certificateConfig = DBEntityHelper.getUserCertificateConfiguration(Db);
                        if (usersWithCertificates != null && usersWithCertificates.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
                        {
                            AppHelpers.DecodeEncryptedColumns<object>(usersWithCertificates, new List<string> { "userName" });
                        }
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        usersWithCertificates.ForEach(userCert =>
                        {
                            userCert["userStatus"] = AppHelpers.getUserStatus(Int32.Parse(userCert["userStatus"].ToString()));
                            //Removing unnecessary fields
                            userCert.Remove("userId");
                            userCert.Remove("userCertificateId");
                            userCert.Remove("certificateEntityId");
                            userCert.Remove("certificateImageUrl");
                            userCert.Remove("certificatePdfUrl");
                            userCert.Remove("metaData");
                            userCert.Remove("updatedOn");

                            //Transforming date fields and string fields to display properly in excel
                            int certificateType = Int32.Parse(userCert["certificateType"].ToString());
                            userCert["certificateType"] = AppHelpers.getCertificateTypeText(certificateType, terminologyMaster);

                            userCert["issuedOn"] = formatTimeToLocalTimeZone(userCert["issuedOn"]);
                            string validUntil = userCert["validUntil"].ToString();

                            if (!String.IsNullOrEmpty(validUntil))
                            {
                                userCert["validUntil"] = formatTimeToLocalTimeZone(userCert["validUntil"]);
                            }

                            if (userCert["issuingAuthority"].ToString() == "disprz-platform")
                            {
                                if (!string.IsNullOrEmpty(certificateConfig.DefaultIssuingAuthority))
                                {
                                    userCert["issuingAuthority"] = certificateConfig.DefaultIssuingAuthority;
                                }
                                else
                                {
                                    userCert["issuingAuthority"] = "Disprz"; //This needs to be synced with client side.
                                }
                            }

                            //Replacing udf field ids with udf field names

                            udfMap.ForEach(udf =>
                            {
                                userCert[udfMap[udf.Key]] = userCert[udf.Key];
                                userCert.Remove(udf.Key);
                            });
                            exportData.Add(userCert.ToDictionary(d => d.Key, d => d.Value.ToString()));

                        });

                        excelFields = exportData.FirstOrDefault().Select(u => new ExcelField()
                        {
                            fieldName = u.Key.ToString(),
                            fieldDisplayName = AppHelpers.toTitleCase(u.Key.ToString())
                        }).ToList();
                    }

                    sqlConnection.Close();

                    exportRequest = new ExportToExcelRequest()
                    {
                        excelFields = excelFields,
                        data = exportData,
                        workSheetName = exportRequestData.workSheetName,
                        fileName = exportRequestData.fileName
                    };
                    var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                    exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequestData.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                    NotifyProcessCompleted(exportMeta);

                }


            }

            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }



        }

        public async Task exportDocumentAnalyticsByUser(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                NotifyProcessStarted(exportMeta);
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var request = JsonConvert.DeserializeObject<ExportDocumentAnalytics>(requestData);

                    var activityIds = new List<int> { request.activityId };
                    var sameGroupActivities = new List<ModuleActivity>();
                    if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                    {
                        activityIds = new List<int>();
                        sameGroupActivities.AddRange(DBEntityHelper.getSameGroupActivityMetaDetails(dbPointer, request.activityId));
                        activityIds.AddRange(sameGroupActivities.Select(a => a.activityId).ToList());
                    }

                    var ioHelper = AppHelpers.getIoHelper();
                    var totalUserCount = 0;
                    string sqlQuery = @"GetDocumentAnalyticsByUser";
                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        var activityIdString = string.Join(",", activityIds);
                        queryParameters.Add("@activityIds", activityIdString);
                        queryParameters.Add("@adminUserId", userId);
                        queryParameters.Add("@offset", 0);
                        queryParameters.Add("@rowCount", 0);
                        queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                        var documentAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                        if (DBEntityHelper.isUserNameEncoded(dbPointer))
                        {
                            AppHelpers.DecodeEncryptedColumns<object>(documentAnalytics, new List<string> { "userName" });
                        }

                        totalUserCount = queryParameters.Get<int>("@totalUserCount");


                        var fieldValues = new List<Dictionary<string, string>>();
                        var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);

                        if (totalUserCount > 0)
                        {
                            List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                            var exportData = new List<Dictionary<string, string>>();
                            foreach (var analytics in documentAnalytics)
                            {
                                var data = new Dictionary<string, string>();

                                data["User Name"] = analytics["userFullName"].ToString();
                                data["User Id"] = analytics["userName"].ToString();
                                data["User Status"] = AppHelpers.getUserStatus(Int32.Parse(analytics["userStatus"].ToString()));
                                data["Viewed On"] = formatTimeToLocalTimeZone(Convert.ToDateTime(analytics["endDate"]).ToString());
                                data["completedOn"] = analytics["completedOn"] != null ? formatTimeToLocalTimeZone(Convert.ToDateTime(analytics["completedOn"])).ToString() : "-";
                                if (request.contentLanguages.Any())
                                {
                                    var activityRecord = sameGroupActivities.Where(a => a.activityId == Int32.Parse(analytics["activityId"].ToString())).FirstOrDefault();
                                    if (activityRecord != null)
                                    {
                                        var activityLanguage = request.contentLanguages.Where(a => a.lang == activityRecord.contentLanguage).FirstOrDefault();
                                        if (activityLanguage != null)
                                        {
                                            data["Language"] = activityLanguage.display;
                                        }
                                    }
                                }
                                data["Pages Viewed"] = analytics["viewedPageCount"].ToString();

                                foreach (var udf in orgmeta)
                                {
                                    data[udf.fieldName] = analytics[udf.fieldName] != null ? analytics[udf.fieldName].ToString() : "-";
                                }


                                fieldValues.Add(data.ToDictionary(d => d.Key, d =>
                                {
                                    if (d.Value == null)
                                    {
                                        return "";
                                    }
                                    return d.Value.ToString();
                                }));

                                exportData.Add(data);
                            };
                            var exportRequest = new ExportToExcelRequest();
                            exportRequest.data = fieldValues;
                            exportRequest.workSheetName = request.workSheetName;
                            exportRequest.fileName = request.fileName;
                            var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                            Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                            exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                            NotifyProcessCompleted(exportMeta);
                        }
                        else
                        {
                            exportMeta.statusMessage = "No Records Found";
                            NotifyProcessCompleted(exportMeta);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        public async Task exportUserDetails(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                NotifyProcessStarted(exportMeta);
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    string sqlQuery = @"GetUserDetails";
                    var request = new ExportUserDetails();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            request = JsonConvert.DeserializeObject<ExportUserDetails>(requestData);
                            var ioHelper = AppHelpers.getIoHelper();

                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@userIds", null);
                            queryParameters.Add("@adminUserId", userId);
                            queryParameters.Add("@fetchAllowedViews", true);
                            queryParameters.Add("@userStatus", request.userStatus);
                            queryParameters.Add("@includeDeletedUser", request.includeDeletedUser);

                            var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                            if (userDetails != null && userDetails.Count > 0)
                            {
                                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                                {
                                    var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
                                    var managerTypeDefinitionColumns = managerTypeDefinitions.Select(obj => obj.managerTypeName + " User Id (Manager Type)").ToList();
                                    var encodedUserNameColumns = new List<string> { "User Id" };
                                    encodedUserNameColumns = encodedUserNameColumns.Union(managerTypeDefinitionColumns).ToList();
                                    AppHelpers.DecodeEncryptedColumns<string>(userDetails, encodedUserNameColumns);
                                }
                                foreach (var item in userDetails)
                                {
                                    item["Created On"] = formatTimeToLocalTimeZone(item["Created On"]);
                                    item["Last Modified Date"] = formatTimeToLocalTimeZone(item["Last Modified Date"]);
                                    if (item["Last Login Date"] != "-")
                                    {
                                        item["Last Login Date"] = formatTimeToLocalTimeZone(item["Last Login Date"]);
                                    }
                                    if (item.ContainsKey("Deleted On / Deactivated on"))
                                    {
                                        item["Deleted On / Deactivated on"] = formatTimeToLocalTimeZone(item["Deleted On / Deactivated on"]);
                                    }
                                }
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = userDetails;
                                exportRequest.workSheetName = request.workSheetName;
                                exportRequest.summary = request.summary;
                                exportRequest.fileName = request.fileName;
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }
        public async Task exportLearnerInterativeAnalytics(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                NotifyProcessStarted(exportMeta);
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    string sqlQuery = @"GetScormReportByUser";
                    var request = new ScromAnalyticsByUserQueryParams();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                        {
                            request = JsonConvert.DeserializeObject<ScromAnalyticsByUserQueryParams>(requestData);
                            var activityIds = new List<int> { request.activityId };
                            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
                            {
                                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.activityId));
                            }
                            var ioHelper = AppHelpers.getIoHelper();

                            DynamicParameters queryParameters = new DynamicParameters();
                            string udfFilterJson = DBEntityHelper.getUdfFilterJson(request.fieldId, request.fieldValue);
                            queryParameters.Add("@activityIds", JsonConvert.SerializeObject(activityIds));
                            queryParameters.Add("@offSet", request.offset > 0 ? (object)request.offset : null);
                            queryParameters.Add("@adminUserId", userId);
                            queryParameters.Add("@fetchCount", request.limit > 0 ? (object)request.limit : null);
                            queryParameters.Add("@orderBy", !string.IsNullOrEmpty(request.sortBy) ? (object)request.sortBy : null);
                            queryParameters.Add("@orderType", !string.IsNullOrEmpty(request.order) ? (object)request.order : null);
                            queryParameters.Add("@isReport", true);
                            queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null);
                            queryParameters.Add("@firstName", !string.IsNullOrEmpty(request.firstName) ? (object)request.firstName : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@lastName", !string.IsNullOrEmpty(request.lastName) ? (object)request.lastName : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@email", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@userNameEncrypted", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@emailEncrypted", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@udfFilterJson", !string.IsNullOrEmpty(udfFilterJson) ? (object)udfFilterJson : null);
                            queryParameters.Add("@searchText", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@searchTextEncrypted", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@userStatus", request.userStatus != null ? (object)request.userStatus : null);
                            queryParameters.Add("@batchIdsJson", request.batchId != null ? (object)JsonConvert.SerializeObject(request.batchId.Split(',').Select(a => int.Parse(a)).ToList()) : null);
                            queryParameters.Add("@completionStatus", request.completionStatus != null ? (object)request.completionStatus : null);
                            queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                            var scormDetailsByUserList = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                            if (DBEntityHelper.isUserNameEncoded(dbPointer))
                            {
                                AppHelpers.DecodeEncryptedColumns<string>(scormDetailsByUserList, new List<string> { "User Id" });
                            }
                            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                            if (scormDetailsByUserList != null && scormDetailsByUserList.Count > 0)
                            {
                                foreach (var scormDetailsByUser in scormDetailsByUserList)
                                {
                                    scormDetailsByUser["Start Date"] = formatTimeToLocalTimeZone(scormDetailsByUser["Start Date"]);
                                    scormDetailsByUser["End Date"] = formatTimeToLocalTimeZone(scormDetailsByUser["End Date"]);
                                    if (request.contentLanguages.Any())
                                    {
                                        var activityLanguage = request.contentLanguages.Where(a => a.lang == scormDetailsByUser["Language"]).FirstOrDefault();
                                        if (activityLanguage != null)
                                        {
                                            scormDetailsByUser["Language"] = activityLanguage.display;
                                        }
                                    }
                                }
                                var exportRequest = new ExportToExcelRequest();
                                exportRequest.data = scormDetailsByUserList;
                                exportRequest.workSheetName = "Scorm Report By User";
                                exportRequest.summary = new Dictionary<string, string>();
                                var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                                Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                                exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                                NotifyProcessCompleted(exportMeta);
                            }
                            else
                            {
                                exportMeta.statusMessage = "No Records Found";
                                NotifyProcessCompleted(exportMeta);
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }
        public async Task exportModuleMappedToJourneysList(string requestData, ExportParserMeta exportMeta, string dbPointer)
        {
            try
            {
                var fieldValues = new List<Dictionary<string, string>>();
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    NotifyProcessStarted(exportMeta);
                    var ioHelper = AppHelpers.getIoHelper();
                    var request = new ExportModuleMapToJourney();
                    if (!String.IsNullOrEmpty(requestData))
                    {
                        request = JsonConvert.DeserializeObject<ExportModuleMapToJourney>(requestData);
                        var journeyList = DBEntityHelper.getJourneyListForModule(request.moduleId, Db);
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        var journeyNameText = terminologyMaster.curateText("{term_journey_1}", "en") + "Name";
                        foreach (var journey in journeyList)
                        {
                            var data = new Dictionary<string, string>();
                            data[journeyNameText] = journey.journeyName;
                            data["Created By"] = journey.createdByUserName;
                            fieldValues.Add(data);
                        }

                        var exportRequest = new ExportToExcelRequest();
                        exportRequest.data = fieldValues;
                        exportRequest.workSheetName = request.workSheetName;
                        exportRequest.fileName = request.fileName;
                        var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                        Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();

                        exportMeta.fileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", exportMeta.outputFolderPath, exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);

                        NotifyProcessCompleted(exportMeta);

                    }
                }
            }
            catch (Exception ex)
            {
                exportMeta.errorMessage = ex.Message;
                NotifyProcessError(exportMeta);
            }
        }

        #region privateMethods
        private bool doesMethodRequiresTrainerRights(string methodName)
        {
            return trainerMethods.Contains(methodName.ToLowerInvariant());
        }
        private bool doesMethodRequiresAdminRights(string methodName)
        {
            return adminMethods.Contains(methodName.ToLowerInvariant());
        }
        private void NotifyProcessStarted(QueueProcessMeta processMeta)
        {
            processMeta.exportStatus = ConvertionStatus.INPROGRESS;
            AppHelpers.getIoHelper().updateQueueProcessStatus(processMeta);

        }
        private void NotifyProcessError(QueueProcessMeta processMeta, Exception ex = null)
        {
            processMeta.exportStatus = ConvertionStatus.ERROR;
            AppHelpers.getIoHelper().updateQueueProcessStatus(processMeta);
            if (ex != null)
            {
                LogHelper.logError($"Error occured in Queue Process {processMeta.exportToken}", ex);
            }

        }
        private void NotifyProcessCompleted(QueueProcessMeta processMeta)
        {
            processMeta.exportStatus = ConvertionStatus.COMPLETED;
            AppHelpers.getIoHelper().updateQueueProcessStatus(processMeta);

        }

        private void NotifyProgressProcessStarted(RedisProcessMeta processMeta, TimeSpan timeSpanToFlush = default(TimeSpan))
        {
            processMeta.processStatus = ConvertionStatus.INPROGRESS;
            if (timeSpanToFlush == TimeSpan.Zero)
            {
                timeSpanToFlush = new TimeSpan(0, 2, 0, 0);
            }
            RedisHelper.saveItem(processMeta.processToken, ((int)ConvertionStatus.INPROGRESS).ToString(), timeSpanToFlush);

        }
        private void NotifyProgressProcessError(RedisProcessMeta processMeta, Exception ex = null)
        {
            processMeta.processStatus = ConvertionStatus.ERROR;
            RedisHelper.saveItem(processMeta.processToken, ((int)ConvertionStatus.ERROR).ToString(), new TimeSpan(0, 2, 0, 0));
            if (ex != null)
            {
                LogHelper.logError($"Error occured in Queue Process {processMeta.processToken}", ex);
            }

        }
        public static void NotifyQueueProcessComplete(RedisProcessMeta processMeta)
        {
            NotifyProgressProcessCompleted(processMeta);
        }
        private static void NotifyProgressProcessCompleted(RedisProcessMeta processMeta)
        {
            processMeta.processStatus = ConvertionStatus.COMPLETED;
            RedisHelper.saveItem(processMeta.processToken, ((int)ConvertionStatus.COMPLETED).ToString(), new TimeSpan(0, 2, 0, 0));
        }


        private void UpdateExcelImportCompletion(QueueProcessMeta processMeta, int usersDone)
        {
            ImportStatusMessage statusMessage = new ImportStatusMessage()
            {
                completedRecords = usersDone
            };
            processMeta.statusMessage = JsonConvert.SerializeObject(statusMessage);
            AppHelpers.getIoHelper().updateQueueProcessStatus(processMeta);
        }
        private List<ModuleSurveyQuestion> getQuestionDetails(dynamic questions)
        {
            var surveyQuestions = new List<ModuleSurveyQuestion>();
            int questionNo = 1;
            foreach (var question in questions)
            {
                if (question.type == "group")
                {
                    foreach (var subQuestion in question.properties.fields)
                    {
                        var questionText = subQuestion.title;
                        var questionId = subQuestion.id;
                        surveyQuestions.Add(new ModuleSurveyQuestion { questionText =string.Format("{0}. {1}",questionNo, Convert.ToString(questionText)), questionId = Convert.ToString(questionId) });
                        questionNo++;
                    }
                }
                else
                {
                    var questionText = question.title;
                    var questionId = question.id;
                    surveyQuestions.Add(new ModuleSurveyQuestion { questionText = string.Format("{0}. {1}", questionNo, Convert.ToString(questionText)), questionId = Convert.ToString(questionId) });
                }
                questionNo++;
            }
            return surveyQuestions;
        }
        private string getAnswerLabel(dynamic answer)
        {
            var ans = string.Empty;
            if (answer.type == "number")
            {
                ans = answer.number;
            }
            else if (answer.type == "boolean")
            {
                ans = answer.boolean;
            }
            else if (answer.type == "text")
            {
                ans = answer.text;
            }
            else if (answer.type == "choice")
            {
                ans = answer.choice.label;
            }
            return Convert.ToString(ans);
        }

        private DynamicParameters getQueryParamsForAssignmentAnalyticsExport(ExportAssignmentAnalytics request, bool isUserNameEncoded = false, bool isAnalyticsReport = false)
        {
            string udfFilterJson = null;
            if (request.userSearchFilter.fieldId != null && request.userSearchFilter.fieldId.Length > 0)
            {
                udfFilterJson = DBEntityHelper.getUdfFilterJson(request.userSearchFilter.fieldId, request.userSearchFilter.fieldValue);
            }
            DynamicParameters queryParameters = new DynamicParameters();
            queryParameters.Add("@adminUserId", userId);
            queryParameters.Add("@participantStatus", request.participantStatus);
            queryParameters.Add("@udfFilterJson", udfFilterJson);
            queryParameters.Add("@firstName", !string.IsNullOrEmpty(request.userSearchFilter.firstName) ? (object)request.userSearchFilter.firstName : null);
            queryParameters.Add("@lastName", !string.IsNullOrEmpty(request.userSearchFilter.lastName) ? (object)request.userSearchFilter.lastName : null);
            if (isAnalyticsReport)
            {
                queryParameters.Add("@isReport", true);
            }
            if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
            {
                request.userSearchFilter.userName = request.userSearchFilter.userName != null ? request.userSearchFilter.userName.ToLower() : null;
                request.userSearchFilter.searchText = request.userSearchFilter.searchText != null ? request.userSearchFilter.searchText.ToLower() : null;
                if (isUserNameEncoded)
                {
                    request.userSearchFilter.userName = request.userSearchFilter.userName != null ? EncodingHelper.Encode(request.userSearchFilter.userName) : null;
                    request.userSearchFilter.searchText = request.userSearchFilter.searchText != null ? EncodingHelper.Encode(request.userSearchFilter.searchText) : null;
                }
                queryParameters.Add("@searchStringForEncryption", !string.IsNullOrEmpty(request.userSearchFilter.searchText) ? (object)request.userSearchFilter.searchText : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@userNameForEncryption", !string.IsNullOrEmpty(request.userSearchFilter.userName) ? (object)request.userSearchFilter.userName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@emailForEncryption", !string.IsNullOrEmpty(request.userSearchFilter.email) ? (object)request.userSearchFilter.email.ToLower() : null, dbType: DbType.String, size: 150);
            }
            else
            {
                queryParameters.Add("@searchText", !string.IsNullOrEmpty(request.userSearchFilter.searchText) ? (object)request.userSearchFilter.searchText : null);
                queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userSearchFilter.userName) ? (object)request.userSearchFilter.userName : null);
                queryParameters.Add("@email", !string.IsNullOrEmpty(request.userSearchFilter.email) ? (object)request.userSearchFilter.email : null);
            }

            return queryParameters;
        }

        private string timeFormatConversion(string date,string formatedString)
        {
            return DateTime.ParseExact(date, formatedString, CultureInfo.InvariantCulture).ToString("MMM dd, yyyy 'at' h:mm tt");
        }

        #endregion
    }
}