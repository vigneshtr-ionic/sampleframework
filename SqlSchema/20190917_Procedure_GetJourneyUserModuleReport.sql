-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE GetJourneyUserModuleReport
(
    @journeyId INT,
	@offSet INT = 0,
	@rowCount INT,
	@totalUserCount INT OUTPUT
)
AS
BEGIN

CREATE TABLE #journeyUserModules
(
  user_Id INT,
  module_Id INT
)

CREATE TABLE #tblFilteredUserModules
(
  user_Id INT,
  module_Id INT
)

INSERT INTO #journeyUserModules
   Select ju.User_Id, ma.Module_ID
   from Journey_Users ju
   JOIN Journey_Modules jm on ju.Journey_Id = jm.Journey_Id
   JOIN Module_Audiences ma on jm.Module_Id = ma.Module_ID AND
   ju.User_Id = ma.User_Id
   where ju.Journey_Id = @journeyId
   group by ju.User_Id, ma.Module_ID

SET @totalUserCount = (Select count(user_id) from #journeyUserModules);

IF @rowCount > 0
INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
  group by user_id,module_id 
  order by user_id,module_id 
  OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY 
ELSE
 INSERT INTO #tblFilteredUserModules
  Select * from #journeyUserModules 
   group by user_id,module_id 
  order by user_id,module_id 

   Select 
   jum.user_Id as userId,
   u.User_Name as userName,
   concat(u.First_Name,' ',u.Last_Name) as userFullName,
   m.Module_Name as moduleName,
   jum.module_Id as moduleId,
   ma.Published_On as enrolledOn,
   ma.Completed_On as completedOn,
   ma.Completion_Percentage as completionLevel,
   s.Skill_Name as skillName,
   m.Module_Type as moduleType,
   m.Module_Metadata as metaInformation,
   m.Module_LessonId as lessonId,
   m.Module_State as state
   from #tblFilteredUserModules jum
   JOIN Module_Audiences ma on jum.module_Id = ma.Module_ID AND jum.user_Id = ma.User_Id
   JOIN Modules m on jum.module_Id = m.Module_ID
   JOIN Skills s on m.Skill_ID = s.Skill_ID
   JOIN Users u on jum.user_Id = u.User_Id  

END
GO
