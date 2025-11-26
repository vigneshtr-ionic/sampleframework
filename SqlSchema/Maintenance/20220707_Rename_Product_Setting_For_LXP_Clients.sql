UPDATE Application_Settings 
set Setting_Value = 
   JSON_MODIFY(Setting_Value, '$.clientProducts', 
   JSON_QUERY(Concat('[', (SELECT STRING_AGG(Concat('"', CASE WHEN [value] = 'lxp' THEN 'lxppro' ELSE [value] END, '"'), ',')
    from openjson((select ISNULL(JSON_QUERY(Setting_Value, '$.clientProducts'), '[]') from Application_Settings where Setting_Id = 42))), ']')
   ))
where Setting_Id = 42
GO