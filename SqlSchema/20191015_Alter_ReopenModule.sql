
ALTER  PROCEDURE [dbo].[ReopenModule]
	@moduleId INT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION
		
		DECLARE @moduleConsumptionCount INT
		DECLARE @moduleState INT

		SET @moduleConsumptionCount = (Select count(*) from Module_Activities_Mapping map
		join Learner_Activity_Analytics laa on map.activity_id = laa.Activity_Id 
		where Module_ID = @moduleId)

		IF @moduleConsumptionCount > 0
		  SET @moduleState = 3
		ELSE
		  SET @moduleState = 1
		UPDATE Modules SET Module_State = @moduleState,Updated_On = GETUTCDATE() WHERE Module_Id=@moduleId

	COMMIT TRANSACTION
	SELECT @moduleState	
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO


