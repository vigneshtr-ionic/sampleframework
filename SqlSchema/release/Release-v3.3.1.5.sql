

CREATE OR ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
 @assignmentId INT,  
 @adminUserId INT  
AS  
BEGIN  
  
--DROP TABLE IF EXISTS #tblUserIds  
  
DECLARE @QuestionColumnName AS NVARCHAR(MAX)  
DECLARE @UdfColumnName AS NVARCHAR(MAX)  
DECLARE @UdfSelectColumnName AS NVARCHAR(MAX)  
DECLARE @Query AS NVARCHAR(MAX)  
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)  
DECLARE @totalGrading DECIMAL(18,2)   
DECLARE @allowGrading BIT  
DECLARE @hasMultipleEvaluators BIT  
DECLARE @GradedAssessmentRecords AS NVARCHAR(MAX)  
DECLARE @NonGradedAssessmentRecords AS NVARCHAR(MAX)  
  
SET @allowGrading =   
(  
 select cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) from Assignments   
 where   
 Assignment_Id = @assignmentId and  
 Grading_Settings is not null and  
 Grading_Settings <> '' and  
 ISJSON(Grading_Settings) > 0  
)  
  
IF @allowGrading = 1  
BEGIN  
 DECLARE @evaluatorsCount INT  
 DECLARE @activityMetaInformation NVARCHAR(MAX) = (select Activity_Meta_Information from Activities where Activity_Id = @assignmentId)  
 IF @activityMetaInformation is not null and @activityMetaInformation <> '' and ISJSON(@activityMetaInformation) > 0  
 BEGIN  
  SET @evaluatorsCount =  
  (  
   select  
   COUNT(1)  
   from  
   OPENJSON(@activityMetaInformation,'$.evaluators')  
  )  
  IF @evaluatorsCount > 0  
  BEGIN  
   SET @hasMultipleEvaluators = 1  
  END  
 END  
END  
  
DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping  
      WHERE Activity_ID = @assignmentId);  
  
CREATE TABLE #tblUserIds ( UserId INT )    
  
INSERT INTO #tblUserIds    
SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId  
and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))    
    
IF NOT EXISTS (SELECT 1 FROM #tblUserIds)    
BEGIN    
 INSERT INTO #tblUserIds    
 SELECT User_Id FROM Module_Audiences    
 WHERE Module_Id = @moduleId;  
END  
  
SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','')   
       + '[' + QuestionText + ']'  
FROM   
(  
select  cast(Question_Id as varchar(128))  as QuestionText from   
Question_Collection   
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
  
) AS columnNames  
  
SELECT @QuestionSelectColumnName= ISNULL(@QuestionSelectColumnName + ',','')   
        + QuestionText   
FROM   
(  
select    
'MAX([' + cast(Question_Id as varchar(128))  + '])'  
+ ' AS '  
+ '[' +   
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128  
then  
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]'   
else   
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'  
end  
as QuestionText from   
Question_Collection   
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions  
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
group by Question_Context_Id,Question_Id  
) AS columnNames  
  
  
SELECT @UdfSelectColumnName= ISNULL(@UdfSelectColumnName + ',','')   
       + CONCAT('MAX(',QUOTENAME(Field_Name),')',' as ',QUOTENAME(Field_Name))  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','')   
       + QUOTENAME(Field_Name)  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF @allowGrading =  1  
BEGIN  
 SET @totalGrading =   
 (  
  select SUM(cast(maxPoint as DECIMAL(18,2))) from Assignments   
  CROSS APPLY  
  OPENJSON(Grading_Settings,'$.grades')  
  WITH  
  (  
   maxPoint VARCHAR(10) '$.maxPoint'  
  )  
  where   
  Grading_Settings is not null and  
  Grading_Settings <> '' and  
  ISJSON(Grading_Settings) > 0 and  
  ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId  
 )  
END  

