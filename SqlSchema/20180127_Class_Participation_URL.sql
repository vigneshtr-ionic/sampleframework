ALTER TABLE dbo.Learner_Class_Participation ADD
	Has_Joined bit NOT NULL CONSTRAINT DF_Learner_Class_Participation_Has_Joined DEFAULT 0,
	Join_URL nvarchar(350) NOT NULL CONSTRAINT DF_Learner_Class_Participation_Join_URL DEFAULT ''
GO
ALTER TABLE dbo.Learner_Class_Participation SET (LOCK_ESCALATION = TABLE)
GO

Update Learner_Class_Participation set Has_Joined = 1
GO