/****** Object:  StoredProcedure [dbo].[GetAssignmentParticipantResponses]    Script Date: 28-08-2019 11:07:16 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
	@assignmentId INT
AS
BEGIN

DECLARE @QuestionColumnName AS NVARCHAR(MAX)
DECLARE @UdfColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)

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
'[' + cast(Question_Id as varchar(128))  + ']'
+ ' AS '
+ '[' + 
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128
then
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]' 
else 
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'
end
as QuestionText from 
Question_Collection 
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1
group by Question_Context_Id,Question_Id
) AS columnNames



SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = 
N'
select 
[User Name],
[User Id],
[User Email],
' + @QuestionSelectColumnName + ',
' + @UdfColumnName + '
from
(
	select 
	(First_Name + '' '' + Last_Name) as [User Name],
	Users.User_Name as [User Id],
	Email as [User Email],
	cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,
	(
		select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')
		from 
		OPENJSON(User_Response, ''$.blocks'')
	)
	AS UserResponseText,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Question_Collection 
	inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
	inner join Users on Question_User_Responses.User_Id = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 and ISJSON(User_Response) = 1
	and Question_User_Responses.User_Id in
	(
		select User_Id from Module_Audiences where Module_Id in
		(
		select Module_Id from Module_Activities_Mapping  where Activity_Id = ' + cast(@assignmentId as varchar(20)) + ' 
		)
	)
	and exists
	(
		select Participant_User_Id from Assignment_Participants
		where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + ' 
		and Participant_User_Id = Question_User_Responses.User_Id
		and Participant_Status = 2
	)
) as sourcetable
PIVOT 
(
	MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')
) as PivotTable
PIVOT 
(
	MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')
) as PivotTable1
'

EXEC(@Query)

END
GO


