using DisprzApiTesting;
using System;
using System.Collections.Generic;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;

namespace WebAPIService.Test.Handlers
{
    public class AuthHeaderHandler<T> : DelegatingHandler
    { 
        int userId = 0;
        DisprzHttpClientHelper<T> httpClient;
        IDictionary<string, string> headers;
        public AuthHeaderHandler(DisprzHttpClientHelper<T> httpClient)
        { 
            this.httpClient = httpClient;
            InnerHandler = new HttpClientHandler();
        }
        public void updateUserId(int userId)
        {
            this.userId = userId;   
        }
        public void AddHeader(Dictionary<string, string> headers)
        {
            this.headers = headers;   
        }
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            request.Headers.Add("Access-Token", this.httpClient.GetAccessTokenForUser(this.userId));
            if(this.headers != null)
            {
                foreach(KeyValuePair<string, string> keyValue in this.headers)
                {
                    request.Headers.Add(keyValue.Key, keyValue.Value);
                }
            }
            
            return await base.SendAsync(request, cancellationToken).ConfigureAwait(false);
        }
    }
}
