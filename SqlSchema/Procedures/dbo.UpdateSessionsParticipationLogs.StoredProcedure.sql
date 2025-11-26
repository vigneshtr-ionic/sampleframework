SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


ALTER PROCEDURE [dbo].[UpdateSessionsParticipationLogs]
	@moduleId INT,
	@sessionIds NVARCHAR(MAX)
AS
BEGIN
		-- drop table if exists #tblSessionIds
		-- drop table if exists #tblAddtionalBatchLogs
		CREATE TABLE #tblAddtionalBatchLogs
		(
			userId INT,
			batchId INT,
			attendance INT,
			comments NVARCHAR(MAX),
			isByQrCode BIT,
			scannedOn DATETIME,
			sessionParticipationLog NVARCHAR(MAX)
		)

		CREATE TABLE #tblSessionIds
		(
			sessionId INT
		)

		INSERT INTO #tblSessionIds
			SELECT value FROM OPENJSON(@sessionIds)

		INSERT INTO #tblAddtionalBatchLogs
			SELECT
				User_Id AS userId, batchId, attendance, comments, isByQrCode, scannedOn, sessionParticipationLog
				FROM Module_Audiences
				CROSS APPLY OPENJSON(Participation_Log,'$.additionalParticipationLogs')
				WITH
				(
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,
					batchId INT '$.batchId'
				)a WHERE Module_ID = @moduleId


		UPDATE adLog SET sessionParticipationLog =
				(
				SELECT
				a.sessionId,
				a.attendance,
				a.comments,
				a.isByQrCode,
				a.scannedOn,
				a.sessionParticipationLog
				FROM OPENJSON(sessionParticipationLog,'$')
				WITH
				(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON
				)a
				WHERE a.sessionId NOT IN (SELECT sessionId FROM #tblSessionIds) AND batchId = adLog.batchId
		FOR JSON PATH
		) FROM #tblAddtionalBatchLogs adLog


		-- Updating Additional participation log with Temp table
		UPDATE ma SET Participation_Log =
		JSON_MODIFY(Participation_Log,'$.additionalParticipationLogs',
		(
			SELECT
			adLog.batchId,
			adLog.attendance,
			adLog.comments,
			adLog.isByQrCode,
			adLog.scannedOn,
			JSON_QUERY(adLog.sessionParticipationLog) AS sessionParticipationLog
			FROM #tblAddtionalBatchLogs adLog WHERE adLog.userId = User_Id
			FOR JSON PATH
		)
		) FROM Module_Audiences ma
		JOIN #tblAddtionalBatchLogs adLog ON adLog.userId = User_Id
		WHERE Module_ID = @moduleId

		-- Updating participation log
		UPDATE ma SET Participation_Log =
		JSON_MODIFY(Participation_Log,'$.sessionParticipationLog',
		(
			SELECT
			sessionId,
			attendance,
			comments,
			isByQrCode,
			scannedOn,
			sessionParticipationLog
			FROM
			OPENJSON(participation_log,'$.sessionParticipationLog')
			WITH
			(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments',
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog'
			)a
			WHERE a.sessionId NOT IN (SELECT sessionId FROM #tblSessionIds)
			FOR JSON PATH
		)
		) FROM Module_Audiences ma WHERE Module_ID = @moduleId

END
GO