SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

IF COL_LENGTH('Module_Audiences', 'Audience_Batch_Id') IS NULL
BEGIN
	ALTER TABLE Module_Audiences
  	 ADD Audience_Batch_Id AS
  	CAST(case when Audience_Metadata IS NOT NULL and Audience_Metadata <> '' and ISJSON(Audience_Metadata) > 0 then  JSON_VALUE(Audience_Metadata, '$.batchId') end AS INT) PERSISTED;

	IF NOT EXISTS (SELECT name FROM sysindexes WHERE name = 'NclIndx_Module_Audiences_Module_ID_Batch_Id')
	BEGIN
		CREATE NONCLUSTERED INDEX [NclIndx_Module_Audiences_Module_ID_Batch_Id] ON [dbo].[Module_Audiences]
		(
			[Module_ID] ASC,
			[Audience_Batch_Id] ASC
		)
		INCLUDE ( 	[Audience_Metadata],
			[Completed_On],
			[Completion_Due_Date],
			[Completion_Percentage],
			[Cumulative_Time_Spent],
			[Is_Complete],
			[Is_Replay_Accessible],
			[Participant_Duration],
			[Participation_Log],
			[Published_On],
			[Updated_On],
			[User_Id])			
	END
END
GO
