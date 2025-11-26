

GO
IF EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = N'Metrics_TimeStamps')
BEGIN
IF COL_LENGTH('Metrics_TimeStamps', 'Target') IS NULL
BEGIN
  ALTER TABLE Metrics_TimeStamps ADD [Target]  decimal(18,2)
END
END
GO
---- End of Script 1



IF OBJECT_ID ('Constants_WhatsApp_Notifications', 'U') IS NULL
BEGIN

	CREATE TABLE [dbo].[Constants_WhatsApp_Notifications](
		[WhatsApp_Notification_Id] [int] NOT NULL,
		[Notification_Code] [nvarchar](100) NOT NULL,
		[Notification_Description] [nvarchar](500) NOT NULL,
		[WhatsApp_Template_Id] [nvarchar](500) NOT NULL,
		[Message_Text] [nvarchar](4000) NOT NULL,
		[Client_WhatsApp_Template_Id] [nvarchar](500) NULL,
		[Client_Message_Text] [nvarchar](4000) NULL,
		[Is_Enabled] [bit] NOT NULL,
		[Notification_Category] [nvarchar](500) NULL,
		[MetaData] [nvarchar](4000) NULL,
		[Locale_Settings] [nvarchar](max) NULL,
	 CONSTRAINT [PK_Constants_WhatsApp_Notifications] PRIMARY KEY CLUSTERED 
	(
		[WhatsApp_Notification_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


	ALTER TABLE [dbo].[Constants_WhatsApp_Notifications] ADD  CONSTRAINT [DF_Constants_WhatsApp_Notifications_Is_Enabled]  DEFAULT ((0)) FOR [Is_Enabled]
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'An idenitfying Code for the WhatsApp notification' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Notification_Code'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'What triggers this notification' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Notification_Description'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'WhatsApp template ID of Disprz whatsapp vendor' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'WhatsApp_Template_Id'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'WhatsApp template ID of Client whatsapp vendor' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Client_WhatsApp_Template_Id'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Customized text for the client, if applicable' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Client_Message_Text'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'Which Disprz feature this WhatsApp notification comes under - Self-Paced Modules, Live Modules, etc' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Notification_Category'
	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'To store multi-lingual translations of the messages' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Constants_WhatsApp_Notifications', @level2type=N'COLUMN',@level2name=N'Locale_Settings'

	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (1, N'WA_USER_WELCOME',N'Welcome Notification sent to users with their login credentials',N'User Accounts',N'Hi {{FirstName}} {{LastName}}!\n\nYour credentials for the {{AppName}} app are:\n\nUser Name : {{UserName}}\nPassword : {{Password}}\n\nPlease download the app at {{AppUrl}}.\n\nThanks','4564429')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (2, N'WA_MODULE_ASSIGNMENT',N'Notifying {term_learner_n} on {term_selfpaced_module_1} assignment',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}!\n\nYou have been assigned the {{ModuleTerm}} "{{ModuleName}}" which is due on {{DueDate}}.\n\nYou can access the {{ModuleTerm}} here {{ModuleUrl}}.\n\nThanks','4564431')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (3, N'WA_MODULE_REMINDER',N'Reminding {term_learner_n} on their pending {term_selfpaced_module_n}',N'{term_selfpaced_module_n}',N'Hi {{FirstName}} {{LastName}}! This is a reminder that your {{ModuleTerm}} "{{ModuleName}}" on {{AppName}}, is due in {{dueDays}} days, on {{DueDate}}.\n\nPlease complete the {{ModuleTerm}} now by clicking here - {{ModuleUrl}}.\n\nThanks','4600689')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (5, N'WA_FORGOT_PASSWORD',N'Intimation of forgotten password on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! We just received a request on {{AppName}} to reset your password. Please click this link - {{ResetPasswordUrl}} - to set a new password for yourself. This link is timed and will expire in 30 minutes, for security purposes.\n\nThanks','4601037')
	INSERT INTO Constants_Whatsapp_notifications  (WhatsApp_Notification_Id,Notification_Code,Notification_Description,Notification_Category,Message_Text,WhatsApp_Template_Id) VALUES (6, N'WA_WELCOME_WITH_RESET_PASSWORD',N'Intimation of password reset link on a user account',N'User Accounts',N'Hi {{FirstName}} {{LastName}}! Welcome to the {{AppName}} app. Use this link to set up your password - {{ResetPasswordUrl}} - and proceed to start your journey with {{AppName}}. Please note that your {{AppName}} User ID is: {{UserName}}\n\nThanks','4601035')

END

GO

IF (Select JSON_QUERY(Setting_Value,'$.whatsappProviderConfiguration') from Application_Settings Where Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Updating WhatsApp configuration under System Config...';
	Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.whatsappProviderConfiguration', JSON_QUERY('{
		"enabled": false,
		"providerType": 1,
		"providerConfig" : {
		  "clientName": "Disprz",
		  "userId": "disprzwa",
		  "password": "wH)b].2W",
		  "vmnNumber": "919342903763"
		}
	  }')) Where Setting_Id = 42
END
ELSE
	PRINT 'WhatsApp configuration already updated in System Config...';
GO
---- End of Script 2


IF COL_LENGTH('Learner_Journeys', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO

IF COL_LENGTH('Learner_Journeys_Deleted', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys_Deleted]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users_Deleted', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users_Deleted]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO
---- End of Script 3


update Application_Settings SET setting_value = JSON_MODIFY(setting_value, '$.appEntitlements.isSelfEnrollmentEnabledForJourney',  CAST(0 as BIT)) WHERE Setting_Id = 33
GO
---- End of Script 4


IF COL_LENGTH('Learner_Journeys', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO

IF COL_LENGTH('Learner_Journeys_Deleted', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys_Deleted]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users_Deleted', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users_Deleted]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO
---- End of Script 5


IF COL_LENGTH('Constants_Notification_Types', 'Is_Enabled') IS NULL
    BEGIN
        ALTER TABLE Constants_Notification_Types
            ADD Is_Enabled bit not null DEFAULT 1
    END
GO
---- End of Script 6


CREATE OR ALTER   PROCEDURE [dbo].[GetApplicableFiltersForBuzz]
	@userId INT,
	@programId INT,
	@buzzPostType INT,
	@contextIds NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1


AS
BEGIN


declare @inludeAllShareTypes BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)


CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)
CREATE TABLE #tblModuleBuzzPosts  
(  
BuzzPost_Id INT,  
contextId INT,  
Updated_On DATETIME,  
created_On DATETIME,  
Created_By INT,  
Status INT,  
contextName NVARCHAR(300)  
)  
CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
created_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblFilterSkills
(
skillId int,
skillName NVARCHAR(500),
buzzCount int
)
CREATE TABLE #tblFilterModules
(  
moduleId int,  
moduleName NVARCHAR(500),  
buzzCount int  
)  
CREATE TABLE #tblFilterTeams
(
teamId int,
teamName NVARCHAR(500),
buzzCount int
)

CREATE TABLE #tbldateFilters
(
	FilterSection int,
	FilterValueId  int,
	FilterCount int
)

CREATE TABLE #tblrelevanceFilters
(
	FilterSection int,
	FilterValueId  int,
	FilterCount int
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Module Level BuzzPosts */  
IF @inludeAllShareTypes = 1 OR @shareType = 7  
BEGIN  
Insert into #tblModuleBuzzPosts  
select   
BuzzPosts.BuzzPost_Id,  
BuzzPosts.Buzz_Context_Id,  
BuzzPosts.Updated_On,  
BuzzPosts.created_On,  
BuzzPosts.Created_By,  
BuzzPosts.Status,  
Module_Name as contextName  
from BuzzPosts  
inner join Module_Audiences on BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID and BuzzPost_Share_Type = 7 
inner join Modules on Modules.Module_ID = Module_Audiences.Module_ID
where BuzzPost_Share_Type = 7 and Module_Audiences.User_Id = @userId and    
(  
 (@tblContextIdsCount = 0)   
 OR   
 Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)  
)  
and Status = 2 and BuzzPost_Type = @buzzPostType  
END  
/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType
END


/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblOpenBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblOpenBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.created_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
union  
  Select * from #tblModuleBuzzPosts 
END



INSERT INTO #tblFilterSkills
SELECT DISTINCT skillId,skillName, count(1) as buzzCount from
(
SELECT
contextId as skillId,contextName as skillName  from #tblSkillBuzzPosts 
)as tfs where tfs.skillId ! = 0 GROUP BY tfs.skillId,tfs.skillName;

INSERT INTO #tblFilterModules 
SELECT DISTINCT moduleId,moduleName, count(1) as buzzCount from  
(  
SELECT  
contextId as moduleId,contextName as moduleName  from #tblModuleBuzzPosts   
)as tfs where tfs.moduleId ! = 0 GROUP BY tfs.moduleId,tfs.moduleName;  
   
INSERT INTO #tblFilterTeams
SELECT DISTINCT teamId,teamName, count(1) as buzzCount from
(
SELECT
contextId as teamId,contextName as teamName  from #tblTeamBuzzPosts 
)as tfs where tfs.teamId ! = 0 GROUP BY tfs.teamId,tfs.teamName;

INSERT INTO #tbldateFilters
SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	100 as FilterSection,
	(
		CASE
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)= 0	 THEN 2		 -- Today
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)=1	 THEN 1		-- Yesterday
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=7	 THEN 4		-- Last 7 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=30  THEN 5		-- Last 30 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=90  THEN 6		-- Last 90 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=180 THEN 7		-- Last 180 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)<=365 THEN 8 	-- Last 365 days
			WHEN DATEDIFF(DAY,created_On,CURRENT_TIMESTAMP)>365	 THEN 9 ELSE 0 -- Before 365 days
		END
		
	) AS FilterValueId,
	BuzzPost_Id as buzzId
	FROM #tblBuzzPosts)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId;

	INSERT INTO #tblrelevanceFilters
SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	101 as FilterSection,
	(
		CASE
			WHEN Created_By = @userId AND Status = 2 THEN 1		 -- My posts (not drafts)
			WHEN Created_By != @userId	 THEN 2		-- Other's posts
		END
		
	) AS FilterValueId,
	BuzzPost_Id as buzzId
	FROM #tblBuzzPosts)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId
  UNION 
  SELECT DISTINCT FilterSection,FilterValueId,COUNT(buzzId) as FilterCount FROM 
	(
	SELECT 
	DISTINCT bv.BuzzPost_Id as buzzId,
	101 as FilterSection,
	3 AS FilterValueId
	FROM #tblBuzzPosts
	JOIN BuzzPost_Comments bc on #tblBuzzPosts.BuzzPost_Id = bc.BuzzPost_Id
	JOIN BuzzPost_Views bv on bc.View_Id = bv.View_Id
	WHERE bv.User_Id = @userId)AS A WHERE FilterValueId!=0  GROUP BY A.FilterSection,A.FilterValueId;

select(
	select 
	*
	from #tblFilterSkills
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as SkillsJson,
(
	select
	*
	from #tblFilterTeams 
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as TeamsJson,
(
	select *
	from #tbldateFilters
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as DateFiltersJson,
(
	select * from #tblrelevanceFilters
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as RelevanceFiltersJson,
(  
 select * from #tblFilterModules  
 FOR JSON PATH, INCLUDE_NULL_VALUES  
) as ModuleJson 
END 
GO
---- End of Script 7


CREATE OR ALTER PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT,
	@totalBuzzCount INT = 0 OUTPUT,
	@returnData BIT = 1,
	@contextIds NVARCHAR(MAX),
	@relevanceFilters NVARCHAR(MAX),
	@shareType INT,
	@isDraftIncluded BIT = 1,
	@sortType INT = 0,
	@dateFilterType INT = 0,
	@searchText NVARCHAR(MAX)

AS
BEGIN

--IF((@contextIds IS NOT NULL AND @contextIds != '') AND (ISNULL(@shareType,0) = 0))
 --THROW 50001,'Share type cannot be 0, when context IDs are passed',1

declare @inludeAllShareTypes BIT = 0;
DECLARE @Query AS NVARCHAR(MAX);
DECLARE @OrderByQuery AS NVARCHAR(MAX);
DECLARE @OrdeByType AS NVARCHAR(100);
DECLARE @DateFilterQuery AS NVARCHAR(MAX);
DECLARE @RelevanceQuery AS NVARCHAR(MAX);
DECLARE @CommentedQuery AS NVARCHAR(MAX) = '';
DECLARE @searchQuery AS NVARCHAR(MAX);
DECLARE @getAllPosts BIT = 0;

IF(@shareType IS NULL)
 SET @inludeAllShareTypes = 1;

IF(@relevanceFilters IS NULL OR LEN(@relevanceFilters) = 0)
 SET @getAllPosts = 1;

DECLARE @tblContextIdsCount INT = 0;
DECLARE @tblContextIds table(Context_Id int);
DECLARE @tblRelevanceIds table(Relevance_Id int);
if (@contextIds IS NOT NULL and LEN(@contextIds) > 0)
BEGIN
	insert into @tblContextIds SELECT Item FROM UTIL_SplitString(@contextIds,',');
	select @tblContextIdsCount = COUNT(*) FROM @tblContextIds;
END

if (@relevanceFilters IS NOT NULL and LEN(@relevanceFilters) > 0)
BEGIN
	insert into @tblRelevanceIds SELECT Item FROM UTIL_SplitString(@relevanceFilters,',');
END

DECLARE @canIncludeMyPosts BIT = 0;
DECLARE @canIncludeOtherPosts BIT = 0;
DECLARE @canIncludeCommentedPosts BIT = 0;

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 1)
BEGIN
SET @canIncludeMyPosts = 1;
End

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 2)
 BEGIN
SET @canIncludeOtherPosts = 1;
END

IF EXISTS(Select top 1 * from @tblRelevanceIds where Relevance_Id = 3)
BEGIN 
SET @canIncludeCommentedPosts = 1;
END


IF(@canIncludeMyPosts = 1 AND @canIncludeOtherPosts = 1)
BEGIN
SET @getAllPosts = 1;
END

IF OBJECT_ID('tempdb..#tblProgramIds') IS NOT NULL
    DROP TABLE #tblProgramIds

IF OBJECT_ID('tempdb..#tblBuzzPosts') IS NOT NULL
    DROP TABLE #tblBuzzPosts

	
CREATE TABLE #tblProgramIds
(
Program_Id INT
)

CREATE TABLE #tblBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblSkillBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblModuleBuzzPosts  
(  
BuzzPost_Id INT,  
contextId INT,  
Updated_On DATETIME,  
Created_By INT,  
Status INT,  
contextName NVARCHAR(300)  
) 
  
CREATE TABLE #tblDirectProgramBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblTeamBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblOpenBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDirectBuzzPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)

CREATE TABLE #tblDraftPosts
(
BuzzPost_Id INT,
contextId INT,
Updated_On DATETIME,
Created_By INT,
Status INT,
contextName NVARCHAR(300)
)


CREATE TABLE #tblRelevancePosts
(
 BuzzPost_Id INT
)

CREATE TABLE #tmpBuzzPostss
(
uniqueId int IDENTITY(1,1) PRIMARY KEY ,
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

CREATE TABLE #tmpUniqueBuzzPostIds
(
	buzzPostId int not null,
)


IF @programId IS NOT NULL
	insert into #tblProgramIds
	select @programId as Program_Id;
ELSE
	insert into #tblProgramIds
	select  DISTINCT Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId;


--insert into #tblBuzzPosts

/* Program Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 1
BEGIN
Insert into #tblProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
(
	select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
)  as contextName
from BuzzPosts
where BuzzPost_Share_Type = 1 and 
(
	(@tblContextIdsCount = 0 AND Buzz_Context_Id in (select Program_Id from #tblProgramIds)) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Skill Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 3
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Skill_Name as contextName
from BuzzPosts
inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  
(
	(@tblContextIdsCount = 0) 
	OR 
	Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)
)
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Module Level BuzzPosts */  
IF @inludeAllShareTypes = 1 OR @shareType = 7 
BEGIN  
Insert into #tblModuleBuzzPosts  
select   
BuzzPosts.BuzzPost_Id,  
BuzzPosts.Buzz_Context_Id,  
BuzzPosts.Updated_On,  
BuzzPosts.Created_By,  
BuzzPosts.Status,  
Module_Name as contextName  
from BuzzPosts  
inner join Module_Audiences on BuzzPosts.Buzz_Context_Id = Module_Audiences.Module_ID and BuzzPost_Share_Type = 7 
inner join Modules on Modules.Module_ID = Module_Audiences.Module_ID
where BuzzPost_Share_Type = 7 and Module_Audiences.User_Id = @userId and    
(  
 (@tblContextIdsCount = 0)   
 OR   
 Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds)  
)  
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)  
END  
/* Direct Posts to specific Users inside a program */
IF @inludeAllShareTypes = 1 OR @shareType = 2 OR @shareType = 1 /* Checking shareType 1 here inorder to list buzz under the program*/
BEGIN
Insert into #tblDirectProgramBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,	
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or
BuzzPosts.Created_By = @userId)
and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from #tblProgramIds))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Team Level BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 4
BEGIN
Insert into #tblTeamBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
Team_Name as contextName
from BuzzPosts
inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
inner join Teams on Team_Members.Team_Id = Teams.Team_Id
where BuzzPost_Share_Type =  4 and 
(
	@tblContextIdsCount = 0
	OR 
	Teams.Team_Id IN (SELECT Context_Id from @tblContextIds)
)
and Member_Id = @userId and Member_Status = 2 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Open to all system users - Type BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 5
BEGIN
Insert into #tblSkillBuzzPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where BuzzPost_Share_Type = 5 
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Specific system Users - BuzzPosts */
IF @inludeAllShareTypes = 1 OR @shareType = 6
BEGIN
Insert into #tblSkillBuzzPosts 

select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
where BuzzPost_Share_Type = 6 and (BuzzPost_Audience.User_Id = @userId or
(BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END

/* Draft Buzz created by the current user */
IF @isDraftIncluded = 1
BEGIN
Insert into #tblDraftPosts
select 
BuzzPosts.BuzzPost_Id,
BuzzPosts.Buzz_Context_Id,
BuzzPosts.Updated_On,
BuzzPosts.Created_By,
BuzzPosts.Status,
null as contextName
from BuzzPosts
where (@inludeAllShareTypes = 1 OR BuzzPosts.BuzzPost_Share_Type = @shareType)  AND
(
	@tblContextIdsCount = 0 
	OR 
	(BuzzPosts.Buzz_Context_Id IN (SELECT Context_Id from @tblContextIds))
)
AND BuzzPosts.Created_By = @userId and Status = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)
END
/* Results Table */
BEGIN
INSERT INTO #tblBuzzPosts
  Select * from #tblProgramBuzzPosts
union
  Select * from #tblSkillBuzzPosts
union
  Select * from #tblDirectBuzzPosts
union 
  Select * from #tblDirectProgramBuzzPosts
union
  Select * from #tblTeamBuzzPosts
union 
  Select * from #tblOpenBuzzPosts
union
  Select * from #tblDraftPosts
union  
  Select * from #tblModuleBuzzPosts  
END


SET @totalBuzzCount = (select COUNT(1) from #tblBuzzPosts)
SET @OrdeByType = case when @sortType%2 = 0 then 'asc' else 'desc' end;

SET @OrderByQuery = 
					(Case 
						when @sortType < 2 then 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc'
						when @sortType < 4 then 'order by BuzzPosts.Updated_On '+@OrdeByType
						when @sortType < 6 then 'order by BuzzPosts.Created_On '+@OrdeByType
						when @sortType < 8 then 'order by BuzzPosts.View_Count '+@OrdeByType
						when @sortType < 10 then 'order by BuzzPosts.Text_Reply_Count '+@OrdeByType
					else '' end);
SET @DateFilterQuery = 
						(case 
						when @dateFilterType = 2 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)= 0'  -- Today
						when @dateFilterType = 1 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)=1' -- Yesterday
						when @dateFilterType = 4 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=7' -- Last 7 days
						when @dateFilterType = 5 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=30' -- Last 30 days
						when @dateFilterType = 6 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=90' -- Last 90 days
						when @dateFilterType = 7 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=180' -- Last 180 days
						when @dateFilterType = 8 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)<=365' -- Last 365 days
						when @dateFilterType = 9 then 'where DATEDIFF(DAY,BuzzPosts.created_On,CURRENT_TIMESTAMP)>365' -- Before 365 days
						else '' end);

