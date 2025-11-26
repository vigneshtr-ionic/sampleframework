CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails1]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@skillIds NVARCHAR(MAX),
	@isAdmin BIT,
	@isReport BIT,
	@offSet INT,
	@fetchCount INT,
	@userStatus INT,
	@fromDate DATETIME,
	@toDate DATETIME,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@searchText NVARCHAR(150),
	@orderBy VARCHAR(1000),
	@orderByType VARCHAR(1000),
	@adminUserId INT,
	@retriveAllRecords BIT,
	@userNameEncrypted NVARCHAR(150) NULL,
	@emailEncrypted NVARCHAR(150) NULL,
	@searchTextEncrypted NVARCHAR(150) NULL
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails
--DROP TABLE IF EXISTS #tblSearchUserIds
DECLARE @userId AS INT = NULL;
    SET @userId = @adminUserId;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblLeaderboardDetails (
        userId    INT            ,
        userRank  INT            ,
        userScore DECIMAL (18, 2)
    );
    CREATE TABLE #tblFilterUserIds (
        User_Id INT
    );
    CREATE TABLE #tblSkillIds (
        Skill_Id INT
    );
    CREATE TABLE #tblSearchUserIds (
        User_Id INT
    );
    DECLARE @filterApplied AS BIT = NULL;
    DECLARE @QUERY AS VARCHAR (MAX) = NULL;
    DECLARE @UDFColumnName AS VARCHAR (MAX) = NULL;
    IF @skillIds IS NOT NULL
        BEGIN
            INSERT INTO #tblSkillIds
            SELECT [value]
            FROM   OPENJSON (@skillIds);
        END
    IF @filterDataCriteria IS NOT NULL
       OR (@isAdmin = 1
           AND (SELECT COUNT(User_Id)
                FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0)
        BEGIN
            SET @adminUserId = (CASE WHEN ISNULL(@isAdmin, 0) = 1 THEN @adminUserId ELSE NULL END);
            INSERT INTO #tblFilterUserIds
            EXECUTE FilterUserIds @filterDataCriteria, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL;
            SET @filterApplied = 1;
        END
    DECLARE @searchCriteriaAvailable AS BIT = NULL;
    IF @isAdmin = 1
       AND (@firstName IS NOT NULL
            OR @lastName IS NOT NULL
            OR @userName IS NOT NULL
            OR @email IS NOT NULL
            OR @userContexts IS NOT NULL
            OR @searchText IS NOT NULL
            OR @userStatus IS NOT NULL)
        BEGIN
            SET @searchCriteriaAvailable = 1;
            IF @columnEncryptionEnabled = 1
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @userNameEncrypted, @emailEncrypted, @userContexts, @userStatus, NULL, NULL, @searchTextEncrypted, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, NULL, @firstName, @lastName, @userName, @email, @userContexts, @userStatus, NULL, NULL, @searchText, NULL;
                END
        END
    IF @fromYear IS NULL
       AND @skillIds IS NULL
       AND @fromDate IS NULL
        BEGIN
            INSERT INTO #tblLeaderboardDetails
            SELECT   Leaderboard.User_Id AS userId,
                     DENSE_RANK() OVER (ORDER BY MAX(Score) DESC) AS userRank,
                     MAX(Score) AS userScore
            FROM     Leaderboard
                     INNER JOIN
                     Users
                     ON Leaderboard.User_Id = Users.User_Id
            WHERE    Is_Opted_Out = 0
                     AND User_Status <> 2
                     AND User_Status <> 4
                     AND (@filterApplied IS NULL
                          OR Leaderboard.User_Id IN (SELECT User_Id
                                                     FROM   #tblFilterUserIds))
            GROUP BY Leaderboard.User_Id;
        END
    ELSE
        IF @fromDate IS NOT NULL
           AND @skillIds IS NULL
            BEGIN
                INSERT INTO #tblLeaderboardDetails
                SELECT   Leaderboard_Log.User_Id AS userId,
                         DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                         SUM(Points_Earned) AS userScore
                FROM     Leaderboard_Log
                         INNER JOIN
                         Leaderboard
                         ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                         INNER JOIN
                         Users
                         ON Leaderboard_Log.User_Id = Users.User_Id
                WHERE    Is_Opted_Out = 0
                         AND User_Status <> 2
                         AND User_Status <> 4
                         AND Event_Date >= @fromDate
                         AND Event_Date <= @toDate
                         AND (@filterApplied IS NULL
                              OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                             FROM   #tblFilterUserIds))
                GROUP BY Leaderboard_Log.User_Id;
            END
        ELSE
            IF @fromDate IS NOT NULL
               AND @skillIds IS NOT NULL
                BEGIN
                    INSERT INTO #tblLeaderboardDetails
                    SELECT   Leaderboard_Log.User_Id AS userId,
                             DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                             SUM(Points_Earned) AS userScore
                    FROM     Leaderboard_Log
                             INNER JOIN
                             Leaderboard
                             ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                             INNER JOIN
                             Users
                             ON Leaderboard_Log.User_Id = Users.User_Id
                             INNER JOIN
                             #tblSkillIds
                             ON Leaderboard_Log.Skill_Id = #tblSkillIds.Skill_Id
                    WHERE    Is_Opted_Out = 0
                             AND User_Status <> 2
                             AND User_Status <> 4
                             AND Event_Date >= @fromDate
                             AND Event_Date <= @toDate
                             AND (@filterApplied IS NULL
                                  OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                                 FROM   #tblFilterUserIds))
                    GROUP BY Leaderboard_Log.User_Id;
                END
            ELSE
                IF @skillIds IS NULL
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                                 SUM(Points_Earned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
                ELSE
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
                                 SUM(pointsEarned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id CROSS APPLY (SELECT SUM(pointsEarned) AS pointsEarned
                                                                                                     FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                                                                            INNER JOIN
                                                                                                            #tblSkillIds
                                                                                                            ON skillAggregates.skillId = #tblSkillIds.Skill_Id) AS skillPoints
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                                 AND (@skillIds IS NULL
                                      OR EXISTS (SELECT skillId
                                                 FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                        INNER JOIN
                                                        #tblSkillIds
                                                        ON skillAggregates.skillId = #tblSkillIds.Skill_Id))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
    SELECT   TOP 1 Year AS minYear,
                   Month AS minMonth
    FROM     Leaderboard_Monthly_Summary
    ORDER BY Year, Month ASC;
    SELECT COUNT(1) AS totalCount
    FROM   #tblLeaderboardDetails;
    DECLARE @QRY AS VARCHAR (MAX) = NULL;
    IF (ISNULL(@retriveAllRecords, 0) = 1)
        BEGIN
            SELECT   userRank,
                     userId,
                     userScore,
                     Display_Name AS userFullName,
                     Profile_Pic AS userImage
            FROM     #tblLeaderboardDetails
                     INNER JOIN
                     Users
                     ON #tblLeaderboardDetails.userId = Users.User_Id
            ORDER BY userRank;
        END
    ELSE
        BEGIN
            SET @QRY = N'select 
			userRank,
			userId,
			userScore,
			Display_Name as userFullName,
			Profile_Pic as userImage
		from
		#tblLeaderboardDetails
		inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
		WHERE Users.User_Id =' + CAST (ISNULL(@userId, 0) AS NVARCHAR (MAX));
            EXECUTE (@QRY);
            SET @QRY = N'
		select
		TOP ' + CAST (ISNULL(@fetchCount, 20) AS NVARCHAR (20)) + '  
		userRank,
		userId,
		userScore,
		Display_Name as userFullName,
		Profile_Pic as userImage
	from
	#tblLeaderboardDetails
	inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
	order by userRank
	';
            EXECUTE (@QRY);
        END
    IF ISNULL(@isAdmin, 0) = 1
        BEGIN
            SELECT @UDFColumnName = ISNULL(@UDFColumnName + ',', '') + columnName
            FROM   (SELECT Field_Id,
                           CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + IIF (ISNULL(@isReport, 0) = 0, REPLACE(Field_Name, ' ', '_'), Field_Name) + ']' AS columnName
                    FROM   Organisation_Meta_Data_Definitions) AS columnNames;
            DECLARE @conversionFactor AS NVARCHAR(MAX) = NULL;
            DECLARE @canEnableLeaderboardRedeemWorkflow BIT = 0 
            SET @canEnableLeaderboardRedeemWorkflow =(select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.canEnableLeaderboardRedeemWorkflow'), 0) as bit)
            from Application_Settings
            where  Setting_Id = 33);
            IF ISNULL(@canEnableLeaderboardRedeemWorkflow,0) = 1
                BEGIN 
                    SET @conversionFactor =  (select JSON_VALUE(Setting_Value,'$.redemptionConfig.conversionFactor')
                    from Application_Settings
                    where  Setting_Id = 18);
                END
            DECLARE @aliasUserName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserName', '[User Id]');
            DECLARE @aliasUserDisplayName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserFullName', '[User Name]');
            DECLARE @aliasUserStatus AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserStatus', '[User Status]');
            DECLARE @aliasUserRank AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserRank', '[User Rank]');
            DECLARE @aliasUserScore AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserScore', '[User Score]');
            DECLARE @aliasRedeemableScore AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'RedeemablePoints', '[Redeemable Points]');
            SET @Query = N'
				select
				' + IIF (ISNULL(@isReport, 0) = 0, 'UserId,', '') + '
				User_Name as ' + @aliasUserName + ',
				Display_Name as ' + @aliasUserDisplayName + ',
				Email,
				UserRank ' + @aliasUserRank + ',			
				UserScore ' + @aliasUserScore + ',
                '+ IIF (ISNULL(@canEnableLeaderboardRedeemWorkflow,0) = 1 , ' FLOOR('+@conversionFactor+' * (SELECT Available_Points FROM Leaderboard WHERE User_Id = UserId)) as '+ @aliasRedeemableScore+ ',' ,'') +'
				case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as ' + @aliasUserStatus + ',				
				' + @UDFColumnName + '
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				order by ' + ISNULL(@orderBy, 'userRank') + ' ' + ISNULL(@orderByType, 'asc') + '
				OFFSET ' + ISNULL(CAST (@offset AS VARCHAR (20)), '0') + ' ROWS 
				FETCH NEXT ' + ISNULL(CAST (@fetchCount AS VARCHAR (20)), '2000000000') + ' ROWS ONLY
				';
            EXECUTE (@QUERY);
            SET @Query = N'
				select 
				COUNT(1) as searchCount
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				';
            EXECUTE (@QUERY);
        END

END

GO


