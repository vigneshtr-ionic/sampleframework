CREATE OR ALTER PROCEDURE UpdateSameGroupActivitySettings
	@groupId VARCHAR(100),
	@isMandatory BIT,
	@estimatedDuration INT,
	@activityType INT,
	@isDownloadable BIT,
	@activityMeta VARCHAR(MAX) = '',
	@isRevealed BIT = 0
AS
BEGIN

   -- Assignment Activity settings not included here, since the language option is not done yet --

   UPDATE Activities SET Is_Mandatory = @isMandatory, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   -- Estimated duration should not be updated for Video/Youtube/Interactive Activity
   IF(@activityType != 8 AND @activityType != 11 AND @activityType != 9)
    BEGIN 
   UPDATE Activities SET  Estimated_Duration = @estimatedDuration, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END

   IF(@activityType = 1 OR @activityType = 8 OR @activityType = 9)
   BEGIN 

      UPDATE Activities SET Is_Downloadable = @isDownloadable WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

     UPDATE Document_Activity_Details SET Is_Downloadable = @isDownloadable,Updated_On = GETUTCDATE()
	 WHERE Activity_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
   IF(@activityType = 3)
   BEGIN
   UPDATE Activities SET Activity_Meta_Information = @activityMeta, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   UPDATE Quizzes SET Is_Revealed = @isRevealed,Quiz_Metadata = @activityMeta, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
GO
