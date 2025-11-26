using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.Customer
{

    public class CustomUserMangementRule
    {
        public UserDisplayNameInformation UserDisplayNameInformation { get; set; }
        public List<PermissionRule> Permissions { get; set; } = new List<PermissionRule>();
        public List<CustomAdminRestriction> AdminRestrictions { get; set; } = new List<CustomAdminRestriction>();
        public UserAdminApprovalRequest ApprovalRequest { get; set; }
        public MandatoryFields MandatoryFields { get; set; }
        public AutoPopulateFields AutoPopulateFields { get; set; }
    }

    public class PermissionRule
    {
        public List<AllowedFieldListItemIds> Conditions { get; set; } = new List<AllowedFieldListItemIds>();
        public List<int> PermissionIds { get; set; } = new List<int>();
        public bool CanEditOnlyUserDefinedFields { get; set; } = false;
        public string Contexts { get; set; }
    }



    public class CustomAdminRestriction
    {
        public List<AllowedFieldListItemIds> Conditions { get; set; } = new List<AllowedFieldListItemIds>();
        public List<RestrictionField> RestrictionFields { get; set; }
    }

    public class RestrictionField : AllowedFieldListItemIds
    {
        public bool AdminForOwnField { get; set; } = false;
    }

    public class UserAdminApprovalRequest
    {
        public List<AllowedFieldListItemIds> ConditionsForAdmin { get; set; }
        public List<RequestToBeSentTo> RequestCondition { get; set; }
    }
    public class RequestToBeSentTo
    {
        public List<ApprovalUserCondition> UserConditions { get; set; }
        public List<AllowedFieldListItemIds> ApproverConditions { get; set; }
    }
    public class CustomFieldConfiguration
    {
        public List<int> ListItemCondition { get; set; }
        public int FieldIdToDisplay { get; set; }
    }


    public class UserDisplayNameInformation
    {
        public int FieldId { get; set; }
        public List<CustomFieldConfiguration> FieldConfiguration { get; set; }
    }

    public class ApprovalUserCondition : AllowedFieldListItemIds
    {
        public bool IsSpecificValue { get; set; } = false;
    }

    public class MandatoryFields
    {
        public List<AllowedFieldListItemIds> Conditions { get; set; }
        public List<int> FieldIds { get; set; }
    }
    public class AutoPopulateFields
    {
        public int LookupFieldId { get; set; }
        public int TargetFieldId { get; set; }
        public List<AllowedFieldListItemIds> Conditions { get; set; } = new List<AllowedFieldListItemIds>();

    }
}