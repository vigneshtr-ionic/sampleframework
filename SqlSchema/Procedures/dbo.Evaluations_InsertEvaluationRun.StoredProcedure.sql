SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

 CREATE OR ALTER PROCEDURE [dbo].[Evaluations_InsertEvaluationRun]

	@evaluationId INT,

	@evaluationRunType INT,

	@evaluationRunEntityId INT,

	@evaluationRunDescription NVARCHAR(200),

	@evaluationRunLaunchDate DATETIME,

	@audienceCount INT,

	@audienceCompleted INT,

	@userAttributes NVARCHAR(MAX),

	@localeText NVARCHAR(MAX),
 
	@evaluationEndDate DATETIME

AS

BEGIN



DECLARE @evaluationRunId INT

IF EXISTS (

	SELECT 1

	FROM Evaluation_Runs

	WHERE Evaluation_Id = @evaluationId

		AND Evaluation_Run_Type = @evaluationRunType

		AND Evaluation_Run_Entity_Id = @evaluationRunEntityId

		AND Evaluation_Run_Entity_Id IS NOT NULL
)
    BEGIN

        UPDATE Evaluation_Runs
		
		SET 
		
		Evaluation_Run_Description = @evaluationRunDescription,

        Evaluation_Run_Launch_Date = @evaluationRunLaunchDate,

		Audience_Count = @audienceCount,

		Audience_Completed = @audienceCompleted,

		User_Attributes = @userAttributes,

		Locale_Text = @localeText,

		Evaluation_End_Date = @evaluationEndDate,

		Updated_On = GETUTCDATE()

        WHERE Evaluation_Id = @evaluationId

          AND Evaluation_Run_Type = @evaluationRunType

          AND Evaluation_Run_Entity_Id = @evaluationRunEntityId;
    END

ELSE

BEGIN

INSERT INTO Evaluation_Runs

(

	Evaluation_Id,

	Evaluation_Run_Type,

	Evaluation_Run_Entity_Id,

	Evaluation_Run_Description,

	Evaluation_Run_Launch_Date,

    Audience_Count,

    Audience_Completed,

	User_Attributes,

    Updated_On,

	Locale_Text,

	Evaluation_End_Date

)

VALUES

(

	@evaluationId,

	@evaluationRunType,

	@evaluationRunEntityId,

	@evaluationRunDescription,

	@evaluationRunLaunchDate,

    @audienceCount,

    @audienceCompleted,

	@userAttributes,

    GETUTCDATE(),

	@localeText,

	@evaluationEndDate

)

END

SET @evaluationRunId = (SELECT CAST(SCOPE_IDENTITY() AS INT));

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

	@evaluationRunId,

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



DECLARE @entityId INT

DECLARE @evaluationType INT



select @entityId = Evaluation_Entity_Id,@evaluationType = Evaluation_Type from Evaluations where Evaluation_Id = @evaluationId



IF @evaluationType = 1

BEGIN

	INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Module_Audiences 

	where 

	Module_ID = @entityId AND

	(

		@evaluationRunEntityId is null 

		or 

		(

			Audience_Metadata is not null and 

			Audience_Metadata <> '' and 

			ISJSON(Audience_Metadata) > 0 and 

			CAST(JSON_VALUE(Audience_Metadata,'$.batchId') as int) = @evaluationRunEntityId

		)

	)

END

IF NULLIF(@userAttributes,'') is null

BEGIN

	 UPDATE Evaluation_Runs SET User_Attributes = 

	 (

		select Target_Criteria from Evaluations where Evaluation_Id = @evaluationId

	 ) 

	 where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId

END





IF @evaluationType = 4

BEGIN 

INSERT INTO Evaluation_Audiences

	(

		Evaluation_Id,

		Evaluation_Run_Id,

		Evaluator_User_Id,

		Evaluatee_User_Id,

		Evaluation_Category,

		Evaluation_Status,

		Updated_On

	)

	select

	@evaluationId,

	@evaluationRunId,

	User_Id,

	User_Id,

	1,

	0,

	GETUTCDATE()

	from

	Journey_Users 

	where 

	Journey_Id = @entityId AND

	@evaluationRunEntityId is null 

END



select  @evaluationRunId;



END
GO