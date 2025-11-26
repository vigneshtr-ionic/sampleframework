
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER       PROCEDURE [dbo].[GetDetailsOnWhatsNewForLearner]      
 @userID INT
AS      
BEGIN    
 /* total skills and my skills count */    
 SELECT COUNT(DISTINCT Skills.Skill_ID) As Total_Skills,  
     COALESCE(SUM(CASE WHEN (sku.User_Id = @userID AND sku.User_Context_Id = 2) THEN 1 ELSE 0 END),0) AS My_Skills_Count   
 FROM Skills    
 INNER JOIN Skill_Users_Mapping AS sku    
 ON Skills.Skill_ID=sku.Skill_ID;    
     
 --count of recommended modules   
 DECLARE @ModuleIDs NVARCHAR(MAX) = (  
  SELECT STRING_AGG(CAST(Module_Id AS VARCHAR(MAX)), ',')   
  FROM   Modules MODULE  
  WHERE  Skill_ID IN   
   (SELECT Skill_ID FROM Skill_Users_Mapping WHERE Skill_Id = MODULE.Skill_ID   
   AND User_Id = @userID AND User_Context_Id = 2) -- Skills where @userID is a learner  
  AND    Module_Id NOT IN (SELECT Module_Id FROM Module_Audiences WHERE User_Id = @userID)  
  AND    Allow_Self_Enrollment = 1  
  AND    Module_Author != @userID  
  AND    (Module_Type = 2 -- LIVE  
    OR   
    (Module_Type = 4 /* all ILT batches are past dated*/) -- ILT  
    OR  
    Module_State IN (2,4)  
   )  
 );  
 CREATE TABLE #AllowedModuleIDs ( Module_Id INT );
 IF @ModuleIDs IS NOT NULL
 BEGIN
	 INSERT INTO #AllowedModuleIDs  
	 EXEC AssessModuleAccessibilityForLearners @ModuleIDs, @userID;  
 END
 SELECT COUNT(*) AS Recommended_Modules FROM #AllowedModuleIDs;  
  
 --journey details    
 SELECT DATA.Journey_Id,   
       COUNT(DATA.Module_ID) AS Module_Count,   
    COALESCE(SUM(CASE WHEN DATA.Is_Complete = 1 THEN 1 ELSE 0 END),0) as Completed_Modules_Count  
 FROM (  
  SELECT ju.Journey_Id as Journey_Id,    
   ma.Module_ID,  
   ma.Is_Complete   
  FROM Journey_Users AS ju    
  INNER JOIN Journey_Modules AS jm ON ju.Journey_Id = jm.Journey_Id    
  LEFT OUTER JOIN Module_Audiences as ma ON ma.Module_ID = jm.Module_Id and ma.User_Id = ju.User_Id  
  WHERE ju.User_Id = @userID   
 ) DATA  
 GROUP BY DATA.Journey_Id  
     
     
 --Teams details    
 CREATE TABLE #MyTeamIds ( Team_Id INT );  
 INSERT INTO #MyTeamIds  
 SELECT DISTINCT Team_Id   
 FROM   Teams   
 WHERE  (Created_By = @userID OR   
        Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status=2))
		AND Is_Disabled!=1;  
  
 SELECT COUNT(DISTINCT Teams.Team_ID) AS count,
Member_Status as memberStatus
FROM Teams 
INNER JOIN Team_Members as tm on tm.Team_Id=Teams.Team_Id
WHERE Is_Disabled!=1 AND tm.Member_Id=@userID
GROUP BY Member_Status;
	
 SELECT COUNT(*) AS Team_Members_Enrollment_Count  
 FROM   Module_Audiences   
 WHERE  User_Id IN   
        (SELECT DISTINCT Member_Id FROM Team_Members   
  WHERE Team_Id IN (SELECT Team_Id FROM #MyTeamIds) AND Member_Id != @userID AND Member_Status=2)   
 AND  ((DATEDIFF(day, Published_On, GETUTCDATE()) <= 7) OR (DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7))
   
 --Leaderboard points earned since last login    
 DECLARE @lastDate DATETIME;
 DECLARE @prevDate DATETIME;

  SELECT TOP 1 @lastDate=Event_Date FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC;

  SELECT @prevDate=Event_Date
  FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC   
  OFFSET 1 ROW FETCH NEXT 1 ROW ONLY

 IF @prevDate IS NOT NULL
	
	SELECT COALESCE(SUM(Points_Earned),0) AS Leaderboard_Points_Earned   
	FROM   Leaderboard_Log   
	WHERE  User_Id = @userID   
	AND    Event_Date >  @prevDate AND Event_Date <= @lastDate;
	  -- Current Login date  
ELSE
	SELECT Score AS Leaderboard_Points_Earned
	FROM Leaderboard
	WHERE User_Id= @userID;

----

  --Buzz Posts
  --Buzz Posts Temp table
  CREATE TABLE #tmpBuzzPosts
  (
	buzzPostId int not null,
	buzzPostContent nvarchar(max) not null,
	buzzPostContextId int not null,
	buzzPostShareType int not null,
	buzzPostContextType int not null,
	buzzPostType int not null,
	buzzPostMetaData nvarchar(max) not null,
	createdOn datetime not null,
	updatedOn datetime not null,
	createdBy int not null,
	status int not null,
	viewCount int not null,
	audioReplyCount int not null,
	videoReplyCount int not null,
	textReplyCount int not null,
	attachmentsJson nvarchar(max),
	isUnRead BIT not null,
	authorName nvarchar(200),
	authorProfileImage nvarchar(500),
	commentedText nvarchar(max),
	contextName nvarchar(200),
	businessRoleName nvarchar(200)	
  );
  --Get All Buzz Posts with Count

  INSERT INTO #tmpBuzzPosts
  EXEC GetBuzzPostsForCorp @userId,null,null,1,0,100,0,1,null,null,0,0,0,null;

  --Get Buzz Post Counts Based On Share Type
  SELECT 
  buzzPostShareType AS buzzPostShareType,
  Count(*) AS count
  FROM #tmpBuzzPosts WHERE DATEDIFF(day,updatedOn,GETUTCDATE()) <= 7 AND isUnRead=1
  AND (createdBy != @userID OR (textReplyCount>0 OR audioReplyCount>0 OR videoReplyCount>0)) GROUP BY buzzPostShareType;

  --Other Team Counts
  SELECT COUNT(Teams.Team_Id)
  FROM Teams
  INNER JOIN Team_Members as tm on tm.Team_Id=Teams.Team_Id
  WHERE Member_Id!=@userId AND Is_Disabled!=1;
	
END  

GO