IF(@canIncludeCommentedPosts = 1 AND @getAllPosts != 1)
BEGIN
  INSERT INTO #tblRelevancePosts 
  Select DISTINCT BuzzPost_Comments.BuzzPost_Id from BuzzPost_Comments
	join BuzzPost_Views on BuzzPost_Comments.View_Id = BuzzPost_Views.View_Id
	where BuzzPost_Views.User_Id = @userId
END

IF(@canIncludeMyPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO  #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By = @userId AND Status = 2 -- Shoud not include Drafts
END

IF(@canIncludeOtherPosts = 1 AND @getAllPosts != 1)
BEGIN
INSERT INTO #tblRelevancePosts 
Select BuzzPost_Id from #tblBuzzPosts where Created_By != @userId
END

IF((@searchText IS NULL OR @searchText = ''))
SET @searchQuery = '';
ELSE IF((@DateFilterQuery IS NOT NULL AND @DateFilterQuery != ''))
SET @searchQuery = ' and BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '
ELSE 
SET @searchQuery = ' where BuzzPosts.BuzzPost_Content LIKE ''%'+@searchText+'%'' '

IF(@getAllPosts != 1)
BEGIN
 SET @CommentedQuery = ' INNER JOIN #tblRelevancePosts ON BuzzPosts.BuzzPost_Id = #tblRelevancePosts.BuzzPost_Id '
END

SET @Query = 
'
INSERT INTO #tmpBuzzPostss
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = '+cast(@userId as varchar(20))+' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = '+cast(@userId as varchar(20))+'  order by Viewed_On desc)
			<
			-- Latest comment posted by other users
			(select top 1 buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != '+cast(@userId as varchar(20))+'  order by buzzcomment.Commented_On desc)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != '+cast(@userId as varchar(20))+' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = '+cast(@userId as varchar(20))+' 
	)	
	then 1

	else 0

	end
) as bit) as isUnRead,
(First_Name + ''  '' + Last_Name) as authorName,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from #tblBuzzPosts
inner join BuzzPosts  on #tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
'+@CommentedQuery+' '+@DateFilterQuery+@searchQuery+ ' '+@OrderByQuery+' OFFSET '+cast(@offset as varchar(20))+
' ROWS FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY'

IF ( @returnData = 1)
BEGIN
EXEC (@Query);
END

INSERT INTO #tmpUniqueBuzzPostIds
Select DISTINCT buzzPostId from #tmpBuzzPostss

Select
#tmpBuzzPostss.buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
attachmentsJson,
isUnRead,
authorName,
authorProfileImage,
(case when isUnRead = 1
then 
(select top(1)  us.First_Name + ' ' + us.Last_Name as fullName,

			(	
				case when bc.Reply_To_Comment_Id != 0

				then 0 

				else 1 

				end

			) as commentType, --0 For Replied and 1 for Commented

			bc.Commented_On as commentedOn

	from   BuzzPost_Comments as bc

	left join BuzzPost_Views as bv on bv.View_Id = bc.View_Id

	left join users as us on bv.User_Id = us.User_Id 

	where bc.BuzzPost_Id =  #tmpBuzzPostss.buzzPostId

	order by bc.Commented_On desc
	
	FOR JSON PATH )
else null end ) as commentedText,
contextName,
businessRoleName	
from #tmpBuzzPostss
INNER JOIN #tmpUniqueBuzzPostIds on #tmpBuzzPostss.buzzPostId = #tmpUniqueBuzzPostIds.buzzPostId
order by uniqueId


END
GO
---- End of Script 8


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- ======================================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets learner time spent summary analytics
-- ======================================================
CREATE OR ALTER PROCEDURE [dbo].[GetLearnerTimeSpentSummaryAnalytics]
(
    @udfFilterJson NVARCHAR(MAX),
    @offset INT,
    @fetchCount INT,
    @adminUserId INT,
    @firstName NVARCHAR(100),
    @lastName NVARCHAR(100),
    @userName NVARCHAR(150),
    @email NVARCHAR(150),
    @userStatus INT,
    @orderBy NVARCHAR(50),
    @orderByType NVARCHAR(50),
    @fromTimePeriod DATETIME,
    @toTimePeriod DATETIME,
    @searchText NVARCHAR(150),
    @isReport BIT,
	@includeTotalCount BIT,
    @outputColumnNames NVARCHAR(MAX) = ''
)
AS
BEGIN
    set @fromTimePeriod = ISNULL(@fromTimePeriod, DATEADD(DAY, -30, GETUTCDATE()));
    set @toTimePeriod = ISNULL(@toTimePeriod, GETUTCDATE());

    declare @totalCount bigint = 0;
    declare @udfSummaryColumn nvarchar(max);
    declare @udfSummaryColumnWithAlias nvarchar(max);
    declare @subAdminFilter nvarchar(max);

    declare @whereQuery nvarchar(max) = '';
    declare @query nvarchar(max);
    declare @isGo1Available bit = (select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.isGo1Enabled'), 0) as bit)
    from Application_Settings
    where  Setting_Id = 33);
    declare @isArtifactAvailable bit = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);

    declare @moduleTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_module' and Language = 'en')
    declare @artifactTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_artefact' and Language = 'en')
    declare @spTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')
    declare @iltTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_classroom_module' and Language = 'en')
    declare @moocTerminology VARCHAR(300) = (select PluralForm
    from Terminology_View
    where ItemIdentifier = 'term_mooc_module' and Language = 'en')

    declare @artifactTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @artifactTerminology + ' (mins)]', 'timeSpentArtifacts')
    declare @iltPrePostTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' Materials (mins)]', 'timeSpentILTPrePostReads')
    declare @iltTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @iltTerminology + ' (mins)]', 'timeSpentILT')
    declare @spTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @spTerminology + ' (mins)]', 'timeSpentSP')
    declare @go1TimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On Go1 ' + @moduleTerminology + ' (mins)]', 'timeSpentGo1')
    declare @moocTimeSpentAlias VARCHAR(300) = iif(@isReport = 1, '[Time Spent On ' + @moocTerminology + ' (mins)]', 'timeSpentMooc')
    declare @totalTimeSpentHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Total Time Spent (mins)]', 'totalTimeSpent')
    declare @userIdHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User ID]', 'userId')
    declare @userNameHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[User Name]', 'userName')
    declare @emailHeaderAlias VARCHAR(300) = iif(@isReport = 1, '[Email]', 'email')
    declare @userStatusAlias VARCHAR(300) = iif(@isReport = 1, '[User Status]', 'userStatus')

CREATE TABLE #tblTimeSpentQueries
(
    header nvarchar(200),
    column_name nvarchar(200),
    query nvarchar(max)
)

