update Constants_Email_Types
Set Email_Placeholders = 'firstName,lastName,verificationCode'
where Email_Type_Id = 14

update Constants_Email_Types
Set Email_Type_Description = 'When a {term_learner_1} is removed from a {term_classroom_module_1} batch'
where Email_Type_Id = 43

update Constants_Email_Types
Set Email_Type_Description = 'When an instructor is removed from a {term_classroom_module_1} batch'
where Email_Type_Id = 44

update Constants_Email_Types
Set Email_Type_Description = 'When the due date for a {term_selfpaced_module_1} has been changed'
where Email_Type_Id = 45

update Constants_Email_Types
Set Email_Type_Description = 'When a {term_selfpaced_module_1} is reset for a {term_learner_1}'
where Email_Type_Id = 46

update Constants_Email_Types
Set Email_Type_Description = 'When a {term_learner_1} is unenrolled from a {term_selfpaced_module_1}'
where Email_Type_Id = 47	


-- INitialise column to empty object when null
update Constants_Email_Types set Configuration_MetaData = '{}' 
where (Configuration_MetaData IS NULL OR Configuration_MetaData = '')

-- Update categories on all objects

update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_selfpaced_module_1}') where Email_Type_Id = 2
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 3
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 4
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', 'General') where Email_Type_Id = 5
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', 'General') where Email_Type_Id = 6
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 11
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 12
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', 'General') where Email_Type_Id = 14
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 15
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 16
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 17
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', 'General') where Email_Type_Id = 18
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', 'General') where Email_Type_Id = 19
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 20
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 21
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 22
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 23
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 24
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 25
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 26
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 27
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 28
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 29
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 30
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 31
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_module_1} Reminders') where Email_Type_Id = 32
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_module_1} Reminders') where Email_Type_Id = 33
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 34
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 35
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 36
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 37
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 38
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 39
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 40
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 41
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_live_module_1}') where Email_Type_Id = 42
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 43
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_classroom_module_1}') where Email_Type_Id = 44
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_selfpaced_module_1}') where Email_Type_Id = 45
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_selfpaced_module_1}') where Email_Type_Id = 46
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_selfpaced_module_1}') where Email_Type_Id = 47
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.category', '{term_selfpaced_module_1}') where Email_Type_Id = 48

-- update categoryorder

update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 2) where Email_Type_Id = 2
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 3
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 4
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 1) where Email_Type_Id = 5
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 1) where Email_Type_Id = 6
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 11
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 12
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 1) where Email_Type_Id = 14
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 15
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 16
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 17
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 1) where Email_Type_Id = 18
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 1) where Email_Type_Id = 19
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 20
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 21
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 22
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 23
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 24
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 25
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 26
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 27
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 28
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 29
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 30
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 31
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 5) where Email_Type_Id = 32
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 5) where Email_Type_Id = 33
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 34
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 35
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 36
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 37
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 38
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 39
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 40
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 41
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 4) where Email_Type_Id = 42
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 43
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 3) where Email_Type_Id = 44
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 2) where Email_Type_Id = 45
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 2) where Email_Type_Id = 46
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 2) where Email_Type_Id = 47
update Constants_Email_Types set Configuration_MetaData = JSON_MODIFY(Configuration_MetaData, '$.categoryOrder', 2) where Email_Type_Id = 48

