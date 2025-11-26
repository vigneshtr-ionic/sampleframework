CREATE OR ALTER PROCEDURE [dbo].[GetModuleUserIdsForAutoReset]
(
    -- Add the parameters for the stored procedure here
    @moduleId int = 0
)
AS
BEGIN
    -- SET NOCOUNT ON added to prevent extra result sets from
    -- interfering with SELECT statements.
    SET NOCOUNT ON
	DECLARE @resetCreatedDate datetime2;
	DECLARE @resetDelayInDays int;

	SET @resetCreatedDate = CAST((SELECT JSON_VALUE(Module_Metadata, '$.resetCreatedDate') FROM Modules WHERE Module_Id = @moduleId) as datetime2);
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);

	IF @resetDelayInDays >= 1 AND @resetCreatedDate is not null
	BEGIN
		SELECT Module_Audiences.User_Id
		FROM Module_Audiences
		INNER JOIN Users on Users.User_Id = Module_Audiences.User_Id
		Where Module_ID = @moduleId
		and Users.User_Status in (1, 3)
		and (
			DATEDIFF(DAY, 
				CASE WHEN @resetCreatedDate > Published_On THEN
					@resetCreatedDate
				ELSE
					Published_On
				END
			, GETUTCDATE()) % @resetDelayInDays
		) = 0
		and (
			DATEDIFF(DAY, 
				CASE WHEN @resetCreatedDate > Published_On THEN
					@resetCreatedDate
				ELSE
					Published_On
				END
			, GETUTCDATE())
		) > 0
	END
	ELSE
	BEGIN
		SELECT TOP 0 NULL [User_Id]
	END
END
GO


