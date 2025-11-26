
GO

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Batch_Session_Module_Id_Batch_id' )
BEGIN
    CREATE NONCLUSTERED INDEX [nclIndex_Batch_Session_Module_Id_Batch_id]
    ON [dbo].[Batch_Sessions] ([Module_Id],[Batch_id])
    INCLUDE ([Session_Name],[Session_Start_Date],[Session_End_Date],[Session_metadata])
END

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batch_Instructors_Module_Id_Batch_id' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batch_Instructors_Module_Id_Batch_id]
	ON [dbo].[Module_Batch_Instructors] ([Module_Id],[Batch_Id])
	INCLUDE ([Instructor_User_Id])
END


IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batches_Module_Id_Batch_Name' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batches_Module_Id_Batch_Name]
	ON Module_Batches(Module_Id, Batch_Name)
	INCLUDE(Batch_Id, Batch_Start_Date, Batch_End_Date, Batch_MetaData, Batch_Status, Created_By);
END

IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batches_Created_By' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batches_Created_By]
	ON Module_Batches(Created_By)
	INCLUDE(Module_Id, Batch_Id, Batch_Start_Date, Batch_End_Date, Batch_MetaData, Batch_Status);

END
IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='nclIndex_Module_Batch_Instructors_Instructor_User_Id' )
BEGIN
	CREATE NONCLUSTERED INDEX [nclIndex_Module_Batch_Instructors_Instructor_User_Id]
	ON Module_Batch_Instructors(Instructor_User_Id)
	INCLUDE(Module_Id, Batch_Id);
END

GO