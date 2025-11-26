using Amazon.Runtime.Internal;
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.DirectoryServices.AccountManagement;
using System.Linq;
using System.Net;
using System.Threading.Tasks;
using System.Web;
using WebApiService.App_Start;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Enums;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.DocumentDetails;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Notification;
using WebApiService.SQLFiles;
using WebApiService.Errors;
using DisprzCommonLibrary.Models.Constants;

namespace WebApiService.AppClasses.Helpers.Activity
{
    public class ActivityHelper
    {
        private readonly Skilltron_ClientConnection Db;
        private readonly int userId;
        private readonly string dbPointer;
        private readonly AccessToken accessToken;
        private readonly string _accessTokenString;

        public ActivityHelper(string accessTokenString = "")
        {
            _accessTokenString = accessTokenString;
            accessToken = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
            dbPointer = accessToken.dbPointer;
            userId = accessToken.userId;
            Db = new Skilltron_ClientConnection(dbPointer);
        }

        public DocumentActivityDetails EmbedPagesUnderDocumentActivity(DocumentActivityDetails embedRequest, bool canUpdateActivity)
        {
            var activityInfo = (from activityRecord in Db.Activities
                                where activityRecord.Activity_ID.Equals(embedRequest.activityId)
                                select new
                                {
                                    act = activityRecord,
                                    actdetails = activityRecord.Document_Activity_Details
                                }).FirstOrDefault();

            // Check if either activity or its details are missing
            if (activityInfo == null || activityInfo.actdetails == null || !activityInfo.actdetails.Any())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Activity_003.ErrorCode, APIResponseErrors.DIS_Activity_003.Message);
            }


            var activity = activityInfo.act;
            var activityDetail = activityInfo.actdetails.First();

            bool isPrivate = true;
            if (activity.Activity_Type_ID == (int)ActivityTypes.INTERACTIVE)
            {
                var appSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.UPLOAD_INTERACTIVE_IN_PUBLIC, Db);

