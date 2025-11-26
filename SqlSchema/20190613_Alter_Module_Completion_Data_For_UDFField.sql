GO
/****** Object:  StoredProcedure [dbo].[GetCompletionDataForUDFField]    Script Date: 19-06-2019 13:19:45 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


ALTER     PROCEDURE [dbo].[GetCompletionDataForUDFField]
	@fieldId INT,
	@userId INT,
	@fieldValue NVARCHAR(300),
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@getTotalCount BIT, 
	@totalCount INT OUTPUT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCountQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames;


CREATE TABLE #tblModuleUserDetails
(
User_Id INT,
Module_Id INT,
Completion_Percentage INT,
IS_Complete NVARCHAR(300)
)
CREATE TABLE #tblTotalCount
(
	TotalCount INT
)

SET @Query =
N'
insert into #tblModuleUserDetails
select
		Module_Audiences.User_Id,
		Module_Audiences.Module_Id,
		Completion_Percentage,
		Is_Complete
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Users on Module_Audiences.User_Id = Users.User_Id
		inner join User_Meta_Data on Module_Audiences.User_Id = User_Meta_Data.User_Id
		where Users.User_Status != 2 and Field_Id = ' + cast(@fieldId as varchar(20)) + ' and
				(
		''' + ISNULL( cast(@fieldValue as varchar(20)),'0') + ''' = ''0''
		or 
			 Field_Value = ''' + ISNULL(@fieldValue,'0') + ''' 
	) and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3))) and 
		(
			' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
			OR
			Module_Audiences.User_Id IN (SELECT User_Id from dbo.GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
		)'

print @Query

Exec(@Query)


SET @Query = 
N'  select * from
(
		select 
		(First_Name + '' '' + Last_Name) as [User Name],
		User_Name as [User Id],
		Email,
		(
			select COUNT(distinct Module_Id) from #tblModuleUserDetails where User_Id = Users.User_Id
		)as Modules,
		(
			select AVG(Completion_Percentage) from #tblModuleUserDetails where User_Id = Users.User_Id
		)as [Completion Level],
		(
		select AVG(Completion_Percentage) from
		(
			select case when Is_Complete = 1 then Completion_Percentage else 0 end as Completion_Percentage from #tblModuleUserDetails where User_Id = Users.User_Id
		)a
		)as [Completion Ratio],
		Organisation_Meta_Data_Definitions.Field_Name as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		inner join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where Users.User_Id in (select distinct user_id from #tblModuleUserDetails) )as sourcetable
PIVOT
(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
	order by [' + ISNULL(@orderBy,'User Name') + '] ' + ISNULL(@orderByType,'Asc') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
 
EXEC(@Query)

IF @getTotalCount =1 
BEGIN

SET @totalCountQuery  =  N' select Count(distinct user_id) from #tblModuleUserDetails' 

insert into #tblTotalCount
	EXEC(@TotalCountQuery)

	SET @totalCount = (select TotalCount from #tblTotalCount)
print @totalCount
END
END



