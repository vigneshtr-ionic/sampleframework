using Amazon.SimpleEmail.Model;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http;

namespace WebApiService.AppClasses.Helpers
{
    public static class ApiHelper
    {
        public static T makeAPIGetCall<T>(string apiUrl, Dictionary<string, string> headers)
        {
            try
            {
                using (HttpClient client = new HttpClient())
                {
                    client.DefaultRequestHeaders.Clear();

                    foreach (KeyValuePair<string, string> header in headers)
                    {
                        client.DefaultRequestHeaders.Add(header.Key, header.Value);
                    }

                    using (HttpResponseMessage response = client.GetAsync(apiUrl).Result)
                    {
                        if (response.IsSuccessStatusCode)
                        {
                            response.EnsureSuccessStatusCode();
                            using (HttpContent content = response.Content)
                            {
                                T result = content.ReadAsAsync<T>().Result;
                                return result;
                            }
                        }
                        else
                        {
                            throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                            {
                                Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                            });
                        }
                   
                    }

                }
            }
            catch (WebException webEx)
            { 
                LogHelper.logError($"WebException in makeAPIGetCall", webEx, new { apiUrl = apiUrl, header = headers });
                throw webEx;
            }
            catch (Exception ex)
            { 
                LogHelper.logError($"Exception in makeAPIGetCall", ex, new { apiUrl = apiUrl, header = headers }); 
                throw ex;
            } 
        }

