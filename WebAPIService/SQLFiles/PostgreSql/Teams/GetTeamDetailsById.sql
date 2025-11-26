DROP TABLE IF EXISTS tblParams;
DROP TABLE IF EXISTS tblAllowedUserIds;
DROP TABLE IF EXISTS enrolledTeamMembersCount;
DROP TABLE IF EXISTS tblTeamDetails;

SELECT 
@userId AS userId,
@teamId AS teamId
INTO tblParams;

DO $$
DECLARE
    allowedUserIdsForAdminAccessCount INT;
    enrolledQuery TEXT;
	v_userId INT;
	v_teamId INT;
BEGIN
	SELECT userId, teamId INTO v_userId, v_teamId FROM tblParams LIMIT 1; 
    -- Create temporary tables
    CREATE TEMP TABLE tblAllowedUserIds (
        User_Id INT
    );

    CREATE TEMP TABLE enrolledTeamMembersCount (
        enrolledCount INT,
        teamId INT
    );

    -- Insert allowed user IDs into tblAllowedUserIds
    INSERT INTO tblAllowedUserIds
    SELECT 
        User_Id
    FROM public.get_allowed_userids_for_admin_access(v_userId);

    -- Get count of allowed user IDs
    SELECT COUNT(1) INTO allowedUserIdsForAdminAccessCount FROM tblAllowedUserIds;

    -- If there are allowed user IDs, insert v_userId into tblAllowedUserIds
    IF allowedUserIdsForAdminAccessCount > 0 THEN
        INSERT INTO tblAllowedUserIds VALUES (v_userId);
    END IF;

    -- Dynamic SQL statement
    enrolledQuery := '
		INSERT INTO enrolledTeamMembersCount (enrolledCount, teamId)
        SELECT 
            COUNT(Tm.Team_Id), Tm.Team_id
        FROM Team_Members Tm 
        JOIN Users ON Tm.Member_Id = Users.User_Id ';

    -- Append join condition if allowedUserIdsForAdminAccessCount > 0
    IF allowedUserIdsForAdminAccessCount > 0 THEN
        enrolledQuery := enrolledQuery || 'JOIN tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ';
    END IF;

    enrolledQuery := enrolledQuery || '
        WHERE Tm.Member_Status = 2 AND Users.User_Status <> 2
        GROUP BY Tm.Team_Id';

    -- Execute enrolledQuery and insert results into enrolledTeamMembersCount
    EXECUTE enrolledQuery;


	CREATE TEMP TABLE tblTeamDetails AS
    SELECT 
        T.Team_Id AS teamId,
        T.Team_Type AS teamType,
        T.Team_Name AS teamName,
        T.Team_Description AS teamDescription,
        T.Team_Image_URL AS teamImageUrl,
        T.Created_By AS teamCreatedBy,
        T.Is_Disabled AS isDisabled,
        T.Team_Metadata AS teamMetadata,
        COALESCE(tc.enrolledCount, 0) AS enrolledTeamMemberCount,
        CASE 
            WHEN T.Created_By = v_userId THEN 
                (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = 5) 
            ELSE 0 
        END AS membershipApprovalPendingRequestCount
    FROM Teams T 
    LEFT JOIN enrolledTeamMembersCount tc ON tc.teamId = T.Team_Id
    WHERE T.Team_Id = v_teamId;

END $$;
SELECT * FROM tblTeamDetails