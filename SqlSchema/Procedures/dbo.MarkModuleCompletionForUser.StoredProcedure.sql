/****** Object:  StoredProcedure [dbo].[InsertActivityUsageRecordsForModuleUser]    Script Date: 6/9/2020 12:09:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[MarkModuleCompletionForUser]
  @ModuleId INT,
  @UserId INT,
  @completionDate DateTime = NULL
AS
BEGIN
  DECLARE @ActivityId INT;
  DECLARE @ActivityCount INT = 0;
  DECLARE @CompletedOn DATETIME = ISNULL(@completionDate,GETUTCDATE());
  DECLARE @totalEstimatedDurationForActivities INT = 0;
  DECLARE @DocumentActivityType INT = 1;
  DECLARE @VideoActivityType INT = 8;

  DECLARE db_cursor CURSOR FOR
  SELECT Activity_ID
    FROM Module_Activities_Mapping
    WHERE Module_ID = @ModuleId;

  OPEN db_cursor
  FETCH NEXT FROM db_cursor INTO @ActivityId

  WHILE @@FETCH_STATUS = 0
  BEGIN

    DECLARE @AccessedOn DATETIME;
    DECLARE @StartTime DATETIME;
    DECLARE @estimatedDuration INT;
    DECLARE @activityType INT;
    DECLARE @volume INT;
    DECLARE @metaData NVARCHAR(MAX)= '';

    SELECT @estimatedDuration = Estimated_Duration,
        @activityType = Activity_Type_ID,
        @volume = Activity_Volume
      FROM Activities 
      WHERE Activity_ID = @ActivityId;

    SET @totalEstimatedDurationForActivities = @totalEstimatedDurationForActivities + @estimatedDuration;
    SET @AccessedOn = ISNULL(@completionDate,GETUTCDATE());
    SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn);

    IF(@activityType = @DocumentActivityType)
    BEGIN

      DECLARE @sourceTable TABLE ( duration int );
      DECLARE @pageNo int = 1;
      DECLARE @durationPerPage int = ( @estimatedDuration * 1000 ) / @volume;

      WHILE(@pageNo <= @volume)
      BEGIN
        INSERT INTO @sourceTable VALUES(@durationPerPage);
        SET @pageNo = @pageNo + 1;
      END

      SELECT @metaData = N'[' + STRING_AGG(CAST(duration AS NVARCHAR(MAX)), ',') + ']' 
        FROM @sourceTable;

      DELETE FROM @sourceTable;
    END
    ELSE IF(@activityType = @VideoActivityType)
    BEGIN
      SET @metaData = N'[{"start":0,"end":'+(CAST(@estimatedDuration * 1000 AS NVARCHAR(MAX)))+'}]';
    END

    -- Insert into Learner_Activity_Analytics
    INSERT INTO [dbo].[Learner_Activity_Analytics]
      ([User_Id],
       [Activity_Id],
       [Start_Time],
       [End_Time],
       [Meta_Data],
       [Updated_On],
       [Is_Accessed_Online],
       [Time_Spent])
    VALUES
      (@UserId,
       @ActivityId,
       @StartTime,
       @AccessedOn,
       @metaData,
       @AccessedOn,
       1,
       @estimatedDuration);

    -- Insert into Learner_Activity_Completion
    INSERT INTO [dbo].[Learner_Activity_Completion]
      ([Activity_Id],
       [User_Id],
       [Completion_Metadata],
       [Is_Complete],
       [Completed_On],
       [Cumulative_Time_Spent],
       [Updated_On])
    VALUES
      (@ActivityId,
       @UserId,
       '',
       1,
       @CompletedOn,
       0,
       GETUTCDATE());

    FETCH NEXT FROM db_cursor INTO @ActivityId
  END

  CLOSE db_cursor
  DEALLOCATE db_cursor

  UPDATE Module_Audiences 
    SET Is_Complete = 1,
      Updated_On = GETUTCDATE(),
      Completed_On = @CompletedOn,
      Completion_Percentage = 100,
      Started_On = @StartTime,  -- Updating started_On since started_on was set to null on trainer completion
      Cumulative_Time_Spent = (@totalEstimatedDurationForActivities / 60), 
      Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata, '{}'), '$.isTrainerCompletion',CAST(1 AS BIT))
    WHERE Module_Id = @ModuleId 
      AND User_Id = @UserId

  END

GO