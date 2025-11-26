using DeviceDetectorNET;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.Observables
{
    public class ModuleOperations : IModuleEvents
    {
        public static void publishModuleEvent(string dbPointer, string eventType, IEnumerable<int> moduleIds, bool isBulkModulePublish = false)
        {
            try
            {
                object moduleData;
                if (isBulkModulePublish)
                {
                    moduleData = (new { moduleIds = moduleIds });
                }
                else
                {
                    moduleData = (new { moduleId = moduleIds.FirstOrDefault() });
                }
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", eventType, null, moduleData, new MessageContext(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.WEB_UI));
                DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing event via event core framework ", e);
            }
        }

        public void onModuleCreate(string dbPointer, int moduleId)
        {
            try
            {
                publishModuleEvent(dbPointer, "com.skilltronapi.module.create", new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ModuleOpertions.onModuleCreate",ex, new { moduleId }, dbPointer);
            }
        }

        public void onModuleDelete(string dbPointer, int moduleId)
        {
            return;
            //Implementation not needed here
        }

        public void onModuleMove(string dbPointer, int moduleId)
        {
            try
            {
                publishModuleEvent(dbPointer, "com.skilltronapi.module.update", new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ModuleOpertions.onModuleMove", ex, new { moduleId }, dbPointer);
            }
        }

        public void onModuleUpdate(string dbPointer, int moduleId)
        {
            try
            {
                publishModuleEvent(dbPointer, "com.skilltronapi.module.update", new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ModuleOpertions.onModuleUpdate", ex, new { moduleId }, dbPointer);
            }
        }

        public void onBeforeModuleDelete(string dbPointer, int moduleId)
        {
            try { 
            publishModuleEvent(dbPointer, "com.skilltronapi.module.delete", new List<int> { moduleId });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ModuleOpertions.onBeforeModuleDelete", ex, new { moduleId }, dbPointer);
            }
        }

        public void onBeforeModuleBulkDelete(string dbPointer, IEnumerable<int> moduleIds)
        {
            return;
            //Implementation not needed here
        }

        public void onModuleBulkUpdate(string dbPointer, IEnumerable<int> moduleIds)
        {
            try
            {
                publishModuleEvent(dbPointer, "com.skilltronapi.module.bulk.update", moduleIds, true);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ModuleOpertions.onModuleBulkUpdate", ex, new { moduleIds }, dbPointer);
            }
        }
    }
}