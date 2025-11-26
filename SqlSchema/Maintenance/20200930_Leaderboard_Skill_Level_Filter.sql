IF COL_LENGTH('Leaderboard_Log', 'Skill_Id') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Log ADD Skill_Id INT;
END

GO

IF COL_LENGTH('Leaderboard_Log_DELETED', 'Skill_Id') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Log_DELETED ADD Skill_Id INT;
END

GO

IF COL_LENGTH('Leaderboard_Monthly_Summary', 'Skill_Aggregates') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Monthly_Summary ADD Skill_Aggregates NVARCHAR(MAX);
END

GO


IF OBJECT_ID ('Leaderboard_Temp_Storage', 'U') IS NULL
BEGIN
   CREATE TABLE Leaderboard_Temp_Storage
	(
		User_Id INT,
		User_Rank INT,
		User_Score DECIMAL(18,2),
		Filter_Key VARCHAR(500),
		Updated_On DATETIME 
	);
	CREATE CLUSTERED INDEX ClIndx_Leaderboard_Temp_Storage_User_Id_Filter_Key ON Leaderboard_Temp_Storage (User_Id,Filter_Key);
	CREATE NONCLUSTERED INDEX NclIndx_Leaderboard_Temp_Storage_Filter_Key ON Leaderboard_Temp_Storage (Filter_Key) INCLUDE (User_Rank,User_Id,User_Score)
END

GO 


update Leaderboard_Log set 
Skill_Id = 
(
	case when Event_Identifier in
	(
		'onmaxscorecredit',
		'ondocumentactivitycompleted',
		'onassignmentactivitycompleted',
		'onquizactivitypasscompleted',
		'onquizactivityfailcompleted',
		'onweblinkactivitycompleted',
		'onvideoactivitycompleted',
		'oninteractiveactivitycompleted',
		'onyoutubeactivitycompleted',
		'onflashcardactivitycompleted',
		'onselfpacedmoduleactivitycompleted',
		'onartifactarticlecompleted',
		'onartifactvideocompleted'
	)
	then 
	(
		select
		Skill_Id from Modules
		inner join Module_Activities_Mapping on Modules.Module_ID = Module_Activities_Mapping.Module_ID
		where Activity_ID = Event_Entity_Id
	)
	when Event_Identifier in
	(
		'onselfpacedmodulecompleted',
        'onearlyselfpacedmodulecompletion',
        'onclassroommodulecompletion',
        'externalclassroommodulecompletion',
        'onclassroomsurveysubmitted',
        'onselfpacedmodulesurveysubmitted',
        'onmoocmodulecompleted'
	)
	then
	(
		select
		Skill_Id from Modules
		where Module_ID = Event_Entity_Id
	)
	when Event_Identifier = 'onbuzzpostcreated'
	then
	(
		select 
		Buzz_Context_Id
		from
		BuzzPosts
		where BuzzPost_Id = Event_Entity_Id
		and BuzzPost_Share_Type = 3
	)
	when Event_Identifier = 'onbuzzpostcommentcreated'
	then
	(
		select 
		Buzz_Context_Id
		from
		BuzzPost_Comments
		inner join BuzzPosts on BuzzPost_Comments.BuzzPost_Id = BuzzPosts.BuzzPost_Id
		where Comment_Id = Event_Entity_Id
		and BuzzPost_Share_Type = 3
	)
	end
)

GO

update Leaderboard_Monthly_Summary
set Skill_Aggregates = 
(
	select
	Skill_Id as skillId,
	SUM(Points_Earned) as pointsEarned
	from
	Leaderboard_Log
	where User_Id = Leaderboard_Monthly_Summary.User_Id and
	DATEPART(YEAR, Event_Date) = Leaderboard_Monthly_Summary.Year and
	DATEPART(MONTH, Event_Date) = Leaderboard_Monthly_Summary.MONTH and 
	Skill_Id is not null
	group by Skill_Id
	FOR JSON PATH
)

GO