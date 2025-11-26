UPDATE Modules
SET
    Removed_On = CASE
                     WHEN Is_Retired = 1 AND Retired_On IS NULL THEN Updated_On
                     ELSE Retired_On
                 END,
    Retired_On = CASE
                     WHEN Is_Retired = 1 AND Retired_On IS NULL THEN Updated_On
                     ELSE Retired_On
                 END
WHERE
    Is_Retired = 1 AND (Retired_On IS NULL OR Removed_On IS NULL);
GO