using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class DiscoverabilitySettings
    {
        public int moduleId { get; set; }
        public bool isSelfEnrollmentAllowed { get; set; }
        public int competencyLevel { get; set; }
        public string searchKeyWords { get; set; }
        public List<ModuleTag> moduleTags { get; set; } = new List<ModuleTag>();
        public List<UserDefinedFieldListItem> udfValues { get; set; } = new List<UserDefinedFieldListItem>();
        public List<UserDefinedFieldListItem> contentPermissionUdfValues { get; set; } = new List<UserDefinedFieldListItem>();
        public List<ModuleAttributeValue> moduleAttributeValues { get; set; } = new List<ModuleAttributeValue>();
    }

    public class ModuleTag
    {
        public int tagId { get; set; }
        public string tagName { get; set; }
        public bool isPrimary { get; set; } = true;
    }

    public class ModuleAttribute
    {
        public int attributeId { get; set; }
        public string attributeName { get; set; }
        public string attributeDefinition { get; set; }
        public string attributeMeta { get; set; }
        public string attributeType { get; set; }
    }

    public class ModuleAttributeValue : ModuleAttribute
    {
        public int moduleId { get; set; }
        public string attributeValue { get; set; }
    }

    public class UserDefinedFieldListItem
    {
        public int fieldId { get; set; }
        public string fieldName { get; set; }
        public int listItemId { get; set; }
        public string listItemValue { get; set; }
    }

    public class EntityTargetAudience
    {
        public int contextId { set; get; }
        public int contextType { set; get; }
        public List<UserDefinedFieldListItem> udfAssociations { get; set; } = new List<UserDefinedFieldListItem>();
    }
}