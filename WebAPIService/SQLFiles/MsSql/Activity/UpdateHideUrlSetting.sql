UPDATE Activities
SET Activity_Meta_Information = JSON_MODIFY(Activity_Meta_Information,'$.hideURL',CAST(@hideURl AS BIT))
WHERE
Activity_ID IN (SELECT value FROM string_split(@activityIdsString, ',')) 
AND Activity_Meta_Information IS NOT NULL 
AND Activity_Meta_Information != ''