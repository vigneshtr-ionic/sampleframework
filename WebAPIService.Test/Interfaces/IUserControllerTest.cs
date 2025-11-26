using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;

namespace WebAPIService.Test.Interfaces
{
    public interface IUserControllerTest
    {
        [Post("/api/user/searchUsers")]
        Task<ApiResponse<UserSearchResult>> SearchUsers(UserSearchRequest searchRequest);
        [Post("/api/user/triggerUnusedEmailForUsers")]
        Task<ApiResponse<bool>> triggerUnusedEmailForUsers([Body] TriggerEmailForUnusedAccountsDTO triggerEmailForUnusedAccountsDTO);
        [Post("/api/user/parseUserImport")]
        Task<ApiResponse<HttpResponseMessage>> parseUserImport([Body] MultipartFormDataContent content, bool isUpdateSpecificFields = false);
        [Post("/api/user/updateUserStatusForUsers")]
        Task<ApiResponse<HttpResponseMessage>> updateUserStatusForUsers([Body] UserStatusUpdateRequest userStatusUpdateRequest);
    }
}
