--  DROP TABLE IF EXISTS #tblBatchSessionsPrimary
--  DROP TABLE IF EXISTS #tblBatchSessionsSecondary
--  DROP TABLE IF EXISTS #tblBatchSessions
--  DROP TABLE IF EXISTS #tblModuleUserParticipationLog
--  DROP TABLE IF EXISTS #tblModuleUserAdditionalParticipationLog

CREATE TABLE #tblBatchSessionsPrimary
(
	userId INT,
	moduleId INT,
	batchId INT,
	sessionId INT,
	joinUrl NVARCHAR(MAX),
	attendance INT,
	comments NVARCHAR(MAX),
	sessionParticipationLog NVARCHAR(MAX),
	isByQrCode BIT,
	scannedOn NVARCHAR(MAX)
)

CREATE TABLE #tblBatchSessionsSecondary
(
	userId INT,
	moduleId INT,
	batchId INT,
	sessionId INT,
	joinUrl NVARCHAR(MAX),
	attendance INT,
	comments NVARCHAR(MAX),
	sessionParticipationLog NVARCHAR(MAX),
	isByQrCode BIT,
	scannedOn NVARCHAR(MAX)
)

CREATE TABLE #tblBatchSessions
(
	batchId INT,
	sessionIds NVARCHAR(MAX)
)

CREATE TABLE #tblModuleUserParticipationLog
(
	moduleId INT,
	userId INT,
	participationLog NVARCHAR(MAX)
)

CREATE TABLE #tblModuleUserAdditionalParticipationLog
(
	moduleId INT,
	userId INT,
	batchId INT,
	participationLog NVARCHAR(MAX)
)

INSERT INTO #tblBatchSessionsPrimary
	SELECT 
		ma.user_Id,
		ma.Module_Id,
		mb.Batch_Id,
		p.sessionId,
		p.joinUrl,
		p.attendance,
		p.comments,
		p.sessionParticipationLog,
		p.isByQrCode,
		p.scannedOn
	FROM Module_Audiences ma
	JOIN Module_Batches mb ON mb.Module_Id = ma.Module_Id and ma.Audience_Batch_Id = mb.Batch_Id
	CROSS APPLY OPENJSON(ma.Participation_Log,'$.sessionParticipationLog')
	WITH
	(
		sessionId INT,
		joinUrl NVARCHAR(MAX),
		attendance INT,
		comments NVARCHAR(MAX),
		sessionParticipationLog NVARCHAR(MAX),
		isByQrCode BIT,
		scannedOn NVARCHAR(MAX)
	) p
	WHERE ISJSON(ma.Participation_Log) = 1

INSERT INTO #tblBatchSessions
	SELECT 
		mb.batch_Id,'['+string_agg(bs.Module_SessionRecord_Id,',')+']'
	FROM Batch_Sessions bs 
	JOIN module_batches mb ON mb.batch_Id = bs.Batch_Id AND mb.Module_Id = bs.Module_Id
	GROUP BY mb.batch_Id

;WITH cteModuleUserParticipationLog AS (
    SELECT 
		tb.moduleId,
		tb.userId,
        (
			SELECT 
				tb1.sessionId,
				tb1.joinUrl,
				tb1.attendance,
				tb1.comments,
				JSON_QUERY(ISNULL(tb1.sessionParticipationLog,'[]')) as sessionParticipationLog,
				tb1.isByQrCode,
				tb1.scannedOn
			FROM #tblBatchSessionsPrimary tb1
			JOIN #tblBatchSessions ts ON ts.batchId = tb1.batchId AND tb1.sessionId IN (SELECT VALUE FROM OPENJSON(ts.sessionIds))
			where tb.batchId = tb1.batchId 
			AND tb.moduleId = tb1.moduleId 
			AND tb.userId = tb1.userId
			FOR JSON PATH,INCLUDE_NULL_VALUES
		) AS participationLog
    FROM #tblBatchSessionsPrimary tb
    GROUP BY tb.moduleId, tb.userId, tb.batchId
)

INSERT INTO #tblModuleUserParticipationLog
	SELECT 
		moduleId,
		userId,
		JSON_QUERY(ISNULL(participationLog,'[]')) as participationLog
	FROM cteModuleUserParticipationLog

