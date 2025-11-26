/****** Object:  StoredProcedure [dbo].[GetAccessiblePendingModuleIds]    Script Date: 12-08-2019 16:51:38 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER   PROCEDURE [dbo].[GetAccessiblePendingModuleIds]
@userId INT,
@sortColumn INT = 0,
@sortType BIT = 0,
@rowCount INT,
@offSet INT,
@totalModuleCount INT OUTPUT

AS

BEGIN

--DECLARE @userId INT = 33;
--DECLARE  @sortColumn INT = 0
--DECLARE @sortType BIT = 0
--DECLARE @rowCount INT = 20
--DECLARE @offSet INT = 0
--DECLARE @totalModuleCount INT  = 0

--IF OBJECT_ID('tempdb..#tblSPModules') IS NOT NULL
--    DROP TABLE #tblSPModules
--IF OBJECT_ID('tempdb..#tblLiveModules') IS NOT NULL
--    DROP TABLE #tblLiveModules
--IF OBJECT_ID('tempdb..#tblILTModules') IS NOT NULL
--    DROP TABLE #tblILTModules
--IF OBJECT_ID('tempdb..#tblMoocModules') IS NOT NULL
--    DROP TABLE #tblMoocModules
--IF OBJECT_ID('tempdb..#tblAccessibleModules') IS NOT NULL
--DROP TABLE #tblAccessibleModules
--IF OBJECT_ID('tempdb..#tblDefaultSorted') IS NOT NULL
--DROP TABLE #tblDefaultSorted

CREATE TABLE #tblAccessibleModules
(
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);


CREATE TABLE #tblSPModules
(
 moduleId INT,
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);

CREATE TABLE #tblLiveModules
(
 moduleId INT,
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);

CREATE TABLE #tblILTModules
(
 moduleId INT,
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);

CREATE TABLE #tblMoocModules
(
 moduleId INT,
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);



Insert Into #tblSPModules

Select ma.Module_Id,
    m.Module_Type as moduleType,
	3 as modulePriority,
	ma.Completion_Due_Date AS dueDate,
	ma.Published_On as enrolledOn,
	CASE WHEN 
	EXISTS
	(Select top 1 la.Start_Time from Learner_Activity_Analytics la
	join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID
	where mam.module_id = ma.Module_id order by la.Start_Time DESC)
	THEN
	(Select top 1 la.Start_Time from Learner_Activity_Analytics la
	join Module_Activities_Mapping mam on la.Activity_Id = mam.Activity_ID
	where mam.module_id = ma.Module_id order by la.Start_Time DESC)
	ELSE
	ma.Updated_On
	END 
	AS lastAccessedOn
	from Module_Audiences AS ma
	join Modules AS m on ma.Module_Id = m.Module_Id
	join Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
	left join Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id
	where m.Module_State IN (2,4) AND 
	ma.Is_Complete = 0 AND
	m.Module_Type = 1 AND ma.User_Id = @userId AND 	
	(ISJSON(m.Module_Metadata) = 0 OR 
	   ((m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND (
				(CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 1 AND 
				( 
					(CAST(JSON_VALUE(m.Module_Metadata,'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE())
					 OR 
					 m.Module_Due_Date >= GETUTCDATE()
				)
			)
		OR
				(CAST(JSON_VALUE(m.Module_Metadata,'$.isDueLockNeeded') AS BIT) = 0)
		))
	)

Insert Into #tblLiveModules

Select ma.Module_Id,
	m.Module_Type as moduleType,
	2 as modulePriority,
    CASE WHEN
	(
		(m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND
		ISJSON(m.Module_Metadata) > 0 AND 
		(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') != '' AND
		JSON_VALUE(m.Module_Metadata,'$.scheduledDate') IS NOT NULL)
	)
	THEN
	CAST(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME)
	else ma.Completion_Due_Date END as dueDate,
	ma.Updated_On as lastAccessedOn,
	ma.Published_On as enrolledOn
	from Module_Audiences AS ma
	join Modules AS m on ma.Module_Id = m.Module_Id
	where m.Module_Type = 2 AND ma.User_Id = @userId AND 
	ma.Is_Complete = 0 AND
	(ISJSON(m.Module_Metadata) = 0 OR  
	   ((CAST(JSON_VALUE(m.Module_Metadata,'$.recordSession') AS BIT) = 1 AND 
	   CAST(JSON_VALUE(m.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1)
		OR
	   (
	   ((m.Module_Metadata IS NOT NULL
	   AND LEN(m.Module_Metadata) > 0) 
	   AND ISJSON(m.Module_Metadata) > 0)
	   AND TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND m.Module_State = 1
	   )
	  ))


Insert Into #tblMoocModules

Select ma.Module_Id,
	   m.Module_Type as moduleType,
	   4 as modulePriority,
	   dateadd(yy,2,ma.Completion_Due_Date) AS dueDate,
	   ma.Updated_On as lastAccessedOn,
	   ma.Published_On as enrolledOn
	from Module_Audiences AS ma
	join Modules AS m on ma.Module_Id = m.Module_Id
	where m.Module_Type = 3 AND 
	ma.Is_Complete = 0 AND ma.User_Id = @userId


Insert Into #tblILTModules

	Select cmu.Module_Id,
		   m.Module_Type as moduleType,
		   1 as modulePriority,
	       mb.Batch_Start_Date as dueDate,
		   ma.Updated_On as lastAccessedOn,
		   ma.Published_On as enrolledOn
	from Classroom_Module_Users AS cmu
	    join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id
		join Modules AS m on ma.Module_Id = m.Module_Id
		join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id
		where m.Module_State IN (2,4,3) AND
		ma.Is_Complete = 0 AND
			  ma.User_Id = @userId AND
			  (
				cmu.batchStatus != 3 OR
				  (
					  cmu.isSurveyAvailable = 1 AND 
					  cmu.isSurveyAttended = 0 AND
					  cmu.Attendance_status = 'present'
				  )
			  )

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
IF @sortColumn = 0
BEGIN
CREATE TABLE #tblDefaultSorted
(
 moduleId INT,
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,
 lastAccessedOn DATETIME,
 enrolledOn DATETIME
);
	INSERT INTO
	#tblAccessibleModules
		Select * from #tblSPModules
		union
		Select * from #tblLiveModules
		union
		Select * from #tblILTModules
  
INSERT INTO #tblDefaultSorted
	select * from #tblAccessibleModules Order By dueDate,modulePriority ASC	 
INSERT INTO #tblDefaultSorted
	Select * from #tblMoocModules Order by lastAccessedOn ASC

SET	@totalModuleCount = (Select Count(moduleId) from #tblDefaultSorted);
IF @rowCount > 0
 Select * from #tblDefaultSorted order by (SELECT NULL)  ASC 
 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY
Else
Select * from #tblDefaultSorted order by (SELECT NULL)  ASC 
END

-- Sort by Due Date
ELSE IF @sortColumn = 1
BEGIN
	INSERT INTO
	#tblAccessibleModules
		Select * from #tblSPModules
		union
		Select * from #tblLiveModules
		union
		Select * from #tblILTModules
		union
		Select * from #tblMoocModules

SET	@totalModuleCount = (Select Count(moduleId) from #tblAccessibleModules);
IF @rowCount > 0
	Select * from #tblAccessibleModules Order By dueDate,modulePriority 
	ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY
Else
	Select * from #tblAccessibleModules Order By dueDate,modulePriority 
END

-- Sort by Enrollment Date
ELSE IF @sortColumn = 2
BEGIN
	INSERT INTO
	#tblAccessibleModules
		Select * from #tblSPModules
		union
		Select * from #tblLiveModules
		union
		Select * from #tblILTModules
		union
		Select * from #tblMoocModules

SET	@totalModuleCount = (Select Count(moduleId) from #tblAccessibleModules);

IF @rowCount > 0
	Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC
	OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY
else
	Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC
END

-- Sort by Last accessed on
ELSE IF @sortColumn = 3
BEGIN
	INSERT INTO
	#tblAccessibleModules
		Select * from #tblSPModules
		union
		Select * from #tblLiveModules
		union
		Select * from #tblILTModules
		union
		Select * from #tblMoocModules
IF @rowCount > 0
	Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC
	OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY
Else
Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC
END

END
GO


