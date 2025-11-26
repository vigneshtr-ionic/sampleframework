using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using Dapper;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Common;

namespace WebApiService.DbModels
{
    #region Activities
    public partial class Activities : FileOperationsContext
    {
        public override void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {
            var dbPointer = Db.Database.Connection.Database.Replace("Skilltron_", ""); // there is no way to pass the dbPointer here. so 
            List<Activities> activities = new List<Activities> { this };
            DBEntityHelper.deleteActivities(Db, activities, null, dbPointer, false); // TODO: AccessTokenString has to be passed  instead of null
            this.Activity_Meta_Information = "";
            this.Activity_Volume = 0;
            this.Is_Valid = false; // activity becomes invalid when cleared
            Db.SaveChanges();
        }

        public override int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId, string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            Document_Activity_Details documentDetails = Db.Document_Activity_Details.Create();
            documentDetails.Activity_Id = contextId;
            documentDetails.Created_By = userId;
            documentDetails.File_Extn = extn;
            documentDetails.Original_File_Url = url;
            documentDetails.Updated_On = DateTime.UtcNow;
            documentDetails.Is_Downloadable = false; // Default downloadable flag is false
            Db.Document_Activity_Details.Add(documentDetails);
            return 0;
        }
        public override void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {
            this.Activity_Meta_Information = JsonConvert.SerializeObject(metaInfo);
        }

