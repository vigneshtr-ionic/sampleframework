using System;
using System.Collections;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DTOs.Common
{
    public class OrganizationMetaFieldBase
    {
        public int fieldId { get; set; }
        [FormulaInjectionValidtor]
        public string fieldName { get; set; }
        public string fieldType { get; set; }
        [FormulaInjectionValidtor]
        public string fieldValue { get; set; }  
        public bool isListType()
        {
            return this.fieldType == "List";
        }

    }
    public class OrganizationMetaField : OrganizationMetaFieldBase
    {
        public string fieldText { get; set; }
        public bool isMandatory { get; set; }
        public bool isSystemDefined { get; set; }
        public string fieldCondition { get; set; }
        public List<OrganizationMetaFieldListTypeItem> allowedValues { get; set; } = new List<OrganizationMetaFieldListTypeItem>();
        /// <summary>
        /// Boolean for indicating the sensitivity of the user-defined field
        /// </summary>
        public bool isSensitive { get; set; } = false;

    }

    public class OrganizationMetaFieldListTypeItem
    {
        public int listItemId { get; set; }
        [FormulaInjectionValidtor]//(ErrorMessage = "String starts with unsafe character. Ex.@,-,+,=")
        public string listItemValue { get; set; }
        public string listItemCondition { get; set; }
        public bool isAssignedToUsers { get; set; }

        public int assignedUsersCount { get; set; }
    }

    public class ListItemSaveRequest : OrganizationMetaFieldListTypeItem
    {
        public int fieldID { get; set; }
       

    }

    public class OrganizationMetaFieldWithValuesSummary : OrganizationMetaField
    {
        public List<string> values { get; set; } = new List<string>();
    }

    public class UserDefinedFieldSaveRequest : OrganizationMetaField
    {
        public string updatedUserSearchWidgetConfig { get; set; }


    }

    [Serializable]
    public class AllowedFieldListItemIds
    {
        public int fieldId { get; set; }
        public List<int> listItemIds { get; set; }
    }
    // This DTO is created to minimize the string length inputed to store procedure.
    public class OrganizationMetaFieldForFilter
    {
        public int fieldId { get; set; }
        public string fieldValue { get; set; }
    }
    public class UdfSummaryCache
    {
        public List<OrganizationMetaFieldWithValuesSummary> OrganizationMetaFields { get; set; }
        public DateTime CreatedOn { get; set; }
    }
    public class OrganizationMetaFieldForUser : OrganizationMetaFieldBase
    {
        public int userId { get; set; }
    }
    public class OrganizationMetaFieldWithListText : OrganizationMetaFieldBase
    {
        public string fieldText { get; set; }
    }
    /// <summary>
    /// DTO for UDF summary result
    /// </summary>
    public class UDFSummaryResult : OrganizationMetaField
    {
        /// <summary>
        /// UDF values json string
        /// </summary>
        public string valuesJson { get; set; }
        /// <summary>
        /// Allowed UDF values json string
        /// </summary>
        public string allowedValuesJson { get; set; }
    }
    /// <summary>
    /// DTO for user and their udf details
    /// </summary>
    public class UserUdfDetails
    {
        /// <summary>
        /// Id of the user
        /// </summary>
        public int userId { get; set; }
        /// <summary>
        /// User name
        /// </summary>
        public string userName { get; set; }
        /// <summary>
        /// Udf details
        /// </summary>
        public List<OrganizationMetaField> organizationMetaFields { get; set; }
    }
}