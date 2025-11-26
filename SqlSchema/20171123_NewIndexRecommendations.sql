CREATE NONCLUSTERED INDEX [nci_wi_Batches_User_Mapping_4866AEE00DF5C657E5279AA13D2EC056] ON [dbo].[Batches_User_Mapping] ([User_Id], [User_Context_Id], [Batch_Id]) WITH (ONLINE = ON)
GO

CREATE NONCLUSTERED INDEX [nci_wi_Lesson_Execution_3C35A52EBE12EA26C95B3B1395407C3D] ON [dbo].[Lesson_Execution] ([Live_Session_Id]) WITH (ONLINE = ON)
GO

CREATE NONCLUSTERED INDEX [nci_wi_BuzzPost_Comments_8613C8BECE1133EAA609C71F873FC33D] ON [dbo].[BuzzPost_Comments] ([BuzzPost_Id], [Reply_To_Comment_Id]) INCLUDE ([Commented_On], [View_Id]) WITH (ONLINE = ON)
GO

CREATE NONCLUSTERED INDEX [nci_wi_Lesson_Plans_B0C2518D243D6518ABE3D37AB585FF35] ON [dbo].[Lesson_Plans] ([Lesson_Id]) WITH (ONLINE = ON)
GO