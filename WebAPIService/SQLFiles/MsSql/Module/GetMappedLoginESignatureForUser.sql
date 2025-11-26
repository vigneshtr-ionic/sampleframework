DECLARE @ENTITY_TYPE_LOGIN_AS_ADMIN INT = 1000
DECLARE @ENTITY_TYPE_LOGIN_AS_TRAINER INT = 1001  
DECLARE @ENTITY_TYPE_LOGIN_AS_LEARNER INT = 1002;

SELECT 
    E.ID AS SignatureId,          
    ES.Entity_Id AS UserContext,
    ES.Entity_Type AS EntityType
FROM E_Signatures E
INNER JOIN E_Signature_Entity_Mappings ES ON ES.Signature_Id = E.ID
INNER JOIN OPENJSON(@userContexts) on value=ES.Entity_Id
LEFT JOIN E_Signature_Audit_Logs EA ON EA.E_Signature_Mapping_Id = ES.ID AND EA.Signature_Id = E.ID
AND EA.Learner_Id = @userId
WHERE E.Is_Active = 1
    AND ES.Entity_Type IN (@ENTITY_TYPE_LOGIN_AS_ADMIN, @ENTITY_TYPE_LOGIN_AS_TRAINER, @ENTITY_TYPE_LOGIN_AS_LEARNER)
    AND EA.Learner_TimeStamp is null