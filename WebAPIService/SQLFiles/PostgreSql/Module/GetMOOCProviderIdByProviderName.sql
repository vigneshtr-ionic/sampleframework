SELECT
    id
FROM
    mooc_partners_view
WHERE
    Name = @name
LIMIT
    1