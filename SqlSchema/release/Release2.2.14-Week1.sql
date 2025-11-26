IF OBJECT_ID ('Constants_Language', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Constants_Language](
		[Disprz_Language_Code] [nvarchar](10) NOT NULL,
		[Language_Name] [nvarchar](50) NOT NULL,
	 CONSTRAINT [PK_Constants_Language] PRIMARY KEY CLUSTERED 
	(
		[Disprz_Language_Code] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
END

IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'ar')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'ar', N'Arabic (العربية)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'bh-ind')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'bh-ind', N'Bahasa Indonesia')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'br')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'br', N'Burmese (မြန်မာ)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'ch')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'ch', N'Chinese (简体中文版)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'de')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'de', N'German')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'en', N'English')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'es', N'Spanish')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-ben')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-ben', N'Bengali (বাংলা)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-gj')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-gj', N'Gujarathi (ગુજારાથી)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-hi')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-hi', N'Hindi (हिंदी)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-ka')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-ka', N'Kannada (ಕನ್ನಡ)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-mal')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-mal', N'Malayalam (മലയാളം)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-mr')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-mr', N'Marathi (मराठी)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-tel')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-tel', N'Telugu (తెలుగు)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'in-tl')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'in-tl', N'Tamil (தமிழ்)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'jp')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'jp', N'Japenese (日本人)')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'pt', N'Português')
END    
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'th')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'th', N'Thai (ไทย)')
END
IF NOT EXISTS(Select 1 from Constants_Language where Disprz_Language_Code = 'fr')
BEGIN
    INSERT INTO Constants_Language (Disprz_Language_Code, Language_Name) VALUES (N'fr', N'French')
END


IF OBJECT_ID ('Provider_Language_Mappings', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Provider_Language_Mappings](
		[Provider_Name] [nvarchar](50) NOT NULL,
		[Provider_Language_Code] [nvarchar](10) NOT NULL,
		[Disprz_Language_Code] [nvarchar](10) NOT NULL,
	 CONSTRAINT [PK_Provider_Language_Mappings] PRIMARY KEY CLUSTERED 
	(
		[Provider_Language_Code] ASC,
		[Disprz_Language_Code] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
END

IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'de_DE' and Disprz_Language_Code = 'de')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'de_DE', 'de')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_GB' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_GB', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_IN' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_IN', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'en_US' and Disprz_Language_Code = 'en')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'en_US', 'en')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_CL' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_CL', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_CO' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_CO', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_ES' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_ES', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_LA' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_LA', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_MX' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_MX', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'es_VE' and Disprz_Language_Code = 'es')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'es_VE', 'es')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'ja_JP' and Disprz_Language_Code = 'jp')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'ja_JP', 'jp')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'pt_BR' and Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'pt_BR', 'pt')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code = 'pt_PT' and Disprz_Language_Code = 'pt')
BEGIN
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'pt_PT', 'pt')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'zh_CN' and Disprz_Language_Code = 'ch')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'zh_CN', 'ch')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'fr_FR' and Disprz_Language_Code = 'fr')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'fr_FR', 'fr')
END
IF NOT EXISTS(Select 1 from Provider_Language_Mappings where Provider_Language_Code  = 'fr_CA' and Disprz_Language_Code = 'fr')
BEGIN    
    INSERT INTO Provider_Language_Mappings (Provider_Name, Provider_Language_Code, Disprz_Language_Code) VALUES ('Udemy', 'fr_CA', 'fr')
END


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.allowFasterVideoPlaybackSpeedsAfterCompletion',CAST(1 AS BIT)) Where Setting_Id = 42
GO





/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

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
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --A Module is searchable provided
  --1. It is a published classroom module and Allow_Self_Enrollment is True and the classroom is self enrollable
  --	For a classroom to be self enrollable there should be a batch record in Module_Batches which
  --	should either be a nomination batch with future registrationClosingDate and having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or for normal batch both batchEndDate and registrationClosingDate should be future date
  --	and either enrollment type is "always waitlist" having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or if enrollment type is "enroll if capacity available" having infinite capacity or capacity > confirmed participant count
  --2. It is either a Live Module or published non-classroom Module having Allow_Self_Enrollment set to true
  WHEN M.Module_Type = 4 and M.Module_State in (2,4) and M.Allow_Self_Enrollment = 1 and 
	EXISTS (
		Select distinct moduleId from (
			Select Module_Id as moduleId,
			Batch_Id as batchId,
			Batch_MetaData as batchMeta,
			CASE
			WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
			THEN
			JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
			ELSE NULL END as registrationClosingDate,
			JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
			CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
			JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
			JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
			CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
			Batch_End_Date as batchEndDate,
			ISNULL(waitlistedUsersCount, 0) waitlistedUsersCount,
			ISNULL(confirmedUsersCount, 0) confirmedUsersCount
			from Module_Batches 
			left join (
				Select Batch_Id as Classroom_Batch_Id, 
					SUM(
						CASE 
						WHEN Batch_user_status = 2 THEN 1
						ELSE 0
						END
					) as waitlistedUsersCount,
					SUM(
						CASE 
						WHEN Batch_user_status = 1 THEN 1
						ELSE 0
						END 
					) as confirmedUsersCount
				From Classroom_Module_Users
				Where Batch_user_status in (1, 2)
				Group By Batch_Id
			) as b on b.Classroom_Batch_Id = Batch_Id
			where Module_Id = M.Module_ID
			AND Batch_Status != 3
			AND Batch_MetaData IS NOT NULL 
			AND LEN(Batch_MetaData) > 0 
			AND ISJSON(Batch_MetaData) > 0
		  ) as module_batches
		  where 
		  (
				-- Nomination Batches--
			  (
				 isNominationBatch = 1
				 AND
				 ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				 AND
				 (ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
			  )
			  OR
			  -- Normal Batches --
			  (
				  ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  ISNULL(batchEndDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  (
					 (
						  allowedEnrollmentType = 0
						  AND
						  (
							allowWaitList = 1
							AND 
							(
								(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
								OR
								(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
							)
						  )	
						  OR
						  (
							allowWaitList = 0
							AND 
							(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
						  )
					)
					OR
					(
							allowedEnrollmentType = 1
							AND
							(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
					)
				)
			)
		)
	) THEN
	1
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4) AND M.Module_Type != 4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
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
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  ma.Enrolled_User_Ids,
  CASE
  WHEN ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' AND ISJSON(ltrim(rtrim(isnull(M.Module_Metadata, '')))) = 1 THEN
	concat('["', isnull(JSON_VALUE(M.Module_Metadata, '$.language'), 'en'), '"]')
  ELSE
	'["en"]'
  END AS Languages
FROM Modules M
inner join Skills S on S.Skill_ID = m.Skill_Id
inner join Programs p on S.Program_Id = P.Program_Id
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
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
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
) B on M.Module_Id = B.Module_Id
inner join (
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
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID

GO



