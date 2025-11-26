DELETE FROM Module_Audiences MA
USING (
    SELECT value::int AS value
    FROM jsonb_array_elements_text(@userIds::jsonb)
) AS Users
WHERE MA.User_Id = Users.value
  AND MA.Module_Id = @moduleId;