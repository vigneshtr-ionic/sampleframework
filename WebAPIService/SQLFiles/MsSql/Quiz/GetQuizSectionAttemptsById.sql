;WITH QuizIds AS (
    select value as quizId FROM string_split(@quizIdString, ',')
),
FilteredAnswers AS (
    SELECT 
        QPA.Quiz_Id,
        QPA.Question_No,
        QPA.Participant_Answer_Data,
        QPA.Is_Correct,
        QQO.Section_Name,
        QQO.Difficulty_Level
    FROM 
        Quiz_Participant_Answers QPA
    JOIN 
        Quiz_Question_Objects QQO ON QPA.Question_No = QQO.Question_No
    join QuizIds t on t.quizId = QPA.Quiz_Id and t.quizId = QQO.Quiz_Id
    WHERE 
        QPA.Participant_Answer_Data IS NOT NULL
	    AND CHARINDEX('{',QPA.Participant_Answer_Data) = 1
        AND QPA.Participant_Answer_Data <> '{"answers":[]}'
),
AnswerCounts AS (
    SELECT 
        Section_Name,
        Difficulty_Level,
        COUNT(1) AS TotalCount,
        SUM(CASE WHEN Is_Correct = 1 THEN 1 ELSE 0 END) AS CorrectCount
    FROM 
        FilteredAnswers
    GROUP BY 
        Section_Name, Difficulty_Level
)
SELECT 
    Section_Name AS sectionName,
    Difficulty_Level AS difficultyLevel,
    TotalCount,
    CorrectCount
FROM 
    AnswerCounts
ORDER BY 
    Section_Name;