CREATE TABLE #tblSummaryReport
(
    User_Id int,
    Time_Spent_Artifact decimal(18, 2),
    Time_Spent_ILT_PrePostReads decimal(18, 2),
    Time_Spent_ILT decimal(18, 2),
    Time_Spent_SP decimal(18, 2),
    Time_Spent_Go1 decimal(18, 2),
    Time_Spent_Mooc decimal(18, 2),
    Total_Time_Spent decimal(18, 2)
)

    -- default order by field
    SET  @orderBy = ISNULL(@orderBy,'userName')

    -- Sub Admin Filter
    set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
            (select string_agg(' udf_summary.Field_Value_' + cast(Field_Id as nvarchar(max)) + ' in (' + cast(in_clause as nvarchar(max)) + ')', ' and ')
    from ( select field_id, cast(string_agg(cast(List_Item_Id as nvarchar(max)), ', ') as nvarchar(max)) in_clause
        from Admin_User_Data_Access_Restrictions
        where Admin_user_id = @adminUserId
        group by admin_user_id, field_id
                  ) as tmp)
        , '');

-- udf filter
IF @udfFilterJson is not null
begin
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + isnull(
                    (
                        select
            string_agg(
                                    case when fieldValue is null
                                             then
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
                                         else
                                                 'udf_summary.Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')'
                                        end,
                                    ' and '
                                )
        from OPENJSON(@udfFilterJson)
                                      WITH
                                          (
                                          fieldId   NVARCHAR(20)   '$.fieldId',
                                          fieldValue  NVARCHAR(300)  '$.fieldValue'
                                          )as udfFilter
                    )
                , '')
end

    -- first name filter
    if ISNULL(@firstName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.First_Name like ''%' + @firstName + '%'''

    -- last name filter
    if ISNULL(@lastName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Last_Name like ''%' + @lastName + '%'''

    -- user name filter
    if ISNULL(@userName, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Name like ''%' + @userName + '%'''

    -- email filter
    if ISNULL(@email, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.Email like ''%' + @email + '%'''

    -- user status filter
    if ISNULL(@userStatus, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' Users.User_Status = ' + cast(@userStatus as nvarchar(10))
	
	set @whereQuery += iif(@whereQuery <> '', ' and ', '') + ' (Users.Is_Archived is null or Users.Is_Archived <> 1) '

    print(@whereQuery)

    if ISNULL(@searchText, '') <> ''
        set @whereQuery += iif(@whereQuery <> '', ' and ', '') + N' 
        (
            Users.First_Name like ''%' + @searchText + '%''
            or Users.Last_Name like ''%' + @searchText + '%''
            or Users.User_Name like ''%' + @searchText + '%''
            or Users.Email like ''%' + @searchText + '%''
        )
        '

    IF isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1
BEGIN
        set @query = N'
            select @totalCount = count(1) 
            from Users
            inner join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery;
exec sp_executesql @query, N'@totalCount bigint out', @totalCount out
END

DECLARE @includetblSummaryReport BIT = 1
if isnull(@isReport, 0) <> 1 and @orderBy in (@artifactTimeSpentAlias,@iltPrePostTimeSpentAlias,@iltTimeSpentAlias,@spTimeSpentAlias,@go1TimeSpentAlias,@moocTimeSpentAlias)
begin
    SET @includetblSummaryReport = 0
end

    if @isArtifactAvailable = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @artifactTimeSpentAlias, 'Time_Spent_Artifact', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(
                        dbo.MinOfTwo(
                            sum(Learner_Artifact_Analytics.Time_Spent), 
                            1.5 * max(Artifacts.Estimated_Duration_Seconds)
                        ) / 60.0 
                    as decimal(18,2)) as timeSpent,
                    Learner_Artifact_Analytics.User_Id
                from Learner_Artifact_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Artifact_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Artifacts on Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
                where Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                group by Artifacts.Artifact_Id, Learner_Artifact_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltPrePostTimeSpentAlias, 'Time_Spent_ILT_PrePostReads', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(
                    dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        (2 * MAX(Activities.Estimated_Duration))
                    ) / 60.0
                as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type = 4 -- ILT
            group by Activities.Activity_Id, Learner_Activity_Analytics.User_Id
        ) tmp
        group by user_id
    ');


insert into #tblTimeSpentQueries
(header, column_name, query)
values( @iltTimeSpentAlias, 'Time_Spent_ILT', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select 
                cast(SUM(dbo.GetTimeSpentOnModuleByLearner(Module_Audiences.User_Id, Module_Audiences.Module_ID)) as decimal(18,2)) timeSpent,
                Module_Audiences.User_Id
            FROM Module_Audiences '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
            ' INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID
            INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID 
                AND Module_Batches.Batch_Id = Module_Audiences.Audience_Batch_Id 
            WHERE Modules.Module_Type = 4
            AND Audience_Metadata IS NOT NULL and Audience_Metadata <> ''''
            and Module_Audiences.Is_Complete = 1
            and Module_Batches.Batch_Start_Date >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Module_Batches.Batch_Start_Date <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            group by Modules.Module_Id, Module_Audiences.User_Id
        ) as tmp
        group by user_id
    ');

insert into #tblTimeSpentQueries
(header, column_name, query)
values( @spTimeSpentAlias, 'Time_Spent_SP', N'
        select user_id, sum(timeSpent) timeSpent
        from 
        (
            select
                cast(dbo.MinOfTwo(
                    sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                    2 * MAX(Activities.Estimated_Duration)
                ) / 60.0 as decimal(18,2)) timeSpent,
                Learner_Activity_Analytics.User_Id
            from Learner_Activity_Analytics '
	    + IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
            ' inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id
            inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
            inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
            left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
            where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
            and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
            and Modules.Module_Type=1 -- SP
            and Document_Activity_Details.Activity_Id is null -- ignore go1 courses
            group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
        ) as tmp
        group by user_id
    ')

    if @isGo1Available = 1
begin
insert into #tblTimeSpentQueries
(header, column_name, query)
values( @go1TimeSpentAlias, 'Time_Spent_Go1', N'
            select user_id, sum(timeSpent) timeSpent
            from 
            (
                select 
                    cast(dbo.MinOfTwo(
                        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
                        2 * MAX(Activities.Estimated_Duration)
                    ) / 60.0 as decimal(18,2)) timeSpent,
                    Learner_Activity_Analytics.User_Id 
                from Learner_Activity_Analytics '
		+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Learner_Activity_Analytics.User_Id = #tblSummaryReport.User_Id ','')+
                ' inner join Module_Activities_Mapping on Learner_Activity_Analytics.Activity_ID = Module_Activities_Mapping.Activity_Id
                inner join Activities ON Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id
                inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id
                inner join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id
                where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                and Modules.Module_Type=1 -- SP
                and Document_Activity_Details.file_extn=''zip''
                and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1
                group by Activities.Activity_ID, Learner_Activity_Analytics.User_Id
            ) as tmp
            group by user_id
        ');
end

insert into #tblTimeSpentQueries
(header, column_name, query)
values(@moocTimeSpentAlias, 'Time_Spent_Mooc', N'
        select
            cast(sum(
                case when Module_Audiences.Cumulative_Time_Spent > 0 then
                    dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
                else 
                    (Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
                end
            )
            as decimal(18,2)) timeSpent,
            Module_Audiences.User_Id
        from Module_Audiences '
	+ IIF(@includetblSummaryReport = 1,' INNER JOIN #tblSummaryReport on Module_Audiences.User_Id = #tblSummaryReport.User_Id ','')+
        ' inner join Modules on Modules.Module_ID = Module_Audiences.Module_Id
        where Modules.Module_Type=3 -- MOOC
        and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        group by Module_Audiences.User_Id
    ');

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @udfSummaryColumn = ISNULL(@udfSummaryColumn + ',','')
    + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    if (not exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy) and @orderBy != @totalTimeSpentHeaderAlias) or isnull(@isReport, 0) = 1
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select user_id from (
                select 
                    Users.User_Id,
                    Users.User_Name ' + @userIdHeaderAlias + ',
                    Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
                    Users.Email ' + @emailHeaderAlias + ',
                    case
                        when Users.User_Status = 1 then
                            ''Active''
                        when Users.User_Status = 2 then
                            ''Inactive''
                        when Users.User_Status = 3 then
                            ''Locked''
                        when Users.User_Status = 4 then
                            ''Guest''
                        else ''Unknown''
                    end as ' + @userStatusAlias + '
                    ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
                from users 
                left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
                ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         ' ) tmp ' +
                         iif(@isReport = 1, ' order by [User Name] ',
                             iif(@orderBy = @totalTimeSpentHeaderAlias, '', 'order by [' + @orderBy + '] ' + ISNULL(@orderByType,'asc ') + '
                 OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
                 FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                                 )
                             )
        exec(@query)
end

    if @orderBy = @totalTimeSpentHeaderAlias
begin
        set @query = N'
            insert into #tblSummaryReport (User_id) 
            select users.user_id 
            from users 
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery
        exec(@query)
end

    if isnull(@isReport, 0) <> 1 and exists(select 1
        from #tblTimeSpentQueries
        where header = @orderBy)
begin
        set @query = N'
            insert into #tblSummaryReport (user_id, ' + (select column_name
        from #tblTimeSpentQueries
        where header = @orderBy) + ') 
            select users.user_id,  tmp.timeSpent
            from users 
            left join (
                ' + (select query
        from #tblTimeSpentQueries
        where header = @orderBy) + '
            ) tmp on tmp.user_id = users.user_id
            left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
            ' + iif(@whereQuery <> '', ' where ', '') + @whereQuery +
                         'order by tmp.timeSpent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
        exec(@query)
end


    declare @timeSpentQuery nvarchar(max)
    declare @column nvarchar(200) = (select column_name
    from #tblTimeSpentQueries
    where header = @orderBy)

    --loop through other columns and then update the column values
    declare query_cursor cursor for
select column_name, query
from #tblTimeSpentQueries
where header != @orderBy

    open query_cursor

    fetch next from query_cursor into @column, @timeSpentQuery

    while @@FETCH_STATUS = 0
begin
        set @query = N'
            update t1
                set t1.' + @column + ' = t2.timeSpent
            from #tblSummaryReport t1 
            inner join (
            ' + @timeSpentQuery + '
            ) as t2 on t1.user_id = t2.user_id'

        exec(@query)

        fetch next from query_cursor into @column, @timeSpentQuery
end

CLOSE query_cursor  
DEALLOCATE query_cursor

update #tblSummaryReport
set Total_Time_Spent = ISNULL(Time_Spent_Artifact, 0)
    + ISNULL(Time_Spent_Go1, 0)
    + ISNULL(Time_Spent_ILT, 0)
    + ISNULL(Time_Spent_ILT_PrePostReads, 0)
    + ISNULL(Time_Spent_Mooc, 0)
    + ISNULL(Time_Spent_SP, 0)

    set @query = N'
        select 
            ' + iif(isnull(@includeTotalCount, 0) = 1 and isnull(@isReport, 0) <> 1, cast(@totalCount as nvarchar(200)) + ' as TotalCount,', '') + '
            Users.User_Name ' + @userIdHeaderAlias + ',
            Users.First_Name + '' '' + Users.Last_Name ' + @userNameHeaderAlias + ',
            Users.Email ' + @emailHeaderAlias + ',
            case
                when Users.User_Status = 1 then
                    ''Active''
                when Users.User_Status = 2 then
                    ''Inactive''
                when Users.User_Status = 3 then
                    ''Locked''
                when Users.User_Status = 4 then
                    ''Guest''
                else ''Unknown''
            end as ' + @userStatusAlias + ',
            ' + iif(@isArtifactAvailable = 1, '#tblSummaryReport.Time_Spent_Artifact ' + @artifactTimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_ILT_PrePostReads ' + @iltPrePostTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_ILT ' + @iltTimeSpentAlias + ',
            #tblSummaryReport.Time_Spent_SP ' + @spTimeSpentAlias + ',
             ' + iif(@isGo1Available = 1, '#tblSummaryReport.Time_Spent_Go1 ' + @go1TimeSpentAlias + ',', '') + '
            #tblSummaryReport.Time_Spent_Mooc ' + @moocTimeSpentAlias + ',
            #tblSummaryReport.Total_Time_Spent ' + @totalTimeSpentHeaderAlias + '
            ' + iif(isnull(@udfSummaryColumnWithAlias, '') <> '', ' , ' + @udfSummaryColumnWithAlias, '') + '
        from Users
        inner join #tblSummaryReport on #tblSummaryReport.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id'
        + iif(@orderBy = @totalTimeSpentHeaderAlias,
              ' order by #tblSummaryReport.Total_Time_Spent ' + ISNULL(@orderByType,'asc ') + '
            OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
            FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'
                     , iif(@isReport = 1, ' order by [User Name] ', ''))

SET @query = IIF(ISNULL(@outputColumnNames, '') <> '' , ' select ' + @outputColumnNames +' from ('+ @query +') as U ', @query)
    exec(@query)
END
GO

---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblActivityScore
	(
		User_Id INT,
		Activity_Id INT,
		Activity_Score NVARCHAR(50),
		Activity_Result NVARCHAR(50)
	)

    CREATE TABLE #tblActityGroup
	(
		User_Id int,
		Activity_Id INT,
		groupId nvarchar(50),
		languageCode nvarchar(50),
		status nvarchar(50),
		priority int
	)

	CREATE TABLE #tblFilterActivityGroup
	(
		User_Id int,
		groupId nvarchar(50),
		activityStatus nvarchar(50),
		Activity_Id INT,
		languageCode nvarchar(50)

	)

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		Activity_Score,
		IIF(Activity_Type_ID = 2,null,Activity_Result) from Module_Audiences join Module_Activities_Mapping 
		on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
		join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
		where (Activity_Score is not null or Activity_Result is not null) and Module_Audiences.Module_ID = @moduleId

    IF(select count(Activity_Result) from #tblActivityScore) > 0
	BEGIN
		set @includeResultColumn = 1
	END

	IF(select count(Activity_Score) from #tblActivityScore) > 0
	BEGIN
		set @includeScoreColumn = 1
	END

  	DECLARE @totalTimeSpent As Nvarchar(max) = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status,
			CASE 
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
			end as priority
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
	(
		select top 1 status from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		) 
		as activityStatus,
		(
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)AS languageCode
		FROM #tblActityGroup ta
		GROUP BY User_Id, groupId

    SET @Query = N'
        WITH cteAllowedDurationForActivity AS(
            SELECT Activity_Id,allowedDuration
            FROM Activities
            CROSS APPLY OPENJSON(Activity_Meta_Information, '+ '''$''' +') 
            WITH (allowedDuration int ' + '''$.allowedDuration'''+')
            WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''''
		)
        select 
        CONCAT(First_Name,'' '',Last_Name) as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
         (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Analytics.Activity_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        ) / 60.0
                    )
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
        ' + IIF(@includeScoreColumn = 1 ,'#tblActivityScore.Activity_Score as score,','') + '
        ' + IIF(@includeResultColumn = 1,'#tblActivityScore.Activity_Result as result,','') + '
        ' + @UdfSummaryColumnName + '
        from Module_Audiences 
        join Users on Module_Audiences.User_Id = Users.User_Id
        join Module_Activities_Mapping on Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
        join #tblFilterActivityGroup on #tblFilterActivityGroup.User_Id = Module_Audiences.User_Id and #tblFilterActivityGroup.Activity_Id = Module_Activities_Mapping.Activity_Id
        join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
        left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and  Learner_Activity_Completion.User_Id = Users.User_Id
        left join #tblActivityScore on #tblActivityScore.Activity_ID = Module_Activities_Mapping.Activity_ID and #tblActivityScore.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by [UserFullName], [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT = 0

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 

declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = 'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' completedCount, notStartedCount, inProgressCount, ','') + ' 
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' 
Module_Name as ' + @aliasModuleName + ', ' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'Started_on as '+ @aliasStartedOn + ', Completion_Due_Date as '+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ', ','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 ' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ', ','') 
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId,','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	STRING_AGG(CONVERT(NVARCHAR(max),First_Name) + '' '' + CONVERT(NVARCHAR(max),Last_Name),'','') as Instructors,
	STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','IOCLQA'))
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID 	
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			AVG(UserScorePercentage) as AverageScore
			' 
			+
				case when @fetchAssesmentResult = 1 then
				',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
					MAX(Result)
				else
					cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
				end'
				else
				',null'
				end
			 + ' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end
	
		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
---- End of Script 11


CREATE OR ALTER TRIGGER [dbo].[TrgAfterDelete_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR DELETE
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from DELETED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) - ISNULL(@pointsEarned,0.0),Updated_On = GETUTCDATE(),
	Skill_Aggregates = 
	(
		case 
		when @skillId is not null then
		(
			case when Skill_Aggregates is null then
				null
			when exists
			(
				select 
				skillId
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				where skillId = @skillId
			) then
			(
				select 
				skillId,
				case when skillId = @skillId then ISNULL(pointsEarned,0.0) - ISNULL(@pointsEarned,0.0) else ISNULL(pointsEarned,0.0) end as pointsEarned
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				FOR JSON PATH
			)
			else
				Skill_Aggregates
			end
		)
		else
			Skill_Aggregates
		end
	)
	
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


---- End of Script 12


CREATE OR ALTER  TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR INSERT
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN

	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),ISNULL(@pointsEarned,0.0),@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) + ISNULL(@pointsEarned,0.0),Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then ISNULL(pointsEarned,0.0) + ISNULL(@pointsEarned,0.0) else ISNULL(pointsEarned,0.0) end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)

		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO


