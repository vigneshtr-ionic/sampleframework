/****** Object:  StoredProcedure [dbo].[UpdateModuleDetails]    Script Date: 11/12/2023 07:43:51 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[UpdateModuleDetails]
(
	@moduleId INT,
	@moduleType INT,
	@moocPartnerId INT,
	@moduleIds NVARCHAR(MAX) ,
	@moduleName NVARCHAR(MAX) = NULL,
	@moduleDescription NVARCHAR(MAX) = NULL,
	@moduleMetaData NVARCHAR(MAX) = NULL,
	@moduleCost DECIMAL(18,2),
	@modulePrice DECIMAL(18,2) = NULL,
	@rewardPoint DECIMAL(18,2) = NULL,
    @leaderboardDetails NVARCHAR(MAX) = NULL,
    @discoverabilitySettings NVARCHAR(MAX) = NULL,
	@sessionIdentifier NVARCHAR(MAX) = NULL
)
AS
BEGIN  
    -- DROP TABLE IF EXISTS 
	-- #tblModuleIds,
	-- #tblPopulatedModulePrice,
	-- #tblUserPoints,
	-- #tblModuleTags,
	-- #tblModuleUdfMappings,
	-- #tblModuleAttributes

	CREATE TABLE #tblModuleIds
	(
		moduleId INT
	);

	CREATE TABLE #tblPopulatedModulePrice
	(
		modulePrice DECIMAL(18,2),
		rewardPoint DECIMAL(18,2)
	);

	CREATE TABLE #tblUserPoints
    (
		moduleId INT,
        userId INT,
        points DECIMAL(18,2)
    );

	CREATE TABLE #tblModuleTags
	(
		tagId INT
	);

	CREATE TABLE #tblModuleUdfMappings
	(
		fieldId INT,
		listItemId INT
	);

	CREATE TABLE #tblModuleAttributes
	(
		attributeId INT,
		attributeValue NVARCHAR(MAX),
	)

	DECLARE @anyUserCompletedModule BIT,
            @eventIdentifier NVARCHAR(MAX),
            @leaderboardPoints DECIMAL(18,2) = 0,
            @leaderboardEventName NVARCHAR(MAX) = NULL,
            @isSelfEnrollmentAllowed BIT = 0,
            @competencyLevel INT,
            @searchKeyWords NVARCHAR(MAX) = NULL,
            @moduleTags NVARCHAR(MAX) = NULL,
            @udfValues NVARCHAR(MAX) = NULL,
            @moduleAttributeValues NVARCHAR(MAX) = NULL,
			@existingLeaderboardPoints  DECIMAL(18,2),
			@versionSetting NVARCHAR(MAX);


    -- Extract values from JSON and update variables
    IF ISJSON(@leaderboardDetails) = 1
    BEGIN
         SET @leaderboardPoints = CAST(JSON_VALUE(@leaderboardDetails, '$.points') AS DECIMAL(18,2));
         SET @leaderboardEventName = CAST(JSON_VALUE(@leaderboardDetails, '$.eventName') AS NVARCHAR(MAX));
    END
    
    SELECT
        @isSelfEnrollmentAllowed = ds.isSelfEnrollmentAllowed,
        @competencyLevel = ds.competencyLevel,
        @searchKeyWords = ds.searchKeyWords,
        @moduleTags = ds.moduleTags,
        @udfValues = ds.udfValues,
        @moduleAttributeValues = ds.moduleAttributeValues
        FROM OPENJSON(@discoverabilitySettings)
        WITH (
            isSelfEnrollmentAllowed BIT '$.isSelfEnrollmentAllowed',
            competencyLevel INT '$.competencyLevel',
            searchKeyWords NVARCHAR(MAX) '$.searchKeyWords',
            moduleTags NVARCHAR(MAX) '$.moduleTags' AS JSON,
            udfValues NVARCHAR(MAX) '$.udfValues' AS JSON,
            moduleAttributeValues NVARCHAR(MAX) '$.moduleAttributeValues' AS JSON
        ) ds
    WHERE ISJSON(@discoverabilitySettings) = 1;

	SELECT 
		@versionSetting = mm.versionSetting
	FROM OPENJSON(@moduleMetaData)
	WITH (
		versionSetting NVARCHAR(MAX) '$.versionSetting' AS JSON
	) AS mm
	WHERE ISJSON(@moduleMetaData) = 1;

	INSERT INTO #tblModuleIds
		SELECT 
			m.Module_Id
		FROM Modules m
        CROSS APPLY OPENJSON(@moduleIds)
        WITH(
            moduleId INT '$'
        ) AS mi
        WHERE mi.moduleId = m.Module_Id

	-- get the existing leaderboard points before updation , it is used to update the neccessary Leaderboard_Logs
    SET @existingLeaderboardPoints = (
		SELECT 
			ISNULL(Points,0)
		FROM Leaderboard_Points_Overrides 
		WHERE Event_Entity_Id = @moduleId 
		AND Event_Name = @leaderboardEventName
	);
	
	-- update the basic module details for all module versions  
	UPDATE m
		SET m.Module_Name = @moduleName,
			m.Module_Description = @moduleDescription,
            m.Updated_On = GETUTCDATE(),
			m.Module_Metadata = JSON_MODIFY(m.Module_Metadata,'$.versionSetting',JSON_QUERY(@versionSetting))
	FROM Modules m
	JOIN #tblModuleIds tmd ON tmd.moduleId = m.Module_Id

	-- update specific module details for current version only
	UPDATE m 
		SET m.Module_Metadata = @moduleMetaData,
			m.Module_Cost = @moduleCost,
			m.Allow_Self_Enrollment = @isSelfEnrollmentAllowed,
			m.Target_Competency_Level = @competencyLevel,
			m.Search_Keywords = @searchKeyWords
	FROM Modules m
	WHERE m.Module_Id = @moduleId

    --Wallet budget update logic    
	IF @rewardPoint IS NOT NULL OR @modulePrice IS NOT NULL
	BEGIN
		-- Populate module pricing values
		INSERT INTO #tblPopulatedModulePrice (modulePrice, rewardPoint)
		SELECT
			COALESCE(
				(CASE WHEN Module_Id = @moduleId THEN Cost_Per_Module END),
				(CASE WHEN Provider_Type = @moocPartnerId AND Module_Type = @moduleType THEN Cost_Per_Module END),
				(CASE WHEN Module_Type = @moduleType THEN Cost_Per_Module END)
			) AS modulePrice,
			COALESCE(
				(CASE WHEN Module_Id = @moduleId THEN Completion_Reward END),
				(CASE WHEN Provider_Type = @moocPartnerId AND Module_Type = @moduleType THEN Completion_Reward END),
				(CASE WHEN Module_Type = @moduleType THEN Completion_Reward END)
			) AS rewardPoint
		FROM 
			Wallet_Budget_Breakup
		WHERE 
			Module_Id = @moduleId
			OR (Provider_Type = @moocPartnerId AND Module_Type = @moduleType)
			OR Module_Type = @moduleType 
		
		-- update or insert the wallet budget table if populated moduleprice or rewardpoint are different from the user input
		IF EXISTS (SELECT 1 FROM #tblPopulatedModulePrice WHERE @rewardPoint <> rewardPoint OR @modulePrice <> modulePrice)
		BEGIN
			IF EXISTS ( SELECT 1 FROM Wallet_Budget_Breakup WHERE Module_Id = @moduleId )
			BEGIN
				UPDATE wbb 
					SET wbb.Cost_Per_Module = @modulePrice,
					wbb.Completion_Reward = @rewardPoint,
					wbb.Updated_Session_Id = @sessionIdentifier,
					wbb.Updated_On = GETUTCDATE()
				FROM Wallet_Budget_Breakup wbb
				WHERE wbb.Module_Id = @moduleId 
			END
			ELSE
			BEGIN 
				INSERT INTO Wallet_Budget_Breakup (Cost_Per_Module, Completion_Reward, Created_On, Module_Id, Updated_Session_Id, Updated_On) 
				VALUES (@modulePrice, @rewardPoint, GETUTCDATE(), @moduleId, @sessionIdentifier, GETUTCDATE())
			END
		END
	END

	--update leaderboard points and logs
	IF @leaderboardPoints >= 0 AND @leaderboardEventName IS NOT NULL
	BEGIN
		IF EXISTS ( SELECT 1 FROM Leaderboard_Points_Overrides WHERE Event_Entity_Id = @moduleId AND Event_Name = @leaderboardEventName)
		BEGIN
			UPDATE Leaderboard_Points_Overrides
				SET Points = @leaderboardPoints, Updated_On = GETUTCDATE()
			WHERE Event_Entity_Id = @moduleId AND Event_Name = @leaderboardEventName
		END
		ELSE
		BEGIN 
			INSERT INTO Leaderboard_Points_Overrides(Event_Entity_Id, Event_Name, Points, Updated_On)
			VALUES (@moduleId, @leaderboardEventName, @leaderboardPoints, GETUTCDATE());
		END
		
		IF @existingLeaderboardPoints <> @leaderboardPoints
		BEGIN
			SET @anyUserCompletedModule = 
				CASE 
					WHEN EXISTS (
						SELECT 1
						FROM Module_Audiences ma
						WHERE ma.Module_Id = @moduleId
						AND ma.Is_Complete = 1
					)
					THEN 1
					ELSE 0
				END;
			
			SET @eventIdentifier =
				CASE WHEN @leaderboardEventName = 'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
				     WHEN @leaderboardEventName = 'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
				END;

            IF @anyUserCompletedModule = 1
            BEGIN
                UPDATE ll 
                	SET ll.Points_Earned = @leaderboardPoints 
                FROM Leaderboard_Log ll 
                WHERE ll.Event_Entity_Id = @moduleId 
				AND ll.Event_Identifier = @eventIdentifier
                
                INSERT INTO #tblUserPoints(userId,points)
                SELECT 
                    L.User_Id, SUM(Points_Earned) AS Points
                FROM Leaderboard_Log L
                JOIN Module_Audiences ma  ON ma.User_Id = L.User_Id
				WHERE ma.Module_Id = @moduleId
                GROUP BY L.User_Id

                UPDATE L 
                SET Score = tup.points,
                Available_Points = (tup.points - L.Redeemed_Points),
                Updated_On = GETUTCDATE()
                FROM Leaderboard L 
                JOIN #tblUserPoints tup ON tup.userId = L.User_Id
            END		
		END
	END

	--checkAndSaveModuleTags
    IF ISJSON(@moduleTags) = 1
    BEGIN
        INSERT INTO #tblModuleTags
		SELECT 
			mtm.tagId
		FROM OPENJSON(@moduleTags) 
		WITH( tagId INT )mtm;

        DELETE mtm
        FROM Module_Tag_Mapping mtm
		WHERE mtm.Module_Id = @moduleId;

        INSERT INTO Module_Tag_Mapping (Tag_Id, Module_Id, Updated_On)
        SELECT
            tmt.tagId AS Tag_Id,
            @moduleId AS Module_Id,
            GETUTCDATE() AS Updated_On
        FROM #tblModuleTags tmt
    END

	--saveModuleUdfMapping
    IF ISJSON(@udfValues) = 1
    BEGIN 
        INSERT INTO #tblModuleUdfMappings 
        SELECT
            mudf.fieldId, mudf.listItemId
        FROM OPENJSON(@udfValues) 
        WITH(
            fieldId INT,
            listItemId INT
        )mudf
		WHERE mudf.listItemId <> 0;

        DELETE mudf
        FROM Module_User_Defined_Field_Associations mudf
		WHERE mudf.Module_Id = @moduleId

        INSERT INTO Module_User_Defined_Field_Associations (Field_Id, Module_Id, List_Item_Id, Updated_On)
        SELECT 
            tmum.fieldId, @moduleId, tmum.listItemId, GETUTCDATE()
        FROM #tblModuleUdfMappings tmum
    END

	--save module attributes
    IF ISJSON(@moduleAttributeValues) = 1
    BEGIN 
        INSERT INTO #tblModuleAttributes (attributeId, attributeValue)
            SELECT
				mav.attributeId,
                mav.attributeValue
            FROM OPENJSON(@moduleAttributeValues) 
            WITH(
                attributeId INT,
                attributeValue NVARCHAR(MAX)
            )mav;

        DELETE mav
        FROM Module_Attribute_Values mav
        WHERE mav.Module_Id = @moduleId 

        INSERT INTO Module_Attribute_Values (Module_Id, Attribute_Id, Attribute_Value, Updated_On)
            SELECT 
                @moduleId,
                tma.attributeId,
                tma.attributeValue,
                GETUTCDATE()
            FROM #tblModuleAttributes tma
    END
END
GO
