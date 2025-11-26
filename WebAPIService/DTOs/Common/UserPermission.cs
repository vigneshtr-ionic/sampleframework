using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using DisprzCommonLibrary.Models;
using LocaleAssist = DisprzCommonLibrary.Models.LocaleAssist;
namespace WebApiService.DTOs.Common
{
    [Serializable]

    public class UserPermission : LocaleAssist
    {
        public int permissionId { get; set; }
        public string permissionName { get; set; }
        public string level { get; set; }
        public string clientSegment { get; set; }
        public int context { get; set; }
        public string contextName { get; set; }
        public string permissionMetaData { get; set; }

        public override string getTranslationIdentifier()
        {
            return this.permissionId.ToString();
        }

        public override List<DbObjectToPropertyName> getDbObjectToPropertyNameMappings()
        {
            return new List<DbObjectToPropertyName>() {
                new DbObjectToPropertyName {
                    DbColumnName = "User_Role_Permission_Name",
                    PropertyName = "permissionName"
                }
            };
        }
    }

    public class AppLevelRole
    {
        public string roleName { get; set; }
        public int associatedContextId { get; set; }
        public string associatedContextName { get; set; }
        public int userCount { get; set; }
        public List<UserPermission> permissions { get; set; }

        public AppLevelRole()
        {
            this.permissions = new List<UserPermission>();
        }
    }

    public class RoleAndPermissionsSaveRequest : AppLevelRole
    {
        public string oldRoleName { set; get; }
    }

    public class SkillPermissionsRequest
    {
        public int skillId { get; set; }
        public List<int> skillPermissionIds { get; set; }
    }

}