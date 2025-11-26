CREATE OR ALTER PROCEDURE [dbo].[AssessModuleAccessibilityForLearners]      
@moduleIds NVARCHAR(max),    
@userId int,
@programId int  = null
AS    
BEGIN


IF @moduleIds is not null
BEGIN
	--DROP TABLE IF EXITS #tblModuleIds  
    
	CREATE TABLE #tblModuleIds (Module_Id INT NOT NULL)    
    
	INSERT INTO #tblModuleIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@moduleIds, ',')    
    
	select Module_ID as moduleId from Modules where Module_Id in ( select Module_Id from #tblModuleIds )
	AND 
	(
	(Module_Type = 1 AND Module_State IN (2, 4)) OR -- Only Published/Republished SP Modules should be included  
	(Module_Type IN (3, 4) AND Module_State > 1) OR -- Published MOOC, Published/Completed ILT
	(Module_Type = 2) -- Both Scheduled/Concluded Live modules should be included  
	)
	AND Allow_Self_Enrollment = 1       
	AND 
	(      
	Strictly_Enforce_Discoverability_Targets = 0 OR       
	(Module_Metadata IS NULL OR LEN(Module_Metadata) = 0) OR      
	(JSON_VALUE(Module_Metadata, '$.targetAudienceFor') NOT IN (1,3)) OR  -- SELF_ONLY = 1, PUSH_ONLY = 2, BOTH = 3     
	(      
	-- Means UDF criteria should be checked    
		(
			select COUNT(Distinct Field_Id)       
			from Module_User_Defined_Field_Associations       
			where Module_Id = Modules.Module_Id) =       
			( 
				select COUNT(Distinct Module_User_Defined_Field_Associations.Field_Id)       
				from Module_User_Defined_Field_Associations       
				inner join User_Meta_Data on Module_User_Defined_Field_Associations.Field_Id = User_Meta_Data.Field_Id       
				and cast(Module_User_Defined_Field_Associations.List_Item_Id as varchar(300)) = User_Meta_Data.Field_Value       
				where User_Id = @userId and Module_Id = Modules.Module_Id
			)      
		)    
	)    

END
ELSE
BEGIN

	select Module_ID as moduleId from Modules 
	INNER JOIN Skills on Modules.Skill_ID = Skills.Skill_ID
	INNER JOIN Programs on Programs.Program_Id = Skills.Program_Id
	WHERE      
	Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)
	AND  Modules.Module_Id NOT IN (SELECT Module_ID FROM Module_Audiences WHERE User_Id = @userId)
	AND 
	(
	(Module_Type = 1 AND Module_State IN (2, 4)) OR -- Only Published/Republished SP Modules should be included  
	(Module_Type IN (3, 4) AND Module_State > 1) OR -- Published MOOC, Published/Completed ILT
	(Module_Type = 2) -- Both Scheduled/Concluded Live modules should be included  
	)
	AND Allow_Self_Enrollment = 1       
	AND 
	(      
	Strictly_Enforce_Discoverability_Targets = 0 OR       
	(Module_Metadata IS NULL OR LEN(Module_Metadata) = 0) OR      
	(JSON_VALUE(Module_Metadata, '$.targetAudienceFor') NOT IN (1,3)) OR  -- SELF_ONLY = 1, PUSH_ONLY = 2, BOTH = 3     
	(      
	-- Means UDF criteria should be checked    
		(
			select COUNT(Distinct Field_Id)       
			from Module_User_Defined_Field_Associations       
			where Module_Id = Modules.Module_Id) =       
			( 
				select COUNT(Distinct Module_User_Defined_Field_Associations.Field_Id)       
				from Module_User_Defined_Field_Associations       
				inner join User_Meta_Data on Module_User_Defined_Field_Associations.Field_Id = User_Meta_Data.Field_Id       
				and cast(Module_User_Defined_Field_Associations.List_Item_Id as varchar(300)) = User_Meta_Data.Field_Value       
				where User_Id = @userId and Module_Id = Modules.Module_Id
			)      
		)    
	) 
END
    
    
END

GO



CREATE OR ALTER   PROCEDURE [dbo].[FilterEnrollableClassRoomModules]
	@moduleIds NVARCHAR(MAX)
AS
BEGIN

CREATE TABLE #tblModuleIds
(
	moduleId INT
);


CREATE TABLE #tblFilteredModulesIds
(
	moduleId INT
);

CREATE TABLE #tblModuleBatches
(
	moduleId INT,
	batchId INT,
	batchMeta NVARCHAR(MAX),
	registrationClosingDate DATETIME,
	allowedEnrollmentType INT,
	allowWaitList BIT,
	capacity INT,
	waitlistCapacity INT,
	isNominationBatch BIT,
	batchEndDate DATETIME
);

CREATE TABLE #tblClassroomModuleUsers
(
	Module_Id INT,
	Batch_Id INT,
	Batch_user_status INT
);

INSERT INTO #tblModuleIds 
   SELECT Item FROM UTIL_SplitString(@moduleIds,',');


