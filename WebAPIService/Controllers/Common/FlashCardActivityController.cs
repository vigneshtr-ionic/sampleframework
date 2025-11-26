using Dapper;
using DisprzCommonLibrary.Models.Enums;
using DisprzCommonLibrary.Extensions;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using RestSharp;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using System.Web.Routing;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.AppClasses.SpeechServices;
using WebApiService.DTOs.Activity;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SpeechServices;
using WebApiService.Errors;
using WebGrease.Css.Extensions;

namespace WebApiService.Controllers.Common
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class FlashCardActivityController : AppApiController
    {

        [HttpPost, Route("api/flashcards/saveFlashCardActivity")]
        public async Task<FlashCardActivity> saveFlashCardActivity(FlashCardActivity saveRequest)
        {
            //We don't need to store question response object in page metadata
            saveRequest.flashcardPages.ForEach(p =>
            {
                p.pageMetaData.questionResponse = null;
            });

            var existingPages = (from flashcardPage in Db.FlashCard_Activity_Pages
                                 where flashcardPage.FlashCard_Activity_Id == saveRequest.activityId
                                 select new
                                 {
                                     flashcardPage,
                                     flashcardPage.FlashCard_Page_Items
                                 }).ToList();
            var existingPageIds = existingPages.Select(page => page.flashcardPage.FlashCard_Page_Id).ToList();
            foreach (var pageToSave in saveRequest.flashcardPages)
            {
                if (pageToSave.pageMetaData.backgroundUrl.IsValidUrl())
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                }
                if (pageToSave.pageId == 0) // Create new Page
                {
                    //check if the current page is quiz template
                    if (pageToSave.pageMetaData.isQuizTemplate)
                    {
                        //create new question
                        var questionConfig = pageToSave.pageMetaData.questionConfig;
                        var question = Db.Question_Collection.Create();
                        question.Question_Context_Id = saveRequest.activityId;
                        question.Question_Context_Type = (int)QuestionCollectionContextTypes.FLASHCARD;
                        question.Question_Definition = JsonConvert.SerializeObject(questionConfig, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                        question.Updated_On = DateTime.UtcNow;
                        Db.Question_Collection.Add(question);
                        Db.SaveChanges();
                        pageToSave.pageMetaData.questionId = question.Question_Id;
                    }
                    //deleting the quesitonConfig since it is stored in question collection
                    pageToSave.pageMetaData.questionConfig = null;

                    var newPage = Db.FlashCard_Activity_Pages.Create();
                    newPage.FlashCard_Activity_Id = saveRequest.activityId;
                    newPage.Page_MetaData = JsonConvert.SerializeObject(pageToSave.pageMetaData, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                    newPage.Page_Sequence = saveRequest.flashcardPages.IndexOf(pageToSave) + 1;
                    newPage.Updated_On = DateTime.UtcNow;
                    Db.FlashCard_Activity_Pages.Add(newPage);
                    Db.SaveChanges();
                    pageToSave.pageId = newPage.FlashCard_Page_Id;

                    foreach (var pageItemToSave in pageToSave.pageItems)
                    {
                        if (pageItemToSave.itemMediaResource.IsValidUrl())
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                        }

                        var newPageItem = Db.FlashCard_Page_Items.Create();
                        newPageItem.Item_Type = pageItemToSave.itemType;
                        newPageItem.Item_Content = pageItemToSave.itemContent;
                        newPageItem.FlashCard_Activity_Id = saveRequest.activityId;
                        newPageItem.FlashCard_Page_Id = pageToSave.pageId;
                        newPageItem.Item_Media_Resource = pageItemToSave.itemMediaResource;
                        newPageItem.Item_MetaData = pageItemToSave.itemMetaData;
                        newPageItem.Updated_On = DateTime.UtcNow;
                        Db.FlashCard_Page_Items.Add(newPageItem);
                    }
                }
                else if (existingPageIds.Contains(pageToSave.pageId)) // Update Page Items under this page
                {
                    var existingPage =
                        existingPages.First(page => page.flashcardPage.FlashCard_Page_Id == pageToSave.pageId);
                    existingPage.flashcardPage.Page_Sequence = saveRequest.flashcardPages.IndexOf(pageToSave) + 1;
                    if (pageToSave.pageMetaData.isQuizTemplate)
                    {
                        var questionId = pageToSave.pageMetaData.questionId;
                        var question = Db.Question_Collection.Find(questionId);
                        var questionConfig = pageToSave.pageMetaData.questionConfig;
                        if (question != null)
                        {
                            question.Updated_On = DateTime.UtcNow;
                            question.Question_Definition = JsonConvert.SerializeObject(questionConfig, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                        }
                        else
                        {
                            question = Db.Question_Collection.Create();
                            question.Question_Context_Id = saveRequest.activityId;
                            question.Question_Context_Type = (int)QuestionCollectionContextTypes.FLASHCARD;
                            question.Question_Definition = JsonConvert.SerializeObject(questionConfig, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                            question.Updated_On = DateTime.UtcNow;
                            Db.Question_Collection.Add(question);
                            Db.SaveChanges();
                            pageToSave.pageMetaData.questionId = question.Question_Id;
                        }
                    }
                    existingPage.flashcardPage.Page_MetaData = JsonConvert.SerializeObject(pageToSave.pageMetaData, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                    var pageItemsOnExistingPage = existingPage.FlashCard_Page_Items;
                    var pageItemIdsOnExistingPage =
                        existingPage.FlashCard_Page_Items.Select(pageItem => pageItem.FlashCard_Page_Item_Id).ToList();
                    foreach (var pageItemToSave in pageToSave.pageItems)
                    {
                        if (pageItemToSave.itemMediaResource.IsValidUrl())
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                        }
                        if (pageItemToSave.pageItemId == 0) // Create new page item
                        {
                            var newPageItem = Db.FlashCard_Page_Items.Create();
                            newPageItem.Item_Type = pageItemToSave.itemType;
                            newPageItem.Item_Content = pageItemToSave.itemContent;
                            newPageItem.FlashCard_Activity_Id = saveRequest.activityId;
                            newPageItem.FlashCard_Page_Id = pageToSave.pageId;
                            newPageItem.Item_Media_Resource = pageItemToSave.itemMediaResource;
                            newPageItem.Item_MetaData = pageItemToSave.itemMetaData;
                            newPageItem.Updated_On = DateTime.UtcNow;
                            Db.FlashCard_Page_Items.Add(newPageItem);
                        }
                        else if (pageItemIdsOnExistingPage.Contains(pageItemToSave.pageItemId)) // Update existing page item
                        {
                            var existingPageItemToUdpate =
                                pageItemsOnExistingPage.First(
                                    page => page.FlashCard_Page_Item_Id == pageItemToSave.pageItemId);
                            existingPageItemToUdpate.Item_Content = pageItemToSave.itemContent;
                            existingPageItemToUdpate.Updated_On = DateTime.UtcNow;
                            existingPageItemToUdpate.Item_Media_Resource = pageItemToSave.itemMediaResource;
                            existingPageItemToUdpate.Item_MetaData = pageItemToSave.itemMetaData;
                        }
                    }

                    var pageItemIdsSaved = pageToSave.pageItems.Select(pageItem => pageItem.pageItemId);
                    var pageItemsToDelete =
                        pageItemsOnExistingPage.Where(
                            pageItem => !pageItemIdsSaved.Contains(pageItem.FlashCard_Page_Item_Id)).ToList();
                    if (pageItemsToDelete.Any())
                    {
                        Db.FlashCard_Page_Items.RemoveRange(pageItemsToDelete);
                    }
                }
            }

            var pageIdsSaved = saveRequest.flashcardPages.Select(pageItem => pageItem.pageId);
            var pagesToDelete = existingPages
                .Where(page => !pageIdsSaved.Contains(page.flashcardPage.FlashCard_Page_Id))
                .Select(page => page.flashcardPage).ToList();
            if (pagesToDelete.Any())
            {
                var questionIds = new List<int>();
                pagesToDelete.ForEach(page =>
                {
                    var pageMeta = JsonConvert.DeserializeObject<FlashCardPageMetaData>(page.Page_MetaData, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
                    if (pageMeta.isQuizTemplate && pageMeta.questionId != 0)
                    {
                        questionIds.Add(pageMeta.questionId);
                    }
                });
                Db.Question_Collection.RemoveRange(Db.Question_Collection
                    .Where(q => questionIds.Contains(q.Question_Id) &&
                        q.Question_Context_Id == saveRequest.activityId &&
                        q.Question_Context_Type == (int)QuestionCollectionContextTypes.FLASHCARD
                    )
                );
                Db.FlashCard_Activity_Pages.RemoveRange(pagesToDelete);
            }

            var activity = Db.Activities.Find(saveRequest.activityId);
            if (activity != null)
            {
                activity.Activity_Volume = saveRequest.flashcardPages.Count;
                activity.Is_Valid = saveRequest.isValid;
                activity.Updated_On = DateTime.UtcNow;
                activity.Activity_Meta_Information = saveRequest.activityMetaData;
                if(activity.Estimated_Duration == 0)
                {
                    activity.Estimated_Duration = saveRequest.estimatedDuration;
                }
            }
            Db.SaveChanges();

            var savedFlashCardActivity = await this.getFlashCardActivity(saveRequest.activityId, false, false);
            return savedFlashCardActivity;
        }

        /// <summary>
        /// Temporary method, need to be removed after Disprz update
        /// </summary>
        /// <param name="activityId"></param>
        /// <param name="forceActivityTracking"></param>
        /// <returns></returns>
        [HttpGet, Route("api/flashcards/getFlashCardActivity/{activityId}/{forceActivityTracking}")]
        public async Task<FlashCardActivity> getFlashCardActivity(int activityId, bool forceActivityTracking)
        {
            return await getFlashCardActivity(activityId, forceActivityTracking, true);
        }

        [HttpGet, Route("api/flashcards/getFlashCardActivity/{activityId}/{forceActivityTracking}/{isLearner}")]
        public async Task<FlashCardActivity> getFlashCardActivity(int activityId, bool forceActivityTracking, bool isLearner)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId,accessTokenString); 
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<FlashCardActivity>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path);
                return hostedModuleResponse;
            }
           

            var flashcardData = (from flashcardPage in Db.FlashCard_Activity_Pages
                                 where flashcardPage.FlashCard_Activity_Id == activityId
                                 select new
                                 {
                                     flashcardPage,
                                     flashcardPage.FlashCard_Page_Items
                                 }).ToList();

            var flashcardActivity = new FlashCardActivity
            {
                activityId = activityId
            };
            var ioHelper = AppHelpers.getIoHelper();
            foreach (var page in flashcardData)
            {
                var flashcardPage = new FlashCardPage
                {
                    pageId = page.flashcardPage.FlashCard_Page_Id,
                    pageSequence = page.flashcardPage.Page_Sequence,
                    pageMetaData = JsonConvert.DeserializeObject<FlashCardPageMetaData>(page.flashcardPage.Page_MetaData, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore })
                };
                if (flashcardPage.pageMetaData != null && !String.IsNullOrWhiteSpace(flashcardPage.pageMetaData.backgroundUrl))
                {
                    flashcardPage.pageMetaData.consumableBackgroundUrl = ioHelper.getSharedAccessUrl(flashcardPage.pageMetaData.backgroundUrl);
                }

                page.FlashCard_Page_Items.ForEach(pageItem => flashcardPage.pageItems.Add(new FlashCardPageItem
                {
                    pageItemId = pageItem.FlashCard_Page_Item_Id,
                    itemContent = pageItem.Item_Content,
                    itemSequence = pageItem.Item_Sequence,
                    itemType = pageItem.Item_Type,
                    itemMediaResource = pageItem.Item_Media_Resource,
                    itemMetaData = pageItem.Item_MetaData,
                    consumableMediaResourceUrl = ioHelper.getSharedAccessUrl(pageItem.Item_Media_Resource)
                }));

                // sort page items inside flashcardPage.pageItems, by itemSequence
                flashcardPage.pageItems = flashcardPage.pageItems.OrderBy(pageItem => pageItem.itemSequence).ToList();

                //get all the video item and updated the thumbnail consumable url
                var videoItems = flashcardPage.pageItems.Where(p => p.itemType == (int)FlashCardPageItemTypes.VIDEO).ToList();
                videoItems.ForEach(item =>
                {
                    if (String.IsNullOrWhiteSpace(item.itemContent)) { return; }
                    try
                    {
                        dynamic itemContent = JsonConvert.DeserializeObject(item.itemContent.ToString());
                        string thumbnailUrl = itemContent.thumbnailUrl;
                        if (!String.IsNullOrWhiteSpace(thumbnailUrl))
                        {
                            itemContent.thumbnailConsumableUrl = ioHelper.getSharedAccessUrl(thumbnailUrl);
                            item.itemContent = JsonConvert.SerializeObject(itemContent);
                        }
                    }
                    catch { }
                });

                //get all image items and update the primary image consumable url
                var imageItems = flashcardPage.pageItems.Where(p => p.itemType == (int)FlashCardPageItemTypes.IMAGE).ToList();
                imageItems.ForEach(item =>
                {
                    if (String.IsNullOrWhiteSpace(item.itemContent)) { return; }
                    try
                    {
                        dynamic itemContent = JsonConvert.DeserializeObject(item.itemContent.ToString());
                        if (itemContent.primaryImage == null) { return; }
                        dynamic primaryImage = itemContent.primaryImage;
                        string url = primaryImage.url;
                        if (!String.IsNullOrWhiteSpace(url))
                        {
                            primaryImage.consumableUrl = ioHelper.getSharedAccessUrl(url);
                            item.itemContent = JsonConvert.SerializeObject(itemContent);
                        }
                    }
                    catch { }
                });

                flashcardActivity.flashcardPages.Add(flashcardPage);
            }

            // sort the pages inside flashcardActivity.flashcardPages, by pageSequence
            flashcardActivity.flashcardPages = flashcardActivity.flashcardPages.OrderBy(page => page.pageSequence).ToList();

            // If there are no pages, create one empty page
            if (!flashcardActivity.flashcardPages.Any())
            {
                var emptyPage = Db.FlashCard_Activity_Pages.Create();
                emptyPage.FlashCard_Activity_Id = activityId;
                emptyPage.Page_MetaData = "";
                emptyPage.Page_Sequence = 1;
                emptyPage.Updated_On = DateTime.UtcNow;
                Db.FlashCard_Activity_Pages.Add(emptyPage);
                Db.SaveChanges();

                flashcardActivity = await getFlashCardActivity(activityId, forceActivityTracking, isLearner);
            }
            var activityEntity = Db.Activities.Find(activityId);
            if (activityEntity != null)
            {
                flashcardActivity.isValid = activityEntity.Is_Valid;
                flashcardActivity.isMandatory = activityEntity.Is_Mandatory;
                flashcardActivity.activityMetaData = activityEntity.Activity_Meta_Information;
            }

            flashcardActivity.isPublished = (from activity in Db.Activities
                                             join
                                                 moduleActivityMapping in Db.Module_Activities_Mapping on activity.Activity_ID equals
                                                 moduleActivityMapping.Activity_ID
                                             where activity.Activity_ID == activityId
                                             select (moduleActivityMapping.Modules.Module_State ==
                                                     (int)ModuleStates.PUBLISHED ||
                                                     moduleActivityMapping.Modules.Module_State ==
                                                     (int)ModuleStates.REPUBLISHED) ||
                                                    (moduleActivityMapping.Modules.Module_State == (int)ModuleStates.REOPENED &&
                                                     moduleActivityMapping.Activities.Learner_Activity_Analytics.Any())).FirstOrDefault();
            if (forceActivityTracking || (isLearner && !isForOfflineUse()))
            {
                updateLearnerActivityAnalytics(activityId, flashcardActivity);
                flashcardActivity.analyticsId = await DBEntityHelper.recordActivityView(activityId, userId, Db,dbPointer);
            }
            if (isLearner)
            {
                var cumulativeTimeSpent = Db.Learner_Activity_Analytics
                    .Where(x => x.Activity_Id == activityId && x.User_Id == userId)
                    .Select(x => x.Time_Spent)
                    .DefaultIfEmpty(0)
                .Sum() ?? 0;

                flashcardActivity.cumulativeTimeSpent = Math.Round((decimal)cumulativeTimeSpent, 2);
            }

            //check for quiz settings and append if any
            var questionIds = flashcardActivity.flashcardPages.Where(p => p.pageMetaData != null && p.pageMetaData.isQuizTemplate)
                    .Select(p => p.pageMetaData.questionId)
                    .ToList();

            var questionConfigDict = Db.Question_Collection.Where(q => q.Question_Context_Id == flashcardActivity.activityId &&
                    q.Question_Context_Type == (int)QuestionCollectionContextTypes.FLASHCARD &&
                    questionIds.Contains(q.Question_Id))
                .ToList()
                .Select(q => new
                {
                    questionId = q.Question_Id,
                    config = JsonConvert.DeserializeObject<FlashCardQuestionConfig>(q.Question_Definition)
                })
                .ToDictionary(q => q.questionId);
            var userResponse = Db.Question_User_Responses.Where(u => u.User_Id == userId && questionIds.Contains(u.Question_Id))
                    .Distinct().ToList()
                    .Select(q => new    
                    {
                        quesionId = q.Question_Id,
                        userId = q.User_Id,
                        config = JsonConvert.DeserializeObject<FlashCardQuestionResponse>(q.User_Response_MetaData)
                    }).DistinctBy(response => new { response.quesionId, response.userId } ).ToDictionary(q => q.quesionId);

            flashcardActivity.flashcardPages.Where(p => p.pageMetaData != null && p.pageMetaData.isQuizTemplate)
                .ForEach(p =>
                {
                    if (questionConfigDict.ContainsKey(p.pageMetaData.questionId))
                    {
                        p.pageMetaData.questionConfig = questionConfigDict[p.pageMetaData.questionId].config;
                        if (isLearner && userResponse.ContainsKey(p.pageMetaData.questionId))
                        {
                            p.pageMetaData.questionResponse = userResponse[p.pageMetaData.questionId].config;
                        }
                    }
                });

            return flashcardActivity;
        }

        private void updateLearnerActivityAnalytics(int activityId, FlashCardActivity inputDetails)
        {
            var learnerActivityAnalytics = (from analytics in Db.Learner_Activity_Analytics
                                            join activitycompletion in Db.Learner_Activity_Completion
                                                on new { analytics.Activity_Id, analytics.User_Id }
                                                equals new { activitycompletion.Activity_Id, activitycompletion.User_Id }
                                                into completionSet
                                            from learnercompletion in completionSet.DefaultIfEmpty()
                                            where analytics.Activity_Id == activityId &&
                                                  analytics.User_Id == userId
                                            select new
                                            {
                                                analytics.Analytics_Id,
                                                analytics.Meta_Data,
                                                completed = learnercompletion != null
                                            }).ToList();

            inputDetails.isComplete = learnerActivityAnalytics.Count != 0 && learnerActivityAnalytics[0].completed;

            if (!inputDetails.isComplete)
            {
                var learnerActivityAnalyticsMetaData = learnerActivityAnalytics
                    .OrderBy(a => a.Analytics_Id)
                    .Select(a => a.Meta_Data)
                    .ToList();
                inputDetails.usageAnalytics = learnerActivityAnalyticsMetaData;
            }
        }

        [HttpGet, Route("api/flashcards/deletePage/{activityId}/{pageId}")]
        public bool deletePage(int activityId, int pageId)
        {
            var hasValidityParam = bool.TryParse(Request.GetQueryString("isValid"), out bool isFlashcardValid);

            var pageToDelete = (from page in Db.FlashCard_Activity_Pages
                                join activity in Db.Activities on page.FlashCard_Activity_Id equals activity.Activity_ID
                                where page.FlashCard_Activity_Id == activityId &&
                                    page.FlashCard_Page_Id == pageId &&
                                    activity.Activity_Type_ID == (int)ActivityTypes.FLASHCARD
                                select new { page, page.FlashCard_Page_Items, activity }).First();

            if (!hasValidityParam && pageToDelete.activity.Is_Valid)
            {
                isFlashcardValid = Db.FlashCard_Page_Items
                    .Where(item => item.FlashCard_Activity_Id == pageToDelete.activity.Activity_ID &&
                        item.FlashCard_Page_Id != pageToDelete.page.FlashCard_Page_Id)
                    .GroupBy(item => item.FlashCard_Page_Id)
                    .All(pageItems => pageItems.Count() > 0);
            }

            //check if any question is associated with the page
            //if yes then delete the question entry
            var pageMeta = JsonConvert.DeserializeObject<FlashCardPageMetaData>(pageToDelete.page.Page_MetaData, new JsonSerializerSettings() { NullValueHandling = NullValueHandling.Ignore });
            if (pageMeta != null && pageMeta.questionId > 0)
            {
                Db.Question_Collection.RemoveRange(Db.Question_Collection
                    .Where(q => q.Question_Id == pageMeta.questionId &&
                        q.Question_Context_Id == activityId &&
                        q.Question_Context_Type == (int)QuestionCollectionContextTypes.FLASHCARD
                ));
            }

            if (pageToDelete.FlashCard_Page_Items.Any())
            {
                var ioHelper = AppHelpers.getIoHelper();
                pageToDelete.FlashCard_Page_Items.ForEach(pageItem =>
                {
                    if (!String.IsNullOrEmpty(pageItem.Item_Media_Resource))
                    {
                        ioHelper.moveFilestoDeletedStorage(pageItem.Item_Media_Resource, false);
                    }
                });
                Db.FlashCard_Page_Items.RemoveRange(pageToDelete.FlashCard_Page_Items);
            }
            Db.FlashCard_Activity_Pages.Remove(pageToDelete.page);

            pageToDelete.activity.Activity_Volume = pageToDelete.activity.Activity_Volume - 1;
            pageToDelete.activity.Updated_On = DateTime.UtcNow;
            pageToDelete.activity.Is_Valid = isFlashcardValid;

            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/flashcards/deletePageItem/{activityId}/{pageId}/{pageItemId}")]
        public bool deletePageItem(int activityId, int pageId, int pageItemId)
        {
            return bulkDeletePageItem(activityId, pageId, new List<int> { pageItemId });
        }

        [HttpPost, Route("api/flashcards/bulkDeletePageItem/{activityId}/{pageId}")]
        public bool bulkDeletePageItem(int activityId, int pageId, List<int> pageItemIds)
        {
            var hasValidityParam = bool.TryParse(Request.GetQueryString("isValid"), out bool isFlashcardValid);
            var pageItemsToDelete = (from pageItem in Db.FlashCard_Page_Items
                                     where pageItem.FlashCard_Activity_Id == activityId && pageItem.FlashCard_Page_Id == pageId &&
                                     pageItemIds.Contains(pageItem.FlashCard_Page_Item_Id)
                                     select pageItem).ToList();

            if (pageItemsToDelete != null && pageItemsToDelete.Count > 0)
            {
                var ioHelper = AppHelpers.getIoHelper();
                pageItemsToDelete.ForEach(pageItemToDelete =>
                {
                    if (!String.IsNullOrEmpty(pageItemToDelete.Item_Media_Resource))
                    {
                        ioHelper.moveFilestoDeletedStorage(pageItemToDelete.Item_Media_Resource, false);
                    }
                });
                Db.FlashCard_Page_Items.RemoveRange(pageItemsToDelete);
            }
            var activity = Db.Activities.Find(activityId);
            if (!hasValidityParam && activity != null && activity.Is_Valid)
            {
                isFlashcardValid = Db.FlashCard_Page_Items
                        .Where(item => item.FlashCard_Activity_Id == activityId && pageItemIds.Contains(item.FlashCard_Page_Item_Id))
                        .GroupBy(item => item.FlashCard_Page_Id)
                        .All(pageItems => pageItems.Count() > 0);
            }
            activity.Is_Valid = isFlashcardValid;
            Db.SaveChanges();
            return true;
        }

        [HttpPost, Route("api/flashcards/saveQuestionResponse/{questionId}")]
        public bool saveQuestionResponse(int questionId, FlashCardQuestionResponse userResponse)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<bool>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path, Method.Post, userResponse);
                return hostedModuleResponse;
            }

            var userQuestionResponse = Db.Question_User_Responses.Where(u => u.Question_Id == questionId && u.User_Id == userId)
                .FirstOrDefault();
            if (userQuestionResponse != null)
            {
                userQuestionResponse.User_Response = userResponse.answer;
                userQuestionResponse.User_Response_MetaData = JsonConvert.SerializeObject(userResponse);
                userQuestionResponse.Updated_On = DateTime.UtcNow;
            }
            else
            {
                userQuestionResponse = Db.Question_User_Responses.Create();
                userQuestionResponse.User_Id = userId;
                userQuestionResponse.Question_Id = questionId;
                userQuestionResponse.Updated_On = DateTime.UtcNow;
                userQuestionResponse.User_Response = userResponse.answer;
                userQuestionResponse.User_Response_MetaData = JsonConvert.SerializeObject(userResponse);
                Db.Question_User_Responses.Add(userQuestionResponse);
            }
            Db.SaveChanges();
            return true;
        }

        [HttpPost, Route("api/flashcards/uploadFlashCardMedia")]
        public async Task<HttpResponseMessage> uploadFlashCardMedia()
        {
            var flashCardActivityId = HttpContext.Current.Request.Headers["FlashCardActivityId"];
            if (!Request.Content.IsMimeMultipartContent())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");
            }
            var provider = new MultipartMemoryStreamProvider();
            List<string> savedFilePaths = new List<string>();
            await Request.Content.ReadAsMultipartAsync(provider);
            var results = provider.Contents.Select(file =>
            {
                var buffer = file.ReadAsStreamAsync().Result;
                if (buffer == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "");
                }
                string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                AppHelpers.validateMultiExtension(fileName);
                string[] fileDetails = fileName.Split('.');
                var fileType = fileDetails.Last().ToLower();
                if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Flash))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
                }
                var savedFilePath = "";
                var imageTypesToResize = new List<string> { "jpeg", "jpg", "png", "bmp" };
                if (imageTypesToResize.Contains(fileType))
                {
                    try
                    {
                        var imageFormat = ImageFormat.Jpeg;
                        var targetSize = new Size(1920, 1080);
                        switch (fileType)
                        {
                            case "png":
                                imageFormat = ImageFormat.Png;
                                targetSize = new Size(1280, 720);
                                break;
                            case "bmp":
                                imageFormat = ImageFormat.Bmp;
                                break;
                            case "jpeg":
                            case "jpg":
                            default:
                                break;
                        }
                        var sourceImage = new Bitmap(buffer);
                        if (sourceImage.Width > targetSize.Width || sourceImage.Height > targetSize.Height)
                        {
                            double ratioX = (double)targetSize.Width / (double)sourceImage.Width;
                            double ratioY = (double)targetSize.Height / (double)sourceImage.Height;
                            double ratio = ratioX < ratioY ? ratioX : ratioY;
                            int destWidth = Convert.ToInt32(sourceImage.Width * ratio);
                            int destHeight = Convert.ToInt32(sourceImage.Height * ratio);
                            var destRect = new Rectangle(0, 0, destWidth, destHeight);
                            var destImage = new Bitmap(destWidth, destHeight, sourceImage.PixelFormat);
                            destImage.SetResolution(sourceImage.HorizontalResolution, sourceImage.VerticalResolution);

                            using (var graphics = Graphics.FromImage(destImage))
                            {
                                graphics.CompositingMode = CompositingMode.SourceCopy;
                                graphics.CompositingQuality = CompositingQuality.Default;
                                graphics.InterpolationMode = InterpolationMode.Default;
                                graphics.SmoothingMode = SmoothingMode.AntiAlias;
                                graphics.PixelOffsetMode = PixelOffsetMode.Default;
                                using (var wrapMode = new ImageAttributes())
                                {
                                    wrapMode.SetWrapMode(WrapMode.TileFlipXY);
                                    graphics.DrawImage(sourceImage, destRect, 0, 0, sourceImage.Width, sourceImage.Height, GraphicsUnit.Pixel, wrapMode);
                                }
                            }
                            var tmp = new MemoryStream();
                            var newFormat = destImage.RawFormat;
                            destImage.Save(tmp, imageFormat);
                            tmp.Position = 0;
                            buffer = tmp;
                        }
                    }
                    catch (Exception ex)
                    {
                        //continue without failing
                    }
                }
                savedFilePath = AppHelpers.saveFileAndGetContentPath(buffer, dbPointer, $"{Guid.NewGuid()}.{fileType}", $"FlashCards/{flashCardActivityId}");

                var flashCardMedia = new ProfileLink(savedFilePath);
                var savedThumbnailPath = "";
                //check if the current file is mp4 video file
                if (Path.GetExtension(savedFilePath).ToLower().Equals(".mp4"))
                {
                    try
                    {
                        buffer.Seek(0, SeekOrigin.Begin);
                        var contentType = MimeMapping.GetMimeMapping(fileName);
                        var thumbnailUrl = AppHelpers.getVideoThumbnail(AppHelpers.saveTempFile(fileName, buffer, contentType), 3.0f);
                        var fileExtension = Path.GetExtension(thumbnailUrl);
                        var fileStream = File.OpenRead(thumbnailUrl);
                        savedThumbnailPath = AppHelpers.saveFileAndGetContentPath(fileStream, dbPointer, $"{Guid.NewGuid()}.{fileExtension}", $"FlashCards/{flashCardActivityId}");
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError("Error while generating video thumbnail", ex, new
                        {
                            Activity = "Flashcard",
                            Action = "Video Upload",
                            VideoPath = savedFilePath,
                            FlashcardId = flashCardActivityId
                        }, dbPointer);
                    }
                }
                return new
                {
                    flashCardMedia.url,
                    flashCardMedia.consumableUrl,
                    thumbnailUrl = savedThumbnailPath,
                    thumbnailConsumableUrl = new ProfileLink(savedThumbnailPath).consumableUrl
                };
            })
            .ToList();

            return Request.CreateResponse(
                HttpStatusCode.OK,
                results.Count > 1 ? JsonConvert.SerializeObject(results) : JsonConvert.SerializeObject(results[0])
            );
        }

        [HttpGet, Route("api/flashcards/analytics")]
        public dynamic getFlashcardAnalytics(int activityId)
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var searchString = Request.GetQueryString("searchString").Trim(); //search by user full name
            int analyticsType = int.TryParse(Request.GetQueryString("analyticsType"), out analyticsType) ? analyticsType : (int)FlashCardAnalyticsTypes.BY_USER;
            List<Dictionary<string,object>> results = null;
            var totalCount = 0;
            var isEmptyString = String.IsNullOrWhiteSpace(searchString);
            var activityIds = new List<int> { activityId };
            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport();
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, activityId));
            }
            var isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);           
            switch ((FlashCardAnalyticsTypes)analyticsType)
            {
                case FlashCardAnalyticsTypes.BY_USER_CARD:
                    string sqlQuery = @"GetFlashCardAnalyticsByUserCard";
                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@activityIds", string.Join(",", activityIds));
                        queryParameters.Add("@adminUserId", userId);
                        queryParameters.Add("@offset", offset);
                        queryParameters.Add("@limit", limit);
                        queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                        if (isColumnEncryptionEnabled)
                        {
                            queryParameters.Add("@searchString", null, dbType: DbType.String, size: 150);
                            queryParameters.Add("@searchStringForEncryption", string.IsNullOrEmpty(searchString) ? null : EncodingHelper.Encode(searchString.ToLower()), dbType: DbType.String, size: 150);
                        }
                        else
                        {
                            queryParameters.Add("@searchString", string.IsNullOrEmpty(searchString) ? null : searchString.ToLower());
                        }
                        results = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                        foreach (var analytics in results)
                        {
                            dynamic res = JsonConvert.DeserializeObject(analytics["analytics"].ToString()); 
                            analytics["analytics"] = res;
                        }
                        totalCount = queryParameters.Get<int>("@totalCount");
                    }
                    break;
                case FlashCardAnalyticsTypes.BY_CARD:
                    string cardQuery = @"GetFlashCardAnalyticsByCards";

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@activityIds", string.Join(",", activityIds));
                        queryParameters.Add("@adminUserId", userId);
                        queryParameters.Add("@offset", offset);
                        queryParameters.Add("@limit", limit);
                        queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                        results = sqlConnection.Query(cardQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                        totalCount = queryParameters.Get<int>("@totalCount");
                    }
                    break;
                case FlashCardAnalyticsTypes.BY_USER:
                default:

                    string query = @"GetFlashCardAnalyticsByUsers";
                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        if (isColumnEncryptionEnabled)
                        {
                            queryParameters.Add("@searchString", null,dbType:DbType.String,size: 150);
                            queryParameters.Add("@searchStringForEncryption", string.IsNullOrEmpty(searchString)? null : EncodingHelper.Encode(searchString.ToLower()), dbType: DbType.String, size: 150);
                        }
                        else
                        {
                            queryParameters.Add("@searchString", string.IsNullOrEmpty(searchString) ? null : searchString.ToLower());
                        }
                        queryParameters.Add("@activityIds", string.Join(",", activityIds));
                        queryParameters.Add("@adminUserId", userId);
                        queryParameters.Add("@offset", offset);
                        queryParameters.Add("@limit", limit);
                        queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                        results = sqlConnection.Query(query, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                        foreach (var analytics in results)
                        {
                            analytics["startedOn"] = formatTimeToLocalTimeZone(analytics["startedOn"]);
                            analytics["completedOn"] = formatTimeToLocalTimeZone(analytics["completedOn"]);
                        }

                        totalCount = queryParameters.Get<int>("@totalCount");
                    }
                    break;

            }
            if (DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                AppHelpers.DecodeEncryptedColumns<object>(results, new List<string> { "userName" });
            }
            return new
            {
                totalCount,
                results,
                pageInfo = new { limit, offset }
            };
        }

        [HttpPost, Route("api/flashcards/analytics/export")]
        public dynamic exportFlashcardAnalytics(int activityId, FlashCardExportRequest flashCardExportRequest)
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            var activityName = Request.GetQueryString("activityName");
            int.TryParse(Request.GetQueryString("timezoneOffsetInMins"), out int timezoneOffsetInMins);
            int analyticsType = int.TryParse(Request.GetQueryString("analyticsType"), out analyticsType) ? analyticsType : (int)FlashCardAnalyticsTypes.BY_USER;
            dynamic data = this.getFlashcardAnalytics(activityId);
            var results = data.results;
            var fieldValues = new List<Dictionary<string, string>>();
            //format for export

            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(timezoneOffsetInMins);
            if (analyticsType == (int)FlashCardAnalyticsTypes.BY_USER_CARD)
            {
                var flattenedResult = new List<object>();
                //flatten the array
                foreach (var record in data.results)
                {
                    foreach (var analytic in record["analytics"])
                    {
                        Dictionary<string, object> singleRecord = new Dictionary<string, object>(record);
                        singleRecord.Add("cardNumber", analytic["cardNumber"]);
                        singleRecord.Add("timeSpent", analytic["timeSpent"]);
                        singleRecord.Add("language", analytic["language"]);
                        singleRecord.Add("score", analytic["score"]);
                        singleRecord.Add("cardType", analytic["cardType"]);
                        singleRecord.Add("attempts", analytic["attempts"]);
                        singleRecord.Remove("analytics");
                        flattenedResult.Add(singleRecord);
                    }
                }
                results = flattenedResult;
            }

            foreach (var record in results)
            {
                var dict = new RouteValueDictionary(record);
                if (flashCardExportRequest.contentLanguages.Any())
                {
                    var activityLanguage = flashCardExportRequest.contentLanguages.Where(a => a.lang == record["language"].ToString()).FirstOrDefault();
                    if (activityLanguage != null)
                    {
                        dict["language"] = activityLanguage.display;
                    }
                }

                if (dict.ContainsKey("startedOn"))
                {
                    dict["startedOn"] = formatTimeToLocalTimeZone(dict["startedOn"]);
                }
                if (dict.ContainsKey("completedOn"))
                {
                    dict["completedOn"] = formatTimeToLocalTimeZone(dict["completedOn"]);
                }
                if (dict.ContainsKey("timeSpent"))
                {
                    dict["timeSpent"] = millisecondsToHoursAndMinutes(dict["timeSpent"]);
                }
                if (dict.ContainsKey("avgTimeSpent"))
                {
                    dict["avgTimeSpent"] = millisecondsToHoursAndMinutes(dict["avgTimeSpent"]);
                }
                if (dict.ContainsKey("score") && dict["score"] == null)
                {
                    dict["score"] = "NA";
                }
                if (dict.ContainsKey("avgScore") && dict["avgScore"] == null)
                {
                    dict["avgScore"] = "NA";
                }
                if (dict.ContainsKey("correctAnsCount") && dict["correctAnsCount"] == null)
                {
                    dict["correctAnsCount"] = "NA";
                }
                if (dict.ContainsKey("viewedByCount") && dict["viewedByCount"] != null)
                {
                    int.TryParse(dict["viewedByCount"].ToString(), out int viewCount);
                    dict["viewedByCount"] = $"{viewCount} User{ (viewCount != 1 ? "s" : "") }";
                }
                if (dict.ContainsKey("attempts") && dict["attempts"] == null)
                {
                    dict["attempts"] = "NA";
                }
                if (dict.ContainsKey("userStatus") && dict["userStatus"] == null)
                {
                    dict["userStatus"] = "NA";
                }

                fieldValues.Add(dict.ToDictionary(d => d.Key, d =>
                {
                    if (d.Value == null)
                    {
                        return "";
                    }
                    return d.Value.ToString();
                }));
            }


            return AppHelpers.exportDataToExcel(new ExportToExcelRequest
            {
                excelFields = flashCardExportRequest.excelColumns,
                data = fieldValues,
                workSheetName = "Sheet_1"
            }, false, dbPointer);
        }

        [HttpGet, Route("api/flashcards/{activityId}/users/count")]
        public dynamic getFlashcardUsersCount(int activityId)
        {
            var userIds = Db.getAdminRestrictedUsers(userId).Select(a => a.User_Id).ToList();

            var moduleAudiences = (from activity in Db.Activities
                                   join moduleActivity in Db.Module_Activities_Mapping
                                       on activity.Activity_ID equals moduleActivity.Activity_ID
                                   where activity.Activity_ID == activityId
                                   select moduleActivity.Modules.Module_Audiences)
                    .FirstOrDefault();
            return moduleAudiences.Where(a => userIds.Contains(a.User_Id)).Distinct().Count();
        }

        private static string millisecondsToHoursAndMinutes(object timeSpent)
        {
            if (timeSpent == null) { return "-"; }
            int.TryParse(timeSpent.ToString(), out int d);
            if (d == 0) { return "0"; }
            if (d < 1000 && d > 0)
            {
                return "1 sec";
            }
            d = d / 1000; //convert to seconds
            var h = d / 3600;
            var m = (d % 3600) / 60;
            var s = (d % 3600) % 60;

            var hDisplay = h > 0 ? h + (h == 1 ? " hr " : " hrs ") : "";
            var mDisplay = m > 0 ? m + (m == 1 ? " min " : " mins ") : "";
            var sDisplay = s > 0 ? s + (s == 1 ? " sec" : " secs") : "";
            return hDisplay + mDisplay + sDisplay;
        }

        [HttpPost, Route("api/flashcards/convertToAudio")]
        public dynamic getAudioFromText(TextToSpeechRequest textToSpeechRequest)
        {
            var providerType = textToSpeechRequest.providerType ?? SpeechServiceProviders.AMAZON_POLLY;
            SpeechConfigProvider speechProvider = new SpeechConfigProvider(providerType);
            return speechProvider.convertTextToSpeech(textToSpeechRequest,dbPointer);
        }

        [HttpGet, Route("api/flashcards/getSharedAccessUrl")]
        public string getSharedAccessUrl()
        {
            var imagePath = Request.GetQueryString("imagePath");
            var ioHelper = AppHelpers.getIoHelper();
            return ioHelper.getSharedAccessUrl(imagePath);
        }

        [HttpGet, Route("api/flashcards/assets")]
        public void getAssets()
        {
            var imagePath = Request.GetQueryString("imagePath");
            var ioHelper = AppHelpers.getIoHelper();
            var externalUrl = ioHelper.getSharedAccessUrl(imagePath);
            HttpContext.Current.Response.Redirect(externalUrl, true);
        }
    }

}