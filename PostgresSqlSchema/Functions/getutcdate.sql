CREATE OR REPLACE FUNCTION public.getutcdate()
 RETURNS timestamp without time zone
 LANGUAGE sql
RETURN CURRENT_TIMESTAMP
;