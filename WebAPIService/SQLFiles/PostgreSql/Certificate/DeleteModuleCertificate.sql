CREATE TEMP TABLE userIds (
    userId INT
);

CREATE TEMP TABLE tbl_input_parameters 
AS SELECT 
@userIdsJson:: TEXT as userIds, @moduleId:: INT as moduleId;

DO $$
DECLARE
    v_userIds TEXT;
    v_moduleId INT;
BEGIN
    SELECT userIds, moduleId INTO v_userIds, v_moduleId
    FROM tbl_input_parameters;

    IF v_userIds IS NULL THEN
        INSERT INTO userIds (userId)
        SELECT User_Id FROM Module_Audiences
        WHERE Module_Id = v_moduleId;
    ELSE
        INSERT INTO userIds (userId)
        SELECT (json_array_elements_text(v_userIds::json)::int) AS value;
    END IF;
END$$;

DELETE FROM User_Certificates uc
USING userIds
WHERE uc.User_Id = userIds.userId
AND uc.Certificate_Entity_Id = (SELECT moduleId FROM tbl_input_parameters)
AND uc.Certificate_Type = 1;