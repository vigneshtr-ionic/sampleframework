-- Incorporating terminology into Permissions

UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add a {term_skill_short_1}' where User_Role_Permission_Id = 1
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add {term_selfpaced_module_*}' where User_Role_Permission_Id = 2
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Learn a {term_skill_short_1}' where User_Role_Permission_Id = 3
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Self-enrol to a {term_skill_short_1}' where User_Role_Permission_Id = 4
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Schedule {term_live_module_*}' where User_Role_Permission_Id = 13	
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Deliver {term_live_module_*}' where User_Role_Permission_Id = 14
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Moderate {term_live_module_*}' where User_Role_Permission_Id = 15
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add MOOC {term_module_*}' where User_Role_Permission_Id = 16
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'View {term_skill_short_1} Analytics' where User_Role_Permission_Id = 17
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add a {term_program_1}' where User_Role_Permission_Id = 18
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Deliver {term_live_module_*}' where User_Role_Permission_Id = 19
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Manage users under a {term_skill_short_1}' where User_Role_Permission_Id = 20
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Post to {term_buzz_*}' where User_Role_Permission_Id = 21
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Post to {term_buzz_*}' where User_Role_Permission_Id = 22
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Perform System Administration' where User_Role_Permission_Id = 100
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add {term_program_*}' where User_Role_Permission_Id = 101
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Add {term_course_1}' where User_Role_Permission_Id = 102
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Manage {term_batch_*} and users' where User_Role_Permission_Id = 110
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'View {term_teacher_1} Analytics' where User_Role_Permission_Id = 111
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Create {term_lesson_*} and {term_lesson_1} Plans' where User_Role_Permission_Id = 120
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Share {term_lesson_*} and {term_lesson_1} Plans' where User_Role_Permission_Id = 121
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Deliver {term_lesson_*}' where User_Role_Permission_Id = 122
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'View {term_student_1} Analytics' where User_Role_Permission_Id = 123
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Grade Assessments' where User_Role_Permission_Id = 124
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Post to {term_buzz_*}' where User_Role_Permission_Id = 125
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Learn {term_lesson_*}' where User_Role_Permission_Id = 130
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'Post to {term_buzz_*}' where User_Role_Permission_Id = 131
UPDATE Constants_Role_Permissions SET User_Role_Permission_Name = 'View Ward Analytics' where User_Role_Permission_Id = 140

-- Incorporating terminology into User Contexts

UPDATE Constants_User_Contexts SET User_Context_Name = '{term_skillmaster_1}' where User_Context_Id = 1
UPDATE Constants_User_Contexts SET User_Context_Name = '{term_learner_1}' where User_Context_Id = 2
UPDATE Constants_User_Contexts SET User_Context_Name = 'Administrator' where User_Context_Id = 3 
UPDATE Constants_User_Contexts SET User_Context_Name = '{term_teacher_1}' where User_Context_Id = 4
UPDATE Constants_User_Contexts SET User_Context_Name = '{term_student_1}' where User_Context_Id = 5
UPDATE Constants_User_Contexts SET User_Context_Name = 'Administrator' where User_Context_Id = 7
