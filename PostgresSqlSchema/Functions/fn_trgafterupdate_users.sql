CREATE OR REPLACE FUNCTION public.fn_trgafterupdate_users()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$

DECLARE
    var_ColumnEncrytpionEnabled VARCHAR(50);
    var_Query TEXT;
BEGIN
    INSERT INTO public.users_status_log (user_id, old_user_status, new_user_status, changed_on, updated_on)
    SELECT
        inserted.user_id, deleted.user_status, inserted.user_status, timezone('UTC', CURRENT_TIMESTAMP(6)), timezone('UTC', CURRENT_TIMESTAMP(6))
        FROM inserted
        INNER JOIN deleted
            ON inserted.user_id = deleted.user_id
        WHERE inserted.user_status <> deleted.user_status;
   
    SELECT (Setting_Value::json)->>'piiDataEncyrpted' into var_ColumnEncrytpionEnabled From Application_Settings Where Setting_Id = 41;
    
    
    IF (('true' <> var_ColumnEncrytpionEnabled) AND (select (Setting_Value::json)->>'maskInActiveUsers'::boolean from Application_Settings where Setting_Id = 41) = true) then
    	
    		DROP TABLE IF EXISTS t$tblUserIds;
    		CREATE TABLE t$tblUserIds
    			(
    				User_Id INT
    			);
    
    		INSERT INTO t$tblUserIds
    		SELECT
    		User_Id
    		FROM inserted
    		WHERE User_Status = 2;
    
    		
    		Update
    		Users
    		SET
    		First_Name = mask_string(First_Name,'X'),
    		Last_Name = mask_string(Last_Name,'X'),
    		Email = mask_string(Email,'X'),
    		Mobile_Number = mask_string(Mobile_Number,'X', true)
    		WHERE User_Id IN
    			(
    				SELECT
    				User_Id
    				FROM t$tblUserIds
    			);
    		
    	
        end if;
    RETURN NULL;
    DROP TABLE IF EXISTS t$tblUserIds;
    
    
    
END
$function$
;