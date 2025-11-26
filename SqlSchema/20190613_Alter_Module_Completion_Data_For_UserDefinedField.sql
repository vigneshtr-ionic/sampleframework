GO
/****** Object:  StoredProcedure [dbo].[GetCompletionRatioForUserDefinedField]    Script Date: 13-06-2019 15:21:20 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


ALTER   PROCEDURE [dbo].[GetCompletionRatioForUserDefinedField]
	@fieldId INT,
	@userId INT = null
AS
BEGIN

		DECLARE @fieldType NVARCHAR(100)
		DECLARE @allowedUserIdsForAdminAccessCount INT 

		SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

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
			where User_Meta_Data.Field_Id = @fieldId and Users.User_Status != 2 and
			(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				or
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@userId))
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
			where User_Meta_Data.Field_Id = @fieldId and Users.User_Status != 2 and
			(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				or
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@userId))
			)
			group by Field_Value,List_Item_Value
		END


END



