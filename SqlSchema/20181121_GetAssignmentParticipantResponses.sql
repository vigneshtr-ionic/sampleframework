CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantResponses]
	@assignmentId INT
AS
BEGIN

DECLARE @QuestionColumnName AS NVARCHAR(MAX)
DECLARE @UdfColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)

SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','') 
       + QUOTENAME(QuestionText)
FROM (select JSON_VALUE(Question_Definition,'$.blocks[0].text') AS QuestionText from Question_Collection where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1) AS columnNames


SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = 
N'
select * from
(
select 
(First_Name + '' '' + Last_Name) as [User Name],
Users.User_Id as [User Id],
Email as [User Email],
JSON_VALUE(Question_Definition,''$.blocks[0].text'') AS QuestionText,
JSON_VALUE(User_Response,''$.blocks[0].text'') AS UserResponseText,
Organisation_Meta_Data_Definitions.Field_Name as fieldName,
case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
from Question_Collection 
inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id
inner join Users on Question_User_Responses.User_Id = Users.User_Id
left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1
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


