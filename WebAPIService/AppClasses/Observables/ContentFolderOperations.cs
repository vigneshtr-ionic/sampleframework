using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.Observables
{
    /// <summary>
    /// Content folders related event publishing methods
    /// </summary>
    public class ContentFolderOperations : IContentFolderEvents
    {
        /// <summary>
        /// Publishes events to event grid related to content folder
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="eventType"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        public void PublishContentFolderEvent(string dbPointer, string eventType, int contentFolderId)
        {
            try
            {
                object contentFolderData = new { contentGroupId = contentFolderId };

                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", eventType, null, contentFolderData, new MessageContext(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.WEB_UI));
                DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing event via event core framework ", e);
            }
        }

        /// <summary>
        /// Triggers event when a content folder is created
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        public void OnContentFolderCreate(string dbPointer, int contentFolderId)
        {
            try 
            { 
                PublishContentFolderEvent(dbPointer, "com.skilltronapi.contentfolder.create", contentFolderId);
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ContentFolderOperations.OnContentFolderCreate",ex,new { contentFolderId },dbPointer);
            }
        }

        /// <summary>
        /// Triggers event when a content folder is deleted
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        public void OnContentFolderDelete(string dbPointer, int contentFolderId)
        {
            try { 
            PublishContentFolderEvent(dbPointer, "com.skilltronapi.contentfolder.delete", contentFolderId);
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in ContentFolderOperations.OnContentFolderDelete", ex, new { contentFolderId }, dbPointer);
            }
        }

        /// <summary>
        /// Triggers event when a content folder is updated
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <param name="contentFolderId"></param>
        /// <returns></returns>
        public void OnContentFolderUpdate(string dbPointer, int contentFolderId)
        {
            try
            {
                PublishContentFolderEvent(dbPointer, "com.skilltronapi.contentfolder.update", contentFolderId);
            }
            
            catch (Exception ex)
            {
                LogHelper.logError("exception in ContentFolderOperations.OnContentFolderUpdate",ex,new { contentFolderId},dbPointer);
            }
        }
    }
}