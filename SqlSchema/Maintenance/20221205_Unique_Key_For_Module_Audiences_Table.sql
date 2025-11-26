-- Adding Module_Id,User_Id as Unique key
ALTER TABLE Module_Audiences
  ADD CONSTRAINT UQ_Module_Audiences UNIQUE(Module_Id, User_Id);
GO