DECLARE @isShowUserDetailsEnabled BIT = 0;
IF EXISTS 
(
	SELECT 1
	FROM Application_Settings
	WHERE Setting_Id = 33
	AND
	ISJSON(Setting_Value) = 1
	AND
	JSON_QUERY(Setting_Value, '$.webEntitlements') IS NOT NULL
	AND
	JSON_QUERY(Setting_Value, '$.webEntitlements') <> ''
	AND
	(	
	    JSON_VALUE(Setting_Value, '$.webEntitlements.toShowUserDetails') = CAST(1 AS BIT) 
	    OR
	    JSON_VALUE(Setting_Value, '$.webEntitlements.toShowUserDetailsForApprovalWorkflow') = CAST(1 AS BIT)
	)
)
BEGIN
	SET @isShowUserDetailsEnabled = 1;
END                           
SELECT @isShowUserDetailsEnabled AS isShowUserDetailsEnabled