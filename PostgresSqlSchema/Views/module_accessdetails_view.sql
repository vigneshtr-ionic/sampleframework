CREATE VIEW module_accessdetails_view AS  SELECT module_audiences.module_id,
    module_audiences.user_id,
    min(learner_activity_analytics.start_time) AS started_on,
    max(learner_activity_analytics.start_time) AS latest_activity_on
   FROM ((module_audiences
     JOIN module_activities_mapping ON ((module_audiences.module_id = module_activities_mapping.module_id)))
     JOIN learner_activity_analytics ON (((module_activities_mapping.activity_id = learner_activity_analytics.activity_id) AND (module_audiences.user_id = learner_activity_analytics.user_id))))
  GROUP BY module_audiences.module_id, module_audiences.user_id;