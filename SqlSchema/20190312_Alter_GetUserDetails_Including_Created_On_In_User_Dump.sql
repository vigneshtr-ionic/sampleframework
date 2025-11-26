ALTER   PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT
AS
BEGIN

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));



SET @Query = 
N'
select * from
	(
		select 
		(First_Name + '' '' + Last_Name) as [User Name],
		Users.User_Name as [User Id],
		Email as [User Email],
		case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
		Created_On as [Created On],
		Organisation_Meta_Data_Definitions.Field_Name as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and 
		(
			' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
			OR
			Users.User_Id IN (SELECT User_Id from dbo.GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(20)) + '))
		)
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
order by [User Name]'


EXEC(@Query)

END