INSERT INTO #tblModuleBatches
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
	Batch_End_Date as batchEndDate
	from Module_Batches where Module_Id IN (Select * from #tblModuleIds)
	AND Batch_Status != 3
	AND Batch_MetaData IS NOT NULL 
	AND LEN(Batch_MetaData) > 0 
	AND ISJSON(Batch_MetaData) > 0

insert into #tblClassroomModuleUsers
select moduleId,batchId,Batch_user_status from #tblModuleBatches
inner join Classroom_Module_Users on #tblModuleBatches.moduleId = Classroom_Module_Users.Module_Id and #tblModuleBatches.batchId = Classroom_Module_Users.Batch_Id

INSERT INTO #tblFilteredModulesIds 
  Select moduleId from #tblModuleBatches
  where 
  (
		-- Nomination Batches--
	  (
		 isNominationBatch = 1
		 AND 
		 (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND
		  (
				(waitlistCapacity IS NULL OR waitlistCapacity = 0 )
				OR 
				waitlistCapacity > 
				(
					Select count(1) from #tblClassroomModuleUsers 
					where batch_id = batchId AND Batch_user_status = 2
				)
		  )
	  )
	  OR
	  -- Normal Batches --
	  (
		  (
			  (
				  registrationClosingDate IS NULL 
				  OR registrationClosingDate = ''
			  )
			  OR
			  (
				  registrationClosingDate IS NOT NULL 
				  AND registrationClosingDate != '' AND
				  registrationClosingDate > GETUTCDATE()
			  )
		  )
		  AND 
		  (
				(
					batchEndDate IS NULL
				)
				OR
				(
				  batchEndDate IS NOT NULL AND batchEndDate > GETUTCDATE()
				)
		  )
		  AND 
		  (
			 (
				  allowedEnrollmentType = 0
				  AND
				  (
					allowWaitList = 1
					AND 
					(
						(
							capacity = 0 
							OR 
							capacity > 
								(
									Select count(1) from #tblClassroomModuleUsers 
									where batch_id = batchId AND Batch_user_status = 1
								)
						)
						OR
						(
							waitlistCapacity = 0 
							OR 
							waitlistCapacity > 
								(
									Select count(1) from #tblClassroomModuleUsers 
									where batch_id = batchId AND Batch_user_status = 2
								)
						)
					)
				  )	
				  OR
				  (
					allowWaitList = 0
					AND 
					(
						capacity = 0 
						OR 
						capacity > 
							(
								Select count(1) from #tblClassroomModuleUsers 
								where batch_id = batchId AND Batch_user_status = 1
							)
					)
				  )
			)
			OR
			(
					allowedEnrollmentType = 1
					AND
					(
						waitlistCapacity = 0 
						OR 
						waitlistCapacity > 
						(
							Select count(1) from #tblClassroomModuleUsers 
							where batch_id = batchId AND Batch_user_status = 2
						)
					)
			)
	  )
	)
)

Select Distinct moduleId from #tblFilteredModulesIds;

END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetSkillsForUserAndProgram]    
 @userId INT,    
 @programId INT   
AS   
BEGIN    
  
 CREATE TABLE #tblExplorableModuleIds (Skill_Id INT NULL DEFAULT 0, Module_Id INT NOT NULL);  
 INSERT INTO #tblExplorableModuleIds (Module_Id)  
 EXEC [AssessModuleAccessibilityForLearners] null, @userId,@programId;  
  
 UPDATE #tblExplorableModuleIds  
 SET    #tblExplorableModuleIds.Skill_Id = Modules.Skill_ID  
 FROM   #tblExplorableModuleIds  
 INNER JOIN Modules ON #tblExplorableModuleIds.Module_Id = Modules.Module_ID;  
  
 SELECT     
 Skills.Skill_ID as skillId,      
 Skill_Name as name,      
 Skill_Description as description,      
 Skill_Image_URL as imageUrl,      
 Skill_Learners_Count as learnersCount,      
 Skill_Modules_Count as modulesCount,      
 (case when Skill_Learners_Count > 0 then Skill_Learners_Count - 1 else 0 end) as peersCount,      
 Skill_Masters_Count as skillMastersCount,      
 Program_Name as programName,      
 Program_Description as programDescription,      
 Programs.Program_Id as programId,      
 Program_Category_Id as programCategoryId,      
 (    
 CASE    
 WHEN Program_Category_Id > 0 AND EXISTS(SELECT Category_Name FROM Program_Categories WHERE Category_Id = Program_Category_Id)    
 THEN (SELECT Category_Name FROM Program_Categories WHERE Category_Id = Program_Category_Id)    
 ELSE NULL    
 END    
 ) as programCategoryName,
 Skill_User_Role_Name AS skillUserRoleName,
 Current_Competency_Level as competencyLevel,      
 cast(1 as bit) as isAccessible,      
 Is_User_Self_Enrolled as isSelfEnrolled,  
 (SELECT COUNT(Module_Id) FROM #tblExplorableModuleIds Where Skill_Id = Skill_Users_Mapping.Skill_Id) as explorableModulesCount    
 from Skill_Users_Mapping      
 inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id      
 inner join Programs on Skills.Program_Id = Programs.Program_Id      
 where User_Id = @userId     
 and User_Context_Id = 2     
 and Programs.Program_Id = ISNULL(@programId,Programs.Program_Id)     
     
END 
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
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count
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
	select count(*) Self_Enrollment_Count, Module_Id 
	from Module_Audiences
	where Enrollment_Type = 2
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID

GO



