USE [Skilltron_Dev]
GO

/****** Object:  StoredProcedure [dbo].[GetCommonEntitiesForMyBuzzPosts]    Script Date: 24-07-2019 16:27:41 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

ALTER    PROCEDURE [dbo].[GetCommonEntitiesForMyBuzzPosts]
	@userId INT
AS
BEGIN

select 
(
	select 
	DISTINCT Programs.Program_Id as programId,
	Program_Name as programName,
	Program_Image_Url as programImage
	from Programs 
	inner join Skills on Programs.Program_Id = Skills.Program_Id
	inner join Skill_Users_Mapping on Skills.Skill_Id = Skill_Users_Mapping.Skill_Id
	where Programs.Program_Id in
	(
		select Buzz_Context_Id from BuzzPosts 
		where BuzzPost_Share_Type = 1 
		and Buzz_Context_Id > 0
		and Status = 2
	) and User_Id = @userId
	order by Program_Name
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as ProgramsJson,
(
	select 
	DISTINCT Skills.Skill_Id as skillId,
	Skill_Name as skillName,
	Skill_Image_URL as skillImage
	from Skills 
	inner join Skill_Users_Mapping on Skills.Skill_Id = Skill_Users_Mapping.Skill_Id
	where 
	(
		Skills.Skill_Id in
		(
			select Buzz_Context_Id from BuzzPosts 
			where BuzzPost_Share_Type = 3
			and Buzz_Context_Id > 0
			and Status = 2
		) or
		Skills.Program_Id in
		(
			select Program_Id from Programs where Program_Id in
			(
				select Buzz_Context_Id from BuzzPosts 
				where BuzzPost_Share_Type = 1
				and Buzz_Context_Id > 0
				and Status = 2
			)
		) 
	)
	and User_Id = @userId
	order by Skill_Name
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as SkillsJson,
(
select
	DISTINCT Teams.Team_Id as teamId,
	Team_Name as teamName,
	Team_Image_URL as teamImage
	from Teams 
	inner join Team_Members on Teams.Team_Id = Team_Members.Team_Id
	where Teams.Team_Id in
	(
		select Buzz_Context_Id from BuzzPosts 
		where BuzzPost_Share_Type = 4
		and Buzz_Context_Id > 0
		and Status = 2
	) and Member_Id = @userId
	order by Team_Name
	FOR JSON PATH, INCLUDE_NULL_VALUES
) as TeamsJson

END

GO


