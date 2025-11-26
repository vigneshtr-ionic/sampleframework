using DisprzLibrary;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Web;
using WebApiService.DTOs.Cosmos;

namespace WebApiService.AppClasses.Helpers
{
    public static class CosmosHelper
    {
        private static string cosmosGetUrl = "https://cosmoshelperfunctionapp.azurewebsites.net/api/GetDocuments?code=AlnTrdCtOA3FbdjSaQ2rBV0OFVOs4rklQdhfYYcxemH5r9Op7GCGbA==";
        private static string cosmosInsertUrl = "https://cosmoshelperfunctionapp.azurewebsites.net/api/InsertDocument?code=LizqFhJHqdSJm6G41DNzd7u8lIz5saqdktbAmvaAIPBvQJgArRPXpA==";
        private static string cosmosDeleteUrl = "https://cosmoshelperfunctionapp.azurewebsites.net/api/DeleteDocuments?code=IC7tFRHsRUxaUaD6BPSeDsZcazpH7zXq9If9edRU/tLgHQOttHO43Q==";
        private static string cosmosUpdateSingleDocumentUrl = "https://cosmoshelperfunctionapp.azurewebsites.net/api/UpdateDocument?code=LchijTiLVNbNN9cnGxUaKr6TvW5yVy7LuibfgP2cDf0ODUUVaVCThg==";
        public static CosmosGetResponse<T> Get<T>(CosmosQueryParameters parameters,string continuationToken = "")
        {
            using (HttpClient client = new HttpClient())
            {
                double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
                string token = JwtHelper.GenerateToken(timespan.ToString());

                parameters.data["timestamp"] = timespan;
                client.DefaultRequestHeaders.Clear();

                client.DefaultRequestHeaders.Add("function-token", token);
                if (!string.IsNullOrEmpty(continuationToken))
                {
                    client.DefaultRequestHeaders.Add("continuation-token", continuationToken);
                }

                string postBody = JsonConvert.SerializeObject(parameters);

                using (HttpResponseMessage response = client.PostAsync(cosmosGetUrl, new StringContent(postBody, Encoding.UTF8, "application/json")).Result)
                {
                    response.EnsureSuccessStatusCode();
                    using (HttpContent content = response.Content)
                    {
                        CosmosGetResponse<T> result = content.ReadAsAsync<CosmosGetResponse<T>>().Result;
                        IEnumerable<string> continuationTokenHeader;
                        response.Headers.TryGetValues("continuation-token", out continuationTokenHeader);
                        if (continuationTokenHeader != null)
                        {
                            result.continuationToken = continuationTokenHeader.FirstOrDefault();
                        }
                        return result;
                    }
                }
            }
        }

        public static void Insert(CosmosInsertModel insertModel)
        {
            using (HttpClient client = new HttpClient())
            {
                double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
                string token = JwtHelper.GenerateToken(timespan.ToString());

                insertModel.data["timestamp"] = timespan;
                client.DefaultRequestHeaders.Clear();

                client.DefaultRequestHeaders.Add("function-token", token);

                string postBody = JsonConvert.SerializeObject(insertModel);

                using (HttpResponseMessage response = client.PostAsync(cosmosInsertUrl, new StringContent(postBody, Encoding.UTF8, "application/json")).Result)
                {
                    response.EnsureSuccessStatusCode();
                    using (HttpContent content = response.Content)
                    {
                        string result = content.ReadAsAsync<string>().Result;
                    }
                }
            }
        }
        public static CosmosGetResponse<object> Delete(CosmosQueryParameters parameters, string continuationToken = "")
        {
            using (HttpClient client = new HttpClient())
            {
                double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
                string token = JwtHelper.GenerateToken(timespan.ToString());

                parameters.data["timestamp"] = timespan;
                client.DefaultRequestHeaders.Clear();

                client.DefaultRequestHeaders.Add("function-token", token);
                if (!string.IsNullOrEmpty(continuationToken))
                {
                    client.DefaultRequestHeaders.Add("continuation-token", continuationToken);
                }

                string postBody = JsonConvert.SerializeObject(parameters);

                using (HttpResponseMessage response = client.PostAsync(cosmosDeleteUrl, new StringContent(postBody, Encoding.UTF8, "application/json")).Result)
                {
                    response.EnsureSuccessStatusCode();
                    using (HttpContent content = response.Content)
                    {
                        CosmosGetResponse<object> result = content.ReadAsAsync<CosmosGetResponse<object>>().Result;
                        IEnumerable<string> continuationTokenHeader;
                        response.Headers.TryGetValues("continuation-token", out continuationTokenHeader);
                        if (continuationTokenHeader != null)
                        {
                            result.continuationToken = continuationTokenHeader.FirstOrDefault();
                        }
                        return result;
                    }
                }
            }
        }

        public static void Update(CosmosUpdateModel updateModel)
        {
            using (HttpClient client = new HttpClient())
            {
                double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
                string token = JwtHelper.GenerateToken(timespan.ToString());

                updateModel.data["timestamp"] = timespan;
                client.DefaultRequestHeaders.Clear();

                client.DefaultRequestHeaders.Add("function-token", token);

                string postBody = JsonConvert.SerializeObject(updateModel);

                using (HttpResponseMessage response = client.PostAsync(cosmosUpdateSingleDocumentUrl, new StringContent(postBody, Encoding.UTF8, "application/json")).Result)
                {
                    response.EnsureSuccessStatusCode();
                    using (HttpContent content = response.Content)
                    {
                        string result = content.ReadAsAsync<string>().Result;
                    }
                }
            }
        }
    }
}