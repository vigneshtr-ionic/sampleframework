SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
(
	@skillId int,
	@roleName NVARCHAR(MAX) = null,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

		--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,

	@totalCount INT = 0 OUTPUT,
	@searchCount INT = 0 OUTPUT
)
AS
BEGIN


DECLARE @Query AS NVARCHAR(MAX);
DECLARE @whereQuery AS NVARCHAR(MAX);
DECLARE @udfFilterQuery AS NVARCHAR(MAX);
DECLARE @groupByQuery AS NVARCHAR(MAX);
DECLARE @TableCreateColumns AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblUserIds
(
	UserId INT
)


	INSERT INTO #tblUserIds
	SELECT User_Id 
	FROM Skill_Users_Mapping
	WHERE Skill_ID = @skillId


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') + QUOTENAME(Field_ID)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id

	SELECT @TableCreateColumns = ISNULL(@TableCreateColumns + ',','')  + QUOTENAME(Field_ID) + ' NVARCHAR(500) '
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id
    
	CREATE TABLE #tblUserUDFs
	(
		[userfullname] NVARCHAR(500),
		[username] NVARCHAR(200),
		[userid] int
	)

	SET @Query = 'ALTER TABLE #tblUserUDFs ADD ' + @TableCreateColumns
	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserUDFs
	SELECT * FROM 
	(
		SELECT (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [userfullname],
				u.User_Name as [username],
				u.User_Id as [userid],
				omdd.Field_Id as fieldId,
				case when lower(Field_Type) = ''string'' then umd.Field_Value else List_Item_Value end as fieldValue
		FROM Users u
		left join User_Meta_Data umd on u.User_Id = umd.User_Id
		left join Organisation_Meta_Data_Definitions omdd on umd.Field_Id = omdd.Field_Id
		left join User_Defined_Fields_List_Master 
			on umd.Field_Id = User_Defined_Fields_List_Master.Field_Id 
			and umd.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(500))
		WHERE u.User_Id in (SELECT UserId from #tblUserIds)
	) as UserDetails
	PIVOT 
	(
	MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable'

	EXEC(@Query)

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))
	SET @firstname = RTRIM(LTRIM(ISNULL(@firstname, '')))
	SET @lastname = RTRIM(LTRIM(ISNULL(@lastname, '')))
	SET @userId = RTRIM(LTRIM(ISNULL(@userId, ''))) 
	SET @email = RTRIM(LTRIM(ISNULL(@email, '')))

	if @roleName != null or @roleName != ''
	BEGIN
	SET @whereQuery += ' and Skill_User_Role_Name = '''+ @roleName + ''''
	END 

	SET @Query = N'SET @totalCount = (select COUNT(DISTINCT User_Id) from Skill_Users_Mapping where skill_id = '+cast(@skillId as varchar(20))+' '+@whereQuery+' )'

	EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;


	if @searchString = ''
	BEGIN
		if @firstname <> '' 
			SET @whereQuery += ' and first_name like ''%' + @firstname + '%'' '

		if @lastname <> '' 
			SET @whereQuery += ' and last_name like ''%' + @lastname + '%'' '

		if @userId <> '' 
			SET @whereQuery += ' and user_name like ''%' + @userId + '%'' '

		if  @email <> '' 
			SET @whereQuery += ' and email like ''%' + @email + '%'' '
	END
	ELSE
		SET @whereQuery += ' and ( first_name like ''%' + @searchString + '%'' 
			or last_name like ''%' + @searchString + '%'' 
			or user_name like ''%' + @searchString + '%'' 
			or email like ''%' + @searchString + '%'' ) '


SET @groupByQuery = ' group by UserId,FirstName,LastName,ProfilePic,Email,UserName,userFullName,userProfileLinks,userStatus,searchScore';

Create Table #tmpFilteredUsers
(
UserId int,
Skill_User_Role_Name NVARCHAR(MAX),
FirstName NVARCHAR(MAX),
LastName NVARCHAR(MAX),
ProfilePic NVARCHAR(MAX),
Email NVARCHAR(MAX),  
UserName NVARCHAR(MAX),
userFullName NVARCHAR(MAX),
userProfileLinks NVARCHAR(MAX),
userStatus int,
searchScore int
)

SET @Query = 
N'
insert into #tmpFilteredUsers
select
Skill_Users_Mapping.User_Id as UserId,
Skill_Users_Mapping.Skill_User_Role_Name,
Users.First_Name as FirstName,
Users.Last_Name as LastName,
Users.Profile_Pic as ProfilePic,
Users.Email as Email,
Users.User_Name as UserName,
(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as userFullName,
Users.User_Profile_Links as userProfileLinks,
Users.User_Status as userStatus,
0 as searchScore
from
Skill_Users_Mapping
inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id
where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery

	if @udfFilters is not null and ISJSON(@udfFilters) = 1
	BEGIN
		SET @udfFilterQuery = (
			select string_agg(whereclause, ' and ')
			from (
				select
					concat( '[', Field_Id, '] in ( ', 
						string_agg(
							'''' + list_item_value + '''', ','
						) 
					, ') ') whereclause,
					1 dummyColumn
				from (

					select List_Item_Value, Field_Id
					from openjson( @udfFilters)
						with (
							fieldId int,
							fieldType nvarchar(50),
							stringVal nvarchar(200),
							listVal nvarchar(max)
						) as udfFilter
					inner join User_Defined_Fields_List_Master on User_Defined_Fields_List_Master.Field_Id = Field_Id
					where list_item_id in ( (select * from STRING_SPLIT(listVal, ',')))
					and fieldType = 'List'
				) as filters
				group by Field_Id
				union
				select concat('[', fieldId, '] like ''%' + stringVal + '%''') whereclause,
					1 dummyColumn
				from openjson( @udfFilters)
					with (
						fieldId int,
						fieldType nvarchar(50),
						stringVal nvarchar(200),
						listVal nvarchar(max)
					) as udfFilter
				where fieldType = 'String'
			) listFilters group by dummyColumn
		)
		if LTRIM(rtrim(@udfFilterQuery)) <> ''
			SET @Query =  @Query + ' and ' + @udfFilterQuery + ' '
	END

	EXEC (@Query)

	SET @searchCount = (Select count(DISTINCT UserId) from #tmpFilteredUsers);

	SET @Query =
	N'
	select 
	UserId,
	FirstName,
	LastName,
	ProfilePic,
	Email,
	UserName,
	userFullName,
	userProfileLinks,
	userStatus,
	searchScore,
	ISNULL(STRING_AGG(Skill_User_Role_Name,'',''),'''') as RoleName
	from 
	#tmpFilteredUsers
	'
	SET @Query = @Query  + @groupByQuery +' order by userFullName OFFSET '+cast(@offset as varchar(20))+' ROWS FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'

	EXEC (@Query)
	
END

GO