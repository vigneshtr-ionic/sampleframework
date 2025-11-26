using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface IClassroomModuleControllerTest
    {
        [Get("/api/classrooms/{moduleId}/batches/names")]
        Task<ApiResponse<List<ModuleBatch>>> getPublishedBatchNames(int moduleId);
    }
}
