CREATE VIEW leadership_role_weightages AS  SELECT (setvalue.value -> 'leadershipRoleId'::text) AS leadership_role_id,
    (setvalue.value -> 'leadershipRoleName'::text) AS leadership_role_name,
    (setvalue.value -> 'listItemId'::text) AS list_item_id,
    ((setvalue.value -> 'weightsFor360Feedback'::text) -> 'self'::text) AS feedback_self_weightage,
    ((setvalue.value -> 'weightsFor360Feedback'::text) -> 'peer'::text) AS feedback_peer_weightage,
    ((setvalue.value -> 'weightsFor360Feedback'::text) -> 'reportee'::text) AS feedback_reportee_weightage,
    ((setvalue.value -> 'weightsFor360Feedback'::text) -> 'manager'::text) AS feedback_manager_weightage,
    ((setvalue.value -> 'weightsForRoleFitment'::text) -> 'functional'::text) AS role_functional_weightage,
    ((setvalue.value -> 'weightsForRoleFitment'::text) -> 'digital'::text) AS role_digital_weightage,
    ((setvalue.value -> 'weightsForRoleFitment'::text) -> 'leadership'::text) AS role_leadership_weightage,
    ((setvalue.value -> 'weightsForRoleFitment'::text) -> 'mindset'::text) AS role_mindset_weightage
   FROM (application_settings
     CROSS JOIN LATERAL json_array_elements(((application_settings.setting_value)::json -> 'leadershipRoleUDFLookupMap'::text)) setvalue(value))
  WHERE ((application_settings.setting_id = 47) AND (application_settings.setting_value IS JSON));