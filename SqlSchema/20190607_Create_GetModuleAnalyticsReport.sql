-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      Arun Jayarama
-- Create Date: 7th June 2019
-- Description: Get module analytics for a given module
-- =============================================
CREATE PROCEDURE GetModuleAnalyticsReport
(
    -- Add the parameters for the stored procedure here
    @moduleId int,
	@details bit,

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
	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @whereQuery NVARCHAR(MAX)
	DECLARE @udfFilterQuery NVARCHAR(MAX)
	DECLARE @countQuery NVARCHAR(MAX)

	CREATE TABLE #tblTotalCount
	(
		TotalCount INT,
		CompletedCount INT,
		InProgressCount INT,
		NotStartedCount INT
	)

    -- Insert statements for procedure here
	SELECT @ColumnName= ISNULL(@ColumnName + ',','') + QUOTENAME(Field_ID)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames ORDER BY Field_Id
    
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
		select 
			(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [userfullname],
			Users.User_Name as [username],
			Users.User_Id as [userid],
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
			case 
				when (Is_Complete = 1 and Completion_Percentage > 0) then 
					''Completed''
				when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
			Is_Complete as [iscomplete],
			Organisation_Meta_Data_Definitions.Field_Id as fieldId,
			case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Users on Module_Audiences.User_Id = Users.User_Id
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where Module_Audiences.Module_Id = ' + cast(@moduleId as varchar(10)) + '
		' + @whereQuery + '
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable where 1 = 1'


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
	print @Query
	EXEC(@Query)

	select 
		ISNULL(TotalCount, 0) TotalCount,
		ISNULL(CompletedCount, 0) CompletedCount,
		ISNULL(InProgressCount, 0) InProgressCount,
		ISNULL(NotStartedCount, 0) NotStartedCount
	from #tblTotalCount

END
GO
