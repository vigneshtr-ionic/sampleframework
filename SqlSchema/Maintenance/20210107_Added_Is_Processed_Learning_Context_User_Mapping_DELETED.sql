--add additional column Is_Processed for Learning_Context_User_Mapping
ALTER TABLE Learning_Context_User_Mapping_DELETED ADD Is_Processed BIT 
CONSTRAINT DF_Learning_Context_User_Mapping_DELETED_Is_Processed default (0) NULL;

GO