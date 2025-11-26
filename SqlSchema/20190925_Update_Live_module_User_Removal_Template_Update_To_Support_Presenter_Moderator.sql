Update Constants_Email_Types set 
Email_Type_Description = 'A participant, moderator or the presenter is removed from a {term_live_module_1}',
Email_Header_Text = 'Dear {{learnerName}},<br/><br/>Please note that you have been removed from this live module you were 
invited to {{participationMode}}, under your {{courseTypeName}}:',
Email_Placeholders = 'skillName,learnerName,courseTypeName,liveModuleName,participationMode' where email_Type_id = 53
GO