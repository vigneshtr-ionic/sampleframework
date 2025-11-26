UPDATE Activities
SET Activity_Meta_Information = jsonb_set(
    Activity_Meta_Information,
    '{hideURL}', 
    to_jsonb(CAST(@hideURl AS BOOLEAN))
)
WHERE
    Activity_ID IN (SELECT value FROM string_split(@activityIdsString, ','))
    AND Activity_Meta_Information IS NOT NULL;