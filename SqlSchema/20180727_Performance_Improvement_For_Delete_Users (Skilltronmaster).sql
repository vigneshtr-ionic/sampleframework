CREATE FUNCTION [dbo].[UTIL_SplitString] (
      @InputString                  nVARCHAR(max),
      @Delimiter                    nVARCHAR(50)
)

RETURNS @Items TABLE (
      Item                          nVARCHAR(max)
)

AS
BEGIN
      IF @Delimiter = ' '
      BEGIN
            SET @Delimiter = ','
            SET @InputString = REPLACE(@InputString, ' ', @Delimiter)
      END

      IF (@Delimiter IS NULL OR @Delimiter = '')
            SET @Delimiter = ','

--INSERT INTO @Items VALUES (@Delimiter) -- Diagnostic
--INSERT INTO @Items VALUES (@InputString) -- Diagnostic

      DECLARE @Item                 nVARCHAR(max)
      DECLARE @ItemList       nVARCHAR(max)
      DECLARE @DelimIndex     INT

      SET @ItemList = @InputString
      SET @DelimIndex = CHARINDEX(@Delimiter, @ItemList, 0)
      WHILE (@DelimIndex != 0)
      BEGIN
            SET @Item = SUBSTRING(@ItemList, 0, @DelimIndex)
            INSERT INTO @Items VALUES (@Item)

            -- Set @ItemList = @ItemList minus one less item
            SET @ItemList = SUBSTRING(@ItemList, @DelimIndex+1, LEN(@ItemList)-@DelimIndex)
            SET @DelimIndex = CHARINDEX(@Delimiter, @ItemList, 0)
      END -- End WHILE

      IF @Item IS NOT NULL -- At least one delimiter was encountered in @InputString
      BEGIN
            SET @Item = @ItemList
            INSERT INTO @Items VALUES (@Item)
      END

      -- No delimiters were encountered in @InputString, so just return @InputString
      ELSE INSERT INTO @Items VALUES (@InputString)

      RETURN

END

GO


CREATE PROCEDURE [dbo].[DeleteUsers]
	@userIds NVARCHAR(max),
	@dbPointer NVARCHAR(50)
AS

BEGIN

	DELETE FROM User_Collection WHERE User_Id IN (SELECT Item FROM UTIL_SplitString(@userIds, ',')) AND LOWER(DB_Pointer) = LOWER(@dbPointer)

END


GO


