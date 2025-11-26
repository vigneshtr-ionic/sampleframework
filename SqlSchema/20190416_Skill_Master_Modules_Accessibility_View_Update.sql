
CREATE OR ALTER VIEW [dbo].[Skill_Master_Modules_Accessibility_View] AS
--SELF PACED
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add/publish self paced
and M.Module_Type = 1
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID 
				and (UR.User_Role_Permission_Id = 27 OR UR.User_Role_Permission_Id = 31) 
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 2
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- MOOC
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add mooc
and M.Module_Type = 3
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 28
		)
		and exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 16
		)
		and ( M.Module_Author = U.User_Id or not exists 
			(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
	)
)

union

-- LIVE
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)
-- view/add live
and M.Module_Type = 2
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 29
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 13
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 14
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'presenter' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 15
				)
				and (
					exists (select 1 from Module_Trainers_View 
						Where Trainer_Type = 'moderator' and Trainer_Id = U.User_Id and M.Module_ID = Module_Id)
				)
			)
		)
	)
)

union

-- CLASSROOM
select	U.User_Id, 
		S.Skill_Id, 
		M.Module_Id
from	Modules M
inner join Skills S
on M.Skill_Id = S.Skill_Id
cross join Users U
Where not exists (select 1 from Module_Audiences MA Where M.Module_ID = MA.Module_ID and MA.User_Id = U.User_Id)

-- view/add classroom
and M.Module_Type = 4
and (
	(
		exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 30
		)
	) or (
		not exists (select 1 from user_roles UR
			inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
			where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 30
		)
		and 
		( 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 25
				)
				and ( M.Module_Author = U.User_Id or not exists 
					(select 1 from Module_Trainers_View Where Trainer_Type = 'privateauthor' and M.Module_ID = Module_Id))
			)
			or 
			(
				exists (select 1 from user_roles UR
					inner join Skill_users_mapping SU on UR.user_role_name = SU.skill_user_role_name
					where SU.User_Id = U.User_id and SU.Skill_ID = S.Skill_ID and UR.User_Role_Permission_Id = 26
				)
				and (
					exists (select 1 from Module_Batch_Instructors 
						Where Instructor_User_Id = U.User_Id and Module_Id = M.Module_ID)
				)
			)
		)
	)
)

GO

