UPDATE oldEQ
	SET 
		oldEQ.Question_Order = newEQ.newQuestionOrder
    FROM Evaluation_Questions oldEQ 
    INNER JOIN evaluations eval ON eval.evaluation_id = oldEQ.evaluation_id
    JOIN 
        (
            SELECT 
                eq.evaluation_id,
                eq.Evaluation_Question_Id, 
                ROW_NUMBER() OVER (PARTITION BY eq.evaluation_id ORDER by id, Question_Order) AS newQuestionOrder 
            FROM Evaluation_Questions eq
            INNER JOIN 
                (
                    SELECT evaluation_id,
                        ROW_NUMBER() OVER (PARTITION BY evaluation_id ORDER BY MIN(Evaluation_Question_Id)) AS id, group_Name AS sectionName 
                    FROM Evaluation_Questions 
                    GROUP BY Evaluation_Id, Group_Name
                ) tmpSections  
            ON tmpSections.sectionName = Group_Name
            AND eq.evaluation_id = tmpSections.evaluation_id
        ) newEQ 
    ON oldEQ.Evaluation_Id = newEQ.Evaluation_Id 
        AND oldEQ.Evaluation_Question_Id = newEQ.Evaluation_Question_Id