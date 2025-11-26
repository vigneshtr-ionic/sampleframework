ALTER TABLE Skill_Users_Mapping
ADD CONSTRAINT UQ_skill_users_mapping_combination
UNIQUE (Skill_Id, User_Id, User_Context_Id, Skill_User_Role_Name);

GO;