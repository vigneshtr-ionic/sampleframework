WITH moduleIds AS (
    SELECT 
        (json_array_elements_text(@moduleIds::json)::int) AS moduleId
)
SELECT 
    mi.moduleId,
    ma.Is_Complete 
FROM 
    moduleIds mi
    JOIN Module_Audiences ma
        ON mi.moduleId = ma.Module_ID 
        AND ma.User_Id = @userId 
        AND ma.Is_Complete = true;