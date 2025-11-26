using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface IProgramControllerTest
    {
        [Post("/api/program/saveProgram")]
        Task<ApiResponse<int>> CreateProgram(ProgramEntity programEntity);

        [Get("/api/program/deleteEmptyProgram/{programId}")]
        Task<ApiResponse<bool>> DeleteProgram(int programId);


    }
}
