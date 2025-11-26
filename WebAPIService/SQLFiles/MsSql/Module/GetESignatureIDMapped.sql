SELECT 
	Top 1 ESEM.Signature_Id
FROM E_Signature_Entity_Mappings  ESEM
JOIN Modules M on M.Module_ID = ESEM.Entity_Id AND M.Module_Type = @entitytype
WHERE Entity_Id = @entityId
AND Entity_Type = @entitytype