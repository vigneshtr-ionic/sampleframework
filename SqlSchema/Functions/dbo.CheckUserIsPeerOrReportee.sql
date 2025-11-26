CREATE OR ALTER FUNCTION [dbo].[CheckUserIsPeerOrReportee] 
(
    @userId INT,
    @managerTypeId INT,
    @userIdToCheck INT
)
RETURNS BIT
AS
BEGIN
	DECLARE @result BIT;

    -- Retrieve the fetch reportee level from the kpi configuration
    DECLARE @levelsToCheck INT = (
		SELECT 
			ISNULL(JSON_VALUE(Setting_Value,'$.kpiConfiguration.reporteeFetchLevel'),0) 
		FROM Application_settings 
		WHERE Setting_Id = 42
	);
	IF @levelsToCheck = 0
		SET @result = CAST(1 AS BIT)
	ELSE
		BEGIN
			DECLARE @managerId INT = 0;

			-- Retrieve the peer coaching enabled value from client entitlements
			DECLARE @isPeerCoachingEnabled BIT = (
				SELECT 
					ISNULL(JSON_VALUE(Setting_Value,'$.appEntitlements.peerCoachingEnabled'),CAST(0 AS BIT)) 
					FROM Application_settings 
					WHERE Setting_Id = 42
			);

			-- Declare a table variable to store peer/reportee user ID's
			DECLARE @tblUserPeersAndReportees TABLE (
				userId INT
			);

			-- Find the manager ID for the specified user ID and manager type ID
			SELECT 
				@managerId = um.Manager_Id
			FROM User_Managers um
			WHERE um.User_Id = @userId
			AND um.Manager_Type_Id = @managerTypeId;

			-- Set managerId to specified User ID if managerId is 0 or peer coaching is disabled 
			-- This will fetch only the reportees (direct/indirect)
			IF @managerId = 0 OR @isPeerCoachingEnabled = 0
				SET @managerId = @userId
		
			-- Recursive CTE to retrieve reportees of the specified user ID
			;WITH ReporteeHierarchy AS (
				SELECT 
					user_Id, manager_Id, 1 AS level
				FROM User_Managers
				WHERE manager_Id = @managerId
				AND Manager_Type_Id = @managerTypeId

				UNION ALL

				SELECT 
					um.user_Id, um.manager_Id, rh.level + 1
				FROM User_Managers um
				INNER JOIN ReporteeHierarchy rh ON um.manager_Id = rh.user_Id
				WHERE um.Manager_Type_Id = @managerTypeId
				AND rh.level < @levelsToCheck
			)

			INSERT INTO @tblUserPeersAndReportees
				SELECT DISTINCT user_Id FROM ReporteeHierarchy;

			-- Check if @userIdToCheck is present in the table variable @tblUserPeersAndReportees
			SET @result = CASE WHEN EXISTS (SELECT 1 FROM @tblUserPeersAndReportees WHERE userId = @userIdToCheck) THEN CAST(1 AS BIT) ELSE CAST (0 AS BIT) END;
		END
            
    RETURN @result
END

Go
