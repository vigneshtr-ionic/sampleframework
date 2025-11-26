SELECT
    team_name AS teamName,
    team_id AS teamId
FROM
    teams
WHERE
    (team_metadata::JSONB ->> 'applicableForContentAssignment')::boolean = true
    AND (@isSubadmin = false OR (@isSubadmin = true AND @userId = created_by))
