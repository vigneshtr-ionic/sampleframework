CREATE OR ALTER PROCEDURE Evaluations_AddTypeFormQuestionsFromResponseJson
	@evaluationId INT,
	@json NVARCHAR(MAX)
AS
BEGIN

		WITH cteGroups 
		AS
		(
			select
			Title as groupName,
			type,
			fields
			FROM OPENJSON (@json,'$.fields')  
			WITH 
			(   
				title NVARCHAR(4000) '$.title',
				type VARCHAR(100) '$.type',
				fields NVARCHAR(MAX) '$.properties.fields' AS JSON
			)
			where type = 'group'
		)
		INSERT INTO Evaluation_Questions
		(
			Evaluation_Id,
			External_Question_Id,
			Evaluation_Category,
			Evaluation_Question,
			Evaluation_Question_Type,
			Points,
			Choices,
			Group_Name,
			Updated_On
		)
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when type = 'rating' then 1
			when type = 'yes_no' then 2
			when type = 'multiple_choice' then 3
			when type = 'long_text' then 4
			when type = 'short_text' then 4
		end,
		steps,
		choices,
		null as groupName,
		GETUTCDATE()
		FROM OPENJSON (@json,'$.fields')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)
		where type <> 'group'
		UNION ALL
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when groupFields.type = 'rating' then 1
			when groupFields.type = 'yes_no' then 2
			when groupFields.type = 'multiple_choice' then 3
			when groupFields.type = 'long_text' then 4
			when groupFields.type = 'short_text' then 4
		end,	
		steps,
		choices,
		groupName,
		GETUTCDATE()
		FROM 
		cteGroups CROSS APPLY
		OPENJSON (fields,'$')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)groupFields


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
			eq.Evaluation_Question_Type = 3 AND ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND ev.Evaluation_Id = @evaluationId

			-- To update choices for Yes/No Type Question --
			UPDATE eq set Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			eq.Evaluation_Question_Type = 2 AND ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Choices IS NULL AND ev.Evaluation_Id = @evaluationId


			UPDATE eq set Group_Name = N'Section 1'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Group_Name IS NULL
			 AND ev.Evaluation_Id = @evaluationId

		-- Insert Aggregates For Evaluation level
		DECLARE @loopCounter INT = 1
		WHILE @loopCounter <= 3
		BEGIN
			INSERT INTO Evaluation_Aggregations
			(
				Evaluation_Id,
				Evaluation_Run_Id,
				Evaluation_Question_Id,
				External_Question_Id,
				Aggregation_Type,
				Aggregation_Value,
				Choices,
				Updated_On
			)
			select
			Evaluation_Id,
			null,
			Evaluation_Question_Id,
			External_Question_Id,
			@loopCounter,
			0,
			case 
			when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 
			(
				(
					select cast(n as varchar(3)) as label,0 as aggregateValue 
					from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points
					FOR JSON PATH
				)
			) 
			when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 
			(
				(
					select * from
					(
						select 'yes' as label,0 as aggregateValue
						UNION
						select 'no' as label,0 as aggregateValue
					)a
					FOR JSON PATH
				)
			)
			when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then
			(
				select label, 0 as aggregateValue

				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(500) '$.label'
				)

				FOR JSON PATH
			)

			end,
			GETUTCDATE()
			from Evaluation_Questions
			WHERE Evaluation_Id =  @evaluationId

			SET @loopCounter = @loopCounter + 1
		END
END
GO