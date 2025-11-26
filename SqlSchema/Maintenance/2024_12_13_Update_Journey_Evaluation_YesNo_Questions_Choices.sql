
UPDATE eq SET 
Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]',
Group_Name = N'Section 1'
	FROM Evaluation_Questions eq 
	WHERE Evaluation_Question_Type=2 AND 
	Evaluation_Question_Sub_Type IS NULL AND 
	Choices IS NULL AND
	Evaluation_Id IN ( 
		SELECT Evaluation_Id FROM evaluations WHERE Evaluation_Type=4 and TypeFormId IS NOT NULL )

Go