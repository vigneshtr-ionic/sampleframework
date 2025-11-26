WITH parsed_users AS (
    SELECT 
        (user_data->>'UserId')::INT AS user_id,
        user_data->>'FirstName' AS first_name,
        user_data->>'LastName' AS last_name,
        user_data->>'Email' AS email,
        user_data->>'Password' AS password,
        user_data->>'SaltString' AS salt_string,
        user_data->>'DBPointer' AS db_pointer
    FROM jsonb_array_elements(@usersJson::jsonb) AS user_data
)

UPDATE user_collection uc
SET 
    first_name = pu.first_name,
    last_name = pu.last_name,
    email = COALESCE(NULLIF(pu.email, ''), uc.email),
    password = COALESCE(NULLIF(pu.password, ''), uc.password),
    salt_string = COALESCE(NULLIF(pu.salt_string, ''), uc.salt_string)
FROM parsed_users pu
WHERE uc.user_id = pu.user_id 
AND uc.db_pointer = pu.db_pointer;