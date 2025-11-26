Declare @lockedUser int=3;
DECLARE @configFieldCount INT;

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
CREATE TABLE #tblApprovalUsers (
    User_Id INT 
);

IF (@isSuperAdmin = 1)
BEGIN
    INSERT INTO #tblApprovalUsers (User_Id)
    SELECT DISTINCT ua.User_Id
    FROM User_Approval ua
	JOIN Users u ON ua.User_Id = u.User_Id
    where u.user_status=@lockedUser
	ORDER BY ua.User_Id 
	OFFSET @offset ROWS 
	FETCH NEXT @fetchCount ROWS ONLY;
END
ELSE
BEGIN
    SELECT @configFieldCount = COUNT(DISTINCT fieldId)
    FROM OPENJSON(@config)
    WITH ( fieldId INT '$.fieldId' );

    WITH Config AS (
    SELECT 
        cfg.fieldId,
       COALESCE(j.value, '') AS FieldValue
    FROM OPENJSON(@config)
    WITH (
        fieldId INT '$.fieldId',
        listItemIds NVARCHAR(MAX) '$.listItemIds' AS JSON
    ) cfg
      OUTER APPLY OPENJSON(cfg.listItemIds) AS j
    ),
    UserMatches AS (
        SELECT DISTINCT 
            ua.User_Id,
            uma.Field_Id
        FROM User_Approval ua
        INNER JOIN Users u 
            ON ua.User_Id = u.User_Id 
            AND u.User_Status = @lockedUser
        INNER JOIN User_Meta_Data uma 
            ON uma.User_Id = ua.User_Id
        INNER JOIN Config c 
            ON uma.Field_Id = c.fieldId
            AND (
                (@specificFieldValue IS NULL AND uma.Field_Value = c.FieldValue)
                OR (@specificFieldValue IS NOT NULL AND uma.Field_Value = @specificFieldValue)
            )
    )
    INSERT INTO #tblApprovalUsers (User_Id)
    SELECT um.User_Id
    FROM UserMatches um
    GROUP BY um.User_Id
    HAVING COUNT(DISTINCT um.Field_Id) =  @configFieldCount --Check if all fields and any one listitem matches
    ORDER BY um.User_Id
    OFFSET @offset ROWS 
    FETCH NEXT @fetchCount ROWS ONLY;

END;

SELECT 
    u.User_Id AS UserId,
    u.User_Name AS UserName,
    u.Email AS Email,
    u.Display_Name AS DisplayName,
    u.Mobile_Number AS MobileNumber,
    DATEADD(MINUTE, ISNULL(@timezoneOffsetInMins, 330), u.Created_On) AS CreatedOn,
    j.userFields As UserFields
FROM #tblApprovalUsers tba
JOIN Users u 
    ON u.User_Id = tba.User_Id
CROSS APPLY (
    SELECT 
        omd.Field_ID AS fieldId,
        omd.Field_Name AS fieldName,
        CASE WHEN omd.Field_Type='string' THEN uma.Field_Value
		ELSE 
		COALESCE(udl.List_Item_Value,'') 
		END AS fieldValue
 	 FROM #tblApprovalUsers tba
    INNER JOIN User_Meta_Data uma on uma.User_Id=tba.User_Id
    INNER JOIN Organisation_Meta_Data_Definitions omd 
        ON omd.Field_ID = uma.Field_Id 
    LEFT JOIN User_Defined_Fields_List_Master udl 
    ON udl.Field_Id = uma.Field_ID
   AND TRY_CAST(udl.List_Item_Id AS NVARCHAR(50)) = NULLIF(uma.Field_Value, '')
    WHERE uma.User_Id = u.User_Id
    FOR JSON PATH  
) j(userFields);