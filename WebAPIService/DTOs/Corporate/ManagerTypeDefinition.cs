using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class ManagerTypeDefinition
    {
        public int managerTypeId { get; set; }
        public string managerTypeName { get; set; }
        public bool isFilterable { get; set; }
    }


    public class ManagerForUser : ManagerTypeDefinition
    {
        public string managerUserName { get; set; }
        public int managerUserId { get; set; }
        public int managerStatus { get; set; }
    }

    public class UserInformation
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string emailId { get; set; }
        public int userStatus { get; set; }
    }

    public class UserManagerInformation
    {
        public int User_Id { get; set; }
        public int Manager_Id { get; set; }
        public int Manager_Type_Id { get; set; }
    }

    public class MapReporteeToManager : UserInformation
    {
        public List<ManagerForUser> managers { get; set; } = new List<ManagerForUser>();
        public int userStatus { get; set; }
    }

    public class ManagerMappingRequest
    {
        public List<MapReporteeToManager> managerMappingList { get; set; }
    }
}