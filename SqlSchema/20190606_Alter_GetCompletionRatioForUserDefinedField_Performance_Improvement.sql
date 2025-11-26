ALTER   PROCEDURE [dbo].[GetCompletionRatioForUserDefinedField]
	@fieldId INT,
	@userId INT = null
AS
BEGIN

		--IF OBJECT_ID('tempdb..#cteAllowedUserIds') IS NOT NULL
		--DROP TABLE #cteAllowedUserIds

		CREATE TABLE #cteAllowedUserIds
		(
			User_Id INT
		)

		DECLARE @fieldType NVARCHAR(100)
		DECLARE @allowedUserIdsForAdminAccessCount INT 

		SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

		IF @allowedUserIdsForAdminAccessCount > 0
		BEGIN

			insert into #cteAllowedUserIds
			SELECT User_Id from GetAllowedUserIdsForAdminAccess(@userId)

		END

		SET @fieldType = (select Field_Type from Organisation_Meta_Data_Definitions where Field_Id = @fieldId);

		IF @fieldType = 'String'
		BEGIN
			select 
			ISNULL(Field_Value,'') as UDFName,
			Field_Value as UDFId,
			COUNT(Distinct Module_Audiences.User_Id) as LearnersCount,
			COUNT(Distinct Module_Audiences.Module_ID) as CoursesCount,
			AVG(Completion_Percentage) as AvgCompletionPercentage,
			AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as completionRatio
			from Module_Audiences
			inner join Modules on Module_Audiences.Module_ID = Modules.Module_ID
			inner join Users on Module_Audiences.User_Id = Users.User_Id
			inner join User_Meta_Data on User_Meta_Data.User_Id = Users.User_Id
			where User_Meta_Data.Field_Id = @fieldId and
			(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				or
				Module_Audiences.User_Id IN (SELECT User_Id from #cteAllowedUserIds)
			)
			group by Field_Value
		END
		ELSE
		BEGIN
			select 
			ISNULL(List_Item_Value,'') as UDFName,
			Field_Value as UDFId,
			COUNT(Distinct Module_Audiences.User_Id) as LearnersCount,
			COUNT(Distinct Module_Audiences.Module_ID) as CoursesCount,
			AVG(Completion_Percentage) as AvgCompletionPercentage,
			AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as completionRatio
			from Module_Audiences
			inner join Modules on Module_Audiences.Module_ID = Modules.Module_ID
			inner join Users on Module_Audiences.User_Id = Users.User_Id
			inner join User_Meta_Data on User_Meta_Data.User_Id = Users.User_Id
			left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Value = User_Defined_Fields_List_Master.List_Item_Id
			where User_Meta_Data.Field_Id = @fieldId and
			(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				or
				Module_Audiences.User_Id IN (SELECT User_Id from #cteAllowedUserIds)
			)
			group by Field_Value,List_Item_Value
		END

END

GO