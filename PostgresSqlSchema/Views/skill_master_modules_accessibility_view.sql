CREATE VIEW skill_master_modules_accessibility_view AS  SELECT u.user_id,
    s.skill_id,
    m.module_id
   FROM ((modules m
     JOIN skills s ON ((m.skill_id = s.skill_id)))
     CROSS JOIN users u)
  WHERE ((NOT (EXISTS ( SELECT 1
           FROM (module_audiences ma
             JOIN modules ON ((ma.module_id = modules.module_id)))
          WHERE ((m.module_id = ma.module_id) AND (ma.user_id = u.user_id) AND (modules.module_author <> u.user_id))))) AND (m.module_type = 1) AND ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND ((ur.user_role_permission_id = 27) OR (ur.user_role_permission_id = 31))))) OR ((NOT (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND ((ur.user_role_permission_id = 27) OR (ur.user_role_permission_id = 31)))))) AND (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 2)))) AND ((m.module_author = u.user_id) OR (NOT (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('privateauthor'::text)) AND (m.module_id = module_trainers_view.module_id)))))))))
UNION
 SELECT u.user_id,
    s.skill_id,
    m.module_id
   FROM ((modules m
     JOIN skills s ON ((m.skill_id = s.skill_id)))
     CROSS JOIN users u)
  WHERE ((NOT (EXISTS ( SELECT 1
           FROM module_audiences ma
          WHERE ((m.module_id = ma.module_id) AND (ma.user_id = u.user_id))))) AND (m.module_type = 3) AND ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 28)))) OR ((NOT (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 28))))) AND (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 16)))) AND ((m.module_author = u.user_id) OR (NOT (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('privateauthor'::text)) AND (m.module_id = module_trainers_view.module_id)))))))))
UNION
 SELECT u.user_id,
    s.skill_id,
    m.module_id
   FROM ((modules m
     JOIN skills s ON ((m.skill_id = s.skill_id)))
     CROSS JOIN users u)
  WHERE ((NOT (EXISTS ( SELECT 1
           FROM module_audiences ma
          WHERE ((m.module_id = ma.module_id) AND (ma.user_id = u.user_id))))) AND (m.module_type = 2) AND ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 29)))) OR ((NOT (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 29))))) AND (((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 13)))) AND ((m.module_author = u.user_id) OR (NOT (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('privateauthor'::text)) AND (m.module_id = module_trainers_view.module_id))))))) OR ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 14)))) AND (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('presenter'::text)) AND (module_trainers_view.trainer_id = u.user_id) AND (m.module_id = module_trainers_view.module_id))))) OR ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 15)))) AND (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('moderator'::text)) AND (module_trainers_view.trainer_id = u.user_id) AND (m.module_id = module_trainers_view.module_id)))))))))
UNION
 SELECT u.user_id,
    s.skill_id,
    m.module_id
   FROM ((modules m
     JOIN skills s ON ((m.skill_id = s.skill_id)))
     CROSS JOIN users u)
  WHERE ((NOT (EXISTS ( SELECT 1
           FROM module_audiences ma
          WHERE ((m.module_id = ma.module_id) AND (ma.user_id = u.user_id))))) AND (m.module_type = 4) AND ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND ((ur.user_role_permission_id = 30) OR (ur.user_role_permission_id = 32))))) OR ((NOT (EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 30))))) AND (((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 25)))) AND ((m.module_author = u.user_id) OR (NOT (EXISTS ( SELECT 1
           FROM module_trainers_view
          WHERE ((lower(module_trainers_view.trainer_type) = lower('privateauthor'::text)) AND (m.module_id = module_trainers_view.module_id))))))) OR ((EXISTS ( SELECT 1
           FROM (user_roles ur
             JOIN skill_users_mapping su ON ((lower((ur.user_role_name)::text) = lower((su.skill_user_role_name)::text))))
          WHERE ((su.user_id = u.user_id) AND (su.skill_id = s.skill_id) AND (ur.user_role_permission_id = 26)))) AND (EXISTS ( SELECT 1
           FROM module_batch_instructors
          WHERE ((module_batch_instructors.instructor_user_id = u.user_id) AND (module_batch_instructors.module_id = m.module_id)))))))));