/****** Object:  StoredProcedure [dbo].[GetModuleAnalyticsReport]    Script Date: 21-08-2019 12:39:05 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:      Arun Jayarama
-- Create Date: 7th June 2019
-- Description: Get module analytics for a given module
-- =============================================
ALTER PROCEDURE [dbo].[GetModuleAnalyticsReport]
(
    -- Add the parameters for the stored procedure here
    @moduleId int,
	@details bit,
	@adminUserId INT = -1,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

	--Sorting Parameters
	@sortBy NVARCHAR(200) = 'username',
	@sortDirection NVARCHAR(10) = 'ASC',

	--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,

	--Status filter
	@status INT = -1
)
AS
BEGIN

	--Local variable
	DECLARE @Query AS NVARCHAR(MAX)
	DECLARE @TableCreateColumns AS NVARCHAR(MAX)
	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @whereQuery NVARCHAR(MAX)
	DECLARE @udfFilterQuery NVARCHAR(MAX)
	DECLARE @countQuery NVARCHAR(MAX)
	DECLARE @allowedUserIdsForAdminAccessCount INT 

	CREATE TABLE #tblTotalCount
	(
		TotalCount INT,
		CompletedCount INT,
		InProgressCount INT,
		NotStartedCount INT
	)

	CREATE TABLE #tblUserIds
	(
		UserId INT
	)

    -- Insert statements for procedure here
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Module_Audiences WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT User_Id 
		FROM Module_Audiences
		WHERE Module_Id = @moduleId
	END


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
		) as PivotTable
	'
	EXEC(@Query)

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))
	SET @firstname = RTRIM(LTRIM(ISNULL(@firstname, '')))
	SET @lastname = RTRIM(LTRIM(ISNULL(@lastname, '')))
	SET @userId = RTRIM(LTRIM(ISNULL(@userId, ''))) 
	SET @email = RTRIM(LTRIM(ISNULL(@email, '')))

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

	SET @Query = 
	N'
	select * from
	(
		select *,
			case 
				when (iscomplete = 1 and completedon is not null) then 
					''Completed''
				when (iscomplete = 0 and (completionpercentage > 0 or (moduletype = 1 and startedon is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status]
		from 
		(
			select 
				#tblUserUDFs.*,
				Published_On as [enrolledon],
				Enrollment_Type as [enrollmenttype], 
				Completion_Due_Date as [moduleduedate],
				case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id 
				)
				else
					null
				end as [startedon],
				Completed_On as [completedon],
				Completion_Percentage [completionpercentage],
				Is_Complete as [iscomplete],
				Modules.Module_Type as [moduletype]
			from Module_Audiences
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			inner join Users on Module_Audiences.User_Id = Users.User_Id
			inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id
			where Module_Audiences.Module_Id = ' + cast(@moduleId as varchar(10)) + '
			' + @whereQuery + '
		) as subquery
	) as sourcetable WHERE 1=1 
	'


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

	SET @countQuery = N'
		select 
			count(1) TotalCount,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @Query + ') as allAudience 
	'
	insert into #tblTotalCount EXEC(@countQuery)

	--if status filter is present 
	if @status <> -1
		if @status = 0
			SET @Query += ' and status = ''Not Started'''
		else if @status = 1
			SET @Query += ' and status = ''In Progress'''
		else if @status = 2
			SET @Query += ' and status = ''Completed'''

	if ISNULL(@sortBy, '') = ''
		SET @sortBy = 'username'
	SET @Query += N' order by [' + @sortBy + '] ' + ISNULL(@sortDirection, 'asc') + '
			offset ' + cast(@offset as varchar(50)) + ' rows'

	if @limit <> -1 
	begin
		SET @Query += ' fetch next ' + cast(@limit as varchar(50)) + ' rows only '
	end

	if @details = 0
		SET @Query = 'select userid from ( ' + @Query + ' ) as userList'

	EXEC(@Query)

	select 
		ISNULL(TotalCount, 0) TotalCount,
		ISNULL(CompletedCount, 0) CompletedCount,
		ISNULL(InProgressCount, 0) InProgressCount,
		ISNULL(NotStartedCount, 0) NotStartedCount
	from #tblTotalCount

	DROP TABLE #tblTotalCount
	DROP TABLE #tblUserUDFs
	DROP TABLE #tblUserIds

END

GO


