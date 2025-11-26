DECLARE @isModulePreQuisiteAvailable BIT;

SELECT
    @isModulePreQuisiteAvailable = CASE
        WHEN EXISTS (
            SELECT
                1
            FROM
                module_Prerequisites
            WHERE
                Prerequesite_Module_id = @moduleId
        ) THEN 1
        ELSE 0
    END;

IF @isModulePreQuisiteAvailable = 1 
BEGIN
UPDATE
    MP
SET
    MP.Prerequesite_Module_id = @previousVersionModuleId
FROM
    Module_Prerequisites MP
WHERE
    MP.Prerequesite_Module_id = @moduleId
END