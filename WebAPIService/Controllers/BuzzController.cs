using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Buzz;
using WebApiService.DTOs.Common;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Observables;
using WebApiService.DTOs.Notification;
using WebGrease.Css.Extensions;
using WebApiService.DTOs.FileAttachment;
using WebApiService.Models.UserSession;
using WebApiService.DTOs.Teams;
using System.Text;
using System.Net.Http.Headers;
using System.Data.SqlClient;
using WebApiService.AppClasses.Authorization.Buzz;
using System.Configuration;
using System.Web.Http.Description;
using Dapper;
using System.Data;
using WebApiService.DTOs.Corporate;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using WebApiService.Utils;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.SQLFiles;
using DisprzCommonLibrary.Dapper.Interface;
using ContextTypes = DisprzCommonLibrary.Models.Enums.ContextTypes;
using DisprzLibrary.NetFramework.Filters;
using DisprzCommonLibrary.Helpers;

namespace WebApiService.Controllers
{
    [ApiExplorerSettings(IgnoreApi = true)]
    [IsBuzzEnabledForClient]
    public class BuzzController : AppApiController
    {

        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public BuzzController(ISqlFileHelper sqlFileHelper, IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        [HttpPost, Route("api/buzz/generateBuzzPostEntry/{programId}/{userContext}/{buzzType}")]
        public object generateBuzzPostEntry(int programId, int userContext, int buzzType)
        {
            var buzzPost = Db.BuzzPosts.Create();
            buzzPost.Created_By = userId;
            buzzPost.BuzzPost_Content = "";
            buzzPost.BuzzPost_Type = buzzType;
            buzzPost.Created_On = DateTime.UtcNow;
            buzzPost.Updated_On = DateTime.UtcNow;
            buzzPost.BuzzPost_Share_Type = 1;
            buzzPost.Status = 1;
            buzzPost.BuzzPost_MetaData = "";
            Db.BuzzPosts.Add(buzzPost);
            Db.SaveChanges();
            return new
            {
                buzzPostId = buzzPost.BuzzPost_Id,
                userSkillRoleInfo = DBEntityHelper.getUserSkillInfo(programId, userContext, 0, userId, Db)
            };
        }

        [BypassFilter]
        [HtmlSanitizerFilter(bypassFilter: true, new string[] { "img", "iframe", "video" })]
        [HttpPost, Route("api/buzz/createBuzzPost")]
        public async Task<BuzzPost> creteBuzzPost(BuzzPost buzzPostData)
        {
            //TODO: need to remove this temp change for cbd once vapt test is completed as suggested by prasanna 
            if (dbPointer.ToLower() == "commercialbanko" || dbPointer.ToLower() == "cbd")
            {
                var santizerHelper = new HtmlSanitizerHelper(new List<string>(){ "img"});
                if (santizerHelper.CheckForHtmlContent(buzzPostData.buzzPostContent))
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        StatusCode = HttpStatusCode.BadRequest,
                        Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "INVALID_HTML_CONTENT", message = "Invalid html content found" }))
                    });
                };
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            return await DBEntityHelper.creteBuzzPost(Db, dbPointer, buzzPostData, currUser, accessTokenString);
        }

        [HttpGet, Route("api/buzz/cloneBuzzPostForShare/{buzzId}/{userContext}")]
        public object cloneBuzzPostForShare(int buzzId, int userContext)
        {
            var buzzToClone = Db.BuzzPosts.Find(buzzId);
            if (buzzToClone != null)
            {
                var buzzMeta = new BuzzPostMeta { sourceBuzzPostId = buzzId };

                if (!string.IsNullOrEmpty(buzzToClone.BuzzPost_MetaData))
                {
                    buzzMeta = JsonConvert.DeserializeObject<BuzzPostMeta>(buzzToClone.BuzzPost_MetaData);
                    buzzMeta.sharedBuzzId = buzzId;
                }

                var buzzPost = Db.BuzzPosts.Create();
                buzzPost.Created_By = userId;
                buzzPost.BuzzPost_Content = buzzToClone.BuzzPost_Content;
                buzzPost.BuzzPost_Type = buzzToClone.BuzzPost_Type;
                buzzPost.Created_On = DateTime.UtcNow;
                buzzPost.Updated_On = DateTime.UtcNow;
                buzzPost.BuzzPost_Share_Type = 1;
                buzzPost.BuzzPost_MetaData = JsonConvert.SerializeObject(buzzMeta);
                buzzPost.Status = 1;
                // TODO: Set buzzPost.BuzzPost_MetaData correctly here.
                Db.BuzzPosts.Add(buzzPost);
                Db.SaveChanges();
                DBEntityHelper.cloneBuzzAttachments(Db, buzzId, buzzPost.BuzzPost_Id, userId);
                return new
                {
                    buzzPostId = buzzPost.BuzzPost_Id,
                    userSkillRoleInfo = DBEntityHelper.getUserSkillInfo(0, userContext, 0, userId, Db)
                };
            }
            return null;
        }


        [HttpGet, Route("api/buzz/addAttachmentToProfileDocumentCollection/{attachmentId}")]
        public bool addAttachmentToProfileDocumentCollection(int attachmentId)
        {
            var attachmentRecord = (from fileAttachment in Db.BuzzPost_Attachments where fileAttachment.Attachment_Id == attachmentId select fileAttachment).FirstOrDefault();
            if (attachmentRecord != null)
            {
                var ioHelper = AppHelpers.getIoHelper();
                string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer, false);
                var folderPath = contentPaths[0];
                string fileName = Path.GetFileName(attachmentRecord.Orginal_File_Url);
                fileName = fileName.Replace(" ", "");
                var savedFilePath = $"{folderPath}/{fileName}";

                ioHelper.cloneFileToPath(attachmentRecord.Orginal_File_Url, savedFilePath);

                var userRecord = Db.Users.Find(userId);
                var dbUserProfileLink = new UserProfileUrlInfo(userRecord.User_Profile_Links);
                dbUserProfileLink.privateDocumentLinks.Add(new ProfileLink { url = savedFilePath });
                userRecord.User_Profile_Links = dbUserProfileLink.toJSONData();
                Db.SaveChanges();
            }
            return true;
        }

        [BypassFilter]
        [HtmlSanitizerFilter(true, new string[] { "img", "iframe", "video" })]
        [HttpPost, Route("api/buzz/saveBuzzPost")]
        public async Task<bool> saveBuzzPost(BuzzPost buzzPostData)
        {
            //TODO: need to remove this temp change for cbd once vapt test is completed as suggested by prasanna 
            if (dbPointer.ToLower() == "commercialbanko" || dbPointer.ToLower() == "cbd")
            {
                var santizerHelper = new HtmlSanitizerHelper(new List<string>() { "img" });
                if (santizerHelper.CheckForHtmlContent(buzzPostData.buzzPostContent))
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        StatusCode = HttpStatusCode.BadRequest,
                        Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "INVALID_HTML_CONTENT", message = "Invalid html content found" }))
                    });
                };      
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            return await DBEntityHelper.saveBuzzPost(Db, dbPointer, buzzPostData, currUser, accessTokenString);
        }


        public string getBuzzTypeText(int type)
        {
            var buzzTypeDetail = (from buzzType in Db.BuzzPost_Types where buzzType.Buzz_Post_Type_Id == type select buzzType).FirstOrDefault();
            if (buzzTypeDetail != null)
            {
                return buzzTypeDetail.Buzz_Post_Type_Name;
            }
            else
            {
                var terminologyJson = (from organizationInformation in Db.Organization_Information select organizationInformation.Terminology_Information).FirstOrDefault();
                TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = terminologyJson };
                terminologyMaster.init();
                return terminologyMaster.curateText("{term_buzz_1}", "en");
            }
        }

        private void saveBuzzPostBatch(BuzzPost buzzPostData)
        {
            var buzzPostBatch =
                Db.BuzzPost_Batches.FirstOrDefault(
                    a => a.BuzzPost_Id == buzzPostData.buzzPostId);
            if (buzzPostBatch == null)
            {
                buzzPostBatch = Db.BuzzPost_Batches.Create();
                buzzPostBatch.BuzzPost_Id = buzzPostData.buzzPostId;
                buzzPostBatch.Batch_Id = buzzPostData.batchId ?? 0;
                buzzPostBatch.Updated_On = DateTime.UtcNow;
                buzzPostBatch.Course_Id = buzzPostData.buzzPostContextId;
                Db.BuzzPost_Batches.Add(buzzPostBatch);
            }
            else
            {
                buzzPostBatch.BuzzPost_Id = buzzPostData.buzzPostId;
                buzzPostBatch.Batch_Id = buzzPostData.batchId ?? 0;
                buzzPostBatch.Updated_On = DateTime.UtcNow;
                buzzPostBatch.Course_Id = buzzPostData.buzzPostContextId;
            }
            Db.SaveChanges();
        }

        [CanUserDeleteBuzzPost]
        [HttpGet, Route("api/buzz/deleteBuzzPost/{buzzPostId}")]
        public async Task<bool> deleteBuzzPost(int buzzPostId)
        {
            var res = await DBEntityHelper.deleteBuzzPostById(Db, buzzPostId, dbPointer, accessTokenString);
            if (res)
            {
                return true;
            }
            return false;
        }

        [CanUserDeleteBuzzComments]
        [HttpGet, Route("api/buzz/deleteBuzzComment")]
        public bool deleteBuzzComment()
        {
            int commentId = int.TryParse(Request.GetQueryString("commentId"), out commentId) ? commentId : 0;
            if (commentId != 0)
            {
                var ioHelper = AppHelpers.getIoHelper();
                var commentRecord = (from comment in Db.BuzzPost_Comments
                                     where comment.Comment_Id == commentId
                                     select new
                                     {
                                         comment.BuzzPosts.Created_By,
                                         comment.Audio_Comment,
                                         comment.Video_Comment,
                                         comment.Text_Comment,
                                         comment.BuzzPost_Id,
                                         comment,
                                         replies = comment.BuzzPosts.BuzzPost_Comments.Where(a => a.Reply_To_Comment_Id == commentId).ToList()
                                     }).FirstOrDefault();
                if (commentRecord != null)
                {
                    var fileAttachments = (from fileAttachements in Db.File_Attachments
                                           where (fileAttachements.Attachment_Context_Type == (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT)
                                           && fileAttachements.Attachment_Context_Id == commentId
                                           select fileAttachements).ToList();
                    if (fileAttachments.Any())
                    {
                        fileAttachments.ForEach(a => ioHelper.moveFilestoDeletedStorage(a.Orginal_File_Url, true));
                        Db.File_Attachments.RemoveRange(fileAttachments);
                    }

                    Db.BuzzPost_Comments.RemoveRange(commentRecord.replies);
                    Db.BuzzPost_Comments.Remove(commentRecord.comment);

                    var replies = commentRecord.replies.Select(a => a.Comment_Id).ToList();
                    if (commentRecord.comment.Reply_To_Comment_Id != 0)
                    {
                        var commentBeingRepliedTo = Db.BuzzPost_Comments.Find(commentRecord.comment.Reply_To_Comment_Id);
                        commentBeingRepliedTo.Reply_Count -= 1;
                        replies.Add(commentRecord.comment.Comment_Id);
                    }
                    else
                    {
                        var buzzRecord = (from buzzPost in Db.BuzzPosts
                                          where buzzPost.BuzzPost_Id == commentRecord.BuzzPost_Id
                                          select buzzPost).FirstOrDefault();
                        if (buzzRecord != null)
                        {
                            if (!string.IsNullOrEmpty(commentRecord.Audio_Comment))
                            {
                                buzzRecord.Audio_Reply_Count -= 1;
                            }
                            if (!string.IsNullOrEmpty(commentRecord.Video_Comment))
                            {
                                buzzRecord.Video_Reply_Count -= 1;
                            }
                            if (!string.IsNullOrEmpty(commentRecord.Text_Comment) || (string.IsNullOrEmpty(commentRecord.Text_Comment) && fileAttachments.Any()))
                            {
                                buzzRecord.Text_Reply_Count -= 1;
                            }
                        }
                    }

                    Db.SaveChanges();
                    updateReplyCount(commentRecord.BuzzPost_Id);
          
                    TaskWithContext.Run(async () =>
                    {
                        var existingNotification = NotificationService.GetNotification(dbPointer, accessTokenString, commentRecord.Created_By, commentRecord.BuzzPost_Id, (int)NotificationEventTypes.BUZZCOMMENTED);
                        if (existingNotification != null)
                        {
                            BuzzpostCommentedEventData eventData = JsonConvert.DeserializeObject<BuzzpostCommentedEventData>(existingNotification.eventData);
                            var userDetails = eventData.names.FirstOrDefault(s => s.userId == userId);
                            if (userDetails != null)
                            {
                                eventData.names.Remove(userDetails);
                                if (eventData.names.Any())
                                {
                                    existingNotification.eventData = JsonConvert.SerializeObject(eventData);
                                    NotificationService.UpdateNotifications(dbPointer, accessTokenString, existingNotification);
                                }
                                else
                                {
                                    await NotificationService.RemoveNotification(dbPointer, new List<int> { commentRecord.comment.BuzzPost_Id }, (int)NotificationEventTypes.BUZZCOMMENTED, accessTokenString);
                                }
                            }
                        }
                        await NotificationService.RemoveAllNotifications(dbPointer, commentId, (int)NotificationEventTypes.BUZZREPLIED, accessTokenString);
                        await NotificationService.RemoveNotification(dbPointer, replies, (int)NotificationEventTypes.BUZZREPLIED, accessTokenString);
                    });
                    return true;
                }
            }
            return false;
        }

        [CanUserDeleteBuzzPost]
        [HttpGet, Route("api/buzz/deleteBuzzPostAttachment/{buzzPostAttachmentId}")]
        public bool deleteBuzzPostAttachment(int buzzPostAttachmentId)
        {
            var attachment =
                Db.BuzzPost_Attachments.FirstOrDefault(attach => attach.Attachment_Id == buzzPostAttachmentId);

            if (attachment != null)
            {
                AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachment.Orginal_File_Url, true);
                var attachmentPages = attachment.BuzzPost_Attachment_Pages.ToList();
                attachmentPages.ForEach(page => AppHelpers.getIoHelper().moveFilestoDeletedStorage(page.Page_Url, true));

                Db.BuzzPost_Attachment_Pages.RemoveRange(attachmentPages);
                Db.BuzzPost_Attachments.Remove(attachment);
                Db.SaveChanges();
                return true;
            }

            return false;
        }

        protected BuzzPostViewInfo saveBuzzPostView(int buzzPostId, bool isNotAuthor)
        {
            try
            {
                return _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.SaveBuzzPostView), queries =>
                {
                    return _dapperHelper.ExecuteAndQuery<BuzzPostViewInfo>(queries, new { buzzPostId = buzzPostId, userId = userId, sessionIdentifier = "", isNotAuthor = isNotAuthor }, Db.DbPointer);
                });
            }
            catch (Exception e)
            {
                throw e;
            }
        }

        [HttpPost, Route("api/buzz/saveBuzzPostComment")]
        public int saveBuzzPostComment(BuzzPostComment buzzPostCommentData)
        {
            if (canUserAccessBuzzPost(buzzPostCommentData.buzzPostId, 0))
            {
                try
                {
                    var buzzPost = Db.BuzzPosts.FirstOrDefault(s => s.BuzzPost_Id == buzzPostCommentData.buzzPostId);
                    buzzPost.Updated_On = DateTime.UtcNow; // Updating this to make it top on the list

                    var buzzPostComment = Db.BuzzPost_Comments.Create();
                    buzzPostComment.View_Id = buzzPostCommentData.viewId;
                    buzzPostComment.BuzzPost_Id = buzzPostCommentData.buzzPostId;
                    buzzPostComment.Text_Comment = buzzPostCommentData.textComment;
                    buzzPostComment.Video_Comment = buzzPostCommentData.videoComment;
                    buzzPostComment.Audio_Comment = buzzPostCommentData.audioComment;
                    buzzPostComment.Reply_To_Comment_Id = buzzPostCommentData.replyToCommentId;
                    buzzPostComment.Commented_On = DateTime.UtcNow;
                    buzzPostComment.Updated_On = DateTime.UtcNow;
                    Db.BuzzPost_Comments.Add(buzzPostComment);
                    checkAndUpdateCountsOnBuzzPostEntities(buzzPostCommentData);
                    Db.SaveChanges();

                    updateReplyCount(buzzPostCommentData.buzzPostId);
                    var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                    string buzzPostTypeName = getBuzzTypeText(buzzPost.BuzzPost_Type);

                    TaskWithContext.Run(async() =>
                    {
                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                        {
                            // notification for comment sent to author of buzzpost.
                            var buzzUserEventData = new BuzzUserEventData()
                            {
                                firstName = currUser.FirstName,
                                lastName = currUser.LastName,
                                userId = userId
                            };

                            if (buzzPostCommentData.replyToCommentId == 0)// when buzzpost published
                            {
                                var userIds = new List<int>();
                                userIds.Add(buzzPost.Created_By);
                                var eventData = new BuzzpostCommentedEventData();
                                eventData.buzzpostTypeId = buzzPost.BuzzPost_Type;
                                if (buzzPost.BuzzPost_Type > 1)
                                {
                                    eventData.buzzTypeName = buzzPostTypeName;
                                }
                                if (buzzPost.Created_By != userId)
                                {
                                    var existingNotification = NotificationService.GetNotification(dbPointer, accessTokenString, buzzPost.Created_By, buzzPost.BuzzPost_Id, (int)eventData.eventType);
                                    if (existingNotification != null)
                                    {
                                        eventData = JsonConvert.DeserializeObject<BuzzpostCommentedEventData>(existingNotification.eventData);
                                        var userDetails = eventData.names.FirstOrDefault(s => s.userId == buzzUserEventData.userId);
                                        if (userDetails == null)
                                        {
                                            eventData.names.Add(buzzUserEventData);
                                            existingNotification.eventData = JsonConvert.SerializeObject(eventData);
                                            NotificationService.UpdateNotifications(dbPointer, accessTokenString, existingNotification);
                                            //Db.SaveChanges();
                                        }

                                        // prepare and send push notification
                                        eventData.names = new List<BuzzUserEventData>() { buzzUserEventData };
                                        var notificationEventData = JsonConvert.SerializeObject(eventData);
                                        var notification = new Notifications()
                                        {
                                            User_Id = buzzPost.Created_By,
                                            Event_Type = (int)NotificationEventTypes.BUZZCOMMENTED,
                                            Event_Data = notificationEventData,
                                            Entity_Id = buzzPost.BuzzPost_Id,
                                            Updated_On = DateTime.UtcNow
                                        };

                                        NotificationService.SendPushNotifications(dbPointer, accessTokenString, new List<Notifications>() { notification });

                                    }
                                    else
                                    {
                                        if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 3)
                                        {
                                            var skill = clientDb.Skills.FirstOrDefault(s => s.Skill_ID == buzzPost.Buzz_Context_Id);
                                            eventData.skillName = skill.Skill_Name;
                                            eventData.skillImageUrl = skill.Skill_Image_URL;
                                            eventData.programId = skill.Program_Id;
                                        }
                                        else if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 7)
                                        {
                                            var module = clientDb.Modules.FirstOrDefault(s => s.Module_ID == buzzPost.Buzz_Context_Id);
                                            eventData.moduleName = module.Module_Name;
                                            eventData.moduleUrl = module.Module_Image_URL;
                                            eventData.programId = 0;
                                        }
                                        else if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 4)
                                        {
                                            eventData.programId = 0;
                                        }
                                        else
                                        {
                                            eventData.programId = buzzPost.Buzz_Context_Id;
                                        }

                                        eventData.names.Add(buzzUserEventData);
                                        eventData.buzzPostId = buzzPost.BuzzPost_Id;
                                        eventData.PrepareAndInsertNotifications<BuzzpostCommentedEventData>(userIds, buzzPost.BuzzPost_Id, dbPointer, accessTokenString);
                                    }
                                }

                            }
                            else
                            {
                                // notification for replied to comment. notification sent to author of comment.
                                var userIds = new List<int>();
                                var buzzpostComment = clientDb.BuzzPost_Comments.Include("BuzzPost_Views").FirstOrDefault(s => s.Comment_Id == buzzPostCommentData.replyToCommentId);
                                userIds.Add(buzzpostComment.BuzzPost_Views.User_Id);
                                if (buzzpostComment.BuzzPost_Views.User_Id != userId)
                                {
                                    if (userIds.Count > 0)
                                    {
                                        var eventData = new BuzzpostRepliedEventData()
                                        {
                                            buzzPostId = buzzPostComment.BuzzPost_Id,
                                            buzzpostTypeId = buzzPostComment.BuzzPosts.BuzzPost_Type
                                        };
                                        if (buzzPostComment.BuzzPosts.BuzzPost_Type > 1)
                                        {
                                            eventData.buzzTypeName = buzzPostTypeName;
                                        }

                                        var existingNotification = NotificationService.GetNotification(dbPointer, accessTokenString, buzzpostComment.BuzzPost_Views.User_Id, buzzPostCommentData.replyToCommentId, (int)eventData.eventType);
                                        if (existingNotification != null)
                                        {
                                            eventData = JsonConvert.DeserializeObject<BuzzpostRepliedEventData>(existingNotification.eventData);
                                            var userDetails = eventData.names.FirstOrDefault(s => s.userId == buzzUserEventData.userId);
                                            if (userDetails == null)
                                            {
                                                eventData.names.Add(buzzUserEventData);
                                                existingNotification.eventData = JsonConvert.SerializeObject(eventData);
                                                NotificationService.UpdateNotifications(dbPointer, accessTokenString, existingNotification);
                                                //Db.SaveChanges();
                                            }
                                        }
                                        else
                                        {
                                            if (buzzpostComment.BuzzPosts.Buzz_Context_Id != 0 && buzzpostComment.BuzzPosts.BuzzPost_Share_Type == 3)
                                            {
                                                var skill = clientDb.Skills.FirstOrDefault(s => s.Skill_ID == buzzpostComment.BuzzPosts.Buzz_Context_Id);
                                                eventData.skillName = skill.Skill_Name;
                                                eventData.skillImageUrl = skill.Skill_Image_URL;
                                                eventData.programId = skill.Program_Id;
                                            }
                                            else if (buzzpostComment.BuzzPosts.Buzz_Context_Id != 0 && buzzpostComment.BuzzPosts.BuzzPost_Share_Type == 7)
                                            {
                                                var module = clientDb.Modules.FirstOrDefault(s => s.Module_ID == buzzpostComment.BuzzPosts.Buzz_Context_Id);
                                                eventData.moduleName = module.Module_Name;
                                                eventData.moduleUrl = module.Module_Image_URL;
                                                eventData.programId = 0;
                                            }
                                            else
                                            {
                                                eventData.programId = buzzpostComment.BuzzPosts.Buzz_Context_Id;
                                            }

                                            eventData.names.Add(buzzUserEventData);
                                            eventData.PrepareAndInsertNotifications<BuzzpostRepliedEventData>(userIds, buzzPostCommentData.replyToCommentId, dbPointer, accessTokenString);
                                        }
                                    }
                                }
                            }

                            foreach(var s in IOCContainer.getAll<IApplicationEvents>())
                            {
                                await s.onBuzzPostCommentCreated(currUser, 0, buzzPostComment.Comment_Id);
                            }
                        }
                    });
                    return buzzPostComment.Comment_Id;
                }
                catch (Exception e)
                {
                    throw e;
                }
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"Unauthorized to view buzz.");
            }
        }

        [HttpPost, Route("api/buzz/updateBuzzComment")]
        public bool updateBuzzComment(EditCommentRequest buzzPostCommentData)
        {
            var commentRecord = (from comment in Db.BuzzPost_Comments
                                 where comment.Comment_Id == buzzPostCommentData.commentId
                                 select comment).FirstOrDefault();
            if (commentRecord != null)
            {
                if (commentRecord.BuzzPost_Views.User_Id != userId)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"Unauthorized to view buzz.");
                }
                commentRecord.Text_Comment = buzzPostCommentData.textComment;
                commentRecord.Updated_On = DateTime.UtcNow;
                var ioHelper = AppHelpers.getIoHelper();
                var recordedFileUrlToBeDeleted = string.Empty;
                if (string.IsNullOrEmpty(buzzPostCommentData.videoComment) && !string.IsNullOrEmpty(commentRecord.Video_Comment))
                {
                    recordedFileUrlToBeDeleted = commentRecord.Video_Comment;
                    commentRecord.Video_Comment = string.Empty;
                }
                else if (string.IsNullOrEmpty(buzzPostCommentData.audioComment) && !string.IsNullOrEmpty(commentRecord.Audio_Comment))
                {
                    recordedFileUrlToBeDeleted = commentRecord.Audio_Comment;
                    commentRecord.Audio_Comment = string.Empty;
                }

                // TODO: We should do this in Buzzpost deletion also. 
                if (!string.IsNullOrEmpty(recordedFileUrlToBeDeleted))
                {
                    ioHelper.moveFilestoDeletedStorage(recordedFileUrlToBeDeleted, true);
                }

                if (buzzPostCommentData.deletedAttachmentIds.Any())
                {
                    var fileAttachments = (from fileAttachements in Db.File_Attachments
                                           where (fileAttachements.Attachment_Context_Type == (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT)
                                           && buzzPostCommentData.deletedAttachmentIds.Contains(fileAttachements.Attachment_Id)
                                           select fileAttachements).ToList();
                    if (fileAttachments.Any())
                    {
                        fileAttachments.ForEach(a => ioHelper.moveFilestoDeletedStorage(a.Orginal_File_Url, true));
                        Db.File_Attachments.RemoveRange(fileAttachments);
                    }
                }
                if (!string.IsNullOrEmpty(buzzPostCommentData.videoComment))
                {
                    commentRecord.Video_Comment = buzzPostCommentData.videoComment.Replace(
                    $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("privateContainer")}/", "");
                    if (commentRecord.Video_Comment.Contains("?"))
                    {
                        commentRecord.Video_Comment = commentRecord.Video_Comment.Split('?')[0];
                    }
                }
                if (!string.IsNullOrEmpty(buzzPostCommentData.audioComment))
                {
                    commentRecord.Audio_Comment = buzzPostCommentData.audioComment.Replace(
                $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("privateContainer")}/", "");
                    if (commentRecord.Audio_Comment.Contains("?"))
                    {
                        commentRecord.Audio_Comment = commentRecord.Audio_Comment.Split('?')[0];
                    }
                }
                Db.SaveChanges();
                return true;
            }
            return false;
        }

        private void checkAndUpdateCountsOnBuzzPostEntities(BuzzPostComment buzzPostCommentData)
        {
            if (buzzPostCommentData.replyToCommentId > 0)
            {
                var commentBeingRepliedTo = Db.BuzzPost_Comments.Find(buzzPostCommentData.replyToCommentId);
                if (commentBeingRepliedTo != null)
                {
                    commentBeingRepliedTo.Reply_Count += 1;
                }
            }
            else
            {
                updateAVCommentCount(buzzPostCommentData);
            }
        }

        public void updateAVCommentCount(BuzzPostComment buzzPostCommentData)
        {
            var buzzPost = Db.BuzzPosts.Find(buzzPostCommentData.buzzPostId);
            if (buzzPost == null) return;
            if (!String.IsNullOrEmpty(buzzPostCommentData.audioComment))
            {
                buzzPost.Audio_Reply_Count += 1;
            }
            if (!String.IsNullOrEmpty(buzzPostCommentData.videoComment))
            {
                buzzPost.Video_Reply_Count += 1;
            }
            if (!String.IsNullOrEmpty(buzzPostCommentData.textComment) || (String.IsNullOrEmpty(buzzPostCommentData.textComment) && buzzPostCommentData.hasAttachments))
            {
                buzzPost.Text_Reply_Count += 1;
            }

            // Caller will perform saveChanges()
        }



        public void updateReplyCount(int buzzPostId)
        {
            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateBuzzPostReplyCountById), queries =>
            {
                return _dapperHelper.Execute(queries, new { buzzPostId = buzzPostId }, dbPointer);
            });
        }



        /// <summary>
        /// Added temporarily to get buzz/idea separately. Method will be removed
        /// </summary>
        /// <param name="buzzPostsFetchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/buzz/getBuzzPosts")]
        public object getBuzzPosts(BuzzPostsFetchRequest buzzPostsFetchRequest)
        {
            if (!buzzPostsFetchRequest.contextIds.Any() && buzzPostsFetchRequest.contextId != 0)
            {
                buzzPostsFetchRequest.contextIds = new List<int> { buzzPostsFetchRequest.contextId };
            }
            return DBEntityHelper.getBuzzPosts(getDBConnectionToUseForHomePageData(), userId, buzzPostsFetchRequest.programId, buzzPostsFetchRequest.userContext, buzzPostsFetchRequest.skipCount, buzzPostsFetchRequest.takeCount, buzzPostsFetchRequest.contextIds, buzzPostsFetchRequest.relevanceFilters, dbPointer, buzzPostsFetchRequest.shareType,
                buzzPostsFetchRequest.latestBuzzId, buzzPostsFetchRequest.buzzType, buzzPostsFetchRequest.isDraftIncluded, buzzPostsFetchRequest.sortType, buzzPostsFetchRequest.dateFilterType, buzzPostsFetchRequest.searchText, buzzPostsFetchRequest.isModuleLevel, buzzPostsFetchRequest.FromTimePeriod, buzzPostsFetchRequest.ToTimePeriod);
        }

        [HttpGet, Route("api/buzz/getBuzzPostAttachmentPages/{buzzPostAttachmentId}")]
        public List<ConvertedPageInfo> getBuzzPostAttachmentPages(int buzzPostAttachmentId)
        {
            var attachmentPagesInfo = (from page in Db.BuzzPost_Attachment_Pages
                                       where page.Attachment_Id == buzzPostAttachmentId
                                       select new
                                       {
                                           page.Page_Sequence,
                                           page.Page_Size,
                                           page.Page_Url,
                                       }).ToList();

            attachmentPagesInfo = attachmentPagesInfo.OrderBy(attachmentPage => attachmentPage.Page_Sequence).ToList();

            List<ConvertedPageInfo> attachmentPages = new List<ConvertedPageInfo>();
            attachmentPagesInfo.ForEach(page => attachmentPages.Add(
                new ConvertedPageInfo
                {
                    pageSize = JsonConvert.DeserializeObject<PageSize>(page.Page_Size),
                    pageUrl = page.Page_Url,
                }));

            foreach (var bpPage in attachmentPages)
            {
                if (bpPage.pageUrl.StartsWith("nb:cid", StringComparison.InvariantCultureIgnoreCase))
                {
                    var mediaServiceConfig = DBEntityHelper.getMediaServicesConfiguration(Db);
                    bpPage.pageUrl = AppHelpers.getIoHelper().getMediaServiceUrl(bpPage.pageUrl, mediaServiceConfig, dbPointer)[0];
                }
                else
                {
                    bpPage.pageUrl = AppHelpers.getIoHelper().getSharedAccessUrl(bpPage.pageUrl);
                }
            }
            return attachmentPages;
        }

        //Move this to Authorization filter later
        private bool canUserAccessBuzzPost(int buzzPostId, int programId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (!(currUser.contexts.Contains(Convert.ToString((int)UserContexts.LEARNER)) || currUser.contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER))))
            {
                return false;
            }
            var buzzPost = Db.BuzzPosts.Find(buzzPostId);
            if (buzzPost != null)
            {
                if (buzzPost.Created_By == userId || buzzPost.BuzzPost_Share_Type == (int)BuzzShareTypes.ALL)
                {
                    return true;
                }
                if ((buzzPost.Created_By != userId && buzzPost.Status == 1))
                {
                    return false;
                }
                var enrolledProgramIds = new List<int>();
                var enrolledCourseIds = new List<int>();
                var enrolledBatchIds = new List<int>();
                if (buzzPost.BuzzPost_Share_Type == (int)BuzzShareTypes.PROGRAM_LEVEL || buzzPost.BuzzPost_Share_Type == (int)BuzzShareTypes.SPECIFIC_CONTEXT)
                {
                    var enrolledCourseRecords = (from skillUserMapping in Db.Skill_Users_Mapping
                                                 where skillUserMapping.User_Id == userId
                                                 select new
                                                 {
                                                     programId = skillUserMapping.Skills.Program_Id,
                                                     skillId = skillUserMapping.Skill_ID
                                                 }).ToList();
                    enrolledProgramIds = enrolledCourseRecords.Select(a => a.programId).ToList();
                    enrolledCourseIds = enrolledCourseRecords.Select(a => a.skillId).ToList();
                }
                switch (buzzPost.BuzzPost_Share_Type)
                {
                    case (int)BuzzShareTypes.PROGRAM_LEVEL:
                        return ((enrolledProgramIds.Count > 0 && enrolledProgramIds.Contains(buzzPost.Buzz_Context_Id)) || (programId != 0 && programId == buzzPost.Buzz_Context_Id));
                    case (int)BuzzShareTypes.SPECIFIC_AUDIENCE:
                        var buzzPostAudiences = (from buzzAudience in Db.BuzzPost_Audience where buzzAudience.BuzzPost_Id == buzzPostId && buzzAudience.User_Id == userId select buzzAudience).FirstOrDefault();
                        return buzzPostAudiences != null;
                    case (int)BuzzShareTypes.SPECIFIC_CONTEXT:
                        if (buzzPost.Buzz_Context_Type != 3) // Context type 3 is Batch level
                        {
                            return enrolledCourseIds.Contains(buzzPost.Buzz_Context_Id);
                        }
                        else
                        {
                            var buzzpostBatchRecord = (from buzzpostBatch in Db.BuzzPost_Batches where buzzpostBatch.BuzzPost_Id == buzzPost.BuzzPost_Id select buzzpostBatch).FirstOrDefault();
                            return (buzzpostBatchRecord != null && enrolledBatchIds.Contains(buzzpostBatchRecord.Batch_Id));
                        }
                    case (int)BuzzShareTypes.SPECIFIC_TEAM:
                        var memberofTeams = (from teamMember in Db.Team_Members where teamMember.Member_Id == userId && teamMember.Member_Status == (int)TeamMemberStatusEnum.ENROLLED && teamMember.Team_Id == buzzPost.Buzz_Context_Id select teamMember).FirstOrDefault();
                        return memberofTeams != null;
                    case (int)BuzzShareTypes.SPECIFIC:
                        var audienceRecord = (from buzzAudience in Db.BuzzPost_Audience where buzzAudience.BuzzPost_Id == buzzPostId && buzzAudience.User_Id == userId select buzzAudience).FirstOrDefault();
                        return audienceRecord != null;
                    case (int)BuzzShareTypes.SPECIFIC_MODULE:
                        var audienceModule = (from moduleAudience in Db.Module_Audiences where moduleAudience.Module_ID == buzzPost.Buzz_Context_Id && moduleAudience.User_Id == userId select moduleAudience).FirstOrDefault();
                        var trainerModule = (from trainerModules in Db.Skill_Users_Mapping
                                             join module in Db.Modules on new { contextId = buzzPost.Buzz_Context_Id, Skill_ID = trainerModules.Skill_ID } equals new { contextId = module.Module_ID, Skill_ID = module.Skill_ID }
                                             into trainerView
                                             from trainer in trainerView
                                             where trainerModules.User_Context_Id == 1 && trainerModules.User_Id == userId
                                             select trainerView).FirstOrDefault();
                        return audienceModule != null ? true : trainerModule != null ? true : false;
                }
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, ((int)BuzzErrorTypes.NOT_AVAILABLE).ToString(), "");
            }
            return false;
        }

        [HttpGet, Route("api/buzz/getBuzzPostDetails/{buzzPostId}/{programId}/{userContext}/{contextId}")]
        public object getBuzzPostDetails(int buzzPostId, int programId, int contextId, int userContext)
        {

            if (canUserAccessBuzzPost(buzzPostId, programId))
            {

                var ioHelper = AppHelpers.getIoHelper();

                BuzzPostDetails buzzPostRecord = null;

                buzzPostRecord = DBEntityHelper.getBuzzPostDetails(Db, buzzPostId);
                var authorProfileImage = buzzPostRecord.authorProfileImage;
                buzzPostRecord.authorProfileImage = ioHelper.getAbsoluteUrl(authorProfileImage, false);
                var orgMetaDatas = new List<OrganizationMetaFieldWithValuesSummary>();
                if (buzzPostRecord.userMetaList.Any())
                {
                    orgMetaDatas = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, new List<int> { buzzPostRecord.createdBy }, false);
                }
                foreach (var userMeta in buzzPostRecord.userMetaList)
                {
                    // userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
                    buzzPostRecord.authorMetaData.Add(userMeta.Field_Id, getMetaFieldValue(orgMetaDatas, userMeta.Field_Id, userMeta.Field_Value));
                }

                var recentViewers = DBEntityHelper.getBuzzPostViewers(Db, buzzPostId);

                var buzzpostattachmentPages = DBEntityHelper.getBuzzPostAttachments(Db, buzzPostId);

                buzzPostRecord.recentViewers = recentViewers.DistinctBy(a => a.userId).OrderByDescending(b => b.viewedOn).ToList();
                foreach (var recentviewer in recentViewers)
                {
                    recentviewer.viewedUserImage = ioHelper.getAbsoluteUrl(recentviewer.viewedUserImage, false);
                }
                var mediaConfig = DBEntityHelper.getMediaServicesConfiguration(Db);
                foreach (var attachment in buzzPostRecord.attachments)
                {
                    var attachmentPage =
                        buzzpostattachmentPages.FirstOrDefault(f => f.attachmentId == attachment.attachmentId);
                    if (attachmentPage != null && attachmentPage.pageUrl.StartsWith("nb:cid", StringComparison.InvariantCultureIgnoreCase))
                    {
                        attachment.fileUrl =
                            ioHelper.getMediaServiceUrl(attachmentPage.pageUrl, mediaConfig, dbPointer)[0];
                    }
                    else
                    {
                        attachment.fileUrl = ioHelper.getSharedAccessUrl(attachment.fileUrl);

                    }
                }
                buzzPostRecord.userMetaList = null;
                return new
                {
                    buzzPost = buzzPostRecord,
                    userSkillRoleInfo = DBEntityHelper.getUserSkillInfo(programId, userContext, contextId, userId, Db)
                };
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, ((int)BuzzErrorTypes.NOT_ACCESSIBLE).ToString(), "");
            }
        }

        public static string getMetaFieldName(List<OrganizationMetaFieldWithValuesSummary> metaDetails, int fieldId)
        {
            var meta = metaDetails.FirstOrDefault(m => m.fieldId == fieldId);
            return meta != null ? meta.fieldName.Replace(" ", "_") : "";
        }

        private static String getMetaFieldValue(List<OrganizationMetaFieldWithValuesSummary> fields, int fieldId, string fieldValue)
        {
            var field = fields.FirstOrDefault(f => f.fieldId == fieldId);
            var toReturn = fieldValue;
            if (field != null && field.isListType() && !String.IsNullOrEmpty(fieldValue))
            {
                var allowedValue = field.allowedValues.FirstOrDefault(v => v.listItemId.ToString() == fieldValue);
                if (allowedValue != null)
                {
                    toReturn = allowedValue.listItemValue;
                }
            }
            return toReturn;
        }

        [HttpGet, Route("api/buzz/getBuzzPostComments/{buzzPostId}/{isNotAuthor}")]
        public BuzzPostDetailResponse getBuzzPostComments(int buzzPostId, bool isNotAuthor)
        {
            var buzzViewDetail = saveBuzzPostView(buzzPostId, isNotAuthor);
            var ioHelper = AppHelpers.getIoHelper();
            var buzzPostDetail = new BuzzPostDetailResponse
            {
                buzzPostViewId = buzzViewDetail.buzzPostViewId,
                isViewedPreviously = buzzViewDetail.isViewedPreviously
            };
            var buzzPostComments = DBEntityHelper.getBuzzPostComments(Db, buzzPostId);


            var groupedBuzzPostComments = buzzPostComments.GroupBy(a => a.commentId);
            var mediaConfig = DBEntityHelper.getMediaServicesConfiguration(Db);
            foreach (var buzzPostComment in groupedBuzzPostComments)
            {
                var buzzComment = new BuzzPostComment
                {
                    commentId = buzzPostComment.Key
                };
                var buzzPostCommentRecord = buzzPostComment.FirstOrDefault(a => a.commentId == buzzComment.commentId);
                buzzComment.viewId = buzzPostCommentRecord.viewId;
                buzzComment.authorId = buzzPostCommentRecord.authorId;
                if (buzzPostCommentRecord.commentAttachments != null)
                {
                    buzzComment.commentAttachments =
                        buzzPostCommentRecord.fileAttachment.Where(b => b.attachmentContextId == buzzComment.commentId)
                         .Select(ca => new FileAttachment
                         {
                             fileUrl = ioHelper.getSharedAccessUrl(ca.fileUrl),
                             attachmentContextId = ca.attachmentContextId,
                             attachmentContextType = (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT,
                             attachmentId = ca.attachmentId,
                             fileExtension = ca.fileExtension,
                             attachmentMetaData = ca.attachmentMetaData,
                             isDownloadable = ca.isDownloadable
                         }).ToList();
                }
                buzzComment.buzzPostId = buzzPostCommentRecord.buzzPostId;
                buzzComment.textComment = buzzPostCommentRecord.textComment;
                buzzComment.audioComment = buzzPostCommentRecord.audioComment;
                buzzComment.videoComment = buzzPostCommentRecord.videoComment;
                buzzComment.updatedOn = buzzPostCommentRecord.updatedOn;
                buzzComment.commentedOn = buzzPostCommentRecord.commentedOn;
                buzzComment.commentedUserImage = buzzPostCommentRecord.commentedUserImage;
                buzzComment.commentedUserName = buzzPostCommentRecord.commentedUserName;
                buzzComment.commentedByTeacher = buzzPostCommentRecord.commentedUserContext.Contains(((int)UserContexts.K12ADMIN).ToString()) || buzzPostCommentRecord.commentedUserContext.Contains(((int)UserContexts.TEACHER).ToString());
                buzzComment.replyCount = buzzPostCommentRecord.replyCount;
                buzzPostDetail.buzzPostComments.Add(buzzComment);
            }

            var buzzPostSharedType = from buzzPost in Db.BuzzPosts
                                     where buzzPost.BuzzPost_Id == buzzPostId
                                     select buzzPost.BuzzPost_Share_Type;

            if (buzzPostSharedType.FirstOrDefault() == 2 || buzzPostSharedType.FirstOrDefault() == 6)
            {


                buzzPostDetail.audiencesDetail = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetBuzzPostAudienceWithOrgMeta), queries =>
                {
                    return _dapperHelper.QueryList<dynamic>(queries, new { buzzPostId = buzzPostId }, dbPointer).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                });
            }

            foreach (var comment in buzzPostDetail.buzzPostComments)
            {
                comment.commentedUserImage = ioHelper.getAbsoluteUrl(comment.commentedUserImage, false);
                comment.videoComment = ioHelper.getSharedAccessUrl(comment.videoComment);
                comment.audioComment = ioHelper.getSharedAccessUrl(comment.audioComment);

                //Get Mediaservice url for comment attachment 
                foreach (var attachment in comment.commentAttachments)
                {
                    var meta = attachment.attachmentMetaData;
                    if (!string.IsNullOrEmpty(meta))
                    {
                        var attachmentMeta = JsonConvert.DeserializeObject<AttachmentMeta>(meta);
                        if (attachmentMeta != null && !string.IsNullOrEmpty(attachmentMeta.mediaServiceVideoUrl) &&
                            attachmentMeta.mediaServiceVideoUrl.StartsWith("nb:cid",
                                StringComparison.InvariantCultureIgnoreCase))
                        {
                            attachment.mediaServiceUrl =
                                ioHelper.getMediaServiceUrl(attachmentMeta.mediaServiceVideoUrl, mediaConfig, dbPointer)[0];
                        }
                    }
                }
            }
            TaskWithContext.Run(async () =>
            {
                // removing buzzpost notification for buzzcreated notification.
                await NotificationService.RemoveNotification(dbPointer, userId, buzzPostId, (int)NotificationEventTypes.BUZZCREATED, accessTokenString);
                // removing buzzpost notification for buzzpost commented notification.
                await NotificationService.RemoveNotification(dbPointer, userId, buzzPostId, (int)NotificationEventTypes.BUZZCOMMENTED, accessTokenString);
                // removing buzzpost notification for buzzpost replied notification.
                //todo:jaffer: this need to be moved to where we are fetching replies.
                var commentIds = buzzPostDetail.buzzPostComments.Select(s => s.commentId).ToList();
                await NotificationService.RemoveNotification(dbPointer, userId, commentIds, (int)NotificationEventTypes.BUZZREPLIED, accessTokenString);
            });
            return buzzPostDetail;
        }

        //        private List<Dictionary<string, string>> packageAsUserList(List<UserWithMetaData> usersWithMetaData)
        //        {
        //            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
        //            if (!usersWithMetaData.Any())
        //            {
        //                return usersList;
        //            }
        //            var orgMetaDatas = (from orgMeta in Db.Organisation_Meta_Data_Definitions
        //                                select new OrganizationMetaField
        //                                {
        //                                    fieldId = orgMeta.Field_ID,
        //                                    fieldName = orgMeta.Field_Name
        //                                }).ToList();
        //
        //            foreach (var learner in usersWithMetaData)
        //            {
        //                var profileDocumentLink = "";
        //                if (!String.IsNullOrEmpty(learner.userProfileLinks))
        //                {
        //                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
        //                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
        //                }
        //                var userInfo = new Dictionary<string, string>
        //                {
        //                    {"userId", learner.UserId.ToString()},
        //                    {"userName", learner.UserName},
        //                    {"userFullName", learner.FirstName + " " + learner.LastName},
        //                    {"userEmail", learner.Email},
        //                    {"roleName", learner.RoleName },
        //                    {"profilePic", learner.ProfilePic },
        //                    {"profileDocumentLink", profileDocumentLink }
        //                };
        //
        //                // Adding all userMetaDataItems to the learer dictionary record
        //                foreach (var metaData in learner.userMetaDataItems)
        //                {
        //                    userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
        //                }
        //
        //                // Additionally taking top 2 items as setting with "metadata_" keys, as this is needed by UI
        //                // TODO: Change this approach
        //                var metaItems = learner.userMetaDataItems.ToList().Take(2);
        //                int i = 0;
        //                foreach (var metaData in metaItems)
        //                {
        //                    userInfo.Add(string.Format("metadata_{0}", i), metaData.Field_Value);
        //                    i++;
        //                }
        //
        //                usersList.Add(userInfo);
        //            }
        //            return usersList;
        //        }
        //
        //        private string getMetaFieldName(List<OrganizationMetaField> metaDetails, int fieldId)
        //        {
        //            foreach (var meta in metaDetails)
        //            {
        //                if (meta.fieldId == fieldId)
        //                    return meta.fieldName.Replace(" ", "_");
        //            }
        //            return "";
        //        }


        [HttpGet, Route("api/buzz/getCommentReplies/{buzzPostCommentId}")]
        public List<BuzzPostComment> getCommentReplies(int buzzPostCommentId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var buzzPostComments = (from comment in Db.BuzzPost_Comments
                                    join view in Db.BuzzPost_Views on comment.View_Id equals view.View_Id
                                    join user in Db.Users on view.User_Id equals user.User_Id
                                    where comment.Reply_To_Comment_Id == buzzPostCommentId
                                    select new BuzzPostComment
                                    {
                                        viewId = comment.View_Id,
                                        buzzPostId = comment.BuzzPost_Id,
                                        commentId = comment.Comment_Id,
                                        textComment = comment.Text_Comment,
                                        videoComment = comment.Video_Comment,
                                        audioComment = comment.Audio_Comment,
                                        authorId = comment.BuzzPost_Views.User_Id,
                                        replyToCommentId = comment.Reply_To_Comment_Id,
                                        commentedOn = comment.Commented_On,
                                        updatedOn = comment.Updated_On,
                                        commentedUserName = user.Display_Name,
                                        commentedUserImage = user.Profile_Pic,
                                        replyCount = comment.Reply_Count
                                    }
                ).OrderByDescending(a => a.commentedOn).ToList();

            foreach (var comment in buzzPostComments)
            {
                comment.commentedUserImage = ioHelper.getAbsoluteUrl(comment.commentedUserImage, false);
                comment.videoComment = ioHelper.getSharedAccessUrl(comment.videoComment);
                comment.audioComment = ioHelper.getSharedAccessUrl(comment.audioComment);
            }

            return buzzPostComments;
        }

        [HttpPost, Route("api/buzz/uploadComents")]
        public async Task<HttpResponseMessage> PostFormData()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");                
            int buzzPostId = 0;
            List<int> deletedAttachmentIds = new List<int>();
            var contextIdString = HttpContext.Current.Request.Headers["buzzPostId"];
            int incomingCommentId = int.TryParse(Request.GetQueryString("commentId"), out incomingCommentId) ? incomingCommentId : 0;
            var deletionParams = HttpContext.Current.Request.Headers["deletedAttachmentIds"];
            if (!string.IsNullOrEmpty(contextIdString))
            {
                buzzPostId = Convert.ToInt32(contextIdString);
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Buzz Post id is not supplied");
            }

            if (!string.IsNullOrEmpty(deletionParams))
            {
                deletedAttachmentIds = deletionParams.Split(',').Select(a => int.Parse(a)).ToList();
            }

            BuzzPosts buzzPost = Db.BuzzPosts.Find(buzzPostId);
            if (buzzPost == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Buzz Post not found for ID {buzzPostId}");
            }
            if (!canUserAccessBuzzPost(buzzPost.BuzzPost_Id, 0))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"Unauthorized to view buzz.");
            }
            int viewId = Convert.ToInt32(HttpContext.Current.Request.Headers["viewId"]);
            BuzzPostComment responseComment = new BuzzPostComment
            {
                buzzPostId = buzzPostId,
                viewId = viewId,
                audioComment = "",
                textComment = HttpUtility.UrlDecode(HttpContext.Current.Request.Headers["txtComment"])
            };

            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            if (HttpContext.Current.Request.Headers["type"] == "recorded")
            {
                foreach (var file in provider.Contents)
                {
                    var buffer = await file.ReadAsStreamAsync();
                    if (buffer == null)
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.OK, "All is not well");
                    }

                    string contentType = file.Headers.ContentType.MediaType;
                    var ioHelper = AppHelpers.getIoHelper();
                    string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer,
                        false);
                    var folderPath = contentPaths[0];
                    string contentPath = contentPaths[1];
                    string convertedFilePath = "";
                    string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                    AppHelpers.validateMultiExtension(fileName);
                    string[] fileDetails = fileName.Split('.');
                    var fileType = fileDetails.Last().ToLower();
                    if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Buzz))
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Malicious file found");
                    }
                    if (contentType == "video/quicktime")
                    {
                        fileName = fileName.Replace(Path.GetExtension(fileName), ".mp4");
                    }
                    else if (contentType == "video/webm")
                    {
                        fileName = Guid.NewGuid() + ".webm";
                        convertedFilePath = AppHelpers.convertFilesToSupportedFormats(AppHelpers.saveTempFile(fileName, buffer, contentType), "mp4");
                        fileName = fileName.Replace(Path.GetExtension(fileName), ".mp4");
                        buffer = File.Open(convertedFilePath, FileMode.Open);
                    }
                    else if (contentType == "audio/mpeg" || contentType == "audio/wav")
                    {
                        fileName = Guid.NewGuid() + ".wav";
                        convertedFilePath = AppHelpers.convertFilesToSupportedFormats(AppHelpers.saveTempFile(fileName, buffer, contentType), "mp3");
                        fileName = fileName.Replace(Path.GetExtension(fileName), ".mp3");
                        buffer = File.Open(convertedFilePath, FileMode.Open);
                    }

                    if (contentType == "audio/webm" || contentType == "audio/wav")
                    {
                        responseComment.audioComment = ioHelper.saveFile($"{folderPath}/{fileName}", buffer,
                            MimeMapping.GetMimeMapping(fileName), true);
                    }
                    else
                    {
                        responseComment.videoComment = ioHelper.saveFile($"{folderPath}/{fileName}", buffer,
                            MimeMapping.GetMimeMapping(fileName), true);
                    }
                    if (!string.IsNullOrEmpty(convertedFilePath))
                    {
                        buffer.Close();
                        AppHelpers.deleteTemporaryFileInThread(convertedFilePath);
                    }
                }

            }
            BuzzPost_Comments comment = null;
            if (incomingCommentId == 0)
            {
                comment = Db.BuzzPost_Comments.Create();
                comment.Audio_Comment = responseComment.audioComment;
                comment.BuzzPost_Id = responseComment.buzzPostId;
                comment.Text_Comment = responseComment.textComment;
                comment.Video_Comment = responseComment.videoComment;
                comment.View_Id = responseComment.viewId;
                comment.Updated_On = DateTime.UtcNow;
                comment.Commented_On = DateTime.UtcNow;
                Db.BuzzPost_Comments.Add(comment);
                updateAVCommentCount(new BuzzPostComment
                {
                    buzzPostId = responseComment.buzzPostId,
                    audioComment = responseComment.audioComment,
                    videoComment = responseComment.videoComment,
                    textComment = responseComment.textComment,
                    hasAttachments = (HttpContext.Current.Request.Headers["type"] == "attachment") ? true : false
                });
            }
            else
            {
                comment = new BuzzPost_Comments { Comment_Id = incomingCommentId };
                updateBuzzComment(new EditCommentRequest
                {
                    commentId = incomingCommentId,
                    audioComment = responseComment.audioComment,
                    videoComment = responseComment.videoComment,
                    textComment = responseComment.textComment,
                    deletedAttachmentIds = deletedAttachmentIds
                });
            }
            Db.SaveChanges();
            responseComment.videoComment = AppHelpers.getIoHelper().getSharedAccessUrl(responseComment.videoComment);
            responseComment.audioComment = AppHelpers.getIoHelper().getSharedAccessUrl(responseComment.audioComment);
            responseComment.commentId = comment.Comment_Id;
            updateReplyCount(buzzPost.BuzzPost_Id);
            if (HttpContext.Current.Request.Headers["type"] == "attachment")
            {
                var tempAttachmentsCollection = new List<File_Attachments>();
                foreach (var file in provider.Contents)
                {
                    var buffer = await file.ReadAsStreamAsync();
                    if (buffer == null)
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.OK, "All is not well");
                    }
                    var ioHelper = AppHelpers.getIoHelper();
                    string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer,
                        false);
                    var folderPath = contentPaths[0];
                    string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                    fileName = fileName.Replace(" ", "");
                    AppHelpers.validateMultiExtension(fileName);
                    string[] fileDetails = fileName.Split('.');
                    var fileType = fileDetails.Last().ToLower();
                    if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Buzz))
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Malicious file found");
                    }
                    string savedFilePath = $"{folderPath}/{fileName}";
                    ioHelper.saveFile(savedFilePath, buffer, MimeMapping.GetMimeMapping(fileName), true);
                    var fileAttachmentRecord = Db.File_Attachments.Create();
                    fileAttachmentRecord.Attachment_Context_Id = comment.Comment_Id;
                    fileAttachmentRecord.Attachment_Context_Type = (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT;
                    fileAttachmentRecord.Orginal_File_Url = savedFilePath;
                    fileAttachmentRecord.File_Extn = fileName.Substring(fileName.LastIndexOf(".", StringComparison.Ordinal) + 1);
                    fileAttachmentRecord.Is_Downloadable = true;
                    fileAttachmentRecord.Attachment_MetaData = "{}";
                    fileAttachmentRecord.Updated_On = DateTime.UtcNow;
                    fileAttachmentRecord.Uploaded_By = userId;
                    Db.File_Attachments.Add(fileAttachmentRecord);
                    tempAttachmentsCollection.Add(fileAttachmentRecord);
                    responseComment.commentAttachments.Add(new FileAttachment
                    {
                        fileUrl = ioHelper.getSharedAccessUrl(savedFilePath),
                        fileExtension = fileAttachmentRecord.File_Extn,
                        attachmentMetaData = fileAttachmentRecord.Attachment_MetaData,
                        isDownloadable = fileAttachmentRecord.Is_Downloadable
                    });
                }

                Db.SaveChanges();
                // Set Attachment Ids in response
                tempAttachmentsCollection.ForEach((fileAttachment, i) =>
                {
                    buzzPost.Video_Reply_Count += 1;
                    if (!string.IsNullOrEmpty(fileAttachment.Orginal_File_Url) && Path.GetExtension(fileAttachment.Orginal_File_Url)
                        .Equals(".mp4", StringComparison.InvariantCultureIgnoreCase))
                    {
                        DBEntityHelper.checkandqueueinMediaServices(fileAttachment.Attachment_Id,
                            ContextTypes.BUZZ_COMMENT_ATTACHMENT, fileAttachment.Orginal_File_Url, dbPointer);
                    }
                    responseComment.commentAttachments.ElementAt(i).attachmentId = fileAttachment.Attachment_Id;
                });
            }

            if (incomingCommentId == 0)
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                var buzzUserEventData = new BuzzUserEventData()
                {
                    firstName = currUser.FirstName,
                    lastName = currUser.LastName,
                    userId = userId
                };

                if (buzzPost.Created_By != userId)
                {
                    var userIds = new List<int>();
                    userIds.Add(buzzPost.Created_By);
                    var eventData = new BuzzpostCommentedEventData();
                    var existingNotification = NotificationService.GetNotification(dbPointer, accessTokenString, buzzPost.Created_By, buzzPost.BuzzPost_Id, (int)eventData.eventType);
                    if (existingNotification != null)
                    {
                        eventData = JsonConvert.DeserializeObject<BuzzpostCommentedEventData>(existingNotification.eventData);
                        var userDetails = eventData.names.FirstOrDefault(s => s.userId == buzzUserEventData.userId);
                        if (userDetails == null)
                        {
                            eventData.names.Add(buzzUserEventData);
                            existingNotification.eventData = JsonConvert.SerializeObject(eventData);
                            NotificationService.UpdateNotifications(dbPointer, accessTokenString, existingNotification);
                            //Db.SaveChanges();
                        }


                        // prepare and send push notification
                        eventData.names = new List<BuzzUserEventData>() { buzzUserEventData };
                        var notificationEventData = JsonConvert.SerializeObject(eventData);
                        var notification = new Notifications()
                        {
                            User_Id = buzzPost.Created_By,
                            Event_Type = (int)NotificationEventTypes.BUZZCOMMENTED,
                            Event_Data = notificationEventData,
                            Entity_Id = buzzPost.BuzzPost_Id,
                            Updated_On = DateTime.UtcNow
                        };

                        NotificationService.SendPushNotifications(dbPointer, accessTokenString, new List<Notifications>() { notification });
                    }
                    else
                    {
                        if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 3)
                        {
                            var skill = Db.Skills.FirstOrDefault(s => s.Skill_ID == buzzPost.Buzz_Context_Id);
                            eventData.skillName = skill.Skill_Name;
                            eventData.skillImageUrl = skill.Skill_Image_URL;
                            eventData.programId = skill.Program_Id;
                        }
                        else if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 7)
                        {
                            var module = Db.Modules.FirstOrDefault(s => s.Module_ID == buzzPost.Buzz_Context_Id);
                            eventData.moduleName = module.Module_Name;
                            eventData.moduleUrl = module.Module_Image_URL;
                            eventData.programId = 0;
                        }
                        else if (buzzPost.Buzz_Context_Id != 0 && buzzPost.BuzzPost_Share_Type == 4)
                        {
                            eventData.programId = 0;
                        }
                        else
                        {
                            eventData.programId = buzzPost.Buzz_Context_Id;
                        }

                        eventData.names.Add(buzzUserEventData);
                        eventData.buzzPostId = buzzPost.BuzzPost_Id;
                        eventData.PrepareAndInsertNotifications<BuzzpostCommentedEventData>(userIds, buzzPost.BuzzPost_Id, dbPointer, accessTokenString);
                    }
                }
                foreach(var s in IOCContainer.getAll<IApplicationEvents>())
                {
                    await s.onBuzzPostCommentCreated(currUser, 0, responseComment.commentId);
                }
            }
            return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(responseComment));
        }


        [HttpGet, Route("api/buzz/updateAttachmentState/{attachmentId}/{state}")]
        public bool updateAttachmentState(int attachmentId, bool state)
        {
            var attachmentRecord = Db.BuzzPost_Attachments.FirstOrDefault(s => s.Attachment_Id == attachmentId);
            if (attachmentRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activityRecord exists with Activity Id: {attachmentId}");
            }

            attachmentRecord.Is_Downloadable = state;
            attachmentRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/buzz/getBuzzPostTypes")]
        public List<BuzzPostType> getBuzzPostTypes()
        {
            var buzzPostTypes = (from buzzpostType in getDBConnectionToUseForHomePageData().BuzzPost_Types
                                 select new BuzzPostType
                                 {
                                     buzzPostTypeId = buzzpostType.Buzz_Post_Type_Id,
                                     typeName = buzzpostType.Buzz_Post_Type_Name,
                                     typeMeta = buzzpostType.Buzz_Post_Type_MetaData
                                 }).ToList();
            return buzzPostTypes;
        }

        [IsUserAllowedToViewBuzz]
        [HttpGet, Route("api/buzz/downloadAttachment/{attachmentId}")]
        public HttpResponseMessage downloadAttachment(int attachmentId)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            var attachmentRecord = (from attachment in Db.BuzzPost_Attachments
                                    where attachment.Attachment_Id.Equals(attachmentId)
                                    select attachment).FirstOrDefault();
            if (attachmentRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {attachmentId}");
            }

            DBEntityHelper.saveDownloadLog(Db, new UserResourceDownloadLogEntity
            {
                userId = userId,
                downloadContextId = attachmentRecord.BuzzPost_Id,
                downloadContextType = (int)DownloadContextTypes.BUZZ
            });

            // Get the document URL
            var fileUrl = attachmentRecord.Orginal_File_Url;

            //Downlaod file as stream and set as response content
            response.Content = new StreamContent(AppHelpers.getIoHelper().getFileAsStream(fileUrl, dbPointer));

            // Extract the filename to se on the header
            var fileName = fileUrl.Substring(fileUrl.LastIndexOf("/", StringComparison.Ordinal) + 1);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };


            return response;
        }

        [HttpGet, Route("api/buzz/getCommonEntitiesForMyBuzzPosts")]
        public BuzzCommonEntities getCommonEntitiesForMyBuzzPosts()
        {
            string sqlQuery = @"GetCommonEntitiesForMyBuzzPosts @userId";

            SqlParameter userIdParameter = new SqlParameter("@userId", userId);

            object[] parameters = new object[] { userIdParameter };

            var entities = Db.Database.SqlQuery<BuzzCommonEntities>(sqlQuery, parameters).FirstOrDefault();

            if (entities != null)
            {
                if (!string.IsNullOrEmpty(entities.ProgramsJson))
                {
                    entities.Programs = JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(entities.ProgramsJson); ;
                }
                if (!string.IsNullOrEmpty(entities.SkillsJson))
                {
                    entities.Skills = JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(entities.SkillsJson); ;
                }
                if (!string.IsNullOrEmpty(entities.TeamsJson))
                {
                    entities.Teams = JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(entities.TeamsJson); ;
                }
                var ioHelper = AppHelpers.getIoHelper();
                if (entities.Programs != null && entities.Programs.Count > 0)
                {
                    foreach (var program in entities.Programs)
                    {
                        string imageUrl = Convert.ToString(program["programImage"]);
                        if (!string.IsNullOrEmpty(imageUrl))
                        {
                            program["programImage"] = ioHelper.getAbsoluteUrl(imageUrl, false);
                        }
                    }
                }
                if (entities.Skills != null && entities.Skills.Count > 0)
                {
                    foreach (var skill in entities.Skills)
                    {
                        string imageUrl = Convert.ToString(skill["skillImage"]);
                        if (!string.IsNullOrEmpty(imageUrl))
                        {
                            skill["skillImage"] = ioHelper.getAbsoluteUrl(imageUrl, false);
                        }
                    }
                }
                if (entities.Teams != null && entities.Teams.Count > 0)
                {
                    foreach (var team in entities.Teams)
                    {
                        string imageUrl = Convert.ToString(team["teamImage"]);
                        if (!string.IsNullOrEmpty(imageUrl))
                        {
                            team["teamImage"] = ioHelper.getAbsoluteUrl(imageUrl, false);
                        }
                    }
                }
            }

            return entities;
        }

        [HttpPost, Route("api/buzz/getApplicableFiltersForBuzz")]
        public BuzzPostApplicableFilter getApplicableFiltersForBuzz(BuzzPostsFetchRequest buzzPostsFetchRequest)
        {
            if (!buzzPostsFetchRequest.contextIds.Any() && buzzPostsFetchRequest.contextId != 0)
            {
                buzzPostsFetchRequest.contextIds = new List<int> { buzzPostsFetchRequest.contextId };

            }
            return DBEntityHelper.getApplicableFiltersForBuzz(getDBConnectionToUseForHomePageData(), userId, buzzPostsFetchRequest.programId, buzzPostsFetchRequest.contextIds, buzzPostsFetchRequest.shareType,
               buzzPostsFetchRequest.buzzType, buzzPostsFetchRequest.isDraftIncluded);
        }

        [HttpGet, Route("api/buzz/getSharableLinkForBuzz/{buzzId}")]
        public string getSharableLinkForBuzz(int buzzId)
        {
            return DBModuleEntityHelper.getSharableLinkForBuzz(Db, buzzId);
        }
    }
}
