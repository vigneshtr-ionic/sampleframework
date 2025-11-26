/****** Object:  View [dbo].[Modules_View]    Script Date: 16-05-2019 21:27:30 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER VIEW [dbo].[Modules_View] AS      

SELECT
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  M.Module_Name,    
  Module_Description,    
  MT.Type_Name Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		U.UDF_Associations
	END
  ELSE
	U.UDF_Associations
  END AS UDF_Associations,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		MF.UDF_Fields_With_Restriction
	END
  ELSE MF.UDF_Fields_With_Restriction
  END AS UDF_Fields_With_Restriction,
  MTAG.Module_Tags,
  LOWER(MTAG.Primary_Module_Tags) Primary_Module_Tags,
  LOWER(MTAG.Secondary_Module_Tags) Secondary_Module_Tags,
  CASE
  WHEN ( M.Module_Type = 2 or M.Module_State in (2,4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Searchable,
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  M.Strictly_Enforce_Discoverability_Targets,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  M.Module_Metadata
FROM Modules M
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', ltrim(rtrim(MT.Tag_Name)),'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', ltrim(rtrim(MT.Tag_Name)),'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count
	from module_batches, modules 
	where module_batches.module_id = modules.module_id
	and module_type = 4
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id,
Skills S,
Programs P,
(
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT 
where S.Skill_ID = m.Skill_ID    
and S.Program_Id = P.Program_Id
and M.module_type = Mt.Type_Id

GO


