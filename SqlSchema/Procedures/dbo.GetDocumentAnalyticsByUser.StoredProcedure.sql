CREATE OR ALTER  PROCEDURE [dbo].[GetDocumentAnalyticsByUser] 
  @activityIds NVARCHAR(MAX),
  @adminUserId INT,
  @offset INT = 0,
  @rowCount INT = 0,
 @totalUserCount INT = 0 OUTPUT
AS
BEGIN

DECLARE @UdfColumnName AS NVARCHAR(MAX);
DECLARE @Query AS NVARCHAR(MAX)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

CREATE TABLE #analyticDetails
(
  userId INT,
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  completedOn DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT 
SET @allowedUserCount = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
END


CREATE TABLE #tblUserIds 
( 
	UserId INT 
);

CREATE TABLE #tblActivityUsers
(
  Activity_ID INT,
  User_Id INT
);


INSERT INTO #tblActivityUsers
Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
JOIN #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId

INSERT INTO #tblUserIds
Select Distinct User_ID from #tblActivityUsers


DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
		+ QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
		+ columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
User_Status INT
)
SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
EXEC(@Query)

SET @Query =
N'
insert into #tblUserDetails
select * from
(
select 
Users.User_Id,
User_Status,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Users
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
'
EXEC(@Query)

INSERT INTO #analyticDetails
Select u.user_Id as userId,
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		inner join #tblActivityIds
		on #tblActivityIds.Activity_ID = Learner_Activity_Analytics.Activity_Id
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where CAST(value AS BIGINT) > 0
		)
		as pageViews
		where Learner_Activity_Analytics.Activity_Id = actUsers.Activity_Id and Learner_Activity_Analytics.User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
lac.Completed_On as completedOn,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
LEFT JOIN Learner_Activity_Completion lac on actUsers.Activity_Id = lac.Activity_Id AND actUsers.User_Id = lac.User_Id
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id,lac.Completed_On



SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id
'+
IIF('true' = @ColumnEncrytpionEnabled,' ORDER BY users.UPDATED_ON',' ORDER BY Display_Name')
+'
OFFSET '+ (cast(@offset as varchar(10))) +
' Rows FETCH NEXT '+ (cast(@rowCount as varchar(10))) +' ROWS ONLY'

EXEC(@Query)

END
ELSE
BEGIN
SET @Query =
N'
Select 
userId,
users.User_Name as userName,
users.First_Name as firstName,
users.Display_Name as userFullName,
users.Last_Name as lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
inner join users on u.user_Id = users.User_Id'

EXEC(@Query)
END
END
GO