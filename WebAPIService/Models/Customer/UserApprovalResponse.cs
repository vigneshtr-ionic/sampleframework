using System;
using System.Collections.Generic;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.Customer
{
    public class UserApprovalResponse
    {
        public int UserId { get; set; }
        public string UserName { get; set; }
        public string Email { get; set; }
        public string DisplayName { get; set; }
        public string ApprovalStatus { get; set; }
        public string MobileNumber { get; set; }
        public DateTime CreatedOn { get; set; }
        public List<OrganizationMetaFieldBase> UserFields { get; set; }
    }
}