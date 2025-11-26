using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    public class SkillDetails
    {
        public SkillInfo skill { get; set; }
        public List<Dictionary<string,string>> users { get; set; }
        public int modulesCount { get; set; }
        public int enrolledLearnerCount { get; set; }
        public double completionPercentage { get; set; }
        public List<UserRoleDetail> allSkillRoles { get; set; }
        public AppLevelRole userSkillRoleInfo { get; set; }   
        public bool isSelfEnrolled { get; set; }
        public string userSkillRoleName { get; set; }
        public int enrollableModulesCount { get; set; }
    }

    public class UserRoleDetail
    {
        public string roleName { get; set; }
        public int contextId { get; set; }
        public int userCount { get; set; }
        public int userId { get; set; }
    }

    public class skillMetaDetails : SkillDetails
    {
        public int enrolledUsersCount { get; set; }
    }

    public class SkillUserRolesAndPermissions : UserRoleDetail
    {
        public List<UserPermission> permissions { get; set; }

        public SkillUserRolesAndPermissions()
        {
            this.permissions = new List<UserPermission>();
        }
    }

}