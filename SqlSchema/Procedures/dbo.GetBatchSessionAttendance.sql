CREATE OR ALTER PROCEDURE GetBatchSessionAttendance
	@userId INT,
	@offset INT, 
	@limit INT, 
	@status NVARCHAR(10), 
	@startDate DATETIME, 
	@endDate DATETIME, 
	@timezoneOffsetInMins INT = 330,
	@fetchOnlyMSD BIT = 0
AS
BEGIN
DECLARE @MS_TEAMS_D INT =  50004 
DROP TABLE IF EXISTS #totalModuleBatches, #filterBatches

SELECT [batch].[Batch_Id] AS batchId,  
           [batch].[Batch_Name] AS batchName,  
           [batch].[Batch_Start_Date] AS batchStartDate,  
           [batch].[Batch_End_Date] AS batchEndDate,  
           [batch].[Batch_MetaData] AS batchMetaData,  
           [batch].[Batch_Status] AS batchStatus,  
           [batch].[Created_By] AS batchAuthorId,  
           [batch].[Module_Id] AS moduleId,
		   [batch].[Created_By] AS createdBy
    INTO   #totalModuleBatches  
    FROM   Module_Batches AS [batch]  
    WHERE  ([batch].Created_By = @userId   
		   OR EXISTS (SELECT Instructor_User_Id  
                                 FROM   Module_Batch_Instructors AS [moduleBatchInstructor]  
                                 WHERE  [moduleBatchInstructor].Module_Id = [batch].Module_Id  
                                        AND [moduleBatchInstructor].Batch_Id = [batch].Batch_Id  
                                        AND [moduleBatchInstructor].Instructor_User_Id = @userId)
			)

			AND  Batch_Status = @status  AND  CAST(SWITCHOFFSET(Batch_Start_Date,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
			AND  CAST(SWITCHOFFSET(Batch_End_Date,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
			AND CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') as BIT) = 0 
 
 CREATE TABLE #filterBatches
  (
	  batchName nvarchar(max), 
	  sessionName nvarchar(max), 
	  startDate DateTime, 
	  endDate DateTime, 
	  batchId int,
	  SessionId INT,
	  moduleName nvarchar(max), 
	  moduleId Int, 
	  skillId int, 
	  skillName nvarchar(max), 
	  programId int, 
	  programName nvarchar(max), 
	  isSession bit,
	  isAlreadySync bit,
	  isVirtualSession Bit,
	  isMSTeamsD bit,
	  isMSDSyncAvailable BIT
  )

-------Insertion for Batch Session without MS-Teams(D)-------------------
IF(@fetchOnlyMSD = 0)
BEGIN
	INSERT INTO #filterBatches
		SELECT 
		#totalModuleBatches.batchName,
		BS.Session_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
			ELSE #totalModuleBatches.batchStartDate 
		 END,
		  CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
			ELSE #totalModuleBatches.batchEndDate 
		 END,
		 #totalModuleBatches.batchId,
		 BS.Module_SessionRecord_Id,
		 M.Module_Name,
		 M.Module_ID,
		 S.Skill_ID,
		 S.Skill_Name,
		 P.Program_Id,
		 P.Program_Name,
		 CASE 
			WHEN BS.Module_SessionRecord_Id is not null THEN 1
			ELSE 0
		 END,
		 CASE 
			WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
			ELSE 1
		 END,
		 CASE 
			WHEN LSEM.Entity_Id is not null THEN 1
			ELSE 0
		 END,
		 0,
		 0
		FROM #totalModuleBatches
		JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
		JOIN Skills S on S.Skill_ID = M.Skill_ID  
		JOIN Programs P on P.Program_Id = S.Program_Id
		LEFT JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
		LEFT JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
		Where 
		LSEM.Live_Session_Provider_Type is null or LSEM.Live_Session_Provider_Type <> @MS_TEAMS_D
END

-------Insertion for MS-Teams(D)-------------------

INSERT INTO #filterBatches
SELECT 
	#totalModuleBatches.batchName,
	BS.Session_Name,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_Start_Date
		ELSE #totalModuleBatches.batchStartDate 
	 END,
	  CASE 
		WHEN BS.Module_SessionRecord_Id is not null THEN BS.Session_End_Date
		ELSE #totalModuleBatches.batchEndDate 
	 END,
	 #totalModuleBatches.batchId,
	 BS.Module_SessionRecord_Id,
	 M.Module_Name,
	 M.Module_ID,
	 S.Skill_ID,
	 S.Skill_Name,
	 P.Program_Id,
	 P.Program_Name,
	 1,
	 CASE 
		WHEN JSON_VALUE(Mapping_Meta_Data,'$.meetingEndTime') IS NULL THEN 0
		ELSE 1
	END,
	1,
	1,
	CASE 
	  WHEN  createdBy = @userId AND 
			CAST(ISNULL(JSON_VALUE(BS.Session_metadata ,'$.status'),0) as INT) = 2  AND 
			CAST(SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) AS DATE) = CAST(@startDate AS DATE) AND 
			SWITCHOFFSET(BS.Session_End_Date,@timezoneOffsetInMins) <= DATEADD(MINUTE, -30, GETUTCDATE())
			THEN 1
		    ELSE 0
    END
FROM #totalModuleBatches
JOIN Modules M on M.Module_ID = #totalModuleBatches.moduleId
JOIN Skills S on S.Skill_ID = M.Skill_ID  
JOIN Programs P on P.Program_Id = S.Program_Id
JOIN Batch_Sessions BS on #totalModuleBatches.batchId = BS.Batch_id
JOIN Live_Session_To_Entity_Mappings LSEM on LSEM.Entity_Id = BS.Module_SessionRecord_Id
Where 
LSEM.Live_Session_Provider_Type = @MS_TEAMS_D 




IF(@fetchOnlyMSD = 0)
 BEGIN

 
	Select Count(1) From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isMSTeamsD = 1 AND isAlreadySync = 0 AND isMSDSyncAvailable = 1

	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	ORDER BY startDate asc
	OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY
 END
ELSE
 BEGIN
	Select * From #filterBatches
	WHERE  CAST(SWITCHOFFSET(startDate,@timezoneOffsetInMins) AS DATE) <= CAST(@startDate AS DATE)
	AND  CAST(SWITCHOFFSET(endDate,@timezoneOffsetInMins) AS DATE) >= CAST(@endDate AS DATE)
	AND isAlreadySync = 0 AND isMSDSyncAvailable = 1
	ORDER BY startDate asc
	OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY
 END

END
 
GO