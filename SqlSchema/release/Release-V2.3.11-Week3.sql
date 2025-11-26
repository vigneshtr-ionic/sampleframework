

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- Utility PROCEDURE to set a Banner text against a language
CREATE OR ALTER   PROCEDURE [dbo].[UTIL_SetBannerTextForLanguage]
	@languageIdentifier AS NVARCHAR(20),
	@bannerId AS INT,
	@bannerText AS NVARCHAR(4000),
	@bannerMobileText AS NVARCHAR(4000),
	@bannerMobileAttribute AS NVARCHAR(100) = 'mobileText',
	@bannerAttribute AS NVARCHAR(100) = 'text'
AS
BEGIN
	--DECLARE @languageIdentifier AS NVARCHAR(20) = 'in-tl'
	--DECLARE @bannerId AS INT =  3
	--DECLARE @bannerText AS NVARCHAR(MAX) = N'தமிழ் முகப்பு வரி '
	--DECLARE @bannerAttribute AS NVARCHAR(100) = 'text'

	DECLARE @bannersConfig NVARCHAR(MAX) = (
		SELECT JSON_Query(Setting_Value, '$.learnerLandingPage.default.banners') 
		FROM Application_Settings where Setting_Id = 34
	);

	DROP TABLE IF EXISTS #bannersById

	SELECT bannerId, bannerConfig 
	INTO #bannersById
	FROM OPENJSON(@bannersConfig, '$') 
	WITH (
		bannerId INT,
		bannerConfig NVARCHAR(MAX) N'$' AS JSON
    );


	DECLARE @bannerConfig NVARCHAR(MAX) = '';
	SELECT @bannerConfig = bannerConfig FROM #bannersById
	WHERE bannerId = @bannerId;

	IF JSON_QUERY(@bannerConfig, '$.localeSettings') IS NULL OR
		JSON_QUERY(@bannerConfig, '$.localeSettings') = ''
	BEGIN
		SET @bannerConfig = 
			JSON_MODIFY(@bannerConfig, '$.localeSettings', JSON_QUERY('{}'));
	END
	DECLARE @jsonObjPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"');
	IF JSON_QUERY(@bannerConfig, @jsonObjPath) IS NULL OR
		JSON_QUERY(@bannerConfig, @jsonObjPath) = ''
	BEGIN
		SET @bannerConfig = 
			JSON_MODIFY(@bannerConfig, @jsonObjPath, JSON_QUERY('{}'));
	END
	DECLARE @jsonPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"."', @bannerAttribute, '"');
	DECLARE @jsonMobilePath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"."', @bannerMobileAttribute, '"');
	SET @bannerConfig = 
		JSON_MODIFY(@bannerConfig, @jsonPath, @bannerText);

	SET @bannerConfig = 
		JSON_MODIFY(@bannerConfig, @jsonMobilePath, @bannerMobileText);

	UPDATE #bannersById 
	SET bannerConfig = @bannerConfig
	WHERE bannerId = @bannerId;

	SET @bannersConfig = '';
	SELECT @bannersConfig = @bannersConfig + CONCAT(bannerConfig, ',') 
	FROM #bannersById;

	SET @bannersConfig = '[' + SUBSTRING(@bannersConfig, 0, LEN(@bannersConfig)) + ']';


	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.banners', JSON_QUERY(@bannersConfig))
	WHERE Setting_Id = 34;

	PRINT CONCAT('COMPLETED --- Setting ', @bannerAttribute, ' = ', @bannerText, ' for "', @bannerId , '" Banner and "', @languageIdentifier, '" language');

END


---- End of Script 1


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- Utility PROCEDURE to set a Banner text against a language
CREATE OR ALTER   PROCEDURE [dbo].[UTIL_SetBannerTextForLanguage]
	@languageIdentifier AS NVARCHAR(20),
	@bannerId AS INT,
	@bannerText AS NVARCHAR(4000),
	@bannerMobileText AS NVARCHAR(4000),
	@bannerMobileAttribute AS NVARCHAR(100) = 'mobileText',
	@bannerAttribute AS NVARCHAR(100) = 'text'