        public override List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            var response = JsonConvert.DeserializeObject<FileResponse>(this.Activity_Meta_Information);
            return response != null && response.convertedPagesInfo != null ? response.convertedPagesInfo : null;
        }


        public override void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {
            Document_Activity_Pages page = Db.Document_Activity_Pages.Create();
            page.Activity_Id = contextId;
            page.Page_Preview_Url = fileUrl;
            page.Page_Url = fileUrl;
            page.Preview_Size = size;
            page.Page_Size = size;
            page.Updated_On = DateTime.UtcNow;
            Db.Document_Activity_Pages.Add(page);
            this.Is_Valid = true; // Consider activity as valid at this point
        }

        public override void updateMediaServicesUrl(Skilltron_ClientConnection Db, int contentId, string assetIdentifier)
        {
            var documentPage = Db.Document_Activity_Pages.FirstOrDefault(p => p.Activity_Id == contentId);
            if (documentPage != null)
            {
                documentPage.Page_Url = assetIdentifier;
                Db.SaveChanges();
            }
        }
    }
    #endregion

    #region Buzz
    public partial class BuzzPosts : FileOperationsContext
    {
        public override void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {
            if (attachmentId > 0)
            {
                BuzzPost_Attachments attachment =
                    this.BuzzPost_Attachments.FirstOrDefault(attach => attach.Attachment_Id == attachmentId);
                //remove the attachment files
                if (attachment != null)
                {
                    string attachmentUrl = attachment.Orginal_File_Url;
                    if (!String.IsNullOrEmpty(attachmentUrl)) // This should not happen, but checking for safety
                    {
                        AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachmentUrl, true);
                    }
                    attachment.Orginal_File_Url = "";
                    attachment.Attachment_MetaData = "";
                    attachment.File_Extn = "";
                    attachment.Updated_On = DateTime.UtcNow;
                    // TODO: What about deleting each file under attachment.BuzzPost_Attachment_Pages?
                    Db.BuzzPost_Attachment_Pages.RemoveRange(attachment.BuzzPost_Attachment_Pages.ToList());
                    Db.SaveChanges();
                }

            }
        }

        public override int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId,
            string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            if (attachmentId == 0)
            {
                BuzzPost_Attachments attachment = Db.BuzzPost_Attachments.Create();
                attachment.Attachment_MetaData = "";
                attachment.File_Extn = extn;
                attachment.Orginal_File_Url = url;
                attachment.Updated_On = DateTime.UtcNow;
                attachment.BuzzPost_Id = contextId;
                Db.BuzzPost_Attachments.Add(attachment);
                Db.SaveChanges();
                attachmentId = attachment.Attachment_Id;
            }
            return attachmentId;
        }
        public override void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {
            /*var attachment = Db.BuzzPost_Attachments.Find(metaInfo.attachmentId);
            if (attachment != null)
            {
                attachment.Attachment_MetaData = JsonConvert.SerializeObject(metaInfo);
            }*/
            if (metaInfo.convertedPagesInfo != null)
            {
                int pageSequence = 1;
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var page in metaInfo.convertedPagesInfo)
                {
                    var attachmentPage = Db.BuzzPost_Attachment_Pages.Create();
                    attachmentPage.Attachment_Id = metaInfo.attachmentId;
                    attachmentPage.BuzzPost_Id = metaInfo.contextId;
                    attachmentPage.Page_Sequence = pageSequence;
                    attachmentPage.Page_Url = ioHelper.getRelativeUrl(page.pageUrl, true);
                    attachmentPage.Page_Size = JsonConvert.SerializeObject(page.pageSize);
                    attachmentPage.Updated_On = DateTime.UtcNow;
                    Db.BuzzPost_Attachment_Pages.Add(attachmentPage);
                    pageSequence++;
                }
            }
        }

        public override List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            var attachments = Db.BuzzPost_Attachment_Pages.Where(s => s.BuzzPost_Id == this.BuzzPost_Id).ToList();
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            foreach (var attachment in attachments)
            {
                var pageSize = JsonConvert.DeserializeObject<PageSize>(attachment.Page_Size);
                var pageInfo = new ConvertedPageInfo();
                pageInfo.pageUrl = attachment.Page_Url;
                pageInfo.pageSize = pageSize;
                convertedPagesInfo.Add(pageInfo);
            }
            return convertedPagesInfo;
        }

        public override void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {
            var attachmentPage = Db.BuzzPost_Attachment_Pages.Create();
            attachmentPage.Attachment_Id = attachmentId;
            attachmentPage.BuzzPost_Id = contextId;
            attachmentPage.Page_Sequence = 1;
            attachmentPage.Page_Url = fileUrl;
            attachmentPage.Page_Size = size;
            attachmentPage.Updated_On = DateTime.UtcNow;
            Db.BuzzPost_Attachment_Pages.Add(attachmentPage);
        }
    }
    #endregion


    #region Assignment_Questions
    public partial class Question_Collection : FileOperationsContext
    {

        public override void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {
            if (attachmentId > 0)
            {
                File_Attachments attachment =
                    Db.File_Attachments.FirstOrDefault(attach => attach.Attachment_Id == attachmentId);
                //remove the attachment files
                if (attachment != null)
                {
                    string attachmentUrl = attachment.Orginal_File_Url;
                    if (!String.IsNullOrEmpty(attachmentUrl)) // This should not happen, but checking for safety
                    {
                        AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachmentUrl, true);
                    }
                    attachment.Orginal_File_Url = "";
                    attachment.Attachment_MetaData = "";
                    attachment.File_Extn = "";
                    attachment.Updated_On = DateTime.UtcNow;
                    // TODO: What about deleting each file under attachment.BuzzPost_Attachment_Pages?
                    Db.File_Attachment_Pages.RemoveRange(attachment.File_Attachment_Pages.ToList());
                    Db.SaveChanges();
                }

            }
        }

        public override int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId,
            string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            if (attachmentId == 0)
            {
                File_Attachments attachment = Db.File_Attachments.Create();
                attachment.Attachment_MetaData = "";
                attachment.File_Extn = extn;
                attachment.Orginal_File_Url = url;
                attachment.Updated_On = DateTime.UtcNow;
                attachment.Attachment_Context_Id = contextId;
                attachment.Attachment_Context_Type = (int)ContextTypes.ASSIGNMENT_QUESTION;
                attachment.Uploaded_By = userId;
                Db.File_Attachments.Add(attachment);
                Db.SaveChanges();
                attachmentId = attachment.Attachment_Id;
            }
            return attachmentId;
        }
        public override void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {
            /*var attachment = Db.BuzzPost_Attachments.Find(metaInfo.attachmentId);
            if (attachment != null)
            {
                attachment.Attachment_MetaData = JsonConvert.SerializeObject(metaInfo);
            }*/
            if (metaInfo.convertedPagesInfo != null)
            {
                int pageSequence = 1;
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var page in metaInfo.convertedPagesInfo)
                {
                    var attachmentPage = Db.File_Attachment_Pages.Create();
                    attachmentPage.Attachment_Id = metaInfo.attachmentId;
                    attachmentPage.Page_Sequence = pageSequence;
                    attachmentPage.Page_Url = ioHelper.getRelativeUrl(page.pageUrl, true);
                    attachmentPage.Page_Size = JsonConvert.SerializeObject(page.pageSize);
                    attachmentPage.Updated_On = DateTime.UtcNow;
                    Db.File_Attachment_Pages.Add(attachmentPage);
                    pageSequence++;
                }
            }
        }

        public override List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            var attachments = (from attachmentPages in Db.File_Attachment_Pages
                               where attachmentPages.File_Attachments.Attachment_Context_Id == this.Question_Id
                               && attachmentPages.File_Attachments.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION
                               select attachmentPages).ToList();
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            foreach (var attachment in attachments)
            {
                var pageSize = JsonConvert.DeserializeObject<PageSize>(attachment.Page_Size);
                var pageInfo = new ConvertedPageInfo();
                pageInfo.pageUrl = attachment.Page_Url;
                pageInfo.pageSize = pageSize;
                convertedPagesInfo.Add(pageInfo);
            }
            return convertedPagesInfo;
        }

        public override void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {
            var attachmentPage = Db.File_Attachment_Pages.Create();
            attachmentPage.Attachment_Id = attachmentId;
            attachmentPage.Page_Sequence = 1;
            attachmentPage.Page_Url = fileUrl;
            attachmentPage.Page_Size = size;
            attachmentPage.Updated_On = DateTime.UtcNow;
            Db.File_Attachment_Pages.Add(attachmentPage);
        }
    }
    #endregion

    #region Assignment_Attachments
    public partial class Assignments : FileOperationsContext
    {

        public override void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {
            if (attachmentId > 0)
            {
                File_Attachments attachment =
                    Db.File_Attachments.FirstOrDefault(attach => attach.Attachment_Id == attachmentId);
                //remove the attachment files
                if (attachment != null)
                {
                    string attachmentUrl = attachment.Orginal_File_Url;
                    if (!String.IsNullOrEmpty(attachmentUrl)) // This should not happen, but checking for safety
                    {
                        AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachmentUrl, true);
                    }
                    attachment.Orginal_File_Url = "";
                    attachment.Attachment_MetaData = "";
                    attachment.File_Extn = "";
                    attachment.Updated_On = DateTime.UtcNow;
                    // TODO: What about deleting each file under attachment.BuzzPost_Attachment_Pages?
                    Db.File_Attachment_Pages.RemoveRange(attachment.File_Attachment_Pages.ToList());
                    Db.SaveChanges();
                }

            }
        }

        public override int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId,
            string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            if (attachmentId == 0)
            {
                File_Attachments attachment = Db.File_Attachments.Create();
                attachment.Attachment_MetaData = "";
                attachment.File_Extn = extn;
                attachment.Orginal_File_Url = url;
                attachment.Updated_On = DateTime.UtcNow;
                attachment.Attachment_Context_Id = contextId;
                attachment.Attachment_Context_Type = (int)ContextTypes.ASSIGNMENT_ATTACHMENT;
                attachment.Uploaded_By = userId;
                Db.File_Attachments.Add(attachment);
                Db.SaveChanges();
                attachmentId = attachment.Attachment_Id;
            }
            return attachmentId;
        }
        public override void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {
            /*var attachment = Db.BuzzPost_Attachments.Find(metaInfo.attachmentId);
            if (attachment != null)
            {
                attachment.Attachment_MetaData = JsonConvert.SerializeObject(metaInfo);
            }*/
            if (metaInfo.convertedPagesInfo != null)
            {
                int pageSequence = 1;
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var page in metaInfo.convertedPagesInfo)
                {
                    var attachmentPage = Db.File_Attachment_Pages.Create();
                    attachmentPage.Attachment_Id = metaInfo.attachmentId;
                    attachmentPage.Page_Sequence = pageSequence;
                    attachmentPage.Page_Url = ioHelper.getRelativeUrl(page.pageUrl, true);
                    attachmentPage.Page_Size = JsonConvert.SerializeObject(page.pageSize);
                    attachmentPage.Updated_On = DateTime.UtcNow;
                    Db.File_Attachment_Pages.Add(attachmentPage);
                    pageSequence++;
                }
            }
        }

        public override List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            var attachments = (from attachmentPages in Db.File_Attachment_Pages
                               where attachmentPages.File_Attachments.Attachment_Context_Id == this.Assignment_Id
                               && attachmentPages.File_Attachments.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_ATTACHMENT
                               select attachmentPages).ToList();
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            foreach (var attachment in attachments)
            {
                var pageSize = JsonConvert.DeserializeObject<PageSize>(attachment.Page_Size);
                var pageInfo = new ConvertedPageInfo();
                pageInfo.pageUrl = attachment.Page_Url;
                pageInfo.pageSize = pageSize;
                convertedPagesInfo.Add(pageInfo);
            }
            return convertedPagesInfo;
        }

        public override void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {
            var attachmentPage = Db.File_Attachment_Pages.Create();
            attachmentPage.Attachment_Id = attachmentId;
            attachmentPage.Page_Sequence = 1;
            attachmentPage.Page_Url = fileUrl;
            attachmentPage.Page_Size = size;
            attachmentPage.Updated_On = DateTime.UtcNow;
            Db.File_Attachment_Pages.Add(attachmentPage);
        }
    }
    #endregion


    #region Assignment_Reponses
    public partial class Question_User_Responses : FileOperationsContext
    {

        public override void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {
            if (attachmentId > 0)
            {
                File_Attachments attachment =
                    Db.File_Attachments.FirstOrDefault(attach => attach.Attachment_Id == attachmentId);
                //remove the attachment files
                if (attachment != null)
                {
                    string attachmentUrl = attachment.Orginal_File_Url;
                    if (!String.IsNullOrEmpty(attachmentUrl)) // This should not happen, but checking for safety
                    {
                        AppHelpers.getIoHelper().moveFilestoDeletedStorage(attachmentUrl, true);
                    }
                    attachment.Orginal_File_Url = "";
                    attachment.Attachment_MetaData = "";
                    attachment.File_Extn = "";
                    attachment.Updated_On = DateTime.UtcNow;
                    // TODO: What about deleting each file under attachment.BuzzPost_Attachment_Pages?
                    Db.File_Attachment_Pages.RemoveRange(attachment.File_Attachment_Pages.ToList());
                    Db.SaveChanges();
                }

            }
        }

        public override int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId,
            string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            if (attachmentId == 0)
            {
                File_Attachments attachment = Db.File_Attachments.Create();
                attachment.Attachment_MetaData = "";
                attachment.File_Extn = extn;
                attachment.Orginal_File_Url = url;
                attachment.Updated_On = DateTime.UtcNow;
                attachment.Attachment_Context_Id = contextId;
                attachment.Attachment_Context_Type = uploadedFor > 0 ? (int)ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK : (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE;
                attachment.Uploaded_By = userId;
                attachment.Uploaded_For = uploadedFor;
                attachment.Is_Downloadable = true;
                Db.File_Attachments.Add(attachment);
                Db.SaveChanges();
                attachmentId = attachment.Attachment_Id;
            }
            return attachmentId;
        }
        public override void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {
            /*var attachment = Db.BuzzPost_Attachments.Find(metaInfo.attachmentId);
            if (attachment != null)
            {
                attachment.Attachment_MetaData = JsonConvert.SerializeObject(metaInfo);
            }*/
            if (metaInfo.convertedPagesInfo != null)
            {
                int pageSequence = 1;
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var page in metaInfo.convertedPagesInfo)
                {
                    var attachmentPage = Db.File_Attachment_Pages.Create();
                    attachmentPage.Attachment_Id = metaInfo.attachmentId;
                    attachmentPage.Page_Sequence = pageSequence;
                    attachmentPage.Page_Url = ioHelper.getRelativeUrl(page.pageUrl, true);
                    attachmentPage.Page_Size = JsonConvert.SerializeObject(page.pageSize);
                    attachmentPage.Updated_On = DateTime.UtcNow;
                    Db.File_Attachment_Pages.Add(attachmentPage);
                    pageSequence++;
                }
            }
        }

        public override List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            var attachments = (from attachmentPages in Db.File_Attachment_Pages
                               where attachmentPages.File_Attachments.Attachment_Context_Id == this.Question_Id
                               && (
                                  attachmentPages.File_Attachments.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE
                                  || attachmentPages.File_Attachments.Attachment_Context_Type == (int)ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK
                               )
                               select attachmentPages).ToList();
            var convertedPagesInfo = new List<ConvertedPageInfo>();
            foreach (var attachment in attachments)
            {
                var pageSize = JsonConvert.DeserializeObject<PageSize>(attachment.Page_Size);
                var pageInfo = new ConvertedPageInfo();
                pageInfo.pageUrl = attachment.Page_Url;
                pageInfo.pageSize = pageSize;
                convertedPagesInfo.Add(pageInfo);
            }
            return convertedPagesInfo;
        }

        public override void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {
            var attachmentPage = Db.File_Attachment_Pages.Create();
            attachmentPage.Attachment_Id = attachmentId;
            attachmentPage.Page_Sequence = 1;
            attachmentPage.Page_Url = fileUrl;
            attachmentPage.Page_Size = size;
            attachmentPage.Updated_On = DateTime.UtcNow;
            Db.File_Attachment_Pages.Add(attachmentPage);
        }
    }
    #endregion

}