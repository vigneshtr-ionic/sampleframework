using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using WebApiService.AppClasses.Constants;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Helpers
{
    public static class SearchHelper
    {
        public static async Task PublishSearchResult(SearchResultEventPayload searchResults, string dbPointer, int userId)
        {
            var eventConfig = AppHelpers.getEventConfig();

            var data = new
            {
                data = searchResults,
                task = "learning_item_search"
            };

            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.learningitem.search", "Publish search results.", data, new MessageContext(
                        dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"].ToLower(), userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while raising event for search results.", e, searchResults, dbPointer);
                throw;
            }
        }

        /// <summary>
        /// Adds or updates the related module document in the index.
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        /// <exception cref="Exception"></exception>
        public static async Task AddOrUpdateModuleToIndexAsync(int moduleId, string dbPointer, string accessTokenString)
        {
            try
            {
                var searchServiceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.SEARCHSERVICEURL, dbPointer);
                var apiUrl = $"{searchServiceUrl}{SearchServiceAPIRoute.BULKINDEX}";
                string payload = JsonConvert.SerializeObject(new List<int> { moduleId });
                await AppHelpers.makeHttpRequestAsync(HttpMethod.Post, apiUrl, accessTokenString, payload);

            }
            catch (Exception ex)
            {
                throw new Exception("An error occurred while adding or updating the module document in the index in searchHelper.", ex);
            }
        }

        /// <summary>
        /// Removes the related module document from the index.
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="dbPointer"></param>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        /// <exception cref="Exception"></exception>
        public static async Task DeleteModuleFromIndexAsync(int moduleId, string dbPointer, string accessTokenString)
        {
            try
            {
                var searchServiceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.SEARCHSERVICEURL, dbPointer);
                var apiUrl = $"{searchServiceUrl}{string.Format(SearchServiceAPIRoute.DELETEINDEX, moduleId)}";
                await AppHelpers.makeHttpRequestAsync(HttpMethod.Delete, apiUrl, accessTokenString);
            }
            catch (Exception ex)
            {
                throw new Exception("An error occurred while deleting the module document from the index in searchHelper.", ex);
            }
        }
    }
}
