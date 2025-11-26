/****** Object:  StoredProcedure [dbo].[FilterEnrollableClassRoomModules]    Script Date: 04-09-2019 15:22:43 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER   PROCEDURE [dbo].[FilterEnrollableClassRoomModules]
	@moduleIds NVARCHAR(MAX)
AS
BEGIN

CREATE TABLE #tblModuleIds
(
	moduleId INT
);


CREATE TABLE #tblFilteredModulesIds
(
	moduleId INT
);

CREATE TABLE #tblModuleBatches
(
	moduleId INT,
	batchId INT,
	batchMeta NVARCHAR(MAX),
	registrationClosingDate DATETIME,
	allowedEnrollmentType INT,
	allowWaitList BIT,
	capacity INT,
	waitlistCapacity INT,
	isNominationBatch BIT,
	batchEndDate DATETIME
);

INSERT INTO #tblModuleIds 
   SELECT Item FROM UTIL_SplitString(@moduleIds,',');


INSERT INTO #tblModuleBatches
	Select Module_Id as moduleId,
	Batch_Id as batchId,
	Batch_MetaData as batchMeta,
	JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') as registrationClosingDate,
	JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
	CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
	JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
	JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
	CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
	Batch_End_Date as batchEndDate
	from Module_Batches where Module_Id IN (Select * from #tblModuleIds)
	AND Batch_Status != 3
	AND Batch_MetaData IS NOT NULL 
	AND LEN(Batch_MetaData) > 0 
	AND ISJSON(Batch_MetaData) > 0

INSERT INTO #tblFilteredModulesIds 
  Select moduleId from #tblModuleBatches
  where 
  (
		-- Nomination Batches--
	  (
		 isNominationBatch = 1
		 AND 
		 (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND
		  (
				(waitlistCapacity IS NULL OR waitlistCapacity = 0 )
				OR 
				waitlistCapacity > 
				(
					Select count(*) from Classroom_Module_Users 
					where batch_id = batchId AND Batch_user_status = 2
				)
		  )
	  )
	  OR
	  -- Normal Batches --
	  (
		  (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND 
		  (
				(
					batchEndDate IS NULL
				)
				OR
				(
				  batchEndDate IS NOT NULL AND batchEndDate > GETUTCDATE()
				)
		  )
		  AND 
		  (
			 (
				  allowedEnrollmentType = 0
				  AND
				  (
					allowWaitList = 1
					AND 
					(
						(
							capacity = 0 
							OR 
							capacity > 
								(
									Select count(*) from Classroom_Module_Users 
									where batch_id = batchId AND Batch_user_status = 1
								)
						)
						OR
						(
							waitlistCapacity = 0 
							OR 
							waitlistCapacity > 
								(
									Select count(*) from Classroom_Module_Users 
									where batch_id = batchId AND Batch_user_status = 2
								)
						)
					)
				  )	
				  OR
				  (
					allowWaitList = 0
					AND 
					(
						capacity = 0 
						OR 
						capacity > 
							(
								Select count(*) from Classroom_Module_Users 
								where batch_id = batchId AND Batch_user_status = 1
							)
					)
				  )
			)
			OR
			(
					allowedEnrollmentType = 1
					AND
					(
						waitlistCapacity = 0 
						OR 
						waitlistCapacity > 
						(
							Select count(*) from Classroom_Module_Users 
							where batch_id = batchId AND Batch_user_status = 2
						)
					)
			)
	  )
	)
)

Select Distinct moduleId from #tblFilteredModulesIds;

END
