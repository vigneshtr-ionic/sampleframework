SELECT
    team_name AS teamName,
    team_id AS teamId
FROM
    teams
WHERE
    CAST(JSON_VALUE(team_metadata, '$.applicableForContentAssignment') AS bit) = 1
    AND (@isSubadmin = 0 OR (@isSubadmin = 1 AND @userId = created_by))
