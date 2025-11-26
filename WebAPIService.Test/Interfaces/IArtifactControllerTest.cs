using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebAPIService.Test.ArtifactResultModal;

namespace WebAPIService.Test.Interfaces
{
    public interface IArtifactControllerTest
    {
        [Get("/api/artifacts/enrolled")]
        Task<ApiResponse<ArtifactResult>> artifactEnrolled(int skillId = 0, int forUserId = 0);
    }
}
