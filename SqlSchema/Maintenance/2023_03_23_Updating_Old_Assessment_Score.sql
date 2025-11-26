DROP TABLE IF EXISTS #tblUserGrade
DROP TABLE IF EXISTS #minEvaluatorCountForQuestion
DROP TABLE IF EXISTS #averageQuestionGrade

CREATE TABLE #tblUserGrade
(
    gradedByUserId INT,
    gradedOn NVARCHAR(max),
    grade DECIMAL(18,2),
	questionId INT,
	userId INT,
    rowNumber INT
);

CREATE TABLE #minEvaluatorCountForQuestion
(
	minEvaluatorCount INT,
	questionId INT,
	activityId INT
);

CREATE TABLE #averageQuestionGrade
(
	averageGrade DECIMAL(18,2),
	questionId INT,
	userId INT
);

INSERT INTO #minEvaluatorCountForQuestion
	SELECT 
		JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount'),
		qc.Question_Id AS questionId,a.Activity_ID AS activityId
    FROM Activities a
    JOIN Question_Collection qc ON a.Activity_Id = qc.Question_Context_Id
    JOIN Question_User_Responses qur ON qc.Question_Id = qur.Question_Id
	WHERE a.Activity_Type_Id=2
	AND ISJSON(a.Activity_Meta_Information)=1
	GROUP BY JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount'),qc.Question_Id,a.Activity_ID

INSERT INTO #tblUserGrade
	SELECT 
		gradedByUserId,gradedOn,grade,qur.Question_Id AS questionId,qur.User_Id AS userId,
		ROW_NUMBER() OVER(PARTITION BY mc.activityId,qur.Question_Id,qur.User_Id ORDER BY gradedOn,gradedByUserId) AS rowNumber
	FROM Question_User_Responses qur
	JOIN #minEvaluatorCountForQuestion mc ON mc.questionId=qur.Question_Id
	OUTER APPLY 
	(
   		SELECT 
       		gradedByUserId,gradedOn,grade
   		FROM OPENJSON(qur.User_Response_MetaData,N'$.additionalEvaluations')
   		WITH
   		(
       		gradedByUserId INT,
       		gradedOn NVARCHAR(max),
       		grade DECIMAL(18,2)
   		) 
   		UNION
   		SELECT JSON_VALUE(qur.User_Response_MetaData,'$.gradedByUserId'),
   		JSON_VALUE(qur.User_Response_MetaData,'$.gradedOn'),
   		JSON_VALUE(qur.User_Response_MetaData,'$.grade')
	)AS additionalEvaluations
	WHERE grade IS NOT NULL
	AND ISJSON(qur.User_Response_MetaData) = 1

INSERT INTO #averageQuestionGrade
SELECT 
	CAST(AVG(grade) AS decimal(18, 2)) AS averageGrade , tug.questionId AS questionId,tug.userId AS userId
FROM #tblUserGrade tug 
JOIN #minEvaluatorCountForQuestion mc ON mc.questionId = tug.questionId 
WHERE rowNumber <= mc.minEvaluatorCount
GROUP BY tug.questionId,tug.userId

UPDATE qur SET qur.User_Response_MetaData = JSON_MODIFY(qur.User_Response_MetaData,'$.averageGrade',ag.averageGrade)
FROM Question_User_Responses qur
JOIN #averageQuestionGrade ag ON qur.Question_Id=ag.questionId and qur.User_Id=ag.userId
WHERE ISJSON(qur.User_Response_MetaData) = 1

GO
