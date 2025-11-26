IF NOT EXISTS (
    SELECT 1 
    FROM sys.indexes 
    WHERE name = 'NonCl_Index_E_Signature_Audit_Logs_Signature_Id_Learner_Id'
      AND object_id = OBJECT_ID('dbo.E_Signature_Audit_Logs')
)
BEGIN
    CREATE NONCLUSTERED INDEX NonCl_Index_E_Signature_Audit_Logs_Signature_Id_Learner_Id
    ON dbo.E_Signature_Audit_Logs (Learner_Id, E_Signature_Mapping_Id, Signature_Id)
    INCLUDE (Learner_TimeStamp);
END

GO