--add additional column Is_Processed for Learning_Context_User_Mapping_DELETED
ALTER TABLE Learning_Context_User_Mapping_DELETED ADD Is_Processed BIT 
CONSTRAINT DF_Learning_Context_User_Mapping_DELETED_Is_Processed default (0) NULL;

GO


--add additional column Processed_On for Learning_Context_User_Mapping_DELETED
ALTER TABLE Learning_Context_User_Mapping_DELETED ADD Processed_On DATETIME NULL;

GO
