CREATE OR REPLACE FUNCTION public.filtermoduleids(par_programid integer, par_skillid integer, par_moduleid integer, par_moduletype integer, par_partnerid integer, par_moduleids text, par_journeyid integer, par_journeyids text DEFAULT NULL::text, par_primarytags text DEFAULT NULL::text, par_secondarytags text DEFAULT NULL::text, par_skillids text DEFAULT NULL::text)
 RETURNS TABLE(module_id integer)
 LANGUAGE plpgsql
AS $function$
/* - */
/* -<<< End of Script 1 >>>--- */
/* -<<< Start of Script 2 >>>--- */
/* - */
/* - filename: SqlSchema/Procedures/dbo.FilterModuleIds.StoredProcedure.sql */
/* - */
DECLARE
    var_Query TEXT;
BEGIN
    /* DROP TABLE IF EXISTS #tblFilteredModuleIds */
    CREATE TEMPORARY TABLE t$tblfilteredmoduleids
    (module_id INTEGER);
	par_primaryTags:=coalesce(par_primaryTags,'');
execute '
insert into t$tblfilteredmoduleids
select DISTINCT Modules.Module_Id from 
Modules 
' ||
    CASE COALESCE(par_programId, 0) > 0
        WHEN TRUE THEN 'inner join Skills on Modules.Skill_Id = Skills.Skill_Id inner join Programs on Skills.Program_Id = Programs.Program_Id'
        ELSE ''
    END  || ' '
||	 CASE par_primaryTags <> ''
        WHEN TRUE THEN 'inner join Module_Tag_Mapping primaryTagMapping ON  primaryTagMapping.Module_Id = Modules.Module_ID INNER JOIN Module_Tags primaryModuleTag ON primaryTagMapping.Tag_Id = primaryModuleTag.Tag_Id 
		AND 
		(
			primaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM string_split(''' || par_primaryTags || ''',''|'')) AND primaryModuleTag.Is_Primary = 1
		)'
        ELSE ''
    END || ' ' 
||
    CASE LOWER(COALESCE(par_secondaryTags, '')) <> LOWER('')
        WHEN TRUE THEN 'inner join Module_Tag_Mapping secondaryTagMapping ON  secondaryTagMapping.Module_Id = Modules.Module_ID INNER JOIN Module_Tags secondaryModuleTag ON secondaryTagMapping.Tag_Id = secondaryModuleTag.Tag_Id 
		AND 
		(
			secondaryModuleTag.Tag_Name IN (SELECT TRIM(Value) FROM string_split(''' || par_secondaryTags || ''',''|'')) AND secondaryModuleTag.Is_Primary = 0
		)'
        ELSE ''
    END || ' 
' ||
    CASE par_skillIds IS NOT NULL AND LOWER(par_skillIds) <> LOWER('')
        WHEN TRUE THEN 'inner join (SELECT value FROM string_split(''' || par_skillIds || ''', '','')) s on s.value = Modules.Skill_Id'
        ELSE ''
    END || '
where 
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))' +
    CASE par_moduleId IS NOT NULL
        WHEN TRUE THEN ' and Modules.Module_Id = ' || CAST (par_moduleId AS VARCHAR(10))
        ELSE ''
    END +
    CASE par_skillId IS NOT NULL
        WHEN TRUE THEN ' and Modules.Skill_Id = ' || CAST (par_skillId AS VARCHAR(10))
        ELSE ''
    END +
    CASE par_programId IS NOT NULL
        WHEN TRUE THEN ' and Programs.Program_Id = ' || CAST (par_programId AS VARCHAR(10))
        ELSE ''
    END +
    CASE par_moduleType IS NOT NULL
        WHEN TRUE THEN ' and Module_Type = ' || CAST (par_moduleType AS VARCHAR(10))
        ELSE ''
    END +
    CASE par_moduleIds IS NOT NULL
        WHEN TRUE THEN ' and Modules.Module_Id in (SELECT value FROM string_split(''' || par_moduleIds || ''','',''))'
        ELSE ''
    END + (CASE
        WHEN par_partnerId IS NOT NULL THEN '
and
(
	(
		Module_Type = 1
		and
		COALESCE(Module_Metadata->>''moduleCourseType''::int,0) = ' || CAST (par_partnerId AS VARCHAR(10)) || '
	)
	or
	(
		Module_Type = 3
		and
		exists
		(
			select MOOC_Course_Catalog.Partner_Id from MOOC_Course_Catalog 
			inner join MOOC_PARTNERS on MOOC_Course_Catalog.Partner_Id = MOOC_PARTNERS.Partner_Id
			where Module_LessonId = MOOC_Course_ID and MOOC_Course_Catalog.Partner_Id = ' || CAST (par_partnerId AS VARCHAR(10)) || '
		)
	)
)
'
        ELSE ''
    END)::NUMERIC;
   
    IF par_journeyId IS NOT NULL THEN
        DELETE FROM t$tblfilteredmoduleids
            WHERE journey_mandatory_learning.learning_item_id IS NULL OR journey_mandatory_learning.learning_item_type != 1;
    END IF;

    IF par_journeyIds IS NOT NULL THEN
        DELETE FROM t$tblfilteredmoduleids
            WHERE journey_mandatory_learning.learning_item_id IS NULL OR journey_mandatory_learning.learning_item_type != 1;
    END IF;
return query    SELECT
        *
        FROM t$tblfilteredmoduleids;
    
    
    DROP TABLE IF EXISTS t$tblfilteredmoduleids;
  
END;
$function$
;