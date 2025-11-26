using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs;
using Newtonsoft.Json;
using WebAPIService.Test.Modal;
using WebApiService.DTOs.Common;

namespace WebAPIService.Test.Helpers
{
    public static class DataHelper
    {
        public static SkillEntity GetSkillInfo(int programId = 0)
        {
            var skillInfo = new SkillEntity()
            {
                skillUserRoleName = "Skill Master",
                userContext = 1,
                programId = programId,
                skillId = 0,
                name = "Test skill-01",
                description = "",
                imageUrl = "SkillsPosters/96f765ae-2a48-4f5d-120a-1840e7960bff.jpg",
                programCategoryId = 0,
                programCategoryName = "",
                programName = "",
                programDescription = "",
                disprzSkillId = null,
            };
            return skillInfo;
        }

        public static ProgramEntity GetProgramInfo()
        {
            var requestInfo = new ProgramEntity
            {
                programId = 0,
                name = "Test Skill Family",
                description = "",
                imageUrl = "ProgramsPosters/90531790-a7f9-589c-e3aa-e74643479b8a.jpg",
                skillCount = 0,
                deliveryModel = 0,
                programCategoryId = 0,
                programCategoryName = "",
                authorUserId = 0,
                updatedOn = DateTime.Now,
                isAccessible = false
            };
            return requestInfo;
        }

        public static SkillModuleRequest SelfPacedModuleCreationData(int skillId)
        {
            return new SkillModuleRequest
            {
                skillId = skillId,
                name = "Test Module 1 name",
                topicName = "Sample topic",
                description = "Test Module 1 description",
                moduleImageUrl = "SkillsPosters/96f765ae-2a48-4f5d-120a-1840e7960bff.jpg",
                moduleType= 1,
                discoverabilityData= new DiscoverabilitySettings
                {
                    isSelfEnrollmentAllowed= true,
                    searchKeyWords= ""
                }
            };
        }

        public static ModuleActivityRequest WebLinkActivityCreationData(int moduleId, int activityOrder = 1)
        {
            return new ModuleActivityRequest
            {
                moduleId = moduleId,
                activityId = activityOrder,
                activityType = 6,
                contentLanguage = "en",
                name = "Web Links",
                estimatedDuration= 600,
                metaInformation = JsonConvert.SerializeObject(new { url = "https://www.w3schools.com/html/", title= "HTML Tutorial", hideURL= false, iosUrl="", androidUrl = "" })
            };
        }

        public static ModulePublishRequest ModulePublishData(int moduleId)
        {
            return new ModulePublishRequest
            {
                moduleId = moduleId,
                toAllLearnersUnderSkill= false,
                moduleDueDate= DateTime.UtcNow.AddDays(10),
                selectedLearnerIds = new List<int>(),
                additionalLearnerIds = new List<int>()
            };
        }
        public static ErrorResponse ParseUserImportErrorMessage()
        {
            return new ErrorResponse
            {
                errorCode = "SYSTEM_DEFINED_FIELDS_MODIFIED_ERROR",
                errorMessage = $"This operation is attempting to add/update a system defined field, which is not permitted. Please correct the excel and re-upload."
            };
        }
        public static List<string> UserImportExcelColumnHeaderData()
        {
            return new List<string>
            {
                "User ID", "Password", "First Name", "Last Name", "Email", "Mobile Number", "Designation", "Location", "Grade", "Employment Type", "Leadership Role", "Industry Persona", "Region", "User License"
            };
        }
        public static List<string> ValidUserImportExcelRowData()
        {
            return new List<string>
            {
                "Test User", "qwe", "Test User", "T", "xyz@abc.com", "987456321", "ASE", "Chennai", "A", "Full time", "Team Leader", "Associate Software Engineer", "Asia", "LMS Pro"
            };
        }
        public static List<string> InvalidUserImportExcelRowData()
        {
            return new List<string>
            {
                "Test User", "qwe", "Test User", "T", "xyz@abc.com", "987654321", "ASE", "Chennai", "A", "Full time", "Invalid Leadership Role", "Associate Software Engineer", "Asia", "Invalid User License"
            };
        }

        public static List<CreationEventUserList> UserInfoList()
        {
            return new List<CreationEventUserList>
            {
                new CreationEventUserList
                {
                    UserId=1,
                    UserName="lalith",
                    mobileNumber="7300000000",
                    FirstName = "lalith_test_1",
                    LastName = "",
                    DisplayName="lalith_test_1"
                }
            };
        }
    }
}
