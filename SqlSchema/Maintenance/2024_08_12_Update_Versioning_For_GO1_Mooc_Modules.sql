--For All non-versioned modules parent module id is same as moduleId
WITH ModulesToUpdate as(
   SELECT Module_ID
   FROM Modules
   WHERE
       Parent_Module_Id IS NULL
)
Update m
SET
   Parent_Module_Id = mtu.Module_ID,
   Version_Name = '1.0',
   Version_Number = 1,
   Latest_Version_Id = mtu.Module_ID
FROM Modules m
JOIN ModulesToUpdate mtu
ON m.Module_ID = mtu.Module_ID

GO