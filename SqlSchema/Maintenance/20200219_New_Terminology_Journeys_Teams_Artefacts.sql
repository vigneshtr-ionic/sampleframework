
-- Added by Vasanth for DIS-3513 - START

-- Utility PROCEDURE to add a new Terminology item to existing set
CREATE OR ALTER PROCEDURE UTIL_CheckAndAddNewTerminology
	@TermIdentifier AS NVARCHAR(200),
	@TermConfig AS NVARCHAR(MAX)
AS
BEGIN

	IF NOT EXISTS (SELECT * FROM Organization_Information where Terminology_Information LIKE CONCAT('%',@TermIdentifier,'%'))
	BEGIN
		PRINT 'Adding Terminology for "' + @TermIdentifier + '"...';
		DECLARE @Terminology NVARCHAR(MAX);
		SELECT @Terminology = Terminology_Information FROM Organization_Information;
	
		IF OBJECT_ID('tempdb..#Terminology_By_Language') IS NOT NULL
		DROP TABLE #Terminology_By_Language

		SELECT x.[Key] AS Term_Identifier, x.[Value]  AS Term_Config
		INTO #Terminology_By_Language
		FROM OPENJSON(@Terminology, '$') AS x;

		UPDATE #Terminology_By_Language
		SET Term_Config = JSON_MODIFY(Term_Config, 'append $', JSON_QUERY(@TermConfig));

		SET @Terminology = '';
		SELECT @Terminology = 
			@Terminology + CONCAT('"', Term_Identifier, '": ', Term_Config, ',') 
		FROM #Terminology_By_Language;

		SET @Terminology = '{' + SUBSTRING(@Terminology, 0, LEN(@Terminology)) + '}';

		UPDATE Organization_Information
		SET Terminology_Information = @Terminology;

		PRINT 'Terminology added for "' + @TermIdentifier + '"!';
	END
	ELSE
	BEGIN
		PRINT 'Terminology for "' + @TermIdentifier + '" already added!';
	END

END

GO

-- Adding Terminology entry for "Journey"
EXEC UTIL_CheckAndAddNewTerminology 'term_journey', '{
      "itemIdentifier": "term_journey",
      "itemName": "Journey",
      "singularForm": "Journey",
      "pluralForm": "Journey",
      "examples": [
        "Learning Path",
        "Learning Journey"
      ]
    }'
GO 

-- Adding Terminology entry for "Team"
EXEC UTIL_CheckAndAddNewTerminology 'term_team', '{
      "itemIdentifier": "term_team",
      "itemName": "Team",
      "singularForm": "Team",
      "pluralForm": "Teams",
      "examples": [
        "Learning Tribes",
        "Groups"
      ]
    }'
GO

-- Adding Terminology entry for "Artefact"
EXEC UTIL_CheckAndAddNewTerminology 'term_artefact', '{
      "itemIdentifier": "term_artefact",
      "itemName": "Artefact",
      "singularForm": "Artefact",
      "pluralForm": "Artefacts",
      "examples": [
        "Web-crawled Content",
        "Web Artefacts"
      ]
    }'
GO

-- Update Journey term in Journey Email settings desc
UPDATE Constants_Email_Types 
SET Email_Type_Description = 'A {term_journey_1} has been assigned to {term_learner_n}'
WHERE Email_Type_Id = 52 AND Email_Type_Description NOT LIKE '%term_journey_1%'
GO

-- Update Journey term in Journey Email settings Subject
UPDATE Constants_Email_Types 
SET Email_Subject = 'A {{journeyTerminology}} has been assigned to you'
WHERE Email_Type_Id = 52 AND Email_Subject NOT LIKE '%{{journeyTerminology}}%'
GO

-- Update Journey term in Journey Email settings placeholders
UPDATE Constants_Email_Types 
SET Email_Placeholders = Email_Placeholders + ',journeyTerminology'
WHERE Email_Type_Id = 52 AND Email_Placeholders NOT LIKE '%journeyTerminology%'
GO

-- Update Artefact terminology in Leaderboard points
UPDATE Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions[25].description', 'Completion of an article {term_artefact_1} by a {term_learner_1}') 
where Setting_Id = 18 
AND JSON_VALUE(Setting_Value, '$.pointsTableDefinitions[25].description') = 'Completion of an article artifact by a {term_learner_1}'
GO
UPDATE Application_Settings 
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.pointsTableDefinitions[26].description', 'Completion of a video {term_artefact_1} by a {term_learner_1}') 
where Setting_Id = 18 
AND JSON_VALUE(Setting_Value, '$.pointsTableDefinitions[26].description') = 'Completion of a video artifact by a {term_learner_1}'
GO

-- Added by Vasanth for DIS-3513 - END
