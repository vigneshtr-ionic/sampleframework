UPDATE
    Module_Audiences
SET
    Participation_Log = jsonb_set(
        Participation_Log:: jsonb,
        '{attendance}',
        '1':: jsonb
    )
WHERE
    Module_ID = @moduleId
    AND (
        Participation_Log IS JSON
        AND COALESCE(Participation_Log:: jsonb ->> 'attendance', 'null'):: int = 2
    );