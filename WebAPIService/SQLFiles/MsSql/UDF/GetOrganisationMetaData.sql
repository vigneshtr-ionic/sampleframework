select 
Field_Id as fieldId, Field_Name as fieldName, Field_Type as fieldType, Is_Mandatory as isMandatory, Is_Sensitive as isSensitive
from Organisation_Meta_Data_Definitions_Collection 
where (@toIncludeSensitiveFields = 1 or Is_Sensitive = 0)