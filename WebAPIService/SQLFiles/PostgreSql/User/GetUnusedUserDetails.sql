WITH active_users_count AS (
    SELECT COUNT(1) AS active_user_count
    FROM Users
    WHERE User_Status = @userStatusActive
),
app_config AS (
    SELECT Native_Apps AS app_config_json
    FROM Organization_Information
),
client_android_app_url AS (
    SELECT 
        COALESCE((
            SELECT Native_Apps->'appConfig'->>'appStoreUrl' 
			FROM Organization_Information 
			WHERE Native_Apps->'appConfig'->>'appType'= 'Android'
        ), '') AS client_android_app_url
    FROM app_config
),
tblUserIds AS (
    SELECT unnest(string_to_array(@userIds, ','))::int AS userId
)
SELECT 
    U.User_Id AS userId,
    U.First_Name AS firstName,
    U.Last_Name AS lastName,
    U.User_Name AS userName,
    COALESCE(U.User_Preferred_Language, 'en') AS userPreferredLanguage,
    ac.active_user_count AS activeUserCount,
    U.Email AS email,
    caau.client_android_app_url AS clientAndroidAppUrl
FROM 
    Users U
    INNER JOIN tblUserIds AS UIds ON U.User_Id = UIds.userId
    CROSS JOIN active_users_count AS ac
    CROSS JOIN client_android_app_url AS caau
WHERE 
    U.Email IS NOT NULL 
    AND U.Email <> @emptyEmail;