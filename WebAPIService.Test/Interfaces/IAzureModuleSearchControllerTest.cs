using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface IAzureModuleSearchControllerTest
    {
        [Post("/api/module/nlpsearch")]
        Task<ApiResponse<ModuleSearchAndFacetResult>> NlpSearch([Body]ModuleSearchRequest request);

        [Post("/api/module/index/update")]
        Task<ApiResponse<HttpResponseMessage>> UpdateSearchIndex([Body]List<int> moduleIds);

        [Get("/api/module")]
        Task<ApiResponse<IHttpActionResult>> GetModuleInformation(List<int> moduleIds, bool isForLearner);

    }
}
