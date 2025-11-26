ALTER TABLE dbo.Learner_Class_Participation_DELETED ADD
	Has_Joined bit NOT NULL CONSTRAINT DF_Learner_Class_Participation_DELETED_Has_Joined DEFAULT 0,
	Join_URL nvarchar(350) NOT NULL CONSTRAINT DF_Learner_Class_Participation_DELETED_Join_URL DEFAULT ''
GO
ALTER TABLE dbo.Learner_Class_Participation_DELETED SET (LOCK_ESCALATION = TABLE)
GO