---- End of Script 13


CREATE OR ALTER  TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  

DECLARE @userId INT;  
DECLARE @eventIdentifier NVARCHAR(400);
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @eventEntityId INT;
DECLARE @deletedPointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Event_Identifier,Event_Date,Points_Earned,Event_Entity_Id,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN
	
	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),ISNULL(@pointsEarned,0.0),@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		SET @deletedPointsEarned =  (select Points_Earned from Deleted where User_Id = @userId and Event_Identifier = @eventIdentifier and Event_Date = @eventDate and Event_Entity_Id = @eventEntityId)
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = ISNULL(Points_Earned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)),Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then ISNULL(pointsEarned,0.0) + (ISNULL(@pointsEarned,0.0) - ISNULL(@deletedPointsEarned,0.0)) else ISNULL(pointsEarned,0.0) end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,ISNULL(@pointsEarned,0.0) as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)
		
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO

---- End of Script 14


CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails1]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@skillIds NVARCHAR(MAX),
	@isAdmin BIT,
	@isReport BIT,
	@offSet INT,
	@fetchCount INT,
	@userStatus INT,
	@fromDate DATETIME,
	@toDate DATETIME,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@searchText NVARCHAR(150),
	@orderBy VARCHAR(1000),
	@orderByType VARCHAR(1000),
	@adminUserId INT,
	@retriveAllRecords BIT
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails
--DROP TABLE IF EXISTS #tblSearchUserIds
DECLARE @userId INT
SET @userId = @adminUserId

CREATE TABLE #tblLeaderboardDetails
(
userId INT,
userRank INT,
userScore DECIMAL(18,2)

)

CREATE TABLE #tblFilterUserIds
(
	User_Id INT
)

CREATE TABLE #tblSkillIds
(
	Skill_Id INT
)

CREATE TABLE #tblSearchUserIds
(
	User_Id INT
)

DECLARE @filterApplied BIT

IF @skillIds is not null
BEGIN
	insert into #tblSkillIds
	select [value] from OPENJSON(@skillIds)
END

IF @filterDataCriteria is not null or (@isAdmin = 1 and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0)
BEGIN
	SET @adminUserId = (case when ISNULL(@isAdmin,0) = 1 then @adminUserId else null end)
	insert into #tblFilterUserIds
	exec FilterUserIds @filterDataCriteria,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null,null
	SET @filterApplied = 1
END

DECLARE @searchCriteriaAvailable BIT
IF @isAdmin = 1 and (@firstName is not null or @lastName is not null or @userName is not null or @email is not null or @userContexts is not null or @searchText is not null or @userStatus is not null)
BEGIN
	SET @searchCriteriaAvailable = 1
	insert into #tblSearchUserIds
	exec FilterUserIds null,null,null,null,null,null,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,null,null,@searchText,null
END

IF @fromYear is null and @skillIds is null and @fromDate is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY MAX(Score) DESC) AS userRank,
	MAX(Score) as userScore
	from Leaderboard 
	inner join Users on Leaderboard.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard.User_Id
END
ELSE IF @fromDate is not null and @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Log.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Log 
	inner join Leaderboard on Leaderboard_Log.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Log.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and Event_Date >= @fromDate and Event_Date <= @toDate
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Log.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard_Log.User_Id
END
ELSE IF @fromDate is not null and @skillIds is not null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Log.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Log 
	inner join Leaderboard on Leaderboard_Log.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Log.User_Id = Users.User_Id
	inner join #tblSkillIds on Leaderboard_Log.Skill_Id = #tblSkillIds.Skill_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and Event_Date >= @fromDate and Event_Date <= @toDate
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Log.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard_Log.User_Id
END
ELSE IF @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END
ELSE
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
	SUM(pointsEarned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	CROSS APPLY
	(
		select
		SUM(pointsEarned) as pointsEarned
		from
		OPENJSON(Skill_Aggregates)
		WITH
		(
			skillId INT '$.skillId',
			pointsEarned DECIMAL(18,2) '$.pointsEarned'
		) as skillAggregates
		inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
	) skillPoints
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	and
	(
		@skillIds is null
		or
		exists
		(
			select
			skillId
			from
			OPENJSON(Skill_Aggregates)
			WITH
			(
				skillId INT '$.skillId',
				pointsEarned DECIMAL(18,2) '$.pointsEarned'
			) as skillAggregates
			inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END

SELECT top 1 Year as minYear,Month as minMonth from Leaderboard_Monthly_Summary order by Year,Month asc;

SELECT COUNT(1) as totalCount from #tblLeaderboardDetails;

--For LeaderBoard landing page retrive only the current user and top 10 rank records and for other cases retrive all records
IF(ISNULL(@retriveAllRecords,0) = 1)
BEGIN
	select 
	userRank,
	userId,
	userScore,
	First_Name + ' ' + Last_Name as userFullName,
	Profile_Pic as userImage
	from
	#tblLeaderboardDetails
	inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
	order by userRank
END
ELSE
BEGIN
	DECLARE @QRY VARCHAR(MAX)
	SET @QRY = N'select 
			userRank,
			userId,
			userScore,
			First_Name + '' '' + Last_Name as userFullName,
			Profile_Pic as userImage
		from
		#tblLeaderboardDetails
		inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
		WHERE Users.User_Id ='+cast(ISNULL(@userId,0) as nvarchar(max))
	EXEC(@QRY)
	
	SET @QRY = N'
		select
		TOP '+ cast(ISNULL(@fetchCount,20) as nvarchar(20)) +'  
		userRank,
		userId,
		userScore,
		First_Name + '' '' + Last_Name as userFullName,
		Profile_Pic as userImage
	from
	#tblLeaderboardDetails
	inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
	order by userRank
	'
	EXEC(@QRY)
END


IF ISNULL(@isAdmin,0) = 1
BEGIN
	DECLARE @QUERY VARCHAR(MAX)
	DECLARE @UDFColumnName AS VARCHAR(MAX)

	SELECT @UDFColumnName= ISNULL(@UDFColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
	declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserFullName','[User Name]') 
	declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
	declare @aliasUserRank varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserRank','[User Rank]')
	declare @aliasUserScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserScore','[User Score]')

	SET @Query = N'
				select 
				' + IIF(ISNULL(@isReport,0) = 0,'UserId,','') + '
				User_Name as ' + @aliasUserName + ',
				First_Name + '' '' + Last_Name as ' + @aliasUserDisplayName + ',
				Email,
				UserRank ' + @aliasUserRank + ',			
				UserScore ' + @aliasUserScore + ',
				case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as ' + @aliasUserStatus + ',				
				' + @UDFColumnName + '
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF(@searchCriteriaAvailable = 1,'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id',' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				order by ' + ISNULL(@orderBy,'userRank') + ' ' + ISNULL(@orderByType,'asc') + '
				OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
				FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
				'

	EXEC(@QUERY)

	SET @Query = N'
				select 
				COUNT(1) as searchCount
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF(@searchCriteriaAvailable = 1,'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id',' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				'
	EXEC(@QUERY)
END

END

GO


---- End of Script 15


CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)

DECLARE @UdfHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX)
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DeletedUsersQuery AS NVARCHAR(MAX)
DECLARE @includeDeactivatedOn BIT
DECLARE @capturePreferredLanguage NVARCHAR(10)


IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)	
END


IF @includeDeletedUser = 1
BEGIN
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users UNION SELECT User_Id FROM Users_Deleted

	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers UNION SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted

	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions GROUP BY User_Id UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED GROUP BY User_Id
END
ELSE
BEGIN
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users

	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions GROUP BY User_Id
END

SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value,'$.clientDefaults.capturePreferredLanguage') FROM Application_settings WHERE Setting_Id = 42)

SELECT @UdfHeaderColumnName= ISNULL(@UdfHeaderColumnName + ',','') 
       + udfHeaderColumnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as udfHeaderColumnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @ManagerHeaderColumnName= ISNULL(@ManagerHeaderColumnName + ',','') 
	+ managerHeaderColumnName
FROM (SELECT '[' + Manager_Type_Name + '] as [' + Manager_Type_Name + ']' AS managerHeaderColumnName FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerHeaderColumnUserName= ISNULL(@ManagerHeaderColumnUserName + ',','') 
	+ managerColumnUserName
FROM (SELECT '[' + Manager_Type_Name + ' User Id' + '] as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
	+ QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
	+ QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
	+ columnName 
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames

SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
	+ columnUserId 
FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId FROM Manager_Type_Definitions) AS columnUserIds


SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns
EXEC(@Query)

SET @Query =
	N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id'

EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
SET @Query =
	N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users_Deleted.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = #tblUserManagers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
			left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
			left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users_DELETED.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = #tblUserManagers.Manager_Id
			) as Manager_User_Id
			from #tblUserIds
			inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
			left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
			left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id'

EXEC(@Query)
END


DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	IF NOT EXISTS (SELECT User_Id FROM #tblAllowedUserIds where User_Id = @adminUserId) 
	BEGIN
		INSERT INTO #tblAllowedUserIds (User_Id) values (@adminUserId)
	END

END

IF EXISTS (SELECT value FROM OPENJSON(@userStatus) WHERE value IN (2,3))
BEGIN
	insert into #tblUserStatusLog select User_Id,max(Changed_On) from users_status_log where New_User_Status in (2,3) group by User_Id
	SET @includeDeactivatedOn = 1
END

IF @includeDeletedUser = 1
BEGIN
	SET @includeDeactivatedOn = 1
	
	CREATE TABLE #tblDeletedUserContext
	(
	User_Id INT,
	User_Context_Names NVARCHAR(200)
	)

	IF @fetchAllowedViews = 1
	BEGIN
		SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 '
			+ IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

			EXEC(@DeletedUsersQuery)
	END

	SET @DeletedUsersQuery = N'
	select 
	(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	Created_On as [Created On],
	Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],
	' + IIF(@capturePreferredLanguage = 'true','case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],','') + '
	Updated_On as [Deleted On / Deactivated on],
	' + IIF(@fetchAllowedViews = 1,'User_Context_Names as [Allowed Views],','null as [Allowed Views],') + '
	' + @ManagerHeaderColumnName + ',
	' + @ManagerHeaderColumnUserName + ',
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF(@fetchAllowedViews = 1,'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id','') + '
	left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds,'Users_Deleted.User_Id') + ') and 
	(
		' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) '

END


IF @userStatus is not null
BEGIN
	SET @Query = N'
	select
	(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
	Users.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	Created_On as [Created On],
	Updated_On as [Last Modified Date],
	ISNULL(Login_Time, ''-'') as [Last Login Date],
	' + IIF(@capturePreferredLanguage = 'true','case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],','') + '
	' + IIF(@includeDeactivatedOn = 1,'case when User_Status = 1 OR User_Status = 4 then null when User_Status = 2 OR User_Status = 3 then Isnull(Deactivation_on, Users.Updated_on) else null end as [Deleted On / Deactivated on],','') + '
	' + IIF(@fetchAllowedViews = 1,'User_Context_Names as [Allowed Views],','null as [Allowed Views],') + '
	' + @ManagerHeaderColumnName + ',
	' + @ManagerHeaderColumnUserName + ',
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF(@fetchAllowedViews = 1,'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id','') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF(@includeDeletedUser = 1,'union ' + @DeletedUsersQuery +'','') +'
	order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	'

	EXEC(@Query)
END

ELSE
BEGIN
	IF @includeDeletedUser = 1
	BEGIN
		SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))'
		EXEC(@DeletedUsersQuery)
	END
