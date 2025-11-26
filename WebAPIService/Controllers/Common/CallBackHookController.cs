using System.Net;
using System.Web.Http;
using DisprzCommonLibrary.Models.Enums;
using DocumentManagerService.Classes.Model;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.Controllers.Common
{
    [System.Web.Mvc.AllowAnonymous]
    public class CallBackHookController : ApiController
    {
        [HttpPost, Route("api/callbackhook/updateConversionStatus")]
        public void updateConversionStatus(FileResponse request)
        {
            using (var clientDb = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                int userId = (request.contextType == ContextTypes.ASSIGNMENT_QUESTION_RESPONSE || request.contextType == ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK) ? request.uploadedBy : 0;
                FileOperationsContext context = FileOperationsContext.getContext(request.contextId, request.contextType, clientDb, userId, request.uploadedFor);
                if (context == null)
                {
                    throw new HttpResponseException(HttpStatusCode.NotAcceptable);
                }
                context.updateMetaInformation(clientDb,request);
                clientDb.SaveChanges();
                //AppHelpers.getIoHelper().deleteQueue(request.conversionToken); moving delete queue on getstatus method
            }
        }

        [HttpPost, Route("api/callbackhook/updateMediaStreamingStatus")]
        public void updateMediaStreamingStatus(MediaInfo request)
        {
            LogHelper.logInfo("Media Converted",request);
            using (var clientDb = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                FileOperationsContext context = FileOperationsContext.getContext(request.contextId,(ContextTypes)request.contextType,clientDb,0,0);
                context.updateMediaServicesUrl(clientDb,request.contextId,request.mediaIdentifier);
            }
        }

    }
}