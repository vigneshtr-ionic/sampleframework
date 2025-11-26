-- To update value property in Choices JSON --
UPDATE eq set Choices =
(
	select 
	id,
	ref,
	label,
	value
	from
	OPENJSON(Choices)
	WITH
	(
		id nvarchar(1000) '$.id',
		ref nvarchar(1000) '$.ref',
		label nvarchar(1000) '$.label',
		value nvarchar(1000) '$.label'
	)
	FOR JSON PATH
) 
FROM Evaluation_Questions eq
JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
eq.Evaluation_Question_Type = 3 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> ''
GO

-- To update choices for Yes/No Type Question --
UPDATE eq set Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]'
FROM Evaluation_Questions eq
JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
eq.Evaluation_Question_Type = 2 AND ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> ''
GO

UPDATE eq set Group_Name = N'Section 1'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			ev.Evaluation_Type = 1 AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Group_Name IS NULL
GO