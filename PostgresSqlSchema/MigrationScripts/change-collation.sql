CREATE COLLATION english_ci (
   PROVIDER = icu,
   -- 'en-US@colStrength=secondary' for old ICU versions
   LOCALE = 'en-US-u-ks-level2',
   DETERMINISTIC = FALSE
);
DROP VIEW  IF EXISTS public.usercontext_view;
DROP VIEW  IF EXISTS public.classroom_module_session_users;
DROP VIEW  IF EXISTS public.classroom_module_users;
DROP VIEW  IF EXISTS public.terminology_view;
DROP VIEW  IF EXISTS public.skill_master_modules_accessibility_view;
DROP VIEW  IF EXISTS public.modules_discoverability_view;
DROP VIEW  IF EXISTS public.leadership_role_weightages;
DROP VIEW  IF EXISTS public.quizscore_view;
DROP VIEW  IF EXISTS public.quizscore_attempts_view;
DROP VIEW  IF EXISTS public.assignment_grades_view;
DROP VIEW  IF EXISTS public.assignment_scores_view;
DROP VIEW  IF EXISTS public.leaderboard_view;
DROP VIEW  IF EXISTS public.module_accessdetails_view;
DROP VIEW  IF EXISTS public.flashcard_analytics_by_card_view;
DROP VIEW  IF EXISTS public.numbers_view;
DROP VIEW  IF EXISTS public.flashcard_analytics_by_user_card_view;
DROP VIEW  IF EXISTS public.flashcard_analytics_by_user_view;
DROP VIEW  IF EXISTS public.activityscores_view;
DROP VIEW  IF EXISTS public.tgascore_view;
DROP VIEW  IF EXISTS public.moocproviders_users_view;
DROP VIEW  IF EXISTS public.content_collections_view;
DROP VIEW  IF EXISTS public.modules_batches_view;
DROP VIEW  IF EXISTS public.user_sessions_view;
DROP VIEW  IF EXISTS public.modules_participation_view;
DROP VIEW  IF EXISTS public.modules_session_view;
DROP VIEW  IF EXISTS public.modules_view;
DROP VIEW  IF EXISTS public.content_providers_modules_view;
DROP VIEW  IF EXISTS public.module_trainers_view;
DROP VIEW  IF EXISTS public.mooc_partners_view;


CREATE FUNCTION alter_tables() RETURNS VOID AS 
$$
DECLARE
    table_record RECORD;
BEGIN
    FOR table_record IN SELECT * FROM information_schema.columns WHERE table_schema = 'public' and  (data_type like 'character varying' or data_type like 'text') and table_name not in ('users') and table_name not in (select table_name from information_schema.views) LOOP
        execute 'ALTER TABLE ' || table_record.table_name || ' ALTER COLUMN ' || table_record.column_name || ' SET DATA TYPE ' || table_record.data_type || '  COLLATE english_ci;' ;
    END LOOP;
END;
$$
	LANGUAGE plpgsql;

SELECT alter_tables();

DROP function alter_tables();


ALTER TABLE users ALTER COLUMN user_name SET DATA TYPE character varying  COLLATE english_ci; 
ALTER TABLE users ALTER COLUMN first_name SET DATA TYPE character varying  COLLATE english_ci; 

ALTER TABLE users ALTER COLUMN last_name SET DATA TYPE character varying  COLLATE english_ci; 

ALTER TABLE users ALTER COLUMN email SET DATA TYPE character varying  COLLATE english_ci; 
