CREATE OR ALTER PROCEDURE SelfPacedAudienceBulkInsert
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@dueDate DATETIME,
	@publishedOn DATETIME,
	@enrollmentType INT	
AS
BEGIN

	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblUserToInsert
	(
	  User_Id INT
	);

	INSERT INTO #tblInputUserIds
	   Select value from OPENJSON(@userIdsJson,'$')

	INSERT INTO #tblUserToInsert
		Select #tblInputUserIds.User_Id from #tblInputUserIds
		LEFT JOIN Module_Audiences on #tblInputUserIds.User_Id = Module_Audiences.User_Id
		AND Module_Audiences.Module_Id = @moduleId
		WHERE Module_Audiences.User_Id IS NULL

	DECLARE @now DATETIME = GETUTCDATE();	
	INSERT INTO Module_Audiences (User_Id,Module_ID,Completion_Due_Date,Published_On,Updated_On,Is_Replay_Accessible,Enrollment_Type) 
	(Select User_Id,@moduleId,@dueDate,@publishedOn,@now,CAST(1 AS BIT),@enrollmentType from #tblUserToInsert)  

END
GO