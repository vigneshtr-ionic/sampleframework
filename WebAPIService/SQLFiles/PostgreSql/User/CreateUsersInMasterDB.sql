WITH parsed_users AS (
    SELECT 
        (user_data->>'UserId')::INT AS user_id,
        user_data->>'UserName' AS user_name,
        user_data->>'FirstName' AS first_name,
        user_data->>'LastName' AS last_name,
        user_data->>'Email' AS email,
        user_data->>'Password' AS password,
        user_data->>'SaltString' AS salt_string,
        user_data->>'DBPointer' AS db_pointer,
        (user_data->>'AuthType')::INT AS auth_type
    FROM jsonb_array_elements(@usersJson::jsonb) AS user_data
)

INSERT INTO user_collection (user_id, user_name, first_name, last_name, email, password, salt_string, db_pointer, auth_type, created_on)
SELECT 
    user_id,
    user_name,
    first_name,
    last_name,
    email,
    password,
    salt_string,
    db_pointer,
    auth_type,
    NOW()
FROM parsed_users
ON CONFLICT (user_id, db_pointer)