        public static T makeAPIGetCall<T>(string apiUrl, Dictionary<string, string> headers, HttpClient client)
        {
            try
            {
                var req = new HttpRequestMessage(HttpMethod.Get, new Uri(apiUrl));
                foreach (KeyValuePair<string, string> header in headers)
                {
                    req.Headers.Add(header.Key, header.Value);
                }

                using (HttpResponseMessage response = client.SendAsync(req).Result)
                {
                    if (response.IsSuccessStatusCode)
                    {
                        response.EnsureSuccessStatusCode();
                        using (HttpContent content = response.Content)
                        {
                            T result = content.ReadAsAsync<T>().Result;
                            return result;
                        }
                    }
                    else
                    {
                        throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                        {
                            Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                        });
                    }
                }
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIGetCall with httpclient parameter", webEx, new { apiUrl = apiUrl, header = headers });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIGetCall with httpclient parameter", ex, new { apiUrl = apiUrl, header = headers });
                throw ex;
            }
        }

        public static T1 makeAPIPostCall<T1, T2>(string apiUrl, Dictionary<string, string> headers, T2 param)
        {
            try
            {
                using (HttpClient client = new HttpClient())
                {
                    client.DefaultRequestHeaders.Clear();

                    foreach (KeyValuePair<string, string> header in headers)
                    {
                        client.DefaultRequestHeaders.Add(header.Key, header.Value);
                    }

                    string postBody = JsonConvert.SerializeObject(param);
                    using (HttpResponseMessage response = client.PostAsync(apiUrl, new StringContent(postBody, Encoding.UTF8, "application/json")).Result)
                    {
                        if (response.IsSuccessStatusCode)
                        {
                            response.EnsureSuccessStatusCode();
                            using (HttpContent content = response.Content)
                            {
                                T1 result = content.ReadAsAsync<T1>().Result;
                                return result;
                            }
                        }
                        else
                        {
                            throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                            {
                                Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                            });
                        }
                     
                    }

                }
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIPostCall", webEx, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIPostCall", ex, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw ex;
            }
        }

        public static T1 makeAPIPostCall<T1, T2>(string apiUrl, Dictionary<string, string> headers, T2 param, HttpClient client)
        {
            try
            {
                var req = new HttpRequestMessage(HttpMethod.Post, new Uri(apiUrl));
                foreach (KeyValuePair<string, string> header in headers)
                {
                    req.Headers.Add(header.Key, header.Value);
                }

                string postBody = JsonConvert.SerializeObject(param);
                req.Content = new StringContent(postBody, Encoding.UTF8, "application/json");
                using (HttpResponseMessage response = client.SendAsync(req).Result)
                {
                    if (response.IsSuccessStatusCode)
                    { 
                        response.EnsureSuccessStatusCode();
                        using (HttpContent content = response.Content)
                        {
                            T1 result = content.ReadAsAsync<T1>().Result;
                            return result;
                        }
                    }
                    else
                    {
                        throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                        {
                            Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                        });
                    }
                }
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIPostCall  with httpclient parameter", webEx, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIPostCall with httpclient parameter", ex, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw ex;
            }

        }

        public static T1 makeAPIDeleteCall<T1, T2>(string apiUrl, Dictionary<string, string> headers, T2 param)
        {
            try
            {
                using (HttpClient client = new HttpClient())
                {
                    var req = new HttpRequestMessage(HttpMethod.Delete, new Uri(apiUrl));
                    foreach (KeyValuePair<string, string> header in headers)
                    {
                        req.Headers.Add(header.Key, header.Value);
                    }

                    string postBody = JsonConvert.SerializeObject(param);
                    req.Content = new StringContent(postBody, Encoding.UTF8, "application/json");
                    using (HttpResponseMessage response = client.SendAsync(req).Result)
                    {
                        if (response.IsSuccessStatusCode)
                        { 
                            response.EnsureSuccessStatusCode();
                            using (HttpContent content = response.Content)
                            {
                                T1 result = content.ReadAsAsync<T1>().Result;
                                return result;
                            }
                        }
                        else
                        {
                            throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                            {
                                Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                            });
                        }
                    }
                }                
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIDeleteCall  with httpclient parameter", webEx, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIDeleteCall with httpclient parameter", ex, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw ex;
            }

        }
        public static T makeAPIDeleteCall<T>(string apiUrl, Dictionary<string, string> headers)
        {
            try
            {
                using (HttpClient client = new HttpClient())
                {
                    var req = new HttpRequestMessage(HttpMethod.Delete, new Uri(apiUrl));
                    foreach (KeyValuePair<string, string> header in headers)
                    {
                        req.Headers.Add(header.Key, header.Value);
                    }

                    using (HttpResponseMessage response = client.SendAsync(req).Result)
                    {
                        if (response.IsSuccessStatusCode)
                        { 
                            response.EnsureSuccessStatusCode();
                            using (HttpContent content = response.Content)
                            {
                                T result = content.ReadAsAsync<T>().Result;
                                return result;
                            }
                        }
                        else
                        {
                            throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                            {
                                Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                            });
                        }
                    }
                }
                    
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIDeleteCall with httpclient parameter", webEx, new { apiUrl = apiUrl, header = headers });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIDeleteCall with httpclient parameter", ex, new { apiUrl = apiUrl, header = headers });
                throw ex;
            }
        }

        public static T1 makeAPIPutCall<T1, T2>(string apiUrl, Dictionary<string, string> headers, T2 param, HttpClient client)
        {
            try
            {
                var req = new HttpRequestMessage(HttpMethod.Put, new Uri(apiUrl));
                foreach (KeyValuePair<string, string> header in headers)
                {
                    req.Headers.Add(header.Key, header.Value);
                }

                string postBody = JsonConvert.SerializeObject(param);
                req.Content = new StringContent(postBody, Encoding.UTF8, "application/json");
                using (HttpResponseMessage response = client.SendAsync(req).Result)
                {
                    if (response.IsSuccessStatusCode)
                    { 
                        response.EnsureSuccessStatusCode();
                        using (HttpContent content = response.Content)
                        {
                            T1 result = content.ReadAsAsync<T1>().Result;
                            return result;
                        }
                    }
                    else
                    {
                        throw new HttpResponseException(new HttpResponseMessage((response.StatusCode))
                        {
                            Content = new StringContent(JsonConvert.SerializeObject(new { message = response.Content }))
                        });
                    }
                }
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"WebException in makeAPIPutCall  with httpclient parameter", webEx, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw webEx;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Exception in makeAPIPutCall with httpclient parameter", ex, new { apiUrl = apiUrl, header = headers, parameters = param });
                throw ex;
            }

        }
    }
}