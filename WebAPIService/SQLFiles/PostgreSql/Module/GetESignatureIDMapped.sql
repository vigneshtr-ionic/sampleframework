SELECT 
    ESEM.Signature_Id
FROM E_Signature_Entity_Mappings ESEM
JOIN Modules M ON M.Module_ID = ESEM.Entity_Id AND M.Module_Type = @entitytype
WHERE ESEM.Entity_Id = @entityId
  AND ESEM.Entity_Type = @entitytype
LIMIT 1;