                if (appSetting != null && Convert.ToBoolean(appSetting.Setting_Value))
                {
                    isPrivate = false;
                }
            }
            DocumentActivityDetails newPageDetails;
            var ioHelper = AppHelpers.getIoHelper();
            if (activityDetail.Original_File_Url.IndexOf("TempStorage") != -1)
            {
                string tempDocumentUrl = activityDetail.Original_File_Url;
                string originalDocumentUrl = ioHelper.moveFiletoPermanentPath(activityDetail.Original_File_Url, isPrivate);
                activityDetail.Original_File_Url = originalDocumentUrl;
                newPageDetails = ioHelper.movetoPermanentPath(embedRequest, isPrivate);
            }
            else
            {
                foreach (var page in embedRequest.convertedPagesInfo)
                {
                    if (page.pageUrl.Contains("TempStorage"))
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_008.ErrorCode, APIResponseErrors.DIS_Common_008.Message);
                    }
                    var pageUrl = ioHelper.getRelativeUrl(page.pageUrl, isPrivate);
                    var previewUrl = ioHelper.getRelativeUrl(page.previewUrl, isPrivate);
                    if (pageUrl.IsValidUrl()  || previewUrl.IsValidUrl())
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                    }

                    page.pageUrl = pageUrl;
                    page.previewUrl = previewUrl;
                }
                newPageDetails = embedRequest;
            }
            newPageDetails.isDownloadable = activityDetail.Is_Downloadable.HasValue && activityDetail.Is_Downloadable.Value;
            newPageDetails.isMandatory = activity.Is_Mandatory;
            string interactiveBaseUrl = "";
            if (activity.Activity_Type_ID == (int)ActivityTypes.INTERACTIVE)
            {

                var pageUrl = newPageDetails.convertedPagesInfo.Count > 0
                    ? newPageDetails.convertedPagesInfo.First().pageUrl
                    : "";
                if (isPrivate)
                {
                    interactiveBaseUrl = ioHelper.prepareInteractiveFiles(activityDetail.Original_File_Url, pageUrl);
                }


            }
            else if (activity.Activity_Type_ID == (int)ActivityTypes.DIGITALWHITEBOARD)
            {
                var metaData = string.IsNullOrEmpty(activityDetail.Meta_Data)
                                ? new DocumentActivityMeta()
                                : JsonConvert.DeserializeObject<DocumentActivityMeta>(activityDetail.Meta_Data);
                metaData.selectedPages = embedRequest.selectedPages;
                activityDetail.Meta_Data = JsonConvert.SerializeObject(metaData);
            }
            foreach (ConvertedPageInfo page in newPageDetails.convertedPagesInfo)
            {
                var activityPage = Db.Document_Activity_Pages.Create();
                activityPage.Activity_Id = newPageDetails.activityId;
                activityPage.Page_Preview_Url = page.previewUrl;
                activityPage.Page_Url = page.pageUrl;
                activityPage.Page_Size = JsonConvert.SerializeObject(page.pageSize);
                activityPage.Preview_Size = JsonConvert.SerializeObject(page.previewSize);
                activityPage.Updated_On = DateTime.UtcNow;
                Db.Document_Activity_Pages.Add(activityPage);
                if (activity.Activity_Type_ID == (int)ActivityTypes.INTERACTIVE)
                {
                    newPageDetails.isScrom = page.pageUrl.EndsWith("imsmanifest.xml", StringComparison.InvariantCultureIgnoreCase);
                    newPageDetails.isAnimatedPpt = page.pageUrl.EndsWith("animatedpptmanifest.json", StringComparison.InvariantCultureIgnoreCase) || page.pageUrl.EndsWith("HTML5ConverterManifest.json", StringComparison.InvariantCultureIgnoreCase);
                    newPageDetails.isXAPI = page.pageUrl.EndsWith("tincan.xml", StringComparison.InvariantCultureIgnoreCase);
                    if (isPrivate)
                    {

                        page.pageUrl = ioHelper.getScromPlayerUrl(interactiveBaseUrl + page.pageUrl);
                        page.previewUrl = ioHelper.getScromPlayerUrl(interactiveBaseUrl + page.previewUrl);
                    }
                    else
                    {
                        if (newPageDetails.isScrom || newPageDetails.isAnimatedPpt)
                        {

                            page.pageUrl = ioHelper.getScromPlayerUrl(ioHelper.getAbsoluteUrl(page.previewUrl, false));
                            page.previewUrl = ioHelper.getScromPlayerUrl(ioHelper.getAbsoluteUrl(page.pageUrl, false));
                        }
                        else if (newPageDetails.isXAPI)
                        {
                            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                            newPageDetails.lrsConfig = ioHelper.getxAPIURl(
                                ioHelper.getAbsoluteUrl(page.previewUrl, false), currUser,
                                newPageDetails.activityId);
                            page.pageUrl = newPageDetails.lrsConfig.activityUrl;
                            page.previewUrl = newPageDetails.lrsConfig.activityUrl;
                        }
                        else
                        {
                            page.pageUrl = ioHelper.getAbsoluteUrl(page.pageUrl, false);
                            page.previewUrl = page.pageUrl;
                        }
                    }
                }
                else
                {
                    if (isPrivate)
                    {
                        page.previewUrl = ioHelper.getSharedAccessUrl(page.previewUrl);
                        page.pageUrl = ioHelper.getSharedAccessUrl(page.pageUrl);
                    }
                    else
                    {
                        page.previewUrl = ioHelper.getAbsoluteUrl(page.previewUrl, false);
                        page.pageUrl = ioHelper.getAbsoluteUrl(page.pageUrl, false);
                    }
                }
            }

            activity.Activity_Volume = embedRequest.convertedPagesInfo.Count;
            activity.Activity_Meta_Information = null;
            activity.Is_Valid = true; // Treating document as valid at this point

            Db.SaveChanges();

            if (canUpdateActivity)
            {
                var moduleActivity = GetModuleActivity(activity);
                Update(moduleActivity, true);
            }

            return newPageDetails;
        }

        public bool Update(ModuleActivity activityEntity, bool canSendNotification = false)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            bool updateActivityName = false, updateIsDownloadable = false, updateIsMandatory = false, isDownloadable = false, isMandatory = false;
            string activityName = "";
            if (activityEntity.activityId == 0)
            {
                return false;
            }
            AppHelpers.ValidateRequestforFormulaInjection(activityEntity);
            var activity = Db.Activities.Find(activityEntity.activityId);
            if (activity == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activity exists with Activity Id: {activityEntity.activityId}");
            }
            var groupActivityIds = DBEntityHelper.getSameGroupActivityIds(dbPointer, activityEntity.activityId);
            groupActivityIds.Add(activityEntity.activityId);
            var activityIds = string.Join(",", groupActivityIds);

            if (!String.IsNullOrEmpty(activityEntity.name) && activityEntity.name != activity.Activity_Name)
            {
                updateActivityName = true;
                activityName = activityEntity.name;
            }

            if (activityEntity.isDownloadable != activity.Is_Downloadable)
            {
                updateIsDownloadable = true;
                isDownloadable = activityEntity.isDownloadable;
            }

            if (activityEntity.activityType == (int)ActivityTypes.DIGITALWHITEBOARD || activityEntity.activityType == (int)ActivityTypes.VIDEO
                || activityEntity.activityType == (int)ActivityTypes.WEBLINK || activityEntity.activityType == (int)ActivityTypes.YOUTUBE
                    || activityEntity.activityType == (int)ActivityTypes.INTERACTIVE)
            {
                updateIsMandatory = true;
                isMandatory = activityEntity.isMandatory;
            }

            if (activityEntity.volume > 0)
            {
                activity.Activity_Volume = activityEntity.volume;
            }
            if (activityEntity.isValid != activity.Is_Valid)
            {
                activity.Is_Valid = activityEntity.isValid;
            }

            if (activityEntity.activityType == (int)ActivityTypes.VIDEO || activityEntity.activityType == (int)ActivityTypes.YOUTUBE)
            {
                activity.Estimated_Duration = activityEntity.volume;
            }

            if (activityEntity.activityType == (int)ActivityTypes.INTERACTIVE || activityEntity.activityType == (int)ActivityTypes.QUIZ_V2)
            {
                activity.Estimated_Duration = activityEntity.estimatedDuration;
            }

            if (activity.Estimated_Duration == 0)
            {
                if (activityEntity.activityType == (int)ActivityTypes.DIGITALWHITEBOARD)
                {
                    activity.Estimated_Duration = activityEntity.estimatedDuration;
                }

                if (activityEntity.activityType == (int)ActivityTypes.WEBLINK)
                {
                    activity.Estimated_Duration = 600; //Default estimated duration for weblink activity is set to 600 seconds.
                }
            }

            if (!String.IsNullOrEmpty(activityEntity.metaInformation))
            {
                activity.Activity_Meta_Information = activityEntity.metaInformation;
                if (activityEntity.activityType == (int)ActivityTypes.VIDEO)
                {
                    var usageRestriction = JsonConvert.DeserializeObject<VideoActivityViewConfiguration>(
                            activity.Activity_Meta_Information);
                    var logEntries = (from activityViewLog in Db.Activity_View_Log
                                      where activityViewLog.Activity_Id == activityEntity.activityId
                                      select activityViewLog).ToList();
                    if (usageRestriction.allowedViewCount == 0)
                    {
                        Db.Activity_View_Log.RemoveRange(logEntries);
                    }
                    else
                    {
                        foreach (var logEntry in logEntries)
                        {
                            if (logEntry.Allowed_View_Count < usageRestriction.allowedViewCount)
                            {
                                logEntry.Allowed_View_Count = usageRestriction.allowedViewCount;
                            }
                        }
                    }

                }

                if (activityEntity.activityType == (int)ActivityTypes.WEBLINK)
                {
                    if (!string.IsNullOrEmpty(activityEntity.metaInformation))
                    {
                        var metaObject = JsonConvert.DeserializeObject<WeblinkMetaData>(activityEntity.metaInformation);
                        var sameGroupActivityIds = DBEntityHelper.getSameGroupActivityIds(dbPointer, activityEntity.activityId);
                        if (sameGroupActivityIds.Any())
                        {
                            var activityIdsString = string.Join(",", sameGroupActivityIds);
                            int hideURl = metaObject.hideURL ? 1 : 0;

                            sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateHideUrlSetting), queries =>
                            {
                                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { hideURl, activityIdsString }, dbPointer);
                            });
                        }
                    }
                }
            }
            
            if (ActivityParserConstants.AllowedActivityForGenAiParser.Contains(activityEntity.activityType) && !String.IsNullOrEmpty(activityEntity.activityParsingStatus))
            {
                DBEntityHelper.UpdateActivityParsedMeta(new List<int>() { activityEntity.activityId }, activityEntity.activityParsingStatus, dbPointer);
            }

	    sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateActivities), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { updateActivityName, updateIsDownloadable, updateIsMandatory, isDownloadable, isMandatory, activityName, activityIds }, dbPointer);
            });
            Db.SaveChanges();

            if (canSendNotification)
            {
                SendInteractivePPTConversionCompletedNotification(activityEntity.activityId);
            }

            return true;
        }

        public DocumentActivityDetails GetInteractivePPTActivityDetails(int activityId, int activityType, string manifestUrl)
        {
            var convertedPagesInfo = new List<ConvertedPageInfo>
            {
                new ConvertedPageInfo
                {
                    pageUrl = manifestUrl,
                    previewUrl = manifestUrl
                }
            };
            return new DocumentActivityDetails
            {
                activityId = activityId,
                activityType = activityType,
                extension = "ppt",
                isAnimatedPpt = true,
                convertedPagesInfo = convertedPagesInfo
            };
        }

        /// <summary>
        /// Gets the module activity.
        /// </summary>
        /// <param name="activity">The activity.</param>
        /// <returns> The Module Activity </returns>
        private ModuleActivity GetModuleActivity(DbModels.Activities activity)
        {
            return new ModuleActivity
            {
                activityId = activity.Activity_ID,
                name = activity.Activity_Name,
                metaInformation = activity.Activity_Meta_Information,
                volume = 1,
                isValid = true
            };
        }

        private async Task SendInteractivePPTConversionCompletedNotification(int activityId)
        {
            var moduleMapping = (from activity in Db.Module_Activities_Mapping
                                 join program in Db.Programs
                                    on activity.Modules.Skills.Program_Id equals program.Program_Id
                                 where activity.Activity_ID == activityId
                                 select new ActivityIdentifierInfo
                                 {
                                     activityId = activity.Activity_ID,
                                     activityName = activity.Activities.Activity_Name,
                                     skillId = activity.Modules.Skill_ID,
                                     moduleId = activity.Module_ID,
                                     moduleType = activity.Modules.Module_Type,
                                     moduleName = activity.Modules.Module_Name,
                                     imageUrl = !String.IsNullOrEmpty(activity.Modules.Module_Image_URL) ?
                                         activity.Modules.Module_Image_URL : activity.Modules.Skills.Skill_Image_URL,
                                     programId = activity.Modules.Skills.Program_Id,
                                     programName = program.Program_Name,
                                     skillName = activity.Modules.Skills.Skill_Name
                                 }).FirstOrDefault();

            if (moduleMapping != null)
            {
                var eventData = new InteractivePPTConversionCompletedEventData
                {
                    activityId = moduleMapping.activityId,
                    activityName = moduleMapping.activityName,
                    skillId = moduleMapping.skillId,
                    skillName = moduleMapping.skillName,
                    moduleId = moduleMapping.moduleId,
                    moduleName = moduleMapping.moduleName,
                    moduleType = moduleMapping.moduleType,
                    programId = moduleMapping.programId,
                    programName = moduleMapping.programName,
                    imageUrl = moduleMapping.imageUrl,
                    contextType = (int)UserContexts.SKILLMASTER,
                    courseId = moduleMapping.skillId,
                    lessonId = moduleMapping.moduleId,
                };

                eventData.PrepareAndInsertNotifications<InteractivePPTConversionCompletedEventData>(new List<int> { accessToken.userId }, activityId, dbPointer, _accessTokenString);
            }
        }
    }
}