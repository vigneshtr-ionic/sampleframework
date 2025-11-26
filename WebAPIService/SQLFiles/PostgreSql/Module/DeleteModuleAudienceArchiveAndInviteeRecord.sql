DROP TABLE IF EXISTS tblParams;

CREATE TEMP TABLE tblParams AS 
    SELECT 
	@isNominationBatch AS isNominationBatch,
    @moduleId AS moduleId,
	@userId AS userId;

DO $$
DECLARE 
    v_isNominationBatch BOOLEAN;
	v_moduleId INT;
	v_userId INT;
BEGIN
SELECT isNominationBatch, moduleId, userId INTO v_isNominationBatch, v_moduleId, v_userId FROM tblParams LIMIT 1;

DELETE FROM Module_Audiences_Archive
WHERE Module_Id = v_moduleId AND User_Id = v_userId;

IF v_isNominationBatch
THEN
	DELETE FROM Module_Nomination_Invitees
	WHERE Module_Id = v_moduleId AND User_Id = v_userId;
END IF;
END $$;