/****** Object:  StoredProcedure [dbo].[GetDetailsOnTeamMemberEventsForLearner]    Script Date: 07-08-2019 18:55:31 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO






  
  
ALTER    PROCEDURE [dbo].[GetDetailsOnTeamMemberEventsForLearner]  
 @userId int  
AS  
BEGIN  
  
  
	--IF OBJECT_ID('tempdb..#MyTeamMembers') IS NOT NULL  
	--    DROP TABLE #MyTeamMembers  
  
	--IF OBJECT_ID('tempdb..#MemberEvents') IS NOT NULL  
	--    DROP TABLE #MemberEvents  
  
	--IF OBJECT_ID('tempdb..#MyTeamIds') IS NOT NULL  
	--    DROP TABLE #MyTeamIds  
  
	CREATE TABLE #MyTeamMembers (  
		userId INT  
	)  
  
	CREATE TABLE #MemberEvents (  
	eventId INT NULL,   
	eventType INT NULL, -- 1 - Module Completion, 2 - Module enrollment, 3 - Quiz 100%, 4 - Buzz posted, 5 - Buzz commented
	eventName NVARCHAR(200) NULL,  
	eventDate DATETIME NULL,  
	memberId INT NULL  
	)  
    
	CREATE TABLE #MyTeamIds (   
	teamId INT NULL   
	)  
  
	INSERT INTO #MyTeamIds    
	SELECT DISTINCT Team_Id as  teamId    
	FROM   Teams     
	WHERE  (Created_By = @userID OR     
		   Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status = 2))
		   AND Is_Disabled!=1;   
  
	INSERT INTO #MyTeamMembers  
	SELECT DISTINCT Member_Id 
	FROM   Team_Members     
	WHERE  Team_Id IN (SELECT teamId FROM #MyTeamIds)
	AND    Member_Id != @userId
	AND	   Member_Status = 2
	  
 
	DECLARE @memberId INT ;
	DECLARE db_cursor CURSOR FOR    
	SELECT userId FROM #MyTeamMembers   
	OPEN db_cursor     
	FETCH NEXT FROM db_cursor INTO @memberId     
  
	WHILE @@FETCH_STATUS = 0     
	BEGIN     
  
		-- Insert Module Completions of Team members into #MemberEvents
		INSERT INTO #MemberEvents  
		select TOP 1   
		Module_ID  AS eventId,   
		1 as eventType,  
		(SELECT module_name from Modules where Module_ID = ma.Module_ID) AS eventName,  
		Completed_On as eventDate,  
		@memberId as memberId  
		from   
		Module_Audiences ma where   
		User_Id = @memberId and   
		Is_Complete = 1      
		AND DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7
		order by Completed_On  DESC;
  
		-- Insert Module Enrollments of Team members into #MemberEvents
		INSERT INTO #MemberEvents  
		SELECT TOP 1   
		Module_ID  AS eventId,   
		2 AS eventType,  
		(SELECT module_name FROM Modules WHERE Module_ID = ma.Module_ID) AS eventName,  
		Published_On AS eventDate,  
		@memberId AS memberId  
		FROM   
		Module_Audiences ma WHERE   
		User_Id = @memberId and   
		Is_Complete = 0    
		AND DATEDIFF(day, Published_On, GETUTCDATE()) <= 7 
		order by Published_On  DESC;
  
		-- Insert Quiz 100% scored by Team members 
		INSERT INTO #MemberEvents  
		SELECT TOP 1   
		qv.ActivityId AS eventId,  
		3 AS eventType,  
		m.module_name as eventName,  
		lac.Completed_On as eventDate,  
		@memberId AS memberId  
		FROM   
		Learner_Activity_Completion AS lac  
		INNER JOIN QuizScore_View AS qv ON qv.ActivityId = lac.Activity_Id AND qv.UserId = lac.User_Id 
		INNER JOIN Module_Activities_Mapping MAP ON MAP.Activity_ID = lac.Activity_Id
		INNER JOIN Modules M ON M.Module_ID = MAP.Module_ID
		WHERE lac.User_Id = @memberId and  lac.Is_Complete = 1 and qv.UserScorePercentage = 100  
		AND DATEDIFF(day, lac.Completed_On, GETUTCDATE()) <= 7 
		order by lac.Completed_On  DESC;  
  
		-- Insert Buzz posts by Team members
		INSERT INTO #MemberEvents  
		SELECT TOP 1   
		buzzPosts.BuzzPost_Id AS eventId,  
		4 AS eventType,  
		(SELECT team_name FROM Teams WHERE Team_Id = buzzPosts.Buzz_Context_Id) AS eventName,  
		buzzPosts.Created_On as eventDate,  
		@memberId AS memberId  
		FROM BuzzPosts  
		WHERE   
		Buzz_Context_Type = 4 and   
		Created_By = @memberId and  
		Buzz_Context_Id in  (SELECT teamId FROM #MyTeamIds)
		AND DATEDIFF(day, Created_On, GETUTCDATE()) <= 7  	
		ORDER BY Created_On DESC  
  
		-- Insert Buzz comments by Team members
		INSERT INTO #MemberEvents  
		SELECT   TOP 1
		bp.BuzzPost_Id AS eventId,  
		5 AS eventType,  
		(SELECT team_name FROM Teams WHERE Team_Id = bp.Buzz_Context_Id) AS eventName,  
		bc.Commented_On as eventDate,  
		@memberId AS memberId  
		FROM BuzzPost_Comments AS bc  
		INNER JOIN BuzzPost_Views bv on bv.View_Id = bc.View_Id and bv.BuzzPost_Id = bc.BuzzPost_Id
		INNER JOIN BuzzPosts AS bp ON bp.BuzzPost_Id = bv.BuzzPost_Id  
		where bv.User_Id = @memberId   
		and bp.Buzz_Context_Type = 4  
		and bp.Buzz_Context_Id in (SELECT teamId FROM #MyTeamIds )  
		AND DATEDIFF(day, bc.Commented_On, GETUTCDATE()) <= 7 
		ORDER BY Commented_On DESC
  
	FETCH NEXT FROM db_cursor INTO @memberId     
	END     
  
	CLOSE db_cursor     
	DEALLOCATE db_cursor  
  
	SELECT   
	us.User_Id AS userId,  
	us.First_Name AS firstName,  
	us.Last_Name AS lastName,  
	us.Profile_Pic AS profilePic,  
	(SELECT * FROM #MemberEvents WHERE memberId = userId ORDER BY eventDate DESC FOR JSON PATH) AS userEventData  
	FROM #MyTeamMembers tm
	INNER JOIN Users us ON us.User_Id = tm.userId;

END  
  
GO