AS
BEGIN
	--DECLARE @languageIdentifier AS NVARCHAR(20) = 'in-tl'
	--DECLARE @bannerId AS INT =  3
	--DECLARE @bannerText AS NVARCHAR(MAX) = N'தமிழ் முகப்பு வரி '
	--DECLARE @bannerAttribute AS NVARCHAR(100) = 'text'

	DECLARE @bannersConfig NVARCHAR(MAX) = (
		SELECT JSON_Query(Setting_Value, '$.learnerLandingPage.default.banners') 
		FROM Application_Settings where Setting_Id = 34
	);

	DROP TABLE IF EXISTS #bannersById

	SELECT bannerId, bannerConfig 
	INTO #bannersById
	FROM OPENJSON(@bannersConfig, '$') 
	WITH (
		bannerId INT,
		bannerConfig NVARCHAR(MAX) N'$' AS JSON
    );


	DECLARE @bannerConfig NVARCHAR(MAX) = '';
	SELECT @bannerConfig = bannerConfig FROM #bannersById
	WHERE bannerId = @bannerId;

	IF JSON_QUERY(@bannerConfig, '$.localeSettings') IS NULL OR
		JSON_QUERY(@bannerConfig, '$.localeSettings') = ''
	BEGIN
		SET @bannerConfig = 
			JSON_MODIFY(@bannerConfig, '$.localeSettings', JSON_QUERY('{}'));
	END
	DECLARE @jsonObjPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"');
	IF JSON_QUERY(@bannerConfig, @jsonObjPath) IS NULL OR
		JSON_QUERY(@bannerConfig, @jsonObjPath) = ''
	BEGIN
		SET @bannerConfig = 
			JSON_MODIFY(@bannerConfig, @jsonObjPath, JSON_QUERY('{}'));
	END
	DECLARE @jsonPath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"."', @bannerAttribute, '"');
	DECLARE @jsonMobilePath NVARCHAR(1000) = CONCAT('$.localeSettings."', @languageIdentifier, '"."', @bannerMobileAttribute, '"');
	SET @bannerConfig = 
		JSON_MODIFY(@bannerConfig, @jsonPath, @bannerText);

	SET @bannerConfig = 
		JSON_MODIFY(@bannerConfig, @jsonMobilePath, @bannerMobileText);

	UPDATE #bannersById 
	SET bannerConfig = @bannerConfig
	WHERE bannerId = @bannerId;

	SET @bannersConfig = '';
	SELECT @bannersConfig = @bannersConfig + CONCAT(bannerConfig, ',') 
	FROM #bannersById;

	SET @bannersConfig = '[' + SUBSTRING(@bannersConfig, 0, LEN(@bannersConfig)) + ']';


	UPDATE Application_Settings 
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.banners', JSON_QUERY(@bannersConfig))
	WHERE Setting_Id = 34;

	PRINT CONCAT('COMPLETED --- Setting ', @bannerAttribute, ' = ', @bannerText, ' for "', @bannerId , '" Banner and "', @languageIdentifier, '" language');

END


---- End of Script 2


CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@searchText NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END


    if (@isUDFFilterToBeApplied = 1 and @udfFilterJson is not null) or @searchText is not null
        BEGIN
            CREATE TABLE #tblFilteredUserIds
            (
                User_Id INT
            )
            insert into #tblFilteredUserIds
                exec FilterUserIds @udfFilterJson, null, null, null, null, @adminUserId, null, null, null, null, null,
                     null, null, null, @searchText, null

SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'


SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
 JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
 JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where  Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''

EXEC(@Query)

SET @Query = 
N'
select 
qsv.ActivityId as quizId,
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
(
select count(1)+1 from Quiz_Participants_Past_Attempts
JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_User_Id = us.user_id
) as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+  @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)
END
GO
---- End of Script 3
