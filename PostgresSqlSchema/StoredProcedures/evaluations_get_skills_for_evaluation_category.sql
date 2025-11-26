CREATE OR REPLACE PROCEDURE public.evaluations_get_skills_for_evaluation_category(IN par_evaluationid integer, IN par_evaluationcategory integer, IN par_evaluationrunid integer, INOUT p_refcur refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* - */
/* -<<< end of script 3 >>>--- */
/* -<<< start of script 4 >>>--- */
/* - */
/* - filename: sqlschema/procedures/dbo.evaluations_getskillsforevaluationcategory.storedprocedure.sql */
/* - */
declare
    var_evaluation_type__feedback integer default 2;
    var_islxpclient numeric(1, 0) default public.islxpclient();
begin
    open p_refcur for
    select
        skills.skill_id as skillid, skill_name as skillname, skill_image_url as skillimageurl, count(distinct evaluation_questions.evaluation_question_id) as questioncount,
        case var_islxpclient = 1
            when true then pc.category_id
            else 0
        end as categoryid,
        case var_islxpclient = 1
            when true then pc.category_name
            else ''
        end as categoryname
        from public.evaluations
        inner join public.evaluation_questions
            on evaluations.evaluation_id = evaluation_questions.evaluation_id
        inner join public.skills
            on evaluation_questions.evaluation_skill_id = skills.skill_id
        inner join public.evaluation_aggregations
            on evaluation_aggregations.evaluation_id = evaluation_aggregations.evaluation_id and evaluation_questions.evaluation_question_id = evaluation_aggregations.evaluation_question_id
        inner join public.programs as p
            on p.program_id = skills.program_id
        left outer join public.program_categories as pc
            on pc.category_id = p.program_category_id
        where evaluations.evaluation_id = par_evaluationid and evaluation_type = var_evaluation_type__feedback and evaluation_questions.evaluation_category = par_evaluationcategory and evaluation_run_id = par_evaluationrunid
        group by skills.skill_id, skill_name, skill_image_url, pc.category_id, pc.category_name;
end;
$procedure$
;