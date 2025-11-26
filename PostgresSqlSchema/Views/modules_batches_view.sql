CREATE VIEW modules_batches_view AS  SELECT module_audiences.id,
    module_audiences.module_id,
    module_audiences.user_id,
    ((module_audiences.audience_metadata -> 'batchId'::text))::integer AS batchid,
    ((module_audiences.audience_metadata -> 'enrollmentType'::text))::integer AS enrollmenttype,
    ((module_audiences.audience_metadata -> 'participantMode'::text))::integer AS participantmode,
    ((module_audiences.audience_metadata -> 'webhookResponse'::text))::text AS webhookresponse
   FROM module_audiences
  WHERE ((module_audiences.audience_metadata IS JSON) AND ((module_audiences.audience_metadata -> 'batchId'::text) IS NOT NULL))
UNION
 SELECT module_audiences.id,
    module_audiences.module_id,
    module_audiences.user_id,
    ((additionalbatches.value -> 'batchId'::text))::integer AS batchid,
    ((additionalbatches.value -> 'enrollmentType'::text))::integer AS enrollmenttype,
    ((additionalbatches.value -> 'participantMode'::text))::integer AS participantmode,
    ((additionalbatches.value -> 'webhookResponse'::text))::text AS webhookresponse
   FROM (module_audiences
     CROSS JOIN LATERAL jsonb_array_elements((module_audiences.audience_metadata -> 'additionalBatches'::text)) additionalbatches(value))
  WHERE (module_audiences.audience_metadata IS JSON);