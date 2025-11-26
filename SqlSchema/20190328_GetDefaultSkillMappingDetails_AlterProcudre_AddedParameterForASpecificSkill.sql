ALTER PROCEDURE [dbo].[GetDefaultSkillMappingDetails]
	@skillId INT = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblMappingIds') IS NOT NULL
--    DROP TABLE #tblMappingIds

--IF OBJECT_ID('tempdb..#tblFieldIds') IS NOT NULL
--    DROP TABLE #tblFieldIds

--IF OBJECT_ID('tempdb..#tblEligibleUserIdsForMappingIds') IS NOT NULL
--    DROP TABLE #tblEligibleUserIdsForMappingIds


CREATE TABLE #tblMappingIds (Id INT identity(1,1),Mapping_Id INT NOT NULL)  
CREATE TABLE #tblFieldIds (Id INT identity(1,1),Field_Id INT NOT NULL)  
CREATE TABLE #tblEligibleUserIdsForMappingIds (Mapping_Id INT,User_Id INT)  
DECLARE @query NVARCHAR(MAX) = ''  
DECLARE @fieldIdCount INT  
DECLARE @mappingIdCount INT  
DECLARE @fieldLoopCounter INT = 1  
DECLARE @mappingLoopCounter INT = 1  
DECLARE @fieldId INT  
DECLARE @userCount INT  
DECLARE @mappingId INT  
  
INSERT INTO #tblMappingIds select Mapping_Id from User_Defined_Fields_Skills_Mapping   
SET @mappingIdCount = (SELECT COUNT(Id) from #tblMappingIds)  
  
WHILE(@mappingLoopCounter <= @mappingIdCount)  
BEGIN   
  SET @mappingId = (SELECT Mapping_Id from #tblMappingIds WHERE Id = @mappingLoopCounter)  
  INSERT INTO #tblFieldIds select distinct Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id=@mappingId  
  SET @fieldIdCount = (SELECT COUNT(Id) from #tblFieldIds)  
  SET @query = ''  
  WHILE(@fieldLoopCounter <= @fieldIdCount)  
  BEGIN  
   SET @fieldId = (SELECT Field_Id from #tblFieldIds WHERE Id = @fieldLoopCounter)  
   IF @query != ''  
   BEGIN  
    SET @query = @query + ' INTERSECT '  
   END  
   SET @query = @query + 'select distinct User_Id from User_Meta_Data where Field_Id = ' + cast(@fieldId as varchar(20)) + ' and Field_Value in (' +   
    STUFF((SELECT ',''' + cast(List_Item_Id as varchar(20)) + ''''  
     FROM UDFS_Mapping_Field_Value_Associations  
     WHERE Field_Id = @fieldId and Mapping_Id = @mappingId  
     FOR XML PATH('')  
     ), 1, 1, '')  
     + ') '  
   SET @fieldLoopCounter = @fieldLoopCounter + 1        
  END  
  
  IF @query != ''  
  BEGIN  
   SET @query = '
       INSERT INTO #tblEligibleUserIdsForMappingIds select @mappingId,User_Id from  
      (' + @query  
      + ')a   
      '  
  END  
  --INSERT INTO #tblEligibleUserIdsForMappingIds EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
   EXEC sp_executesql @query, N'@mappingId INT',@mappingId = @mappingId  
  
SET @mappingLoopCounter = @mappingLoopCounter + 1  
END  


  
select   
Mapping_Id as mappingId,  
(  
  select count(distinct User_Id)  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id = udfSkillsMapping.Mapping_Id  
) as userCount,  
(  
  select   
  Target_Competency_Level as competencyLevel,  
  Is_Mandatory as isMandatory,  
  Skills.Skill_Id as skillId,  
  skill_Name as name,  
  skill_Description as description,  
  Skill_Image_Url as imageUrl,  
  Programs.Program_Id as programId,  
  Program_Name as programName,  
  Program_Description as programDescription,  
  (  
  select count(distinct User_Id) from Skill_Users_Mapping where Skill_Id = Skills.Skill_Id and User_Context_Id  = 2  
  and User_Id in   
  (  
  select User_Id  
  from  #tblEligibleUserIdsForMappingIds  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id   
  )  
  ) as userCount  
  from UDFS_Mapping_Skill_Associations  
  inner join Skills on UDFS_Mapping_Skill_Associations.Skill_Id = Skills.Skill_Id  
  inner join Programs on Skills.Program_Id = Programs.Program_Id  
  where Mapping_Id =  udfSkillsMapping.Mapping_Id 
  FOR JSON PATH   
) as defaultSkillsJson,  
(  
  select   
  Field_Id as fieldId,  
  Field_Name as fieldName,  
  Field_Type as fieldType,  
  null as fieldValue,  
  null as fieldCondition,  
  Is_Mandatory as isMandatory,  
  JSON_QUERY('[' +    
   STUFF((SELECT ',' + cast(List_Item_Id as varchar(20))  
   FROM UDFS_Mapping_Field_Value_Associations  
   WHERE Mapping_Id = udfSkillsMapping.Mapping_Id   
   FOR XML PATH('')  
   ), 1, 1, '')  
  + ']') as [values],  
  (  
  select   
  List_Item_Id as listItemId,  
  List_Item_Value as listItemValue,  
  List_Item_Condition as listItemCondition,  
  cast(0 as bit) as isAssignedToUsers  
  from User_Defined_Fields_List_Master where Field_Id = orgMetaDataDefinitions.Field_Id  
  FOR JSON PATH   
  ) as allowedValues  
  from Organisation_Meta_Data_Definitions orgMetaDataDefinitions  
  where Field_Id in (select Field_Id from UDFS_Mapping_Field_Value_Associations where Mapping_Id = udfSkillsMapping.Mapping_Id )  
  ORDER BY Field_Name  
  FOR JSON PATH ,INCLUDE_NULL_VALUES      
) as qualifyingFieldsJson  
from User_Defined_Fields_Skills_Mapping udfSkillsMapping  
where 
(
	(
		@skillId is null 
		or  
		Mapping_Id in
		(
			select Mapping_Id from UDFS_Mapping_Skill_Associations where Skill_Id = @skillId
		)
	)
)

END

GO