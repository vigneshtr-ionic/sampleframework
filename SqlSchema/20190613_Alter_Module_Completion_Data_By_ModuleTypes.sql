GO
/****** Object:  StoredProcedure [dbo].[GetCompletionRatioByModuleTypes]    Script Date: 13-06-2019 16:09:35 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO




ALTER    PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]

@adminUserId INT
AS

BEGIN

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

select 
Type_Id as ModuleType,
Partner_Id as MoocPartnerId,
Partner_Name as MoocCourseProviderName,
(
	select COUNT(Module_Id) from Modules where Module_Type = moduleTypes.Type_Id
	and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
	and
	(
		(
			moduleTypes.Partner_Id is null
			and
			ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
			and
			moduleTypes.Type_Id <> 3
		)
		or
		(
			moduleTypes.Type_Id = 1 
			and
			moduleTypes.Partner_Id is not null
			and 
			IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
		)
		or
		(
			moduleTypes.Type_Id = 3
			and
			moduleTypes.Partner_Id is not null
			and
			exists
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
			)
		)
	)
) as ModuleCount,
(
	select COUNT(MA.User_Id) from Module_Audiences as MA
	inner join Modules on MA.Module_Id = Modules.Module_Id
	inner join Users as us on MA.User_Id = us.User_Id
	where Module_Type = Type_Id
	and us.User_Status != 2 and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
	and
	(
		@allowedUserIdsForAdminAccessCount = 0
		OR
		MA.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
	)
	and (Is_Complete = 0 and Completion_Percentage <= 0)
	and
	(
		(
			moduleTypes.Partner_Id is null
			and
			ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
			and
			moduleTypes.Type_Id <> 3
		)
		or
		(
			moduleTypes.Type_Id = 1 
			and
			moduleTypes.Partner_Id is not null
			and 
			IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
		)
		or
		(
			moduleTypes.Type_Id = 3
			and
			moduleTypes.Partner_Id is not null
			and
			exists
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
			)
		)
	)
) as NotStartedUserCount,
(
	select COUNT(MA.User_Id) from Module_Audiences as MA
	inner join Modules on MA.Module_Id = Modules.Module_Id
	inner join Users as us on MA.User_Id = us.User_Id
	where Module_Type = Type_Id
	and us.User_Status != 2 and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
	and
	(
		@allowedUserIdsForAdminAccessCount = 0
		OR
		MA.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
	)
	and (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	and
	(
		(
			moduleTypes.Partner_Id is null
			and
			ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
			and
			moduleTypes.Type_Id <> 3
		)
		or
		(
			moduleTypes.Type_Id = 1 
			and
			moduleTypes.Partner_Id is not null
			and 
			IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
		)
		or
		(
			moduleTypes.Type_Id = 3
			and
			moduleTypes.Partner_Id is not null
			and
			exists
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
			)
		)
	)
) as InProgressUserCount,
(
	select COUNT(MA.User_Id) from Module_Audiences as MA
	inner join Modules on MA.Module_Id = Modules.Module_Id
	inner join Users as us on MA.User_Id = us.User_Id
	where Module_Type = Type_Id
	and us.User_Status != 2 and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
	and
	(
		@allowedUserIdsForAdminAccessCount = 0
		OR
		MA.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
	)
	and (Is_Complete = 1 and Completion_Percentage > 0)
	and
	(
		(
			moduleTypes.Partner_Id is null
			and
			ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
			and
			moduleTypes.Type_Id <> 3
		)
		or
		(
			moduleTypes.Type_Id = 1 
			and
			moduleTypes.Partner_Id is not null
			and 
			IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
		)
		or
		(
			moduleTypes.Type_Id = 3
			and
			moduleTypes.Partner_Id is not null
			and
			exists
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
			)
		)
	)
) as CompletedUserCount,
0 as NotStartedWeightedAverage,
(
	(
		select SUM(Completion_Percentage) from
		(
			select AVG(Completion_Percentage) * COUNT(User_Id) as Completion_Percentage from Module_Audiences 
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			where Module_Type = Type_Id
			and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				OR
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
			)
			and (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			and
			(
				(
					moduleTypes.Partner_Id is null
					and
					ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
					and
					moduleTypes.Type_Id <> 3
				)
				or
				(
					moduleTypes.Type_Id = 1 
					and
					moduleTypes.Partner_Id is not null
					and 
					IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
				)
				or
				(
					moduleTypes.Type_Id = 3
					and
					moduleTypes.Partner_Id is not null
					and
					exists
					(
						SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
					)
				)
			)
			group by Module_Audiences.Module_Id
		)a
	)	
	/
	(
		select SUM(User_Count) from
		(
			select COUNT(User_Id) as User_Count from Module_Audiences 
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			where Module_Type = Type_Id
			and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				OR
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
			)
			and (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			and
			(
				(
					moduleTypes.Partner_Id is null
					and
					ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
					and
					moduleTypes.Type_Id <> 3
				)
				or
				(
					moduleTypes.Type_Id = 1 
					and
					moduleTypes.Partner_Id is not null
					and 
					IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
				)
				or
				(
					moduleTypes.Type_Id = 3
					and
					moduleTypes.Partner_Id is not null
					and
					exists
					(
						SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
					)
				)
			)
			group by Module_Audiences.Module_Id
		)a
	)
	
) as InProgressWeightedAverage,
(
	(
		select SUM(Completion_Percentage) from
		(
			select AVG(Completion_Percentage) * COUNT(User_Id) as Completion_Percentage from Module_Audiences 
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			where Module_Type = Type_Id
			and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				OR
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
			)
			and (Is_Complete = 1 and Completion_Percentage > 0)
			and
			(
				(
					moduleTypes.Partner_Id is null
					and
					ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
					and
					moduleTypes.Type_Id <> 3
				)
				or
				(
					moduleTypes.Type_Id = 1 
					and
					moduleTypes.Partner_Id is not null
					and 
					IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
				)
				or
				(
					moduleTypes.Type_Id = 3
					and
					moduleTypes.Partner_Id is not null
					and
					exists
					(
						SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
					)
				)
			)
			group by Module_Audiences.Module_Id
		)a
	)	
	/
	(
		select SUM(User_Count) from
		(
			select COUNT(User_Id) as User_Count from Module_Audiences 
			inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
			where Module_Type = Type_Id
			and (Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3)))
			and
			(
				@allowedUserIdsForAdminAccessCount = 0
				OR
				Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId))
			)
			and (Is_Complete = 1 and Completion_Percentage > 0)
			and
			(
				(
					moduleTypes.Partner_Id is null
					and
					ISNULL(IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)),0) = 0
					and
					moduleTypes.Type_Id <> 3
				)
				or
				(
					moduleTypes.Type_Id = 1 
					and
					moduleTypes.Partner_Id is not null
					and 
					IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = moduleTypes.Partner_Id
				)
				or
				(
					moduleTypes.Type_Id = 3
					and
					moduleTypes.Partner_Id is not null
					and
					exists
					(
						SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId and Partner_Id = moduleTypes.Partner_Id
					)
				)
			)
			group by Module_Audiences.Module_Id
		)a
	)
	
) as CompletedWeightedAverage
from
(
	select 
	Type_Id,
	null as Partner_Id,
	null as Partner_Name
	from 
	Constants_Module_Types where Type_Id <> 3

	UNION


	select distinct Module_Type,Partner_Id,Partner_Name from MOOC_Partners inner join Modules on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id

	UNION

	select distinct Module_Type,MOOC_PARTNERS.Partner_Id,Partner_Name from MOOC_PARTNERS
	inner join MOOC_Course_Catalog on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id
	inner join Modules on MOOC_Course_ID = Module_LessonId where Module_Type = 3
) moduleTypes
END

