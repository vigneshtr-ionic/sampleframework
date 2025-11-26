-- Add a 'averageGrade' property set to value of 'grade' property
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				JSON_MODIFY(User_Response_MetaData, '$.averageGrade', 0), 
				'strict $.averageGrade', 
				JSON_VALUE(R.User_Response_MetaData, '$.grade')
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
WHERE	   Q.Question_Context_Type = 2  
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.averageGrade') IS NULL

GO

-- Add an 'allComments' property and set to value of 'comments' property
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				JSON_MODIFY(User_Response_MetaData, '$.allComments', ''), 
				'strict $.allComments', 
				JSON_VALUE(R.User_Response_MetaData, '$.comment')
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
WHERE	   Q.Question_Context_Type = 2  
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.allComments') IS NULL

GO

-- Add a 'gradedByUserId' property and set to value of module author
UPDATE     Question_User_Responses
SET		   User_Response_MetaData = 
			JSON_MODIFY(
				User_Response_MetaData, 
				'$.gradedByUserId', 
				M.Module_Author
			)
FROM	   Question_User_Responses R
INNER JOIN Question_Collection Q ON R.Question_Id = Q.Question_Id 
INNER JOIN Activities ACT ON ACT.Activity_ID = Q.Question_Context_Id
INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = ACT.Activity_ID
INNER JOIN Modules M ON M.Module_ID = MAM.Module_ID
WHERE	   Q.Question_Context_Type = 2   -- ASSN QUESTION
AND        ACT.Activity_Type_ID = 2      -- ASSN
AND		   R.User_Response_MetaData IS NOT NULL AND LEN(R.User_Response_MetaData) > 0
AND        ISJSON(R.User_Response_MetaData) = 1
AND		   JSON_VALUE(R.User_Response_MetaData, '$.gradedByUserId') IS NULL

GO