DELETE
  FROM user_device_notification_register 
  WHERE global_row_id NOT IN 
  (
    SELECT global_row_id 
    FROM (
        SELECT global_row_id,user_id,max(updated_on) over (partition by user_id) as maxupdatedon 
        FROM user_device_notification_register 
        ) as subquery 
    WHERE updated_on = maxupdatedon 
  );


CREATE UNIQUE INDEX UQ_UserId ON user_device_notification_register(user_id);
GO