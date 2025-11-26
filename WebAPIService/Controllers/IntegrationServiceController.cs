using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http; 
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.WebHook;

namespace WebApiService.Controllers
{
    public class IntegrationServiceController : ApiController
    { 
        [AccessTokenInspector]
        [HttpPost, Route("api/integrationservice/pushModulesToLearner")]
        public async Task<List<int>> pushModulesToLearner(ModulePublishToLearners request)
        {
            request.assignUserToSkillIfNotMapped = true; // This is added as parameter in zapier in V2.0, once v2.0 published this is not needed.
            return await DBModuleEntityHelper.pushModulesToLearner(request);
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/integrationservice/pushJourneyToLearners")]
        public async Task<bool> pushJourneyToLearners(JourneyAssignmentRequest request)
        {
            if (!request.userIds.Any()) 
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new
                    {
                        error = "No Users sent in Request for assigning Journeys"
                    })),
                    StatusCode = HttpStatusCode.BadRequest
                });
            }

            using (var Db1 = new Skilltron_ClientConnection(request.dbPointer)) 
            {
                var journeyAuthor = (from journey in Db1.Learner_Journeys
                                     join author in Db1.Users on journey.Created_By equals author.User_Id
                                     where journey.Journey_Id == request.journeyId
                                     select new MinimalisticUser {
                                         UserId = author.User_Id,
                                         FirstName = author.First_Name,
                                         LastName = author.Last_Name,
                                         UserName = author.User_Name,
                                         Email = author.Email,
                                         dbPointer = request.dbPointer
                                     }).FirstOrDefault();

                var usersToAssignJourney = request.userIds.Select(userId => new JourneyUserAssignmentRequest { UserId = userId }).ToList();
                await DBEntityHelper.PublishAssignJourneyToUsersEventAsync(request.journeyId, usersToAssignJourney, true, request.enrollmentType, request.logoIdentifier, null, journeyAuthor);
                return true;
            }
            
        }
    }
}