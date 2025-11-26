using DisprzCommonLibrary.Models.Users;
using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    public class BulkUserManagerChange
    {
        public int UserId { get; set; }
        public List<UserManager> OldManagers { get; set; }
        public List<UserManager> NewManagers { get; set; }
    }
    public class ManagerUpdateRecord
    {
        public int UserId { get; set; }
        public int ManagerTypeId { get; set; }
        public int OldManagerId { get; set; }
        public int NewManagerId { get; set; }
    }
}