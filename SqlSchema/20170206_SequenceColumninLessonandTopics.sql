Begin transaction
ALTER TABLE dbo.Lessons ADD
	Lesson_Sequence int NOT NULL CONSTRAINT DF_Lessons_Lesson_Sequence DEFAULT (0)
GO
ALTER TABLE dbo.Lessons SET (LOCK_ESCALATION = TABLE)
GO



ALTER TABLE dbo.Lessons_DELETED ADD
	Lesson_Sequence int NOT NULL CONSTRAINT DF_Lessons_DELETED_Lesson_Sequence DEFAULT (0)
GO
ALTER TABLE dbo.Lessons_DELETED SET (LOCK_ESCALATION = TABLE)
GO



ALTER TABLE dbo.Lesson_Topics ADD
	Topic_Sequence int NOT NULL CONSTRAINT DF_Lesson_Topics_Topic_Sequence DEFAULT (0)
GO
ALTER TABLE dbo.Lesson_Topics SET (LOCK_ESCALATION = TABLE)
GO


ALTER TABLE dbo.Lesson_Topics_DELETED ADD
	Topic_Sequence int NOT NULL CONSTRAINT DF_Lesson_Topics_DELETED_Topic_Sequence DEFAULT (0)
GO
ALTER TABLE dbo.Lesson_Topics_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT