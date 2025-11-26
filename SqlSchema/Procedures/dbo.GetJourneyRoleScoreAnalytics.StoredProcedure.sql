CREATE OR ALTER    PROCEDURE [dbo].[GetJourneyRoleScoreAnalytics]
	@journeyId INT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@adminUserId INT = null,
	@includeInactiveUsers BIT = 0

AS
BEGIN

DECLARE @query nvarchar(max);
DECLARE @fromQuery nvarchar(max) = '';
DECLARE @toQuery nvarchar(max) = '';

IF(@toTimePeriod IS NOT NULL)
BEGIN
	SET @toQuery = ' WHERE CONVERT(date,updatedOn) <= '''+CAST(@toTimePeriod as NVARCHAR(max))+''''
END

IF(@fromTimePeriod IS NOT NULL)
BEGIN
	SET @fromQuery = ' WHERE CONVERT(date,updatedOn) >= '''+CAST(@fromTimePeriod as NVARCHAR(max))+''''

	IF(@toTimePeriod IS NOT NULL)
	BEGIN
		SET @toQuery = ' AND CONVERT(date,updatedOn) <= '''+CAST(@toTimePeriod as NVARCHAR(max))+''''
	END
END


SET @query = '
		SELECT 
		AVG(userRoleScore) avgRoleScore,
		CONVERT(date,updatedOn) scoreDate,
		MIN(userRoleScore) minRoleScore,
		MAX(userRoleScore) maxRoleScore
		FROM #tmpUserRoleScoreData
		';
DECLARE @journeyLaunchedDate DATETIME = (SELECT JSON_VALUE(Journey_MetaData,'$.publishedOn') FROM Learner_Journeys where Journey_Id = @journeyId)

CREATE TABLE #tmpJourneyUsers
(
	userId INT
)

INSERT INTO #tmpJourneyUsers
exec FilterUserIds null,null,null,null,null,@adminUserId,null,null,null,null,null,null,@journeyId,@includeInactiveUsers,null,null

CREATE TABLE #tmpUserRoleScoreData
(
	userId int,
	userRoleScore decimal(18,2),
	updatedOn nvarchar(100)
)

INSERT INTO #tmpUserRoleScoreData
SELECT
User_Id,
Role_Fitment_Score,
GETUTCDATE()
FROM User_Role_Scores
INNER JOIN #tmpJourneyUsers on User_Role_Scores.User_Id = #tmpJourneyUsers.userId
UNION
SELECT
User_Id,
Role_Fitment_Score,
Updated_On
FROM User_Role_Scores_History
INNER JOIN #tmpJourneyUsers on User_Role_Scores_History.User_Id = #tmpJourneyUsers.userId

if(@fromTimePeriod IS NOT NULL AND @fromTimePeriod  > @journeyLaunchedDate)
BEGIN
	SET @fromQuery = ' WHERE CONVERT(date,updatedOn) >= '''+CAST(@fromTimePeriod as NVARCHAR(max))+''''
END
ELSE 
BEGIN
	SET @fromQuery = ' WHERE CONVERT(date,updatedOn) >= '''+CAST(@journeyLaunchedDate as NVARCHAR(max))+''''
END

SET @query = @query +' '+@fromQuery+@toQuery+' GROUP BY CONVERT(date,updatedOn)'

EXEC(@query)

END 
GO
