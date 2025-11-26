DROP TABLE IF EXISTS #tblAllowedUserIds, #enrolledTeamMembersCount;

CREATE TABLE #tblAllowedUserIds
(
    User_Id INT
);

CREATE TABLE #enrolledTeamMembersCount
(
    enrolledCount INT,
    teamId INT
);

INSERT INTO #tblAllowedUserIds
SELECT 
    User_Id
FROM dbo.GetAllowedUserIdsForAdminAccess(@userId);

DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds);

IF @allowedUserIdsForAdminAccessCount > 0
    INSERT INTO #tblAllowedUserIds SELECT @userId;

DECLARE @enrolledQuery NVARCHAR(MAX) = N'
    SELECT 
        COUNT(Tm.Team_Id), Tm.Team_id
    FROM Team_Members Tm 
    JOIN Users ON Tm.Member_Id = Users.User_Id ' 
    + IIF(@allowedUserIdsForAdminAccessCount > 0, 'JOIN #tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ', ' ') + 
    'WHERE Tm.Member_Status = 2 AND Users.User_Status <> 2
    GROUP BY Tm.Team_Id';

INSERT INTO #enrolledTeamMembersCount
EXEC(@enrolledQuery);

SELECT 
    T.Team_Id teamId,
    T.Team_Type teamType,
    T.Team_Name teamName,
    T.Team_Description teamDescription,
    T.Team_Image_URL teamImageUrl,
    T.Created_By teamCreatedBy,
    T.Is_Disabled isDisabled,
    T.Team_Metadata teamMetadata,
    ISNULL(tc.enrolledCount, 0) enrolledTeamMemberCount,
    (CASE 
        WHEN T.Created_By = @userId THEN 
            (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = 5) 
        ELSE 0 
     END) membershipApprovalPendingRequestCount
FROM Teams T 
LEFT JOIN #enrolledTeamMembersCount tc ON tc.teamId = T.team_Id
WHERE T.Team_Id = @teamId;
