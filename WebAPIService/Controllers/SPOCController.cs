using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Corporate;

namespace WebApiService.Controllers
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class SPOCController : ApiController
    {
        public static readonly string API_TOKEN = "Api-Token-Value";

        [AccessTokenInspector]
        [HttpGet, Route("api/spoc/getAllPrograms")]
        public List<ProgramEntity> getAllPrograms()
        {
            string dbPointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var programs = (from program in Db.Programs
                                select new ProgramEntity
                                {
                                    programId = program.Program_Id,
                                    name = program.Program_Name,
                                    description = program.Program_Description,
                                    deliveryModel = program.Delivery_Model,
                                    imageUrl = program.Program_Image_Url
                                }).ToList();
                programs = programs.OrderByDescending(p => p.programId).ToList();
                var ioHelper = AppHelpers.getIoHelper();
                programs.ForEach(program => program.imageUrl = ioHelper.getAbsoluteUrl(program.imageUrl, false));

                return programs;
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/spoc/getAllSkills")]
        public List<SkillInfo> getAllSkills()
        {
            string dbPointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skills = (from skill in Db.Skills
                              join program in Db.Programs on skill.Program_Id equals program.Program_Id
                              select new SkillInfo
                              {
                                  skillId = skill.Skill_ID,
                                  name = skill.Skill_Name,
                                  description = skill.Skill_Description,
                                  imageUrl = skill.Skill_Image_URL,
                                  programName = program.Program_Name,
                                  programId = program.Program_Id
                              }).ToList();


                skills = skills.OrderBy(s => s.skillId).ToList();

                var ioHelper = AppHelpers.getIoHelper();
                foreach (var skill in skills)
                {
                    skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
                }
                return skills;
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/spoc/getSkillDetailsById/{skillId}")]
        public SkillInfo getSkillDetailsBySkillId(int skillId)
        {
            string dbPointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skillInfo = (from skill in Db.Skills
                                 join program in Db.Programs on skill.Program_Id equals program.Program_Id
                                 where skill.Skill_ID == skillId
                                 select new SkillInfo
                                 {
                                     skillId = skill.Skill_ID,
                                     name = skill.Skill_Name,
                                     description = skill.Skill_Description,
                                     imageUrl = skill.Skill_Image_URL,
                                     programId = skill.Program_Id,
                                     programName = program.Program_Name
                                 }).FirstOrDefault();

                if (skillInfo == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No skill with skill Id = {skillId}");
                }
                var ioHelper = AppHelpers.getIoHelper();
                skillInfo.imageUrl = ioHelper.getAbsoluteUrl(skillInfo.imageUrl, false);
                return skillInfo;
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/spoc/getSkillsForProgram/{programId}")]
        public List<SkillEntity> getSkillsForProgram(int programId)
        {
            string dbPointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skills = (from skill in Db.Skills
                              join program in Db.Programs on skill.Program_Id equals program.Program_Id
                              where skill.Program_Id == programId
                              select new SkillEntity
                              {
                                  skillId = skill.Skill_ID,
                                  name = skill.Skill_Name,
                                  description = skill.Skill_Description,
                                  imageUrl = skill.Skill_Image_URL,
                                  learnersCount = skill.Skill_Learners_Count,
                                  modulesCount = skill.Skill_Modules_Count,
                                  skillMastersCount = skill.Skill_Masters_Count,
                                  programName = program.Program_Name,
                                  programDescription = program.Program_Description
                              }).ToList();


                skills = skills.OrderBy(s => s.skillId).ToList();

                var ioHelper = AppHelpers.getIoHelper();
                foreach (var skill in skills)
                {
                    skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
                }
                return skills;
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/spoc/getAllUsers")]
        public List<Dictionary<string, string>> getAllUsers(List<int> userIdsToExclude)
        {
            string dbPointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                int totalCount = 0;
                return DBEntityHelper.getAllUsers(Db, dbPointer, userIdsToExclude, out totalCount);
            }
        }

        #region utils
        private string getDbPointer()
        {
            var apiToken =
                Request.Properties[API_TOKEN].ToString(); // Will be set by successful execution of ApiKeyInspector
            return ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiToken);
        }
        #endregion
    }
}
