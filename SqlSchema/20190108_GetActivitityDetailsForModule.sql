CREATE OR ALTER PROCEDURE [dbo].[GetActivitityDetailsForModule]
	@moduleId INT
AS
BEGIN

		WITH cteModuleAudiences
		AS
		(
			select 
			Module_Id,
			User_Id,
			Completion_Percentage,
			Is_Complete
			from Module_Audiences where Module_Id = @moduleId
		)
	

		select 
		Activities.Activity_Id as ActivityId,
		Activity_Name as ActivityName,
		Activity_Type_Id as ActivityTypeId,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences
		) as UserCount,
		(
			select COUNT(DISTINCT User_Id) from Learner_Activity_Completion
			where Activity_Id = Activities.Activity_Id
		) as CompletionCount,
		(
			select COUNT(DISTINCT User_Id) from Learner_Activity_Analytics
			where Activity_Id = Activities.Activity_Id and User_Id not in
			(
				select User_Id from Learner_Activity_Completion
				where Activity_Id = Activities.Activity_Id
			)
		) as InProgressCount,
		(
			select COUNT(DISTINCT User_Id) from cteModuleAudiences 
			where User_Id not in
			(
				select User_Id from Learner_Activity_Analytics 
				where Activity_Id = Activities.Activity_Id
			)
		) as NotStartedCount
		from Activities
		inner join Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		where Module_Id = @moduleId
END

GO