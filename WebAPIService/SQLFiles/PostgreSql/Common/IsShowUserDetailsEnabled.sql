SELECT
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM Application_Settings
            WHERE 
                Setting_Id = 33
                AND jsonb_typeof(Setting_Value::jsonb) = 'object'
                AND jsonb_path_exists(Setting_Value::jsonb, '$.webEntitlements')
                AND (
                    jsonb_extract_path_text(Setting_Value::jsonb, 'webEntitlements', 'toShowUserDetails') = 'true'
                    OR jsonb_extract_path_text(Setting_Value::jsonb, 'webEntitlements', 'toShowUserDetailsForApprovalWorkflow') = 'true'
                )
        ) THEN true
        ELSE false
    END AS isShowUserDetailsEnabled;
