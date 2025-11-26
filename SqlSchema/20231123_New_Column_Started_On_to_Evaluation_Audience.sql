IF COL_LENGTH('Evaluation_Audiences', 'Started_On') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences ADD Started_On DateTime;
END

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Started_On') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences_Deleted ADD Started_On DateTime;
END

Go

BEGIN 
    WITH MinUpdatedDates AS (
        SELECT
            ea.Evaluation_Id,
            ea.Evaluation_Run_Id,
            ea.Evaluator_User_Id,
            ea.Evaluation_Category,
            e.Evaluation_Type,
            MIN(er.Updated_On) AS MinUpdatedDate
        FROM
            Evaluation_Audiences ea
            LEFT JOIN Evaluation_Questions eq on ea.Evaluation_Id = eq.Evaluation_Id
            INNER JOIN Evaluations e on e.Evaluation_Id = ea.Evaluation_Id
        INNER JOIN
            Evaluation_Responses er ON
                ea.Evaluation_Id = er.Evaluation_Id
                AND ea.Evaluation_Run_Id = er.Evaluation_Run_Id
                AND ea.Evaluator_User_Id = er.Evaluator_User_Id
		WHERE 
		    (e.Evaluation_Type = 3
            or 
            (e.Evaluation_Type <> 3 AND ea.Evaluation_Category = eq.Evaluation_Category))
        GROUP BY
            ea.Evaluation_Id, ea.Evaluation_Run_Id, ea.Evaluation_category,e.Evaluation_Type, ea.Evaluator_User_Id
    )
    UPDATE ea
	SET Started_On = mud.MinUpdatedDate
    FROM
        Evaluation_Audiences ea
        INNER JOIN Evaluations e on ea.Evaluation_Id = e.Evaluation_Id
    INNER JOIN
        MinUpdatedDates mud ON
            ea.Evaluation_Id = mud.Evaluation_Id
            AND ea.Evaluation_Run_Id = mud.Evaluation_Run_Id
            AND ea.Evaluator_User_Id = mud.Evaluator_User_Id
            AND ea.Evaluation_Category = mud.Evaluation_Category
	  Where  ea.Started_On IS NULL
    AND ea.Evaluation_Status = 1;
END
Go