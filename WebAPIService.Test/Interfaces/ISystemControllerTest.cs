using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.quiz;

namespace WebAPIService.Test.Interfaces
{
    public interface ISystemControllerTest
    {
        [Get("/api/system/config/{configName}")]
        Task<ApiResponse<dynamic>> getConfig(string configName);
    }
}
