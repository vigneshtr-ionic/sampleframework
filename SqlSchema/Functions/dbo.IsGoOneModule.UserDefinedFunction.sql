CREATE OR ALTER   FUNCTION [dbo].[IsGoOneModule]
(
    @ModuleId INT
)
RETURNS BIT
AS
BEGIN
    -- Declare the return variable here
    DECLARE @IsGo1Module INT = 0;

    SELECT @IsGo1Module = CAST (JSON_VALUE(P.Meta_Data, '$.isGoOneModule') AS BIT) FROM Modules
	INNER JOIN MOOC_Partners P ON P.Partner_Id = JSON_VALUE(Module_Metadata, '$.moduleCourseType')
	WHERE Module_Type = 1
	AND Module_Metadata IS NOT NULL AND Module_Metadata <> '' AND ISJSON(Module_Metadata) = 1
	AND P.Meta_Data IS NOT NULL AND P.Meta_Data <> '' AND ISJSON(P.Meta_Data) = 1 AND Modules.Module_ID = @ModuleId

    -- Return the result of the function
    RETURN @IsGo1Module;
END
GO
