CREATE OR ALTER FUNCTION MaskString
(
    @inputString NVARCHAR(300),
	@maskText CHAR(1),
	@checkForNumeric BIT = 0
)
RETURNS NVARCHAR(300)
AS
BEGIN
	IF @inputString is not null AND @inputString <> '' AND LEN(@inputString) > 2
	BEGIN
		DECLARE @strLength INT = LEN(@inputString)

		IF @inputString LIKE '%_@__%.__%'
		BEGIN
			DECLARE @lenAfter@ INT = LEN(SUBSTRING(@inputString,CHARINDEX('@',@inputString),LEN(@inputString)))
		
			RETURN STUFF(@inputString, 2, CHARINDEX('@',@inputString) - 2, REPLICATE(@maskText, @strLength - @lenAfter@ - 1))
		END
		ELSE IF ISNUMERIC(@inputString) = 1 and @checkForNumeric = 1 AND LEN(@inputString) > 3
		BEGIN
			RETURN STUFF(@inputString, 2, @strLength - 3, REPLICATE(@maskText, @strLength - 3))
		END
		ELSE
		BEGIN
			RETURN STUFF(@inputString, 2, @strLength - 2, REPLICATE(@maskText, @strLength - 2))
		END
	END
	
	RETURN @inputString
END

GO


