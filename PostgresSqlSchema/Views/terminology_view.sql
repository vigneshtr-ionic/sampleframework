CREATE VIEW terminology_view AS  SELECT jsondata.key AS language,
    (sdata.value ->> 'pluralForm'::text) AS pluralform,
    (sdata.value ->> 'singularForm'::text) AS singularform,
    (sdata.value ->> 'itemIdentifier'::text) AS itemidentifier,
    (sdata.value ->> 'itemName'::text) AS itemname
   FROM ((organization_information o
     CROSS JOIN LATERAL jsonb_each(o.terminology_information) jsondata(key, value))
     CROSS JOIN LATERAL json_array_elements((row_to_json(jsondata.*) -> 'value'::text)) sdata(value));