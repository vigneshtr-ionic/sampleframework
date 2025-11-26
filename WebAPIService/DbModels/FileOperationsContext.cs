using DisprzCommonLibrary.Models.Enums;
using System.Collections.Generic;
using System.Linq;
using WebApiService.DTOs.Common;

namespace WebApiService.DbModels
{
    public class FileOperationsContext
    {
        //This class will have extention methods to support file upload acvities. 
        public static FileOperationsContext getContext(int contextId, ContextTypes contextType,
            Skilltron_ClientConnection db, int userId, int learnerId)
        {
            FileOperationsContext context;
            if (contextType == ContextTypes.ACTIVITY)
            {
                context = db.Activities.Find(contextId);
            }
            else if (contextType == ContextTypes.BUZZ)
            {
                context = db.BuzzPosts.Find(contextId);
            }
            else if (contextType == ContextTypes.ASSIGNMENT_QUESTION)
            {
                context = db.Question_Collection.Find(contextId);
            }
            else if (contextType == ContextTypes.ASSIGNMENT_ATTACHMENT)
            {
                context = db.Assignments.Find(contextId);
            }
            else if (contextType == ContextTypes.ASSIGNMENT_QUESTION_RESPONSE)
            {
                context = db.Question_User_Responses.FirstOrDefault(a => a.User_Id == userId && a.Question_Id == contextId);
            }
            else if (contextType == ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK)
            {
                context = db.Question_User_Responses.FirstOrDefault(a => a.Question_Id == contextId && a.User_Id == learnerId);
            }
            else
            {
                context = null;
            }
            return context;
        }

        public virtual void clearEarlierActivities(Skilltron_ClientConnection Db, int attachmentId)
        {

        }

        public virtual int insertOriginalFileDetails(Skilltron_ClientConnection Db, int contextId, int userId, string extn, string url, int attachmentId, int? uploadedFor = null)
        {
            return 0;
        }

        public virtual void updateMetaInformation(Skilltron_ClientConnection Db, FileResponse metaInfo)
        {

        }

        public virtual List<ConvertedPageInfo> getConvertedPages(Skilltron_ClientConnection Db)
        {
            return null;
        }

        public virtual void createDocumentPage(Skilltron_ClientConnection Db, int contextId, string fileUrl, string size, int attachmentId)
        {

        }

        public virtual void updateMediaServicesUrl(Skilltron_ClientConnection Db, int contentId, string assetIdentifier)
        {

        }
    }
}