--  SELECT 
-- 	JSON_MODIFY(ma.Participation_Log, '$.sessionParticipationLog', JSON_QUERY(T.participationLog))
--  FROM Module_Audiences ma
--  JOIN #tblModuleUserParticipationLog AS T ON ma.Module_Id= T.moduleId AND ma.User_Id=T.userId


UPDATE ma
    SET ma.Participation_Log=JSON_MODIFY(ma.Participation_Log, '$.sessionParticipationLog', JSON_QUERY(T.participationLog))
FROM Module_Audiences ma
JOIN #tblModuleUserParticipationLog as T on ma.Module_Id= T.moduleId AND ma.User_Id=T.userId

INSERT INTO #tblBatchSessionsSecondary
	SELECT 
		ma.user_Id,
		ma.Module_Id,
		mb.Batch_Id,
		p.sessionId,
		p.joinUrl,
		p.attendance,
		p.comments,
		p.sessionParticipationLog,
		p.isByQrCode,
		p.scannedOn
	FROM Module_Audiences ma
	JOIN Module_Batches mb ON mb.Module_Id = ma.Module_Id
	CROSS APPLY OPENJSON(ma.Participation_Log,'$.additionalParticipationLogs') AS T
	CROSS APPLY OPENJSON(T.value,'$.sessionParticipationLog')
	WITH
	(
		sessionId INT,
		joinUrl NVARCHAR(MAX),
		attendance INT,
		comments NVARCHAR(MAX),
		sessionParticipationLog NVARCHAR(MAX),
		isByQrCode BIT,
		scannedOn NVARCHAR(MAX)
	) p
	WHERE ISJSON(ma.Participation_Log) = 1


;WITH cteModuleUserAdditionalParticipationLog AS (
    SELECT 
		tb.moduleId,
		tb.userId,
		tb.batchId,
        (
			SELECT 
				tb1.sessionId,
				tb1.joinUrl,
				tb1.attendance,
				tb1.comments,
				JSON_QUERY(ISNULL(tb1.sessionParticipationLog,'[]')) as sessionParticipationLog,
				tb1.isByQrCode,
				tb1.scannedOn
			FROM #tblBatchSessionsSecondary tb1
			JOIN #tblBatchSessions ts ON ts.batchId = tb1.batchId AND tb1.sessionId IN (SELECT VALUE FROM OPENJSON(ts.sessionIds))
			where tb.batchId = tb1.batchId 
			AND tb.moduleId = tb1.moduleId 
			AND tb.userId = tb1.userId
			FOR JSON PATH,INCLUDE_NULL_VALUES
		) AS participationLog
    FROM #tblBatchSessionsSecondary tb
    GROUP BY tb.moduleId, tb.userId, tb.batchId
)
INSERT INTO #tblModuleUserAdditionalParticipationLog
	SELECT 
		moduleId,
		userId,
		batchId,
		JSON_QUERY(ISNULL(participationLog,'[]')) as participationLog
	FROM cteModuleUserAdditionalParticipationLog

-- SELECT 
-- 	JSON_MODIFY(ma.Participation_Log, '$.additionalParticipationLogs['+a.[key] COLLATE Latin1_General_BIN2 + N'].sessionParticipationLog',Json_query(T.participationLog))
-- FROM Module_Audiences ma
-- JOIN #tblModuleUserAdditionalParticipationLog AS T ON ma.Module_Id= T.moduleId AND ma.User_Id=T.userId
-- CROSS APPLY OPENJSON(ma.Participation_Log, '$.additionalParticipationLogs')a
-- where T.userId=ma.User_Id 
-- AND T.moduleId=ma.Module_Id
-- AND JSON_VALUE(a.value,'$.batchId') = T.batchId	

UPDATE ma
    SET ma.Participation_Log=JSON_MODIFY(ma.Participation_Log, '$.additionalParticipationLogs['+a.[key] COLLATE Latin1_General_BIN2 + N'].sessionParticipationLog',JSON_QUERY(T.participationLog))
 FROM Module_Audiences ma
 JOIN #tblModuleUserAdditionalParticipationLog AS T ON ma.Module_Id= T.moduleId AND ma.User_Id=T.userId
 CROSS APPLY OPENJSON(ma.Participation_Log, '$.additionalParticipationLogs')a
 where T.userId=ma.User_Id 
 AND T.moduleId=ma.Module_Id
 AND JSON_VALUE(a.value,'$.batchId') = T.batchId	

GO