END

END

GO
---- End of Script 16


/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
GO
/****** Object:  StoredProcedure [dbo].[GetUsersUnderRoleInSkill]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


--Included userStatus whicle fetching data
CREATE OR ALTER   PROCEDURE [dbo].[GetUsersUnderRoleInSkill]
(
	@skillId int,
	@details bit,
	@adminUserId int, 
	@roleName NVARCHAR(MAX) = null,

	--pagination Parameters
	@limit INT = 50,
	@offset INT = 0,

		--User Filter Parameters
	@firstname NVARCHAR(200) = null,
	@lastname NVARCHAR(200) = null,
	@userId NVARCHAR(200) = null,
	@email NVARCHAR(200) = null,
	@searchString NVARCHAR(MAX) = null,
	@udfFilters NVARCHAR(MAX) = null,
	@userStatus int = -1,

	@totalCount INT = 0 OUTPUT,
	@searchCount INT = 0 OUTPUT
)
AS
BEGIN

--drop table if exists #tblUserIds
--drop table if exists #tblUserUDFs
--drop table if exists #tmpFilteredUsers

DECLARE @Query AS NVARCHAR(MAX);
DECLARE @whereQuery AS NVARCHAR(MAX);
DECLARE @udfFilterQuery AS NVARCHAR(MAX);
DECLARE @groupByQuery AS NVARCHAR(MAX);
DECLARE @TableCreateColumns AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblUserIds
(
	UserId INT
)



	INSERT INTO #tblUserIds
	SELECT Distinct(User_Id) FROM Skill_Users_Mapping WHERE User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) and  Skill_ID = @skillId

	IF NOT EXISTS (SELECT 1 FROM #tblUserIds)
	BEGIN
		INSERT INTO #tblUserIds
		SELECT DISTINCT(User_Id) 
		FROM Skill_Users_Mapping
		WHERE Skill_ID = @skillId
	END
	ELSE
	BEGIN
		IF NOT EXISTS (SELECT UserId FROM #tblUserIds where UserId = @adminUserId) 
		BEGIN
			INSERT INTO #tblUserIds (UserId) values (@adminUserId)
		END
	END

	if @udfFilters is not null and ISJSON(@udfFilters) = 1
	BEGIN
		DECLARE @udfFilterJson NVARCHAR(MAX)
		SET @udfFilterJson = 
		(
			select fieldId,fieldValue from OPENJSON(@udfFilters)
			with
			(
				fieldId int '$.fieldId',
				fieldValue nvarchar(max) '$.listVal'
			)
			FOR JSON PATH
		)
		
		CREATE TABLE #tblUserUDFs
		(
			[userid] int
		)
		insert into #tblUserUDFs
		exec FilterUserIds @udfFilterJson,null,null,null,null,null,null,null,null,null,null,null,null,1,null,null
	END

	SET @whereQuery = ' '
	SET @udfFilterQuery = ' '

	SET @searchString = RTRIM(LTRIM(ISNULL(@searchString, '')))
	SET @firstname = RTRIM(LTRIM(ISNULL(@firstname, '')))
	SET @lastname = RTRIM(LTRIM(ISNULL(@lastname, '')))
	SET @userId = RTRIM(LTRIM(ISNULL(@userId, ''))) 
	SET @email = RTRIM(LTRIM(ISNULL(@email, '')))

	if @roleName != null or @roleName != ''
	BEGIN
	SET @whereQuery += ' and Skill_User_Role_Name = '''+ @roleName + ''''
	END 

	SET @Query = N'SET @totalCount = (select COUNT(DISTINCT User_Id) from Skill_Users_Mapping inner join  #tblUserIds tui on Skill_Users_Mapping.User_Id = tui.UserId where skill_id = '+cast(@skillId as varchar(20))+' '+@whereQuery+' )'

	EXEC sp_executesql @Query,N'@totalCount int out',@totalCount out;


	if @searchString = ''
	BEGIN
		if @firstname <> '' 
			SET @whereQuery += ' and first_name like ''%' + @firstname + '%'' '

		if @lastname <> '' 
			SET @whereQuery += ' and last_name like ''%' + @lastname + '%'' '

		if @userId <> '' 
			SET @whereQuery += ' and user_name like ''%' + @userId + '%'' '

		if  @email <> '' 
			SET @whereQuery += ' and email like ''%' + @email + '%'' '
		if @userStatus != -1
			SET @whereQuery += ' and Users.user_status = '+ cast(@userStatus as varchar(20))
	END
	ELSE
		SET @whereQuery += ' and ( first_name like ''%' + @searchString + '%'' 
			or last_name like ''%' + @searchString + '%'' 
			or user_name like ''%' + @searchString + '%'' 
			or email like ''%' + @searchString + '%'' ) '


SET @groupByQuery = ' group by UserId,FirstName,LastName,ProfilePic,Email,UserName,userFullName,userProfileLinks,userStatus,searchScore';

Create Table #tmpFilteredUsers
(
UserId int,
Skill_User_Role_Name NVARCHAR(400),
FirstName NVARCHAR(200),
LastName NVARCHAR(200),
ProfilePic NVARCHAR(1000),
Email NVARCHAR(300),  
UserName NVARCHAR(300),
userFullName NVARCHAR(500),
userProfileLinks NVARCHAR(MAX),
userStatus int,
searchScore int
)



SET @Query = 
N'
insert into #tmpFilteredUsers
select
Skill_Users_Mapping.User_Id as UserId,
ISNULL(STRING_AGG(Skill_User_Role_Name,'',''),''''),
Users.First_Name as FirstName,
Users.Last_Name as LastName,
Users.Profile_Pic as ProfilePic,
Users.Email as Email,
Users.User_Name as UserName,
CONCAT(ISNULL(Users.First_Name,''''),'' '',ISNULL(Users.Last_Name,'''')) as userFullName,
Users.User_Profile_Links as userProfileLinks,
Users.User_Status as userStatus,
0 as searchScore
from
Skill_Users_Mapping
inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
' + IIF(@udfFilters is not null and ISJSON(@udfFilters) = 1, ' inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id ','') + '
where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
+ ' group by Skill_Users_Mapping.User_Id,First_Name,Last_Name,Profile_Pic,Email,User_Name,User_Profile_Links,User_Status
 order by CONCAT(ISNULL(Users.First_Name,''''),'' '',ISNULL(Users.Last_Name,'''')) 
 OFFSET '+cast(@offset as varchar(20))+' ROWS 
 FETCH NEXT '+cast(@limit as varchar(20))+' ROWS ONLY'
	
	EXEC (@Query)

	SET @Query = 
	N'
	select
	@searchCount = COUNT(1)
	from
	(
	select
	Skill_Users_Mapping.User_Id
	from
	Skill_Users_Mapping
	inner join Users on Skill_Users_Mapping.User_Id = Users.User_Id
	' + IIF(@udfFilters is not null and ISJSON(@udfFilters) = 1, ' inner join #tblUserUDFs on #tblUserUDFs.UserId = Users.User_Id ','') + '
	where Skill_Id = '+cast(@skillId as varchar(20))+' '+@whereQuery
	+ ' group by Skill_Users_Mapping.User_Id,First_Name,Last_Name,Profile_Pic,Email,User_Name,User_Profile_Links,User_Status
	)a'

	EXECUTE sp_executesql @Query,N'@searchCount INT OUT',@searchCount OUT

	SET @Query =
	N'
	select 
	UserId,
	FirstName,
	LastName,
	ProfilePic,
	Email,
	UserName,
	userFullName,
	userProfileLinks,
	userStatus,
	searchScore,
	Skill_User_Role_Name as RoleName
	from 
	#tmpFilteredUsers
	'

	if @details = 0
	SET @Query = N'select UserId as userId,userFullName,ProfilePic,ISNULL(Skill_User_Role_Name,'''') as RoleName from #tmpFilteredUsers'
	
	
	EXEC (@Query)
	
END

GO
---- End of Script 17


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @ModuleAttributes AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT
DECLARE @displayProgramCategory BIT = 0

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 

declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX)
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B

DECLARE @TableColumns NVARCHAR(MAX);

SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> ''
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		Select p1.User_Id, ' + @ManagerColumnName + ',' + @ManagerColumnUserName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		JOIN
		(select * from
		(
			select 
			Users.User_Id,
			case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
			(
				select top 1 User_Name from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_User_Id
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @ManagerColumnUserName + ')
		) as PivotTable) as p2
		ON p1.User_Id = p2.User_Id
	'
	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = 'Module_Audiences'

IF(@moduleId is null and @moduleIds is null)
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0,' Users.User_Id as UserId, ','') + ' User_Name as ' + @aliasUserName + ', ' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' completedCount, notStartedCount, inProgressCount, ','') + ' 
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ', Email, case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', '
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' 
Module_Name as ' + @aliasModuleName + ', ' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  + IIF(@journeyId IS NULL,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'Started_on as '+ @aliasStartedOn + ', Completion_Due_Date as '+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ', ','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 ' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ', ','') 
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE Completion_Percentage END) as ','Completion_Percentage as ')  + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId,','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',CostPerLearner as '+ @aliasCostPerLearner +',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@isReport = 1 AND @ModuleAttributeColumns <> '', ',' + @ModuleAttributeColumns,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
' + IIF(@ManagerColumnUserName is not null, ',' + @ManagerColumnUserName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	STRING_AGG(CONVERT(NVARCHAR(max),First_Name) + '' '' + CONVERT(NVARCHAR(max),Last_Name),'','') as Instructors,
	STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Users.User_Id,
	Modules.Module_Id,
	case 
				when (Is_Complete = 1 and Completed_On is not null) then 
					''Completed''
				when (Is_Complete = 0 and (Completion_percentage > 0 or (Modules.Module_Type = 1 and Started_On is not null))) then 
					''In Progress''
				else
					''Not Started''
			end as [status],
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join Module_Audiences on Module_Audiences.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = Module_Audiences.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id';
DECLARE @statusCountQuery NVARCHAR(MAX) = @moduleDetailQuery + '
	 group by Modules.Module_id,Users.User_id,Module_Audiences.Is_Complete,Module_Audiences.Completed_On,Module_Audiences.Is_Complete,Modules.Module_Type,Started_On,Module_Audiences.Completion_Percentage'
DECLARE @countQuery NVARCHAR(MAX) = N'
		select 
			Module_id as moduleId,
			sum(
				case 
				when status = ''Completed'' then
					1
				else 0
				end
			) CompletedCount,
			sum(
				case 
				when status = ''In Progress'' then
					1
				else 0
				end
			) InProgressCount,
			sum(
				case 
				when status = ''Not Started'' then
					1
				else 0
				end
			) NotStartedCount
		from (' + @statusCountQuery + ') as allAudience group by Module_id
	'
if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@countQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','IOCLQA'))
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		' + @moduleAudienceFilter + '
		 order by Updated_On
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID 	
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
				' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
		' 
		OUTER APPLY
		(
			select
			COUNT
			(
				DISTINCT
				(
					case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
				)
			) as AssesmentCount,
			COUNT
			(
				DISTINCT
				(
					case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
				)
			) as PassCount,
			AVG(UserScorePercentage) as AverageScore
			' 
			+
				case when @fetchAssesmentResult = 1 then
				',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
					MAX(Result)
				else
					cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
				end'
				else
				',null'
				end
			 + ' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end
	
		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END

EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT User_Id from #tblFilteredModuleAndUserIdsWithDuplicates
	RETURN
END

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
ELSE 
'INNER join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1, 'LEFT JOIN #tblModuleAttributes on Module_Audiences.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@ManagerColumnName is not null or @ManagerColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
---- End of Script 18


IF NOT EXISTS (Select * from Constants_Email_Types where Email_Type_Id = 84)
BEGIN 
Insert Into Constants_Email_Types Values
(
84,
'Periodic {term_journey_1} remainders are ready to be sent out',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/JourneySummary.html',
'learnerName,emailDate',
'Your Pending Journey summary for {{emailDate}}',
'Hi {{learnerName}},<br/><br/>Learning Journeys are thoughtfully developed to help you improve your skills and knowledge.<br/><br/>Below is a snapshot of your pending journeys.  ',
'Please make sure you complete these courses in time. You will also earn points on the leaderboard as you do so.<br/><br/>Happy Learning!<br/><br/>Team Disprz',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"timerConfig":"* * * * *","journeysToInclude":[],"journeyEnrollmentType":[],"rolesToCc":[1],"toIncludeMandatoryModules":false,"managerTypesToCc":[],"toCopyManager":false,"category":"{term_journey_1}","categoryOrder":5,"canShow":false,"toIncludeModuleTypes":false,"toIncludeEnrollmentTypes":false,"moduleTypes":[],"enrollmentTypes":[],"specificJourneys":[],"selectedJourneys":[],"specificJourneyNames":[]}',
'{"Email_Type_Description":{"bh-ind":"Pengingat {term_journey_1} berkala siap dikirim","th":""}}'
)
End
GO

IF NOT EXISTS (Select * from Client_Email_Settings where Email_Type_Id = 84)
BEGIN
Insert into Client_Email_Settings(Email_Type_Id,Is_Enabled,Is_Customized,Template_File_Path,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image,Updated_On) 
Values
(
84,
1,
1,
null,
'Your Pending Journey summary for {{emailDate}}',
'Hi {{learnerName}},<br /><br />Learning Journeys are thoughtfully developed to help you improve your skills and knowledge.<br /><br />Below is a snapshot of your pending journeys.<br />',
'Please make sure you complete these courses in time. You will also earn points on the leaderboard as you do so.<br /><br />Happy Learning!<br /><br />Team Disprz',
'',
GETUTCDATE()
)
END
GO

Delete jus from Learner_Journeys LJ
Right Join Journey_User_Summary jus on jus.Journey_Id = LJ.Journey_Id
where LJ.Journey_Id is null
GO
Update Journey_Users 
Set Launched_Date = Updated_On
where Launched_Date is null
GO


---- End of Script 19


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0,
@searchText NVARCHAR(MAX) = null
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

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

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)
AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END


Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where  ma.User_Id = @userId
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn from
(
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn,
	  ROW_NUMBER() OVER (Partition by Incomp.Module_Id order by Incomp.Module_Id)rn
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  join Modules m on m.Module_ID = Incomp.Module_ID
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )
	 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
	)a where rn = 1

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;


--Programs FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT p.Program_Name,p.Program_Id,'programs',Count(Module_ID) 
FROM Skills as s
JOIN Programs p on s.Program_Id = p.Program_Id
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY p.Program_Name,p.Program_Id;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Program Ids
DECLARE @tblFilterProgramIds table(Program_Id int);
IF (@programs IS NOT NULL and LEN(@programs) > 0)
BEGIN
	insert into @tblFilterProgramIds SELECT Item FROM UTIL_SplitString(@programs,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@programs IS NOT NULL and LEN(@programs) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Program_Id IN (Select Program_Id from @tblFilterProgramIds));	

IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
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

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 20


/****** Object:  StoredProcedure [dbo].[GetUsersWithCertificates]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--Start

-- DIS-3940 Added unique number on 10/03/2020

CREATE OR ALTER   PROCEDURE [dbo].[GetUsersWithCertificates]
@offset INT=0,
@limit INT=0,	
@totalCount INT=0 OUTPUT,
@udfFilterCriteria NVARCHAR(MAX) = null,
@certificateTypes NVARCHAR(100)= null,
@issuedBy NVARCHAR(MAX)= null,
@issuedOn NVARCHAR(100)=null,
@validUntil NVARCHAR(1000)=null,
@searchText NVARCHAR(1000)=null,
@emailSearch NVARCHAR(1000)=null,
@userIdSearch NVARCHAR(1000)=null,
@firstNameSearch NVARCHAR(1000)=null,
@lastNameSearch NVARCHAR(1000)=null,
@uniqueIdSearch NVARCHAR(1000)=null,
@timeZoneOffset INT = 0,
@adminUserId INT

AS
BEGIN
	DECLARE @Query nvarchar(max);
	DECLARE @ColumnName AS NVARCHAR(MAX);
	DECLARE @limitAndOffsetString NVARCHAR(1000)='';
	DECLARE @whereClause NVARCHAR(MAX)=' where 1=1 ';
	DECLARE @issuedDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @issuedDatePeriods table(datePeriod INT);
	DECLARE @dateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDatePeriods table(datePeriod INT);
	declare @certCount INT=0;
	DECLARE @certificateIdsByFilter NVARCHAR(MAX)='';
	DECLARE @currentDateTime DATETIME;

	SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
	--Applicable Filters
	CREATE TABLE #applicableFilters
	(
	FilterSection varchar(1000),
	FilterName varchar(1000),
	FilterValueId int,
	FilterValueString varchar(1000),
	FilterCount int
	);

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
	SELECT 'certificateType',
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' WHEN uc.Certificate_Type=3 THEN 'Journey' ELSE 'External' END
	,uc.Certificate_Type,COUNT(*)
	FROM User_Certificates as uc GROUP BY uc.Certificate_Type;

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueString,FilterCount)
	SELECT DISTINCT 'issuedBy',
	uc.Issuing_Authority,
	uc.Issuing_Authority,
	COUNT(*)
	FROM User_Certificates as uc
	 GROUP BY uc.Issuing_Authority ;



	--Date Filters
	DECLARE @tmpCount INT=0;

	--Issued ON
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Yesterday','issuedOn',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','issuedOn',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 7 days','issuedOn',4,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 30 days','issuedOn',5,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 90 days','issuedOn',6,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 180 days','issuedOn',7,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 365 days','issuedOn',8,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days ago','issuedOn',9,@tmpCount);
		SET @tmpCount=0;
	END
	-- Issued on ends here
	--Valid Until

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','validUntil',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Tomorrow','validUntil',3,@tmpCount);
		SET @tmpCount=0;
	END
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 7 days','validUntil',10,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 30 days','validUntil',11,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 90 days','validUntil',12,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 180 days','validUntil',13,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 365 days','validUntil',14,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days','validUntil',15,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL; 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('No Expiry','validUntil',0,@tmpCount);
		SET @tmpCount=0;
	END
	--Valid until end

	--Applicable Filters End
	IF(@searchText IS NOT NULL AND LEN(@searchText)>0 )
	BEGIN
		DECLARE @searchStr nvarchar(max);
		SET @searchStr='%'+@searchText+'%';
		SET @searchStr = ''''+@searchStr+'''';
		SET @whereClause=@whereClause + ' AND (Users.User_Name LIKE '+(@searchStr)+' OR Users.First_Name LIKE '+@searchStr+' OR Users.Last_Name LIKE '+@searchStr+  ' OR Users.Email LIKE '+@searchStr+' ) ';
	END

	IF(@emailSearch IS NOT NULL AND LEN(@emailSearch)>0)
	BEGIN
		DECLARE @emailStr nvarchar(max);
		SET @emailStr='%'+@emailSearch+'%';
		SET @emailStr = ''''+@emailStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Email LIKE '+(@emailStr)+'';
	END

	IF(@userIdSearch IS NOT NULL AND LEN(@userIdSearch)>0)
	BEGIN
		DECLARE @userIdStr nvarchar(max);
		SET @userIdStr='%'+@userIdSearch+'%';
		SET @userIdStr = ''''+@userIdStr+'''';
		SET @whereClause=@whereClause + ' AND Users.User_Name LIKE '+(@userIdStr)+'';
	END

	IF(@firstNameSearch IS NOT NULL AND LEN(@firstNameSearch)>0)
	BEGIN
		DECLARE @firstNameStr nvarchar(max);
		SET @firstNameStr='%'+@firstNameSearch+'%';
		SET @firstNameStr = ''''+@firstNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.First_Name LIKE '+(@firstNameStr)+'';
	END

	IF(@lastNameSearch IS NOT NULL AND LEN(@lastNameSearch)>0)
	BEGIN
		DECLARE @lastNameStr nvarchar(max);
		SET @lastNameStr='%'+@lastNameSearch+'%';
		SET @lastNameStr = ''''+@lastNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Last_Name LIKE '+(@lastNameStr)+'';
	END

	IF(@uniqueIdSearch IS NOT NULL AND LEN(@uniqueIdSearch)>0)
	BEGIN
		DECLARE @uniqueIdStr nvarchar(max);
		SET @uniqueIdStr = ''''+@uniqueIdSearch+'''';
		SET @whereClause=@whereClause + ' AND ((uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+') OR (uc.Certificate_Type = 3 AND CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+'))';
	END
	

	CREATE TABLE #tblFilterUserIds(User_Id INT);
	SELECT @ColumnName= ISNULL(@ColumnName + ',','')
       + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + cast(Field_Id as varchar(10)) + ']' as columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	IF(@limit>0)
	BEGIN
		DECLARE @nextStatement nvarchar(10) ='';
		SET @limitAndOffsetString='OFFSET '+CAST(@offset as nvarchar)+ ' ROWS FETCH NEXT '+CAST(@limit as varchar)+' ROWS ONLY';
	END

	IF @udfFilterCriteria is not null
	BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value IN ( '''  + REPLACE(cast(fieldValue as nvarchar(1000)),',',''',''') +  '''' +  ') ' as filterQuery from OPENJSON(@udfFilterCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters


		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query



		EXEC(@Query)
		SET @whereClause=@whereClause+N' AND Users.User_Id  in ( select User_Id from #tblFilterUserIds) ';
						


	END

	IF(@certificateTypes IS NOT NULL AND LEN(@certificateTypes)>0)
	BEGIN
		SET @whereClause=@whereClause+N' AND uc.Certificate_Type in (' +@certificateTypes+ ')';
	END

	IF(@issuedBy IS NOT NULL AND LEN(@issuedBy)>0)
	BEGIN
		DECLARE @issuedByStr nvarchar(max);
		set @issuedByStr = ''''+replace(@issuedBy,',',''',''')+'''';
		SET @whereClause=@whereClause+N' AND uc.Issuing_Authority in (' + @issuedByStr +')';
	END
	IF(@issuedOn IS NOT NULL AND LEN(@issuedOn)>0)
	BEGIN
		insert into @issuedDatePeriods SELECT Item FROM UTIL_SplitString(@issuedOn,',');
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=1)) --YESTERDAY
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=4)) --LAST 7 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=5)) --LAST 30 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=6)) --LAST 90 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=7)) --LAST 180 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=8)) --LAST 365 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=9)) --Greater than 365 Days ago
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365;
	END

	IF(@validUntil IS NOT NULL AND LEN(@validUntil)>0)
	BEGIN
		insert into @validityDatePeriods SELECT Item FROM UTIL_SplitString(@validUntil,',');	
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0;		
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=3)) --Tomorrow
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=10)) --Next 7 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=11)) --Next 30 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=12)) --Next 90 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=13)) --Next 180 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=14)) --Next 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=15)) --Greater than 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=0)) --No Expiry
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL;
	END
	
	DECLARE @uniqueCertificates table(User_Certificate_ID INT);
	declare @tmp varchar(max);
	 
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) AND (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates INTERSECT
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	END
	ELSE
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates UNION
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	SET @tmp = '';
	SELECT @certCount=COUNT(DISTINCT User_Certificate_Id) from @uniqueCertificates;
	IF(@certCount>1)
	BEGIN
		select @tmp = @tmp + CAST( User_Certificate_Id AS VARCHAR) + ',' from @uniqueCertificates; 
		select @tmp=SUBSTRING(@tmp, 0, LEN(@tmp));
	END
	ELSE IF(@certCount=1)
		SELECT @tmp=CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	SET @certificateIdsByFilter=@certificateIdsByFilter+@tmp;
	
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) OR (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		IF(LEN(@certificateIdsByFilter)>0)
			SET @whereClause=@whereClause + ' AND uc.User_Certificate_ID in ('+@certificateIdsByFilter+')';
		ELSE
			SET @whereClause = ' where 1 > 1' -- No certificates exists in the given validity or issued within the days
	END

	

	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	SET @orderbyClause=N' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) ';

	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @restrictedAdminQuery VARCHAR(MAX)
	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

	IF(@allowedUserIdsForAdminAccessCount > 0)
	BEGIN 
	SET @whereClause = @whereClause + N' AND Users.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess('+ cast(@adminUserId as varchar(10)) +'))'
	END


	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name
	WHEN uc.Certificate_Type = 3 THEN lj.Journey_Name
	ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
	uc.Issuing_Authority as [issuingAuthority],
	uc.Certificate_Type as [certificateType],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Issued_On) as [issuedOn],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Valid_Until) as [validUntil],
	uc.User_Certificate_ID as [userCertificateId],
	uc.Certificate_Entity_Id as [certificateEntityId],
	uc.Certificate_Image_URL as [certificateImageUrl],
	uc.Updated_On as [updatedOn],
	uc.MetaData as [metaData],
	CASE WHEN uc.Certificate_Type = 1
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd''))
	WHEN uc.Certificate_Type = 3
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id 
	left outer join Learner_Journeys as lj on lj.Journey_Id=uc.Certificate_Entity_Id' + @whereClause + ' ';
	SET @Query = @QueryWithoutLimit +@orderbyClause + @limitAndOffsetString;
	SET @CountQuery=N'
	SELECT COUNT(1) FROM ( ' + @QueryWithoutLimit + ' ) actualQuery';
	Select * from #applicableFilters;	
	EXEC (@Query);
	CREATE TABLE #countTable (totalCount int);
	INSERT INTO #countTable
	EXEC (@CountQuery);
	SELECT @totalCount=totalCount from #countTable;
END

GO
---- End of Script 21


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]  
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0,
@searchText NVARCHAR(MAX) = null
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblDefaultSorted
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds
--DROP TABLE IF EXISTS #tblIncompleteModuleIds
--DROP TABLE IF EXISTS #tblIncompleteSPModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteLiveModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteMoocModuleDetails
--DROP TABLE IF EXISTS #tblIncompleteILTModuleDetails

create table #tblIncompleteModuleIds
(
	Module_Id int
)

create table #tblIncompleteSPModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_Metadata nvarchar(max),
	Module_Due_Date datetime
)

create table #tblIncompleteLiveModuleDetails
(
	Module_Id int,
	Module_Type int,
	Module_State int,
	Module_Metadata nvarchar(max)
)

create table #tblIncompleteMoocModuleDetails
(
	Module_Id int,
	Module_Type int
)

create table #tblIncompleteILTModuleDetails
(
	Module_Id int,
	Module_Type int
)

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

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

insert into #tblIncompleteModuleIds
select Module_Id from Module_Audiences where User_Id = @userId and Is_Complete = 0

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

insert into #tblIncompleteSPModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_Metadata,Module_Due_Date from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 1 and Module_State IN (2,4)

insert into #tblIncompleteLiveModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type,Module_State,Module_Metadata from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 2

insert into #tblIncompleteMoocModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 3

insert into #tblIncompleteILTModuleDetails
select #tblIncompleteModuleIds.Module_Id,Module_Type from #tblIncompleteModuleIds
inner join Modules on #tblIncompleteModuleIds.Module_Id = Modules.Module_Id
inner join #FilteredSkillIds on Modules.Skill_Id = #FilteredSkillIds.Skill_Id
where Module_Type = 4 and Module_State IN (2,4,3)

Insert Into #tblSPModules
 Select ma.Module_Id, 
    Incomp.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on
 AS lastAccessedOn,
 ma.Published_On as enrolledOn
 from #tblIncompleteSPModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
		 ISJSON(Incomp.Module_Metadata) = 0   
		 OR 
			(
			(Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' AND LEN(Incomp.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  Incomp.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(Incomp.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)
AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END


Insert Into #tblLiveModules  
Select ma.Module_Id,  
 Incomp.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (Incomp.Module_Metadata IS NOT NULL AND LEN(Incomp.Module_Metadata) > 0) AND  
  ISJSON(Incomp.Module_Metadata) > 0 AND   
  (JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn  
 from #tblIncompleteLiveModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id 
 join Modules m on m.Module_ID = ma.Module_ID
 where 
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 Incomp.Module_Metadata IS NULL OR Incomp.Module_Metadata = '' OR 
 ISJSON(Incomp.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(Incomp.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(Incomp.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((Incomp.Module_Metadata IS NOT NULL AND Incomp.Module_Metadata <> '' 
    AND LEN(Incomp.Module_Metadata) > 0)   
    AND ISJSON(Incomp.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(Incomp.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND Incomp.Module_State = 1 
    )  
   ))
   AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    Incomp.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn  
 from #tblIncompleteMoocModuleDetails as Incomp
 join Module_Audiences AS ma  on Incomp.Module_Id = ma.Module_Id
 join Modules m on m.Module_ID = ma.Module_ID
 where  ma.User_Id = @userId
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn from
(
Select cmu.Module_Id,  
     Incomp.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     ma.Updated_On as lastAccessedOn,  
     ma.Published_On as enrolledOn,
	  ROW_NUMBER() OVER (Partition by Incomp.Module_Id order by Incomp.Module_Id)rn
 from #tblIncompleteILTModuleDetails as Incomp
 join Classroom_Module_Users AS cmu  on Incomp.Module_Id = cmu.Module_id
     join Module_Audiences ma on cmu.Module_Id = ma.Module_ID AND cmu.User_Id = ma.User_Id   
  join Module_Batches mb on cmu.batch_id = mb.Batch_Id AND cmu.Module_Id = mb.Module_Id 
  join Modules m on m.Module_ID = Incomp.Module_ID
  where 
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(cmu.batchStatus != 3 AND cmu.batchStatus != 1) OR
		  (  
		   cmu.isSurveyAvailable = 1 AND 
		   cmu.isSurveyAttended = 0 AND  
		   cmu.Attendance_status = 'present'
		  ) 
		 ))
	 )
	 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
	)a where rn = 1

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME 
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME  
);  

INSERT INTO #allModulesToFilter
select * from #tblSPModules
union
select * from #tblLiveModules
union
select * from #tblILTModules
union
select * from #tblMoocModules

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection varchar(1000),
FilterName varchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;


--Programs FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT p.Program_Name,p.Program_Id,'programs',Count(Module_ID) 
FROM Skills as s
JOIN Programs p on s.Program_Id = p.Program_Id
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY p.Program_Name,p.Program_Id;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module types
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Program Ids
DECLARE @tblFilterProgramIds table(Program_Id int);
IF (@programs IS NOT NULL and LEN(@programs) > 0)
BEGIN
	insert into @tblFilterProgramIds SELECT Item FROM UTIL_SplitString(@programs,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@programs IS NOT NULL and LEN(@programs) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Program_Id IN (Select Program_Id from @tblFilterProgramIds));	

IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter); 
--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By dueDate,modulePriority ASC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn ASC ;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
 Select * from #tblAccessibleModules order by (SELECT NULL)  ASC   
END  
ELSE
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

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,  
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl  
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 22


/****** Object:  StoredProcedure [dbo].[GetUsersWithCertificates]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

--DIS-3538 Modified Procedure to consider timezoneoffset for valid and issued on
--Start

-- DIS-3940 Added unique number on 10/03/2020

CREATE OR ALTER   PROCEDURE [dbo].[GetUsersWithCertificates]
@offset INT=0,
@limit INT=0,	
@totalCount INT=0 OUTPUT,
@udfFilterCriteria NVARCHAR(MAX) = null,
@certificateTypes NVARCHAR(100)= null,
@issuedBy NVARCHAR(MAX)= null,
@issuedOn NVARCHAR(100)=null,
@validUntil NVARCHAR(1000)=null,
@searchText NVARCHAR(1000)=null,
@emailSearch NVARCHAR(1000)=null,
@userIdSearch NVARCHAR(1000)=null,
@firstNameSearch NVARCHAR(1000)=null,
@lastNameSearch NVARCHAR(1000)=null,
@uniqueIdSearch NVARCHAR(1000)=null,
@timeZoneOffset INT = 0,
@adminUserId INT

AS
BEGIN
	DECLARE @Query nvarchar(max);
	DECLARE @ColumnName AS NVARCHAR(MAX);
	DECLARE @limitAndOffsetString NVARCHAR(1000)='';
	DECLARE @whereClause NVARCHAR(MAX)=' where 1=1 ';
	DECLARE @issuedDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @issuedDatePeriods table(datePeriod INT);
	DECLARE @dateRangeCertificates table(User_Certificate_Id INT);
	DECLARE @validityDatePeriods table(datePeriod INT);
	declare @certCount INT=0;
	DECLARE @certificateIdsByFilter NVARCHAR(MAX)='';
	DECLARE @currentDateTime DATETIME;

	SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
	--Applicable Filters
	CREATE TABLE #applicableFilters
	(
	FilterSection varchar(1000),
	FilterName varchar(1000),
	FilterValueId int,
	FilterValueString varchar(1000),
	FilterCount int
	);

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
	SELECT 'certificateType',
	CASE WHEN uc.Certificate_Type=1 THEN 'Internal' WHEN uc.Certificate_Type=3 THEN 'Journey' ELSE 'External' END
	,uc.Certificate_Type,COUNT(*)
	FROM User_Certificates as uc GROUP BY uc.Certificate_Type;

	INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueString,FilterCount)
	SELECT DISTINCT 'issuedBy',
	uc.Issuing_Authority,
	uc.Issuing_Authority,
	COUNT(*)
	FROM User_Certificates as uc
	 GROUP BY uc.Issuing_Authority ;



	--Date Filters
	DECLARE @tmpCount INT=0;

	--Issued ON
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Yesterday','issuedOn',1,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','issuedOn',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 7 days','issuedOn',4,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 30 days','issuedOn',5,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 90 days','issuedOn',6,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 180 days','issuedOn',7,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Last 365 days','issuedOn',8,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days ago','issuedOn',9,@tmpCount);
		SET @tmpCount=0;
	END
	-- Issued on ends here
	--Valid Until

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Today','validUntil',2,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Tomorrow','validUntil',3,@tmpCount);
		SET @tmpCount=0;
	END
	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 7 days','validUntil',10,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 30 days','validUntil',11,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 90 days','validUntil',12,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 180 days','validUntil',13,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('Next 365 days','validUntil',14,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('> 365 days','validUntil',15,@tmpCount);
		SET @tmpCount=0;
	END

	SELECT @tmpCount=Count(*) from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL; 
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('No Expiry','validUntil',0,@tmpCount);
		SET @tmpCount=0;
	END
	--Valid until end

	--Applicable Filters End
	IF(@searchText IS NOT NULL AND LEN(@searchText)>0 )
	BEGIN
		DECLARE @searchStr nvarchar(max);
		SET @searchStr='%'+@searchText+'%';
		SET @searchStr = ''''+@searchStr+'''';
		SET @whereClause=@whereClause + ' AND (Users.User_Name LIKE '+(@searchStr)+' OR Users.First_Name LIKE '+@searchStr+' OR Users.Last_Name LIKE '+@searchStr+  ' OR Users.Email LIKE '+@searchStr+' ) ';
	END

	IF(@emailSearch IS NOT NULL AND LEN(@emailSearch)>0)
	BEGIN
		DECLARE @emailStr nvarchar(max);
		SET @emailStr='%'+@emailSearch+'%';
		SET @emailStr = ''''+@emailStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Email LIKE '+(@emailStr)+'';
	END

	IF(@userIdSearch IS NOT NULL AND LEN(@userIdSearch)>0)
	BEGIN
		DECLARE @userIdStr nvarchar(max);
		SET @userIdStr='%'+@userIdSearch+'%';
		SET @userIdStr = ''''+@userIdStr+'''';
		SET @whereClause=@whereClause + ' AND Users.User_Name LIKE '+(@userIdStr)+'';
	END

	IF(@firstNameSearch IS NOT NULL AND LEN(@firstNameSearch)>0)
	BEGIN
		DECLARE @firstNameStr nvarchar(max);
		SET @firstNameStr='%'+@firstNameSearch+'%';
		SET @firstNameStr = ''''+@firstNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.First_Name LIKE '+(@firstNameStr)+'';
	END

	IF(@lastNameSearch IS NOT NULL AND LEN(@lastNameSearch)>0)
	BEGIN
		DECLARE @lastNameStr nvarchar(max);
		SET @lastNameStr='%'+@lastNameSearch+'%';
		SET @lastNameStr = ''''+@lastNameStr+'''';
		SET @whereClause=@whereClause + ' AND Users.Last_Name LIKE '+(@lastNameStr)+'';
	END

	IF(@uniqueIdSearch IS NOT NULL AND LEN(@uniqueIdSearch)>0)
	BEGIN
		DECLARE @uniqueIdStr nvarchar(max);
		SET @uniqueIdStr = ''''+@uniqueIdSearch+'''';
		SET @whereClause=@whereClause + ' AND ((uc.Certificate_Type = 1 AND CONCAT_WS(''-'' ,uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+') OR (uc.Certificate_Type = 3 AND CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd'')) = '+(@uniqueIdStr)+'))';
	END
	

	CREATE TABLE #tblFilterUserIds(User_Id INT);
	SELECT @ColumnName= ISNULL(@ColumnName + ',','')
       + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + cast(Field_Id as varchar(10)) + ']' as columnName 
	FROM Organisation_Meta_Data_Definitions) AS columnNames

	IF(@limit>0)
	BEGIN
		DECLARE @nextStatement nvarchar(10) ='';
		SET @limitAndOffsetString='OFFSET '+CAST(@offset as nvarchar)+ ' ROWS FETCH NEXT '+CAST(@limit as varchar)+' ROWS ONLY';
	END

	IF @udfFilterCriteria is not null
	BEGIN
		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value IN ( '''  + REPLACE(cast(fieldValue as nvarchar(1000)),',',''',''') +  '''' +  ') ' as filterQuery from OPENJSON(@udfFilterCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters


		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query



		EXEC(@Query)
		SET @whereClause=@whereClause+N' AND Users.User_Id  in ( select User_Id from #tblFilterUserIds) ';
						


	END

	IF(@certificateTypes IS NOT NULL AND LEN(@certificateTypes)>0)
	BEGIN
		SET @whereClause=@whereClause+N' AND uc.Certificate_Type in (' +@certificateTypes+ ')';
	END

	IF(@issuedBy IS NOT NULL AND LEN(@issuedBy)>0)
	BEGIN
		DECLARE @issuedByStr nvarchar(max);
		set @issuedByStr = ''''+replace(@issuedBy,',',''',''')+'''';
		SET @whereClause=@whereClause+N' AND uc.Issuing_Authority in (' + @issuedByStr +')';
	END
	IF(@issuedOn IS NOT NULL AND LEN(@issuedOn)>0)
	BEGIN
		insert into @issuedDatePeriods SELECT Item FROM UTIL_SplitString(@issuedOn,',');
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=1)) --YESTERDAY
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=1;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)=0;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=4)) --LAST 7 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=7;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=5)) --LAST 30 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=30;		
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=6)) --LAST 90 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=90;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=7)) --LAST 180 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=180;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=8)) --LAST 365 Days
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)<=365;
	IF(EXISTS(SELECT datePeriod from @issuedDatePeriods WHERE datePeriod=9)) --Greater than 365 Days ago
		INSERT INTO @issuedDateRangeCertificates select User_Certificate_ID from User_Certificates  WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,Issued_On),@currentDateTime)>365;
	END

	IF(@validUntil IS NOT NULL AND LEN(@validUntil)>0)
	BEGIN
		insert into @validityDatePeriods SELECT Item FROM UTIL_SplitString(@validUntil,',');	
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=2)) --Today
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=0;		
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=3)) --Tomorrow
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))=1;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=10)) --Next 7 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=7;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=11)) --Next 30 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=30;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=12)) --Next 90 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=90;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=13)) --Next 180 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=180;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=14)) --Next 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))<=365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=15)) --Greater than 365 days
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,Valid_Until))>365;
	IF(EXISTS(SELECT * from @validityDatePeriods WHERE datePeriod=0)) --No Expiry
		INSERT INTO @validityDateRangeCertificates SELECT User_Certificate_ID from User_Certificates WHERE DATEADD(MINUTE,@timeZoneOffset,Valid_Until) IS NULL;
	END
	
	DECLARE @uniqueCertificates table(User_Certificate_ID INT);
	declare @tmp varchar(max);
	 
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) AND (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates INTERSECT
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	END
	ELSE
		INSERT INTO @uniqueCertificates
		SELECT DISTINCT User_Certificate_ID from @issuedDateRangeCertificates UNION
		SELECT DISTINCT User_Certificate_ID from @validityDateRangeCertificates;
	SET @tmp = '';
	SELECT @certCount=COUNT(DISTINCT User_Certificate_Id) from @uniqueCertificates;
	IF(@certCount>1)
	BEGIN
		select @tmp = @tmp + CAST( User_Certificate_Id AS VARCHAR) + ',' from @uniqueCertificates; 
		select @tmp=SUBSTRING(@tmp, 0, LEN(@tmp));
	END
	ELSE IF(@certCount=1)
		SELECT @tmp=CAST(User_Certificate_Id AS VARCHAR) from @uniqueCertificates;
	SET @certificateIdsByFilter=@certificateIdsByFilter+@tmp;
	
	IF((@validUntil IS NOT NULL AND LEN(@validUntil)> 0) OR (@issuedOn IS NOT NULL AND LEN(@issuedOn) > 0))
	BEGIN
		IF(LEN(@certificateIdsByFilter)>0)
			SET @whereClause=@whereClause + ' AND uc.User_Certificate_ID in ('+@certificateIdsByFilter+')';
		ELSE
			SET @whereClause = ' where 1 > 1' -- No certificates exists in the given validity or issued within the days
	END

	

	DECLARE @QueryWithoutLimit NVARCHAR(MAX);
	DECLARE @CountQuery NVARCHAR(MAX);
	DECLARE @orderbyClause NVARCHAR(MAX);
	SET @orderbyClause=N' order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) ';

	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @restrictedAdminQuery VARCHAR(MAX)
	SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

	IF(@allowedUserIdsForAdminAccessCount > 0)
	BEGIN 
	SET @whereClause = @whereClause + N' AND Users.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess('+ cast(@adminUserId as varchar(10)) +'))'
	END


	SET @QueryWithoutLimit=N'
	SELECT
	Users.User_Id as [userId],
	(ISNULL(Users.First_Name,'''') + '' '' + ISNULL(Users.Last_Name,'''')) as [userFullName],
	Users.User_Name as [userName],
	Users.User_Status as [userStatus],
	Users.Email as [email],
	CASE WHEN uc.Certificate_Type=1 THEN m.Module_Name
	WHEN uc.Certificate_Type = 3 THEN lj.Journey_Name
	ELSE uc.Course_Accreditation_Name END as [courseAccreditationName],
	uc.Issuing_Authority as [issuingAuthority],
	uc.Certificate_Type as [certificateType],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Issued_On) as [issuedOn],
	DATEADD(MINUTE,'+CAST(@timeZoneOffset as varchar)+',uc.Valid_Until) as [validUntil],
	uc.User_Certificate_ID as [userCertificateId],
	uc.Certificate_Entity_Id as [certificateEntityId],
	uc.Certificate_Image_URL as [certificateImageUrl],
	uc.Updated_On as [updatedOn],
	uc.MetaData as [metaData],
	CASE WHEN uc.Certificate_Type = 1
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(mad.Completed_On,''yyyy-MM-dd''))
	WHEN uc.Certificate_Type = 3
	THEN
	CONCAT_WS(''-'',uc.User_Id, uc.Certificate_Entity_Id , FORMAT(uc.Issued_On,''yyyy-MM-dd''))
	ELSE
	NULL
	END as uniqueId,
	uc.Certificate_PDF_URL as [certificatePdfUrl],
	' + @ColumnName + '
	from Users
	left outer join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	inner join User_Certificates as uc on Users.User_Id = uc.User_Id
	LEFT OUTER join Module_Audiences as mad on uc.Certificate_Entity_Id = mad.Module_id  AND uc.User_Id = mad.User_Id
	left outer join Modules as m on m.Module_Id=uc.Certificate_Entity_Id 
	left outer join Learner_Journeys as lj on lj.Journey_Id=uc.Certificate_Entity_Id' + @whereClause + ' ';
	SET @Query = @QueryWithoutLimit +@orderbyClause + @limitAndOffsetString;
	SET @CountQuery=N'
	SELECT COUNT(1) FROM ( ' + @QueryWithoutLimit + ' ) actualQuery';
	Select * from #applicableFilters;	
	EXEC (@Query);
	CREATE TABLE #countTable (totalCount int);
	INSERT INTO #countTable
	EXEC (@CountQuery);
	SELECT @totalCount=totalCount from #countTable;
END

GO
---- End of Script 23

---- Abinaya Script 24

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)      
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
    IF @isK12 = 1      
    BEGIN      
      -- check if user has created courses and transfer ownership      
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      -- check if user has created batches and transfer ownership      
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)      
      
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;      
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;      
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;      
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
    ELSE      
    BEGIN      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;      
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;      
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));      
      
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;      
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
    END      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;      
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);     

	EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 	
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 --- Evaluations Delete Start  
  
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.  
 --- We will delete the response and audience records.  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId; 
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;  
 DELETE Evaluation_Responses from  
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);    

 --Deleting Evaluation Type 2 (360 degree)
 DELETE Evaluation_Audiences_Import from  
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)  

 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;     
 DELETE Evaluation_Audiences from  
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id  
 where Evaluation_Type = 2 and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  

  
	--- Evaluations Delete End    
  
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

  
 COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

  
GO

---- End of Script 24



CREATE OR ALTER  PROCEDURE [dbo].[InsertToDeletedTable]
	 @tableName NVARCHAR(200),
	 @whereCondition NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION
		
		DECLARE @columns NVARCHAR(MAX)
		DECLARE @query NVARCHAR(MAX)

		SET @columns = STUFF((SELECT  ',' + CONCAT(@tableName,'.',Name)
							FROM syscolumns
							WHERE Id = OBJECT_ID(@tableName) AND Name != 'Global_Row_Id' AND Name != 'Updated_On' and iscomputed <> 1
						FOR XML PATH('')), 1, 1, '')
		
		IF NOT @tableName like 'Evaluation%'
		BEGIN
			--For archived table we are not managing separate deleted table
			IF @tableName = 'User_Sessions_Archived'
			BEGIN
				SET @query = 'INSERT INTO User_Sessions_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'
			END
			ELSE
			BEGIN
				SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'
			END
		END
		ELSE
		BEGIN
			-- For Evaluation we have to insert in delete tables based on Evaluation type
			SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() 
			FROM ' + @tableName + 
			' inner join Evaluations on ' + @tableName + '.Evaluation_Id = Evaluations.Evaluation_Id ' 
			+ @whereCondition + ' and Evaluation_Type = 1;'
		END



		EXEC(@query)

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO

---- End of Script 25


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsByUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,1,@searchText,null

IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions_View.User_Id) from Users
		inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select
			distinct Users.User_Id as userId,
			User_Name as UserName,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
			from
			Users
			inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
			inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select
			distinct Users.User_Id,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			' + @UdfSummaryColumnName + '
			from
			Users
			inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
			inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
			left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select User_Id from
	(
		select
		User_Sessions_View.User_Id,'
		+ IIF(@orderBy = 'TimeSpent','SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)) as TimeSpent','') +
		+ IIF(@orderBy = 'Webcount','COUNT(case when LOWER(Browser_Details) not like ''%disprzapp%'' then 1 else null end) as Webcount','') +
		+ IIF(@orderBy = 'Appcount','COUNT(case when LOWER(Browser_Details) like ''%disprzapp%'' then 1 else null end) as Appcount','') + '
		from
		User_Sessions_View
		inner join Users on User_Sessions_View.User_Id = Users.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
		group by User_Sessions_View.User_Id
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select
	User_Sessions_View.User_Id
	from
	User_Sessions_View
	inner join Users on User_Sessions_View.User_Id = Users.User_Id
	inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
	where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Login_Time <= ''' + cast(@endTime as varchar(100)) + '''
	group by User_Sessions_View.User_Id
	ORDER BY MAX(Login_Time) '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions_View.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
null
from
User_Sessions_View
inner join #tblUserIds on User_Sessions_View.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_View.User_Id


update #tblUserSessionDetails set LastLoginTime =
(
	select MAX(Login_Time) from User_Sessions_View where User_Id = #tblUserSessionDetails.User_Id
)


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')  


EXEC(@Query)

END

GO


---- End of Script 26


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsOfAllUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSessionDetails
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblTempSessionsTable

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblTempSessionsTable
(
	userId INT,
	UserName NVARCHAR(200),
	UserFullName NVARCHAR(500),
	Login_Time DATETIME,
	UserStatus NVARCHAR(100)
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
	SELECT User_Id FROM dbo.GetAllAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(user_Id) FROM #tblFilteredUserIds);

IF(@allowedUserCount = 0)
BEGIN
insert into #tblFilteredUserIds
  SELECT DISTINCT User_ID from User_Sessions_View where Login_Time >= @startTime and Login_Time <= @endTime
  UNION ALL
  SELECT DISTINCT User_ID from User_Sessions_DELETED where Login_Time >= @startTime and Login_Time <= @endTime
END


IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions_View.User_Id) from Users
		inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
		inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	) 
	+ 
	(
		select COUNT(DISTINCT User_Sessions_DELETED.User_Id) from Users_DELETED
		inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
		inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Login_Time <= @endTime
	)
END

INSERT INTO #tblTempSessionsTable
select
distinct Users.User_Id as userId,
User_Name as UserName,
CONCAT(First_Name,' ',Last_Name) as UserFullName,
User_Sessions_View.Login_Time,
case when User_Status = 1 then 'Active' when User_Status = 2 then 'Inactive' when User_Status = 3 then 'Locked' else 'Active' end as UserStatus
from
Users
inner join User_Sessions_View on Users.User_Id = User_Sessions_View.User_Id
inner join #tblFilteredUserIds on User_Sessions_View.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= ''+ cast(@startTime as varchar(100)) + '' and Login_Time <= '' + cast(@endTime as varchar(100)) + ''

UNION ALL

select
distinct Users_DELETED.User_Id as userId,
User_Name as UserName,
CONCAT(First_Name,' ',Last_Name) as UserFullName,
User_Sessions_DELETED.Login_Time,
case when User_Status = 1 then 'Active' when User_Status = 2 then 'Inactive' when User_Status = 3 then 'Locked' else 'Active' end as UserStatus
from
Users_DELETED
inner join User_Sessions_DELETED on Users_DELETED.User_Id = User_Sessions_DELETED.User_Id
inner join #tblFilteredUserIds on User_Sessions_DELETED.User_Id = #tblFilteredUserIds.User_Id
where Login_Time >= ''+ cast(@startTime as varchar(100)) + '' and Login_Time <= '' + cast(@endTime as varchar(100)) + ''

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select * from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select * from #tblTempSessionsTable
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select userId from
	(
		select * from #tblTempSessionsTable
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select userId from #tblTempSessionsTable
	ORDER BY Login_Time '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
	UNION ALL
	select Users_DELETED.User_Id from Users_DELETED
	inner join #tblFilteredUserIds on Users_DELETED.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions_View.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_View
inner join #tblUserIds on User_Sessions_View.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_View.User_Id

UNION ALL

select
User_Sessions_DELETED.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
MAX(Login_Time) as LastLoginTime
from
User_Sessions_DELETED
inner join Users_DELETED on User_Sessions_DELETED.User_Id = Users_DELETED.User_Id
inner join #tblUserIds on User_Sessions_DELETED.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Login_Time <= @endTime
group by User_Sessions_DELETED.User_Id


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id ' +
' UNION ALL 
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users_DELETED.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
''Deleted'' as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users_DELETED
inner join #tblUserSessionDetails on Users_DELETED.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users_DELETED.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')


EXEC(@Query)

END

GO


---- End of Script 27
