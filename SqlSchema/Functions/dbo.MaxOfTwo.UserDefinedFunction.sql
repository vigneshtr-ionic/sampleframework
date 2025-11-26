SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets max between two values
-- =============================================
CREATE OR ALTER FUNCTION [dbo].[MaxOfTwo]
(
    -- Add the parameters for the function here
    @value1 bigint,
	@value2 bigint
)
RETURNS int
AS
BEGIN
	IF @value1 > @value2 
		RETURN @value1
	RETURN ISNULL(@value2, @value1)
END
GO


