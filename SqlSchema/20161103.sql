  UPDATE constants_role_permissions SET User_Role_Permission_Name = 'Add a Skill' WHERE User_Role_Permission_Id = 1
  UPDATE constants_role_permissions SET User_Role_Permission_Name = 'Add Self-paced Modules' WHERE User_Role_Permission_Id = 2
  UPDATE constants_role_permissions SET User_Role_Permission_Name = 'Learn a Skill' WHERE User_Role_Permission_Id = 3
  UPDATE constants_role_permissions SET User_Role_Permission_Name = 'Self-enrol to a Skill' WHERE User_Role_Permission_Id = 4
  UPDATE constants_role_permissions SET User_Role_Permission_Name = 'Create users' WHERE User_Role_Permission_Id = 5

  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('Schedule Live Modules', 'Corporate')

  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('Deliver Live Modules', 'Corporate')

  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('Moderate Live Modules', 'Corporate')

  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('Add MOOC Modules', 'Corporate')
  
  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('View Skill Analytics', 'Corporate')

  INSERT INTO Constants_Role_Permissions (User_Role_Permission_Name, User_Role_Permission_Segment) VALUES ('View Aggregate Analytics', 'Corporate')

  GO