-- For Submitted and Graded Assessment
SET @GradedAssessmentRecords = N'
select   
 Question_Collection.Question_Id,  
 Users.Display_Name as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 (  
  select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
  from   
  OPENJSON(User_Response, ''$.blocks'')  
 )  
 AS UserResponseText,  
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade'  
   +  
    IIF  
    (  
     @hasMultipleEvaluators = 1,  
     '  
     ,(  
      case when  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	    AND JSON_VALUE(User_Response_MetaData,''$.gradedByUserId'') = ' + cast(@adminUserId as varchar(10)) + '   
      then  
       JSON_VALUE(User_Response_MetaData,''$.grade'')  
      else  
	  Case When  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	  then
       (  
        select  
        grade  
        from  
        OPENJSON (User_Response_MetaData,''$.additionalEvaluations'')  
        WITH  
        (  
         grade DECIMAL(18,2) ''$.grade'',  
         gradedByUserId INT ''$.gradedByUserId''  
        )  
        where gradedByUserId = ' + cast(@adminUserId as varchar(10)) + '  
       )  
	   else
	   null
      end  
	end
     ) as myGrade'  
    ,'')  
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' 
 and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 
 and ISJSON(User_Response) = 1  
 '+ IIF(@allowGrading = 1,' AND ISJSON(User_Response_MetaData) = 1','')  +' and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status = 2  
 )';

-- For Submitted and Not Graded Assessment
SET @NonGradedAssessmentRecords = N'select   
 Question_Collection.Question_Id,  
 Users.Display_Name as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 (  
  select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
  from   
  OPENJSON(User_Response, ''$.blocks'')  
 )  
 AS UserResponseText,  
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade'  
   +  
    IIF  
    (  
     @hasMultipleEvaluators = 1,  
     '  
     , null as myGrade'  
    ,'')  
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' 
 and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 
 and ISJSON(User_Response) = 1  
 AND ISJSON(User_Response_MetaData) = 0 and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status = 2  
 )';
  
SET @Query =   
N'  
select   
[User Name],  
[User Id],  
[User Status],  
[User Email],  
' + IIF(@allowGrading = 1, 'CAST(ROUND(SUM(averageGrade),2) as DECIMAL(18,2)) as [' + IIF(@hasMultipleEvaluators = 1,'Average Score','Score') + ' (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + IIF(@allowGrading = 1 and @hasMultipleEvaluators = 1, 'CAST(ROUND(SUM(myGrade),2) as DECIMAL(18,2)) as [My Score (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + @QuestionSelectColumnName + ',  
' + @UdfSelectColumnName + '  
from  
(  
 '+ @GradedAssessmentRecords+' UNION '+ @NonGradedAssessmentRecords + '
 ) as sourcetable  
PIVOT   
(  
 MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')  
) as PivotTable  
PIVOT   
(  
 MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')  
) as PivotTable1  
group by  
[User Name],  
[User Id],  
[User Status],  
[User Email]  
'  
  
EXEC(@Query)  
  
END  
GO 
  


---- End of Script 1

IF NOT EXISTS(SELECT TOP 1 * FROM Constants_Email_Types WHERE Email_Type_Id = 95)
BEGIN
	INSERT [dbo].[Constants_Email_Types] ([Email_Type_Id], [Email_Type_Description], [Template_File_Path], [Email_Placeholders], [Email_Subject], [Email_Header_Text], [Email_Footer_Text], [Email_Footer_Image], [Configuration_MetaData], [Locale_Settings]) VALUES (95, N'Added to an ILT Session', N'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/EmailTemplates/clientTemplates/IltSessionInvite.html', N'classroomModuleName,joinLink', N'You have been added to a session', N'Dear All,<br /><br />You have been invited to the following training session - <b>{{classroomModuleName}}</b>.<br /><br />Request you to accept the invite & connect 5 mins prior to the scheduled time.<br /><br />Kindly click on the below link to connect to the training session.<br /><br /> <br /><br />{{#if joinLink}}Link - {{joinLink}}<br /><br />{{/if}}<b>This is a mandatory Training.</b>', N'<br/><br/>Happy Learning!', N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/Disprz-logo.png', N'{"category":"{term_classroom_module_1}","categoryOrder":3}', N'{"Email_Type_Description":{"bh-ind":"Dia telah ditambahkan sebagai peserta di {term_classroom_module_1}","th":""}}')
END
GO

IF NOT EXISTS(SELECT TOP 1 * FROM Client_Email_Settings WHERE Email_Type_Id = 95)
BEGIN
	INSERT INTO Client_Email_Settings (Email_Type_Id,Is_Enabled,Email_Subject,Email_Header_Text,Email_Footer_Text,Email_Footer_Image) values (95,1,'','','','')
END
GO


---- End of Script 2