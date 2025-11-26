

IF COL_LENGTH('Skill_Users_Mapping', 'Meta_Data') IS NULL
	BEGIN
		ALTER TABLE Skill_Users_Mapping 
		ADD Meta_Data NVARCHAR(MAX) default N'{}'
	END
GO

IF COL_LENGTH('Skill_Users_Mapping_DELETED', 'Meta_Data') IS NULL
	BEGIN
		ALTER TABLE Skill_Users_Mapping_DELETED 
		ADD Meta_Data NVARCHAR(MAX) default N'{}'
	END
GO
---- End of Script 1


CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT,
 @enrollmentSource INT =  NULL    --    1 - ADD_SKILL_BUTTON 
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level,Meta_Data)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel,N'{"enrollmentSource": ' + CAST(@enrollmentSource as varchar(10)) +'}' from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
	UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIds)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END

  Select * from #tblUserIdsToInsert
END  

GO
---- End of Script 2


/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetFlashCardAnalyticsByUserCard]
GO
/****** Object:  StoredProcedure [dbo].[GetFlashCardAnalyticsByUserCard]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO




--Below Procedure is for get Flahcard analytics for users wrt their cards. Along with their UDF's.
--By Amrit
CREATE   procedure [dbo].[GetFlashCardAnalyticsByUserCard]
	@activityIds NVARCHAR(MAX),
	@adminUserId int,
	@searchString NVARCHAR(MAX) = null,
	@limit int,
	@offset int,

	@totalCount INT = 0 OUTPUT

AS
BEGIN

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @ColumnName2 AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX) 
DECLARE @searchQuery  AS NVARCHAR(MAX) 
DECLARE @OffSetQuery  AS NVARCHAR(MAX) 

if @searchString != ''
SET @searchQuery = 'WHERE  ( [User Full Name] like ''%' + @searchString + '%'') '
else 
SET @searchQuery = '';


SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @ColumnName2= ISNULL(@ColumnName2 + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblActivityIds
(
	Activity_Id INT
);

INSERT INTO #tblActivityIds
   SELECT Value from string_split(@activityIds,',');

CREATE TABLE #tmpFlashcardAnalyticsByUserCard (
	Card_Number int,
	User_Full_Name nvarchar(1000),
	Time_Spent decimal,
	User_Id int,
	Activity_Id int,
	Score nvarchar(5),
	Attempts int,
	Card_Type nvarchar(50)
)

INSERT INTO #tmpFlashcardAnalyticsByUserCard
SELECT 
	fauc.Card_Number,
	fauc.User_Full_Name,
	fauc.Time_Spent,
	fauc.User_Id,
	fauc.Activity_Id,
	fauc.Score,
	fauc.Attempts,
	fauc.Card_Type
FROM FlashCard_Analytics_By_User_Card_View as fauc
INNER JOIN #tblActivityIds on #tblActivityIds.Activity_Id = fauc.Activity_Id

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserIds
	(
		UserId INT
	)

	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		Select distinct User_Id
		from #tmpFlashcardAnalyticsByUserCard 
		JOIN #tblActivityIds on #tmpFlashcardAnalyticsByUserCard.Activity_Id = #tblActivityIds.Activity_Id
	END

CREATE TABLE #tblUserDetails
(
[User Full Name] NVARCHAR(200),
[User Name] NVARCHAR(200),
user_Id int,
[User Email] NVARCHAR(1000),
[Mobile Number] NVARCHAR(300),
Status NVARCHAR(200),
[Created On] Datetime
)

SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns

EXEC (@Query)

CREATE TABLE #tmpUserCardAnalytics (
User_Id int,
User_Full_Name NVARCHAR(1000),
analytics NVARCHAR(MAX)
)

Declare @userIds nvarchar(MAX)

insert into #tmpUserCardAnalytics
select  
fabuc.USER_ID,
fabuc.User_Full_Name,
(
	select 
		fabucc.Card_Number as cardNumber,
		fabucc.Time_Spent as timeSpent,
		fabucc.Score as score,
		fabucc.Attempts as attempts,
		fabucc.Card_Type as cardType,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as language 
	from #tmpFlashcardAnalyticsByUserCard as fabucc 
	where 
		fabucc.User_Id = fabuc.USER_ID 
		and fabucc.Activity_Id = fabuc.Activity_Id 
	order by fabucc.Card_Number for json PATH
) as analytics
from (
	SELECT DISTINCT USER_ID, Activity_Id, User_Full_Name
	FROM #tmpFlashcardAnalyticsByUserCard 
) as fabuc
INNER JOIN Module_Activities_Mapping mam on fabuc.Activity_Id = mam.Activity_ID
INNER JOIN #tblActivityIds ON fabuc.Activity_Id = #tblActivityIds.Activity_Id
where fabuc.User_Id in (select UserId from #tblUserIds)

select @userIds = coalesce(@userIds + ', ', '') + cast(User_Id as nvarchar(10))
from #tmpUserCardAnalytics


SET @Query = N'
INSERT into #tblUserDetails
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Full Name],
Users.User_Name as [User Name],
Users.User_Id as user_Id,
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
' + @ColumnName2 + '
from Users
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in ('+@userIds+')
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)

SET @Query = N'SET @totalCount  = (select  COUNT(DISTINCT tua.User_Id) from  #tmpUserCardAnalytics as tua join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+ @searchQuery+')'

EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;

if @limit != -1
SET @OffSetQuery = ' OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
else 
SET @OffSetQuery = ''

SEt @Query = 
N'
select 
tud.user_Id as userId,
tud.[User Full Name] as userFullName,
tud.[User Name] as userName,
tud.[User Email] as userEmail,
tud.Status as userStatus,
tua.analytics as analytics,
' + @ColumnName + '
from 
#tmpUserCardAnalytics as tua
join #tblUserDetails as tud  on tua.User_Id = tud.User_Id '+@searchQuery
+' order by tud.[User Full Name]' +@OffSetQuery

EXEC (@Query)

END
GO
---- End of Script 3
