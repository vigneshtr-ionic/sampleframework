SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- Author:      Arun Jayaraman
-- Create Date: 22nd March 2021
-- Description: Gets min between two values
-- =============================================
CREATE OR ALTER FUNCTION [dbo].[MinOfTwo]
(
    -- Add the parameters for the function here
    @value1 bigint,
	@value2 bigint
)
RETURNS bigint
AS
BEGIN
	IF @value2 < @value1 
		RETURN @value2
	RETURN ISNULL(@value1, @value2)
END
GO


