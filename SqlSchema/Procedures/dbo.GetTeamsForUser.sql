CREATE OR ALTER PROCEDURE [dbo].[GetTeamsForUser]

    @userId INT,
    @teamStatus NVARCHAR (100),
	@offset INT,
	@fetchCount INT,  
	@searchText NVARCHAR(MAX),
    @fetchContentAssignmentTeams BIT
AS
BEGIN
	DECLARE 
        @canFilterByMyTeam BIT = 0,
        @canFilterByOtherTeam BIT = 0,
        @canFilterByPendingCount BIT = 0,
		@Member_Status_Invited INT = 1,
		@Member_Status_Enrolled INT = 2,
		@Member_Status_Rejected INT = 3,
		@Member_Status_Unenrolled INT = 4,
		@Member_Status_Requested INT = 5
		
    --  DROP TABLE IF EXISTS #tblTeamStatus
	--  DROP TABLE IF EXISTS #tblAllowedUserIds
	--  DROP TABLE IF EXISTS #enrolledTeamMembersCount

    CREATE TABLE #tblTeamStatus
    (
        teamStatus INT
    );

	CREATE TABLE #enrolledTeamMembersCount
	(
		enrolledCount INT,
		teamId INT
	);

    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    );

	SET @searchText =  REPLACE(@searchText,'''','''''')


    INSERT INTO #tblAllowedUserIds
        SELECT 
            User_Id 
        FROM dbo.GetAllowedUserIdsForAdminAccess(@userId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)
	
	IF @allowedUserIdsForAdminAccessCount > 0
        INSERT INTO #tblAllowedUserIds SELECT @userId
		
	DECLARE @likeSearch NVARCHAR(150)= '%' + @searchText + '%'

		
	DECLARE @enrolledQuery NVARCHAR(MAX) = N'SELECT 
												COUNT(Tm.Team_Id),Tm.Team_id
											 FROM Team_Members Tm '
											 +IIF(@allowedUserIdsForAdminAccessCount > 0,'JOIN #tblAllowedUserIds t ON t.User_Id = Tm.Member_Id ',' ')+ ' 
											  join Users on Users.user_id =  Tm.Member_Id 
											  WHERE Tm.Member_Status=' + cast(@Member_Status_Enrolled as varchar(10))+ '
											  AND Users.User_status <> 2
											  GROUP By Tm.Team_Id'

	INSERT INTO #enrolledTeamMembersCount
		EXEC(@enrolledQuery)

    INSERT INTO #tblTeamStatus
        SELECT value FROM OPENJSON(@teamStatus)
	
    SET @canFilterByMyTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 1) THEN 1 ELSE 0 END)
    SET @canFilterByOtherTeam = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 2) THEN 1 ELSE 0 END)
    SET @canFilterByPendingCount = (CASE WHEN EXISTS(SELECT * FROM #tblTeamStatus WHERE teamStatus = 3) THEN 1 ELSE 0 END)
    
    DECLARE @Query NVARCHAR(MAX)=N'SELECT
	(
		(SELECT 
			COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByMyTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ((T.Created_By = ' + cast(@userId as varchar(10))+ '  OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND Member_Status =' + cast(@Member_Status_Enrolled as varchar(10))+ ' AND ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0)))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
		+
        IIF((@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0)) ,
        '+(SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND ' + cast(@canFilterByOtherTeam as varchar(10))+ ' = 1
		AND (T.Team_Name like '''+CAST(@likeSearch as NVARCHAR(150))+''')
		AND  ( T.Team_Type = 1 AND T.Created_By <> ' + cast(@userId as varchar(10))+ ' AND ((( ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = ' + cast(@userId as varchar(10))+ ' AND(Member_Status = ' + cast(@Member_Status_Enrolled as varchar(10))+ ' OR Member_Status = ' + cast(@Member_Status_Rejected as varchar(10))+ ')))) OR ' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))'
        ,
		'')
		+
		IIF((@canFilterByMyTeam = 0 AND @canFilterByPendingCount = 1),
		'+(SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = ' + cast(@userId as varchar(10))+ ' AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = ' + cast(@Member_Status_Requested as varchar(10))+ ')))
		AND ((' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForContentAssignment'') AS BIT) = 1) OR (' + cast(@fetchContentAssignmentTeams  as varchar(10))+ ' = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,''$.applicableForSocial'') AS BIT) = 1)))',
		'')
		+
	')'

	EXEC(@Query)

    SELECT 
        COUNT(Team_Id)  
    FROM Teams T  
    WHERE T.Is_Disabled = 0  
    AND ISJSON(T.Team_Metadata) =1
	AND  ((T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status =@Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)))
	AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
			COUNT(Team_Id)  
		FROM Teams T 
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
	IF (@allowedUserIdsForAdminAccessCount = 0 OR (@allowedUserIdsForAdminAccessCount > 0 AND @fetchContentAssignmentTeams =0))
	BEGIN
		SELECT 
	        COUNT(Team_Id)  
		FROM Teams T  
		WHERE T.Is_Disabled = 0  
		AND ISJSON(T.Team_Metadata) =1
		AND  ( (T.Created_By = @userId AND EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested)))
		AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1))
	END
	ELSE
	BEGIN
		SELECT 0
	END
  	
    SELECT
        T.Team_Id teamId,T.Team_Type teamType,T.Team_Name teamName,
        T.Team_Description teamDescription,T.Team_Image_URL teamImageUrl,
        T.Created_By teamCreatedBy,T.Is_Disabled isDisabled, T.Team_Metadata teamMetadata ,
        ISNULL(tc.enrolledCount, 0) enrolledTeamMemberCount ,
        (CASE WHEN T.Created_By = @userId THEN (SELECT COUNT(1) FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested) ELSE 0 END) membershipApprovalPendingRequestCount 
    FROM Teams T
	LEFT JOIN #enrolledTeamMembersCount tc ON tc.teamId = T.team_Id
    WHERE
    T.Is_Disabled = 0
    AND (@searchText is null OR T.Team_Name like '%'+@searchText+'%')
	AND ISJSON(T.Team_Metadata) =1
	AND 1 = (CASE 
                WHEN @canFilterByMyTeam = 1
                    AND (T.Created_By = @userId OR EXISTS (SELECT Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND Member_Status = @Member_Status_Enrolled AND @fetchContentAssignmentTeams = 0)) 
                    AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1 
                WHEN @canFilterByOtherTeam = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND  ( T.Team_Type = 1 AND T.Created_By <> @userId AND (@fetchContentAssignmentTeams = 1 OR (@fetchContentAssignmentTeams = 0 AND NOT EXISTS (SELECT TOP 1 TM.Team_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND Member_Id = @userId AND(Member_Status = @Member_Status_Enrolled OR Member_Status = @Member_Status_Rejected)))))
					 AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                WHEN @canFilterByPendingCount = 1 
				     AND ((@allowedUserIdsForAdminAccessCount = 0 OR @fetchContentAssignmentTeams = 0))
                     AND ( (T.Created_By = @userId AND EXISTS (SELECT TM.Member_Id FROM Team_Members TM WHERE TM.Team_Id = T.Team_Id AND TM.Member_Status = @Member_Status_Requested))) 
                     AND ((@fetchContentAssignmentTeams = 1 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForContentAssignment') AS BIT) = 1) OR (@fetchContentAssignmentTeams = 0 AND CAST(JSON_VAlUE(T.Team_Metadata,'$.applicableForSocial') AS BIT) = 1)) 
                THEN 1
                ELSE 0
            END)
    ORDER BY T.Team_name DESC
    OFFSET @offset ROWS FETCH NEXT ISNULL(@fetchCount,20000) ROWS ONLY
END

GO