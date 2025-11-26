CREATE OR REPLACE PROCEDURE public.get_learner_module_analytics(IN par_udffilterjson text, IN par_managerid integer, IN par_managertypeid integer, IN par_fetchnestedreportees numeric, IN par_userid integer, IN par_modulefromdate timestamp without time zone, IN par_moduletodate timestamp without time zone, IN par_programid integer, IN par_skillid integer, IN par_moduleid integer, IN par_moduleids text, IN par_offset integer, IN par_fetchcount integer, IN par_fetchudfdetails numeric, IN par_fetchmanagerdetails numeric, IN par_fetchassesmentdetail numeric, IN par_fetchactivityanalytics numeric, IN par_fetchmodulespecificdetails numeric, IN par_adminuserid integer, IN par_orderby character varying, IN par_orderbytype character varying, IN par_fetchtotalcount numeric, IN par_isreport numeric, IN par_moduletype integer, IN par_partnerid integer, IN par_iscomplete integer, IN par_inprogress integer, IN par_notstarted integer, IN par_timezoneoffsetinmins integer, IN par_firstname character varying, IN par_lastname character varying, IN par_username character varying, IN par_email character varying, IN par_usercontexts character varying, IN par_userstatus integer, IN par_fetchassesmentresult numeric, IN par_fetchiltdetails numeric, IN par_fromtimeperiod timestamp without time zone DEFAULT NULL::timestamp without time zone, IN par_totimeperiod timestamp without time zone DEFAULT NULL::timestamp without time zone, IN par_fetchcompletiondetails numeric DEFAULT 1, IN par_fetchlastaccessedon numeric DEFAULT 1, IN par_journeyid integer DEFAULT NULL::integer, IN par_journeyids text DEFAULT NULL::text, IN par_includeinactiveusers numeric DEFAULT NULL::numeric, IN par_searchtext character varying DEFAULT NULL::character varying, IN par_fetchjourneyspecificdetails numeric DEFAULT 0, IN par_fetchcountbystatus numeric DEFAULT 0, IN par_primarytags text DEFAULT NULL::text, IN par_secondarytags text DEFAULT NULL::text, IN par_userids text DEFAULT NULL::text, IN par_dateperiodtype integer DEFAULT NULL::integer, IN par_searchstringforencryption character varying DEFAULT NULL::character varying, IN par_usernameforencryption character varying DEFAULT NULL::character varying, IN par_emailforencryption character varying DEFAULT NULL::character varying, IN par_ismypeoplereport numeric DEFAULT 0, IN par_fetchdistinctbatchuserscount numeric DEFAULT 0, IN par_teamfilterids text DEFAULT NULL::text, IN par_islearnerlevelreport numeric DEFAULT 0, IN par_skillids text DEFAULT NULL::text, INOUT p_refcur refcursor DEFAULT NULL::refcursor)
 LANGUAGE plpgsql
AS $procedure$
/* - */
/* -<<< end of script 4 >>>--- */
/* -<<< start of script 5 >>>--- */
/* - */
/* - filename: sqlschema/procedures/dbo.getlearnermoduleanalytics.storedprocedure.sql */
/* - */
declare
    var_query text;
    var_iltdetailsquery text;
    var_iltactivitydetailsquery text;
    var_batchdetailsquery text;
    var_orderbyquery text;
    var_moduleaudiencefilter text;
    var_timezone varchar(50);
    var_fulldayhours numeric(18, 0);
    var_datetype varchar(30);
    var_moduledetails text;
    var_timespentdetails text;
    var_columnencrytpionenabled numeric(1, 0);
    var_isjourneyflow numeric(1, 0) default 0;
    var_displaytime numeric(1, 0);
    var_udfsummarycolumnname text;
    var_moduleattributes text;
    var_applydatefilteron text;
    var_managerheadercolumnname text;
    var_managerheadercolumnusername text;
    var_managercolumnname text;
    var_managercolumnusername text;
    var_managertablecolumns text;
    var_selectcolumns text;
    var_enablesessionsforbatches numeric(1, 0);
    var_externaltrainingenabled numeric(1, 0);
    var_displayprogramcategory numeric(1, 0);
    var_isclassroommodulesexists numeric(1, 0);
    var_moduleterminology varchar(300) default (select
        singularform
        from public.terminology_view
        where lower(itemidentifier) = lower('term_module') and language = 'en');
    var_skillterminology varchar(300) default (select
        singularform
        from public.terminology_view
        where lower(itemidentifier) = lower('term_skill_short') and language = 'en');
    var_programterminology varchar(300) default (select
        singularform
        from public.terminology_view
        where lower(itemidentifier) = lower('term_program') and language = 'en');
    var_journeyterminology varchar(300) default (select
        singularform
        from public.terminology_view
        where lower(itemidentifier) = lower('term_journey') and language = 'en');
    var_aliastotalcount varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'totalcount'
        else '[total count]'
    end;
    var_aliasusername varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'username'
        else '[user id]'
    end;
    var_aliasuserdisplayname varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'userdisplayname'
        else '[user name]'
    end;
    var_aliasuserstatus varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'userstatus'
        else '[user status]'
    end;
    var_aliasmodulename varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'modulename'
        else '[' || var_moduleterminology || ' name]'
    end;
    var_aliasmoduletype varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'moduletype'
        else '[' || var_moduleterminology || ' type]'
    end;
    var_aliasmoduletypeid varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'moduletypeid'
        else '[' || var_moduleterminology || ' type id]'
    end;
    var_aliasmoduleauthorid varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'moduleauthorid'
        else '[' || var_moduleterminology || ' author id]'
    end;
    var_aliasmoduleauthorname varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'moduleauthorname'
        else '[' || var_moduleterminology || ' author name]'
    end;
    var_aliasestimatedduration varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'estimatedduration'
        else '[estimated duration (mins)]'
    end;
    var_aliasprimarytag varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'primarytag'
        else '[primary tag]'
    end;
    var_aliassecondarytag varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'secondarytag'
        else '[secondary tag]'
    end;
    var_aliasenrollmenttypedescription varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'enrollmenttypedescription'
        else '[enrollment type]'
    end;
    var_aliasmodulestatus varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'modulestatus'
        else '[' || var_moduleterminology || ' status]'
    end;
    var_aliascompletionpercentage varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'completionpercentage'
        else '[completion percentage]'
    end;
    var_aliaspublishedon varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'publishedon'
        else '[enrolled on]'
    end;
    var_aliasstartedon varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'startedon'
        else '[started on]'
    end;
    var_aliastimespent varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'timespent'
        else '[time spent (mins)]'
    end;
    var_aliascompletedon varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'completedon'
        else '[completed on]'
    end;
    var_aliaslatestactivityon varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'lastaccessedon'
        else '[last accessed on]'
    end;
    var_aliasiscomplete varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'iscomplete'
        else '[is complete]'
    end;
    var_aliasprogramname varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'programname'
        else '[' || var_programterminology || ' name]'
    end;
    var_aliasprogramcategoryname varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'programcategoryname'
        else '[' || var_programterminology || ' category name]'
    end;
    var_aliasskillname varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'skillname'
        else '[' || var_skillterminology || ' name]'
    end;
    var_aliasassesmentcount varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'assesmentcount'
        else '[assessment count]'
    end;
    var_aliaspasscount varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'passcount'
        else '[pass count]'
    end;
    var_aliasaveragescore varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'averagescore'
        else '[average score percentage]'
    end;
    var_aliasassesmentresult varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'assesmentresult'
        else '[assesment result]'
    end;
    var_aliaspreread varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'preread'
        else '[pre read]'
    end;
    var_aliasinclassmaterial varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'inclassmaterial'
        else '[inclass material]'
    end;
    var_aliaspostread varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'postread'
        else '[post read]'
    end;
    var_aliasbatchname varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'batchname'
        else '[batch name]'
    end;
    var_aliasbatchstartdate varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'batchstartdate'
        else '[batch start date]'
    end;
    var_aliasbatchenddate varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'batchenddate'
        else '[batch end date]'
    end;
    var_aliasiltmoduletype varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'iltmoduletype'
        else '[training type]'
    end;
    var_aliastotalsessions varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'totalsessions'
        else '[total sessions]'
    end;
    var_aliassessionsattended varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'sessionsattended'
        else '[sessions attended]'
    end;
    var_aliasinstructoruserids varchar(30) default
    case coalesce(par_isreport, 0) = 0
        when true then 'instructorids'
        else '[instructor user ids]'
    end;
    var_aliasmoduleduedate varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'moduleduedate'
        else '[due date]'
    end;
    var_aliasjourneyname varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'journeyname'
        else '[' || var_journeyterminology || ' name]'
    end;
    var_aliascostperlearner varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'costperlearner'
        else '[batch cost]'
    end;
    var_aliasvenuedetails varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'venue'
        else '[venue]'
    end;
    var_aliasmodulecost varchar(50) default
    case coalesce(par_isreport, 0) = 0
        when true then 'modulecost'
        else '[module cost]'
    end;
    var_moduleaudiencestable varchar(30);
    var_moduleattributecolumns text;
    var_tablecolumns text;
    var_moduledetailquery text default ('select  
	modules.module_id as moduleid,
    count( users.user_id) as totalusercount,
    sum(case when  ' || var_moduleaudiencestable || '.is_complete = 1 and  ' || var_moduleaudiencestable || '.completed_on is not null then 1 else 0 end) as completedcount,
    sum(case when  ' || var_moduleaudiencestable || '.is_complete = 0 and ( ' || var_moduleaudiencestable || '.completion_percentage > 0 or (modules.module_type = 1 and  ' || var_moduleaudiencestable || '.started_on is not null)) then 1 else 0 end) as inprogresscount,
    sum(case when  ' || var_moduleaudiencestable || '.is_complete = 0 and  ' || var_moduleaudiencestable || '.completion_percentage = 0 and (modules.module_type <> 1 or  ' || var_moduleaudiencestable || '.started_on is null) then 1 else 0 end) as notstartedcount
	from #tblfiltereduserids
	inner join users on #tblfiltereduserids.user_id = users.user_id
	')::numeric +
    case
        when par_journeyid is not null or (par_journeyids is not null and par_fetchjourneyspecificdetails = 1) then ('
	inner join #tblmodulejourneynames on #tblmodulejourneynames.user_id = #tblfiltereduserids.user_id
	left outer join  ' || var_moduleaudiencestable || ' on  ' || var_moduleaudiencestable || '.user_id = #tblmodulejourneynames.user_id and #tblmodulejourneynames.module_id =  ' || var_moduleaudiencestable || '.module_id
	inner join #tblfilteredmoduleids on #tblmodulejourneynames.module_id = #tblfilteredmoduleids.module_id 
	inner join modules on #tblmodulejourneynames.module_id = modules.module_id ')::numeric +
        case par_fetchmodulespecificdetails = 1
            when true then 'inner join #tblmoduledetails on modules.module_id = #tblmoduledetails.module_id'
            else ''
        end
        else ('
	inner join  ' || var_moduleaudiencestable || ' on  ' || var_moduleaudiencestable || '.user_id = #tblfiltereduserids.user_id
	inner join #tblfilteredmoduleids on  ' || var_moduleaudiencestable || '.module_id = #tblfilteredmoduleids.module_id 
	inner join modules on  ' || var_moduleaudiencestable || '.module_id = modules.module_id 	
	')::numeric +
        case par_fetchmodulespecificdetails = 1
            when true then 'inner join #tblmoduledetails on modules.module_id = #tblmoduledetails.module_id'
            else ''
        end + '
	'::numeric +
        case par_fetchmodulespecificdetails = 1 and par_fetchjourneyspecificdetails = 1
            when true then 'inner join #tblmodulejourneynames on #tblmoduledetails.module_id = #tblmodulejourneynames.module_id and #tblmodulejourneynames.user_id = #tblfiltereduserids.user_id'
            else ''
        end + '
	'::numeric
    end + '
	inner join skills on modules.skill_id = skills.skill_id
	inner join programs on skills.program_id = programs.program_id
	inner join constants_module_types on modules.module_type = constants_module_types.type_id
	group by modules.module_id '::numeric;
begin
    /* drop table if exists #tblusermanagerdetails */
    /* drop table if exists #tblfiltereduserids */
    /* drop table if exists #tblfilteredmoduleids */
    /* drop table if exists #tbluserbatches */
    /* drop table if exists #tblactivityscoresview */
    /* drop table if exists #tblmoduledetails */
    /* drop table if exists #tblfilteredmoduleanduserids */
    /* drop table if exists #tblfilteredmoduleanduseridswithduplicates */
    /* drop table if exists #tblmoduleattributes */
    /* drop table if exists #tblstatuscounts */
    /* drop table if exists #tblmodulejourneynames */
    /* drop table if exists #tblmoduleassesmentcount */
    /* drop table if exists #tblmoduleaudiencebatchmeta */
    
    /*
    [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again.]
    set @columnencrytpionenabled = (select json_value(setting_value,'$.piidataencyrpted') from application_settings where setting_id = 41)
    */
    if par_journeyid is not null then
        var_isjourneyflow := 1;
    end if;
    var_iltdetailsquery := '';
    var_iltactivitydetailsquery := '';
    var_batchdetailsquery := '';
    var_orderbyquery := '';
    var_moduleaudiencefilter := '';
    var_timezone := (select
        setting_value
        from public.application_settings
        where setting_id = 13);
    var_fulldayhours := 8;
    var_moduledetails := '';
    /*
    [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again., 7939 - severity critical - aws sct can't convert the isjson(nvarchar) json system function. revise your code to use a user-defined function, and try again.]
    set @fulldayhours = (select cast(json_value(setting_value,'$.classroommoduleconfig.fulldayhours') as decimal) from application_settings where setting_id = 44 and setting_value is not null and setting_value <> '' and isjson(setting_value) > 0)
    */
    /*
    [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again.]
    set @displaytime = (select json_value(setting_value, '$.clientdefaults.displaytimeincompletionreport')  from application_settings where setting_id = 42);
    */
    var_applydatefilteron := '';
    var_displayprogramcategory := 0;
    var_isclassroommodulesexists := 0;
    par_timezoneoffsetinmins := (par_timezoneoffsetinmins * - 1)::int;
    var_moduleaudiencestable := 'module_audiences';

    if (par_moduleid is null and par_moduleids is null) then
        var_moduleaudiencestable := 'module_audiences_copy';
    end if;

    if par_fetchudfdetails = 1 then
        select
            coalesce(var_udfsummarycolumnname || ', ', '') || columnname
            into var_udfsummarycolumnname
            from (select
                field_id, (case
                    when lower(field_type) = lower('string') then 'field_value_' || cast (field_id as varchar(10))
                    else 'list_item_value_' || cast (field_id as varchar(10))
                end || ' as [')::numeric +
                case coalesce(par_isreport, 0) = 0
                    when true then regexp_replace(field_name, ' ', '_', 'gi')
                    else field_name
                end + ']'::numeric as columnname
                from public.organisation_meta_data_definitions) as columnnames;
    end if;
    create temporary table t$tblmoduleattributes
    (module_id integer);
    create temporary table t$tblstatuscounts
    (moduleid integer,
        totalusercount integer,
        completedcount integer,
        inprogresscount integer,
        notstartedcount integer);

    if par_isreport = 1 then
        var_moduleattributecolumns := null;

        if par_islearnerlevelreport = 0 then
            select
                string_agg(col1, '')
                from (select
                    coalesce(var_moduleattributecolumns || ', ', '') || quote_ident(attribute_name) as col1
                    into var_moduleattributecolumns
                    from (select distinct
                        attribute_name
                        from public.module_attribute_definitions) as b) as subq;
        end if;
        var_tablecolumns := null;
        select
            coalesce(var_tablecolumns || ',', '') || columnname
            into var_tablecolumns
            from (select distinct
                quote_ident(attribute_name) || ' varchar(1000)' as columnname, attribute_name
                from public.module_attribute_definitions) as columnnames
            order by attribute_name nulls first;
        var_query := 'alter table #tblmoduleattributes add ' || var_tablecolumns;
        
        --[7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        EXECUTE (@query);
        
        if lower(var_moduleattributecolumns) <> lower('') and par_islearnerlevelreport = 0 then
            var_query := 'insert into #tblmoduleattributes 
					select  *
				 from 
				 (select module_attribute_values.module_id,
				 module_attribute_definitions.attribute_name,
				 module_attribute_values.attribute_value
				  from module_attribute_definitions
				  join module_attribute_values on module_attribute_values.attribute_id = module_attribute_definitions.attribute_id
				 ) as pivotdata
				 pivot
				 (
					min(attribute_value)
				--	for attribute_name in (' || var_moduleattributecolumns || ')
				 ) as pivotresult';
            /*
            [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
            exec(@query)
            */
        end if;
    end if;

    if par_fetchmanagerdetails = 1 and par_islearnerlevelreport = 0 then
        select
            coalesce(var_managerheadercolumnname || ',', '') || managerheadercolumnname
            into var_managerheadercolumnname
            from (select
                '(select display_name from users where user_id = #tblusermanagerdetails.[' || manager_type_name || ' user id]) as [' || manager_type_name || ']' as managerheadercolumnname
                from public.manager_type_definitions) as columnnames;
        select
            coalesce(var_managerheadercolumnusername || ',', '') || managercolumnusername
            into var_managerheadercolumnusername
            from (select
                '(select user_name from users where user_id = #tblusermanagerdetails.[' || manager_type_name || ' user id]) as [' || manager_type_name || ' user id]' as managercolumnusername
                from public.manager_type_definitions) as columnnames;
        select
            string_agg(col1, '')
            from (select
                coalesce(var_managercolumnname || ', ', '') || quote_ident(manager_type_name) as col1
                into var_managercolumnname
                from (select distinct
                    manager_type_name as manager_type_name, manager_type_id
                    from public.manager_type_definitions) as columnnames) as subq;
        select
            coalesce(var_managercolumnusername || ', ', '') || quote_ident(manager_type_name)
            into var_managercolumnusername
            from (select distinct
                concat(manager_type_name, ' ', 'user id') as manager_type_name, manager_type_id
                from public.manager_type_definitions) as columnuserids;
        select
            coalesce(var_managertablecolumns || ', ', '') || columnname
            into var_managertablecolumns
            from (select distinct
                quote_ident(manager_type_name) || ' varchar(1000)' as columnname, manager_type_id
                from public.manager_type_definitions) as columnnames;
        select
            coalesce(var_managertablecolumns || ', ', '') || columnuserid
            into var_managertablecolumns
            from (select
                quote_ident(manager_type_name || ' user id') || ' varchar(1000)' as columnuserid
                from public.manager_type_definitions) as columnuserids;
    end if;

    if par_fetchiltdetails = 1 then
        /*
        [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again., 7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again.]
        select
        	@enablesessionsforbatches = json_value(setting_value,'$.classroommoduleconfig.enablesessionsforbatches'),
        	@externaltrainingenabled = json_value(setting_value,'$.classroommoduleconfig.externaltrainingenabled')
        	from application_settings where setting_id = 44
        */
        begin
        end;
    end if;
    create temporary table t$tblactivityscoresview
    (activityid integer,
        userid integer,
        userscorepercentage numeric(5, 2),
        result varchar(20));
    create index "ix_t$tblactivityscoresview_clindx_#tblactivityscoresview" on t$tblactivityscoresview
        (activityid, userid);
    create temporary table t$tblmoduledetails
    (module_id integer,
        module_type varchar(500),
        module_type_id integer,
        partner_id integer,
        primary_tag varchar(1000),
        secondary_tag varchar(1000));
    create temporary table t$tblusermanagerdetails
    (user_id integer);
    create temporary table t$tblfiltereduserids
    (user_id integer);
    create index ix_t$tblfiltereduserids_clindx_tblfiltereduserids on t$tblfiltereduserids
        (user_id);
    create temporary table t$tblfilteredmoduleids
    (module_id integer);
    create temporary table t$tblfilteredmoduleanduseridswithduplicates
    (user_id integer,
        module_id integer,
        batch_id integer,
        totalcount integer);
    create temporary table t$tblfilteredmoduleanduserids
    (user_id integer,
        module_id integer,
        batch_id integer,
        totalcount integer);

    if par_journeyid = 0 and par_fetchjourneyspecificdetails = aws_sqlserver_ext.tomsbit(1) then
        select
            coalesce(par_journeyids || ', ', '') || cast (journey_id as varchar(5))
            into par_journeyids
            from public.learner_journeys
            where journey_type != 2;
        par_journeyid := null;
    end if;

    if (coalesce(var_columnencrytpionenabled, 0) = 1) then
        call public.filteruseridsforencrypteddb$tmp(par_udffilterjson, par_managerid, par_managertypeid, par_fetchnestedreportees, par_userid, par_adminuserid, par_firstname, par_lastname, par_usernameforencryption, par_emailforencryption, par_usercontexts, par_userstatus, par_journeyid, par_includeinactiveusers, par_searchstringforencryption, par_journeyids, null, par_userids, null, par_skillid, par_moduleid, par_teamfilterids);
        insert into t$tblfiltereduserids
        select
            *
            from filteruseridsforencrypteddb$tmptbl;
    else
        call public.filteruserids$tmp(par_udffilterjson, par_managerid, par_managertypeid, par_fetchnestedreportees, par_userid, par_adminuserid, par_firstname, par_lastname, par_username, par_email, par_usercontexts, par_userstatus, par_journeyid, par_includeinactiveusers, par_searchtext, par_journeyids, null, par_userids, null, par_skillid, par_moduleid, par_teamfilterids);
        insert into t$tblfiltereduserids
        select
            *
            from filteruserids$tmptbl;
    end if;
    call public.filtermoduleids$tmp(par_programid, par_skillid, par_moduleid, par_moduletype, par_partnerid, par_moduleids, par_journeyid, par_journeyids, par_primarytags, par_secondarytags, par_skillids);
    insert into t$tblfilteredmoduleids
    select
        *
        from filtermoduleids$tmptbl;
    create temporary table t$tblmoduleassesmentcount
    (module_id integer,
        assesment_count integer);

    if exists (select
        1
        from public.modules as m
        join t$tblfilteredmoduleids
            on m.module_id = t$tblfilteredmoduleids.module_id
        where m.module_type = 4) and coalesce(par_fetchiltdetails, 0) = 0 then
        var_isclassroommodulesexists := 1;
    end if;
    create temporary table t$tbluserbatches
    (user_id integer,
        module_id integer,
        batch_id integer,
        batch_status integer);
    create temporary table t$tblmodulejourneynames
    (module_id integer,
        journey_name text,
        user_id integer);

    if (var_isclassroommodulesexists = 1 and coalesce(par_fetchdistinctbatchuserscount, 0) = 1) then
        var_query := '
	insert into #tbluserbatches
	select 
		ma.user_id, ma.module_id,ma.audience_batch_id,mb.batch_status 
	from ' || var_moduleaudiencestable || ' ma	
	join #tblfilteredmoduleids on ma.module_id = #tblfilteredmoduleids.module_id
	join #tblfiltereduserids on ma.user_id = #tblfiltereduserids.user_id
	join module_batches mb on ma.module_id = mb.module_id and mb.batch_id = ma.audience_batch_id 
	where mb.batch_status <> 1
	';
        /*
        [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        exec(@query)
        */
    end if;

    if (var_isclassroommodulesexists = 1 and coalesce(par_fetchdistinctbatchuserscount, 0) = 0) then
        var_query := '
	insert into #tbluserbatches
	select 
		ma.user_id, ma.module_id,ma.audience_batch_id,mb.batch_status 
	from  ' || var_moduleaudiencestable || ' ma	
	join #tblfilteredmoduleids on ma.module_id = #tblfilteredmoduleids.module_id
	join #tblfiltereduserids on ma.user_id = #tblfiltereduserids.user_id
	join module_batches mb on ma.module_id = mb.module_id and mb.batch_id = ma.audience_batch_id 
	where mb.batch_status <> 1
	';
        /*
        [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        exec(@query)
        */
        var_query := '
	insert into #tbluserbatches
	select
		#tbluserbatches.user_id,
		#tbluserbatches.module_id,
		batchid,
		batch_status
	from #tbluserbatches
	join  ' || var_moduleaudiencestable || ' on  ' || var_moduleaudiencestable || '.module_id = #tbluserbatches.module_id and  ' || var_moduleaudiencestable || '.user_id = #tbluserbatches.user_id
	cross apply 
	openjson(audience_metadata,''$.additionalbatches'')
	with (
		batchid int ''$.batchid''
	)
	';
        /*
        [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        exec(@query)
        */
    end if;

    if par_journeyids is not null then
        insert into t$tblmodulejourneynames
        select
            journey_mandatory_learning.learning_item_id, journey_name, journey_users.user_id
            from public.learner_journeys
            inner join public.journey_mandatory_learning
                on journey_mandatory_learning.journey_id = learner_journeys.journey_id
            inner join public.journey_users
                on learner_journeys.journey_id = journey_users.journey_id
            inner join t$tblfilteredmoduleids
                on t$tblfilteredmoduleids.module_id = journey_mandatory_learning.learning_item_id
            inner join t$tblfiltereduserids
                on t$tblfiltereduserids.user_id = journey_users.user_id
            where learner_journeys.journey_id in (select
                value
                from string_split(par_journeyids, ',')) and journey_mandatory_learning.learning_item_type = 1;
    else
        if par_journeyid is not null then
            insert into t$tblmodulejourneynames
            select
                journey_mandatory_learning.learning_item_id, journey_name, journey_users.user_id
                from public.learner_journeys
                inner join public.journey_mandatory_learning
                    on journey_mandatory_learning.journey_id = learner_journeys.journey_id
                inner join public.journey_users
                    on learner_journeys.journey_id = journey_users.journey_id
                inner join t$tblfilteredmoduleids
                    on t$tblfilteredmoduleids.module_id = journey_mandatory_learning.learning_item_id
                inner join t$tblfiltereduserids
                    on t$tblfiltereduserids.user_id = journey_users.user_id
                where learner_journeys.journey_id = par_journeyid and journey_mandatory_learning.learning_item_type = 1;
        end if;
    end if;

    if var_managercolumnname is not null then
        var_query := 'alter table #tblusermanagerdetails add ' || var_managertablecolumns;
        /*
        [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        exec(@query)
        */
        var_query := '
			 insert into #tblusermanagerdetails
			select p1.user_id, ' || var_managercolumnname || ',' || var_managercolumnusername || ' from
			(select * from
			(
				select 
				users.user_id,
				manager_type_name as manager_type_name,     
				user_managers.manager_id as manager_id
				from users
				left join user_managers on users.user_id = user_managers.user_id
				left join manager_type_definitions on user_managers.manager_type_id = manager_type_definitions.manager_type_id
			) as sourcetable
			pivot 
			(
				max(manager_id) for manager_type_name in (' || var_managercolumnname || ')
			) as pivottable) as p1
			join
			(select * from
			(
				select 
				users.user_id,
				case when manager_type_name is not null then concat(manager_type_name,'' '',''user id'')  else null end as manager_type_user_id,
				user_managers.manager_id as manager_user_id
				from users
				left join user_managers on users.user_id = user_managers.user_id
				left join manager_type_definitions on user_managers.manager_type_id = manager_type_definitions.manager_type_id
			) as sourcetable
			pivot 
			(
				max(manager_user_id) for manager_type_user_id in (' || var_managercolumnusername || ')
			) as pivottable) as p2
			on p1.user_id = p2.user_id
		';
        /*
        [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
        exec(@query)
        */
    end if;

    if par_fetchassesmentdetail = 1 then
        insert into t$tblactivityscoresview
        select
            activityid, userid, (case
                when userscorepercentage < - 100 then - 100
                when userscorepercentage > 100 then 100
                else userscorepercentage
            end) as userscorepercentage, result
            from public.activityscores_view
            inner join public.module_activities_mapping
                on activityscores_view.activityid = module_activities_mapping.activity_id
            inner join t$tblfilteredmoduleids
                on module_activities_mapping.module_id = t$tblfilteredmoduleids.module_id
            inner join t$tblfiltereduserids
                on activityscores_view.userid = t$tblfiltereduserids.user_id;
        /*
        [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again.]
        insert into #tblmoduleassesmentcount
        	select distinct
        			tblids.module_id,count(1) over(partition by tblids.module_id)
        			from #tblfilteredmoduleids tblids
        			join module_activities_mapping mam on mam.module_id = tblids.module_id
        			join activities a on a.activity_id = mam.activity_id
        			where
        			(a.activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(mam.activity_id) = 1
        			or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like '%thetrainingarcade.com%'))
        			group by json_value(mam.mapping_meta_data,'$.groupid'),tblids.module_id
        			order by tblids.module_id
        */
    end if;

    if par_fetchmodulespecificdetails = 1 then
        /*
        [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again.]
        insert into #tblmoduledetails
        	select
        	modules.module_id,
        	(
        		case when partner_name is not null then partner_name
        		when module_type != 3 then type_name
        		else
        		(
        			select  partner_name from mooc_partners where partner_id in
        			(
        				select partner_id from mooc_course_catalog where mooc_course_id = module_lessonid
        			)
        		)
        		end
        	)
        	as [module_type],
        	module_type as [module_type_id],
        	(
        		case when partner_id is not null then partner_id
        		when module_type != 3 then null
        		else
        		(
        			select  partner_id from mooc_partners where partner_id in
        			(
        				select partner_id from mooc_course_catalog where mooc_course_id = module_lessonid
        			)
        		)
        		end
        	)
        	as [partner_id],
        	(
        		select string_agg(tag_name,'|') from module_tag_mapping
        		inner join module_tags on
        		module_tag_mapping.tag_id = module_tags.tag_id
        		where module_id = modules.module_id
        		and is_primary = 1 and tag_name is not null and tag_name <> ''
        	) as [primary_tag],
        	(
        		select string_agg(tag_name,'|') from module_tag_mapping
        		inner join module_tags on
        		module_tag_mapping.tag_id = module_tags.tag_id
        		where module_id = modules.module_id
        		and is_primary = 0 and tag_name is not null and tag_name <> ''
        	) as [secondary_tag]
        	from modules
        	inner join #tblfilteredmoduleids on modules.module_id = #tblfilteredmoduleids.module_id
        	inner join constants_module_types on modules.module_type = constants_module_types.type_id
        	left join mooc_partners on module_type = 1 and iif(module_metadata = '',0,cast(json_value(module_metadata,'$.modulecoursetype') as int)) = partner_id
        	where
        	(module_state in (2,4)  or (module_type = 4 and module_state in (2,3)) or (module_type =  2 and module_state = 1))
        */
        begin
        end;
    end if;

    if exists (select
        *
        from public.program_categories
        limit 1) then
        var_displayprogramcategory := 1;
    end if;
    var_moduledetails := '' ||
    case par_fetchiltdetails = 1
        when true then ' case when modules.module_type = 4 then batch_start_date else completion_due_date end as '
        else '
completion_due_date as '
    end + var_aliasmoduleduedate::varchar || ', case when modules.module_type = 1 or modules.module_type = 3 then nullif(module_est_time,0)
' +
    case par_fetchiltdetails = 1
        when true then 'when modules.module_type = 4  then nullif(dbo.getestimateddurationforclassroom(modules.module_id,iltdetails.batch_id,''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || '),0)'
        else 'when modules.module_type = 4 and audience_metadata is not null and audience_metadata <> '''' and isjson(audience_metadata) > 0 then nullif(dbo.getestimateddurationforclassroom(modules.module_id,cast(isnull(json_value(audience_metadata,''$.batchid''),0) as int),''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || '),0)'
    end || 'when modules.module_type = 2 and module_metadata is not null and module_metadata <> '''' and isjson(module_metadata) > 0 then nullif(cast(coalesce(json_value(module_metadata,''$.actualsessionduration''),json_value(module_metadata,''$.sessionduration'')) as decimal(18,2)),0)
else null end as ' + var_aliasestimatedduration::numeric || ',
';
    var_timespentdetails := ' case
							when modules.module_type = 1 or modules.module_type = 3 then nullif(module_est_time,0)
							' ||
    case par_fetchiltdetails = 1
        when true then 'when modules.module_type = 4  then nullif(dbo.getestimateddurationforclassroom(modules.module_id,iltdetails.batch_id,''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || '),0)'
        else 'when modules.module_type = 4 and audience_metadata is not null and audience_metadata <> '''' and isjson(audience_metadata) > 0 then nullif(dbo.getestimateddurationforclassroom(modules.module_id,cast(isnull(json_value(audience_metadata,''$.batchid''),0) as int),''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || '),0)'
    end || 'when modules.module_type = 2 and module_metadata is not null and module_metadata <> '''' and isjson(module_metadata) > 0 then nullif(cast(coalesce(json_value(module_metadata,''$.actualsessionduration''),json_value(module_metadata,''$.sessionduration'')) as decimal(18,2)),0)
							else null end as ' + var_aliasestimatedduration::numeric || ',
						   case
							when modules.module_type = 1 and cumulative_time_spent > 0 and module_est_time > 0 and cumulative_time_spent > (2 * module_est_time) then convert(varchar(20),(2 * module_est_time))
							when ((modules.module_type = 1 or modules.module_type = 2) and is_complete=1 and cumulative_time_spent = 0) then convert(varchar(20),''< 1'')
							when modules.module_type = 1 or modules.module_type = 2 then convert(varchar(20),nullif(cumulative_time_spent,0))
							' +
    case par_fetchiltdetails = 1
        when true then 'when modules.module_type = 4  then convert(varchar(20),nullif(dbo.getactualtimespentforclassroom(modules.module_id,iltdetails.batch_id,users.user_id),0))'
        else 'when modules.module_type = 4 and audience_metadata is not null and audience_metadata <> '''' and isjson(audience_metadata) > 0 and is_complete = 1 then convert(varchar(20),nullif(dbo.getcumulativetimespentforclassroom(modules.module_id,cast(isnull(json_value(audience_metadata,''$.batchid''),0) as int),users.user_id,''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || ',null,null,null,null),0))'
    end || 'when modules.module_type = 3 and cumulative_time_spent > 0 then convert(varchar(20),cumulative_time_spent)
							when modules.module_type = 3 and module_est_time > 0 and completion_percentage > 0 then convert(varchar(20),cast((module_est_time * completion_percentage) / 100 as int))
							else null end as ' + var_aliastimespent::numeric || ',';
    /* the case statements inside the @selectcolumns is causing field name fetch issue while splitting only with comma. so add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. the logic for util_splitstring(@selectcolumns,', ') has been changed to split based on extra space. */
    var_selectcolumns := '
' ||
    case par_fetchtotalcount = 1 and coalesce(par_isreport, 0) = 0
        when true then 'totalcount as ' || var_aliastotalcount || ', '
        else ''
    end || '
' +
    case coalesce(par_isreport, 0) = 1 or par_islearnerlevelreport = 1
        when true then ''
        else ' users.user_id as userid, '
    end || '
' +
    case par_islearnerlevelreport = 0
        when true then ' user_name as ' || var_aliasusername || ', '
        else ''
    end || '
' +
    case par_fetchcountbystatus = 1 and coalesce(par_isreport, 0) = 0
        when true then ' totalusercount, completedcount, notstartedcount, inprogresscount, '
        else ''
    end || ' 
' +
    case par_islearnerlevelreport = 0
        when true then ' display_name as ' || var_aliasuserdisplayname || ',  email, '
        else ''
    end || '
' +
    case par_islearnerlevelreport = 0
        when true then 'case when user_status = 1 then ''active'' when user_status = 2 then ''inactive'' when user_status = 3 then ''locked'' else ''active'' end as ' || var_aliasuserstatus || ', '
        else ''
    end +
    case par_fetchmodulespecificdetails = 1 and par_fetchjourneyspecificdetails = 1
        when true then ' journey_name as ' || var_aliasjourneyname || ', '
        else ''
    end + +
    case coalesce(par_isreport, 0) = 0
        when true then ' modules.module_id as moduleid, '
        else ''
    end || ' ' +
    case coalesce(par_isreport, 0) = 0
        when true then ' #tblfilteredmoduleanduserids.batch_id as batch_id, '
        else ''
    end || ' ' +
    case var_isclassroommodulesexists = 1 and coalesce(par_fetchiltdetails, 0) = 0
        when true then 'module_name + case when (batch_name is not null) then ''-'' + batch_name else '''' end'
        else 'module_name'
    end || ' as ' + var_aliasmodulename::numeric || ', ' || ' (select top 1 user_name from users where user_id = module_author) as ' + var_aliasmoduleauthorid::numeric || ', ' || ' (
		select top 1 display_name from users
		where user_id = module_author
	)  as ' + var_aliasmoduleauthorname::numeric || ', ' +
    case coalesce(par_isreport, 0) = 0
        when true then 'modules.module_cost as ' || var_aliasmodulecost || ', '
        else ''
    end +
    case par_fetchmodulespecificdetails = 1
        when true then ('#tblmoduledetails.module_type as ' || var_aliasmoduletype || ', ')::numeric +
        case coalesce(par_isreport, 0) = 0
            when true then '#tblmoduledetails.module_type_id as ' || var_aliasmoduletypeid || ', ' || ' partner_id as partnerid, '
            else ''
        end +
        case par_journeyid is null and par_islearnerlevelreport = 0
            when true then ' primary_tag as ' || var_aliasprimarytag || ', secondary_tag as ' || var_aliassecondarytag || ', '
            else ''
        end
        else ''
    end || '
' +
    case par_fetchiltdetails = 1
        when true then '(
	case when modules.module_type = 4
		then
			case when 
				iltdetails.attendance = ''present'' and iltdetails.batchstatus = 3
			then batch_start_date
			else null
		end
	else
		case when (is_complete = 1 and completion_percentage > 0)
			then isnull(started_on,published_on)
			when (is_complete = 0 and completion_percentage = 0)
			then null
			else
			started_on
		end
	end
) 
as ' || var_aliasstartedon || ','
        else
        case (par_fetchmodulespecificdetails = 1 or par_fetchactivityanalytics = 1) and par_journeyid is null
            when true then 'case when modules.module_type = 1 and (is_complete = 1 or completion_percentage > 0) then isnull(started_on,published_on) else started_on end as ' || var_aliasstartedon || ','
            else ''
        end
    end || '
' +
    case (par_fetchmodulespecificdetails = 1 or par_fetchactivityanalytics = 1) and par_journeyid is null
        when true then ' ' || var_moduledetails || ''
        else ''
    end +
    case par_fetchmodulespecificdetails = 1 and par_journeyid is null
        when true then ' case 
 when modules.module_type = 1 and cumulative_time_spent > 0 and module_est_time > 0 and cumulative_time_spent > (2 * module_est_time) then convert(varchar(20),(2 * module_est_time)) 
 when ((modules.module_type = 1 or modules.module_type = 2) and is_complete=1 and cumulative_time_spent = 0) then convert(varchar(20),''< 1'')
 when modules.module_type = 1 or modules.module_type = 2 then convert(varchar(20),nullif(cumulative_time_spent,0))
 '::numeric +
        case par_fetchiltdetails = 1
            when true then 'when modules.module_type = 4  then convert(varchar(20),nullif(dbo.getactualtimespentforclassroom(modules.module_id,iltdetails.batch_id,users.user_id),0))'
            else 'when modules.module_type = 4 and audience_metadata is not null and audience_metadata <> '''' and isjson(audience_metadata) > 0 and is_complete = 1 then convert(varchar(20),nullif(dbo.getcumulativetimespentforclassroom(modules.module_id,cast(isnull(json_value(audience_metadata,''$.batchid''),0) as int),users.user_id,''' || var_timezone || ''',' || cast (var_fulldayhours as varchar(10)) || ',null,null,null,null),0))'
        end + 'when modules.module_type = 3 and cumulative_time_spent > 0 then convert(varchar(20),cumulative_time_spent) 
 when modules.module_type = 3 and module_est_time > 0 and completion_percentage > 0 then convert(varchar(20),cast((module_est_time * completion_percentage) / 100 as int))
 else null end as '::numeric + var_aliastimespent::numeric + ', '::numeric
        else ''
    end +
    case coalesce(par_fetchmodulespecificdetails, 0) = 0 and coalesce(par_fetchactivityanalytics, 0) = 0 and par_ismypeoplereport = 1
        when true then '' || var_timespentdetails || ''
        else ''
    end +
    case coalesce(par_isreport, 0) = 0
        when true then ' enrollment_type as enrollmenttype, '
        else ''
    end +
    case par_journeyid is null
        when true then '(
	case
		when enrollment_type = 1 then ''push enrollment''
		when enrollment_type = 2 then ''self enrollment''
		when enrollment_type = 3 then ''manager enrolled''
	end
) as ' || var_aliasenrollmenttypedescription || ', '
        else ''
    end +
    case par_fetchlastaccessedon = 1 and par_journeyid is null
        when true then ' case when modules.module_type = 1 and is_complete = 1 then isnull(last_accessed_on,completed_on) else last_accessed_on end as ' || var_aliaslatestactivityon || ', '
        else ''
    end +
    case par_journeyid is null
        when true then
        case par_fetchiltdetails = 1
            when true then '(
	case when modules.module_type = 4
		then
			case when 
				iltdetails.attendance = ''present'' and iltdetails.batchstatus = 3
			then ''completed''
			else ''not started''
		end
	else
		case when (is_complete = 1 and completion_percentage > 0)
			then ''completed''
			when ((is_complete = 0 and completion_percentage > 0 and  completion_percentage < 100) or started_on is not null)
			then ''in progress''
			else
			''not started''
		end
	end
) 
as '
            else '(case when (is_complete = 1 and completion_percentage > 0)
			then ''completed''
			when ((is_complete = 0 and completion_percentage > 0 and  completion_percentage < 100) or started_on is not null)
			then ''in progress''
			else
			''not started''
		end
) 
as '
        end + var_aliasmodulestatus::numeric + ', '::numeric
        else ''
    end +
    case par_fetchcompletiondetails = 1
        when true then
        case par_fetchiltdetails = 1
            when true then '(
	case when modules.module_type = 4
		then
			case when 
				iltdetails.attendance = ''present'' and iltdetails.batchstatus = 3
			then 100
			else 0
		end
	else completion_percentage end) as '
            else 'completion_percentage as '
        end + var_aliascompletionpercentage::numeric + ', '::numeric
        else ''
    end || '
' +
    case coalesce(par_isreport, 0) = 0
        when true then ' module_lessonid as modulelessonid, '
        else ''
    end || 'case when modules.module_type = 4
		then ' +
    case par_fetchiltdetails = 1
        when true then ' batch_start_date '
        else '
published_on '
    end || ' else published_on end as ' + var_aliaspublishedon::numeric || ', ' || '
' +
    case par_fetchcompletiondetails = 1
        when true then 'case when modules.module_type = 4
		then '::numeric +
        case par_fetchiltdetails = 1
            when true then ' case when 
				iltdetails.attendance = ''present'' and iltdetails.batchstatus = 3
			then batch_end_date
			else null end'
            else ' completed_on'
        end + ' else completed_on end as '::numeric + var_aliascompletedon::numeric + ', '::numeric
        else ''
    end || '
' +
    case par_fetchcompletiondetails = 1 and par_journeyid is null
        when true then
        case coalesce(par_isreport, 0) = 0
            when true then 'is_complete as '
            else
            case par_fetchiltdetails = 1
                when true then '(
										case when modules.module_type = 4
											then
												case when 
													iltdetails.attendance = ''present'' and iltdetails.batchstatus = 3 and (iltdetails.survey = ''na''  or iltdetails.survey = ''submitted'')
												then ''yes''
												else ''no''
											end
										else
											case when is_complete = 1 then ''yes'' else ''no'' end 
											end
									) as '
                else 'case when is_complete = 1 then ''yes'' else ''no'' end as '
            end
        end + var_aliasiscomplete::numeric + ', '::numeric
        else ''
    end || ' 
' +
    case coalesce(par_isreport, 0) = 0
        when true then 'case when program_categories.category_id is null then ''-'' else program_categories.category_id end as programcategoryid, '
        else ''
    end || '
' +
    case par_journeyid is null and var_displayprogramcategory = 1
        when true then 'case when category_name is null then ''-'' else category_name end as ' || var_aliasprogramcategoryname || ', '
        else ''
    end || '
' +
    case coalesce(par_isreport, 0) = 0
        when true then ' programs.program_id as programid, '
        else ''
    end || '
' +
    case par_journeyid is null
        when true then ' program_name as ' || var_aliasprogramname || ', '
        else ''
    end || '
' +
    case coalesce(par_isreport, 0) = 0
        when true then ' skills.skill_id as skillid, '
        else ''
    end || '
skill_name as ' + var_aliasskillname::numeric || '
' +
    case par_fetchassesmentdetail = 1
        when true then (',isnull(#tblmoduleassesmentcount.assesment_count,0) as ' || var_aliasassesmentcount || '')::numeric +
        case par_islearnerlevelreport = 0
            when true then ', isnull(passcount,0) as ' || var_aliaspasscount || ''
            else ' '
        end + ', averagescore as '::numeric + var_aliasaveragescore::numeric +
        case par_fetchassesmentresult = 1
            when true then ', assesmentresult as ' || var_aliasassesmentresult
            else ''
        end
        else ''
    end || '
' +
    case par_fetchiltdetails = 1
        when true then (', attendance, comments, preread as ' || var_aliaspreread || ', inclassmaterial as ' || var_aliasinclassmaterial || ', postread as ' || var_aliaspostread || ', survey, batch_name as ' || var_aliasbatchname || ', batch_start_date as ' || var_aliasbatchstartdate || ', batch_end_date as ' || var_aliasbatchenddate || ', costperlearner as ' || var_aliascostperlearner)::numeric +
        case coalesce(var_columnencrytpionenabled, 0) = 1
            when true then ' '
            else ', instructors, instructorids as ' || var_aliasinstructoruserids
        end
        else ''
    end || '
' +
    case par_fetchiltdetails = 1
        when true then + ', venue as ' || var_aliasvenuedetails
        else ''
    end || '
' +
    case par_fetchiltdetails = 1 and var_externaltrainingenabled = 1
        when true then ', iltmoduletype as ' || var_aliasiltmoduletype
        else ''
    end || '
' +
    case par_fetchiltdetails = 1 and var_enablesessionsforbatches = 1
        when true then ', totalsessions as ' || var_aliastotalsessions || ', sessionsattended as ' || var_aliassessionsattended
        else ''
    end || '
' +
    case par_fetchudfdetails = 1
        when true then ', ' || var_udfsummarycolumnname
        else ''
    end || '
' +
    case (par_isreport = 1 and par_islearnerlevelreport = 0) and lower(var_moduleattributecolumns) <> lower('')
        when true then ', ' || var_moduleattributecolumns
        else ''
    end || '
' +
    case lower(var_managerheadercolumnname) <> lower('')
        when true then ',' || var_managerheadercolumnname
        else ''
    end || '
' +
    case lower(var_managerheadercolumnusername) <> lower('')
        when true then ',' || var_managerheadercolumnusername
        else ''
    end;

    if coalesce(par_dateperiodtype, 0) = 1 then
        var_applydatefilteron := 'completed_on';
    else
        if coalesce(par_dateperiodtype, 0) = 2 then
            var_applydatefilteron := 'last_accessed_on';
        else
            if coalesce(par_dateperiodtype, 0) = 3 then
                var_applydatefilteron := 'published_on';
            end if;
        end if;
    end if;
    /*
    [9996 - severity critical - transformer error occurred in casewhenclause. please submit report to developers.]
    set @moduleaudiencefilter =
    case when @iscomplete is not null or @inprogress is not null or @notstarted is not null or @modulefromdate is not null or @moduletodate is not null or @fromtimeperiod is not null or @totimeperiod is not null then
    trim
    ('and ' from
    	' where '
    	+ iif(@iscomplete is not null, '(is_complete = 1 and completion_percentage > 0) and','')
    	+ iif(@inprogress is not null, '(is_complete = 0 and ((completion_percentage > 0 and  completion_percentage < 100) or started_on is not null)) and','')
    	+ iif(@notstarted is not null, '(is_complete = 0 and completion_percentage = 0 and started_on is null) and','')
    	+ iif(@modulefromdate is not null, 'published_on >= ''' + cast(@modulefromdate as varchar(100)) + ''' and ','')
    	+ iif(@moduletodate is not null, 'published_on <= ''' + cast(@moduletodate as varchar(100)) + ''' and ','')
    	+ iif(@fromtimeperiod is not null and @totimeperiod is not null and isnull(@dateperiodtype, 0) = 0, '
    	(
    		(published_on >= ''' + cast(@fromtimeperiod as varchar(100)) + ''' and published_on <= ''' + cast(@totimeperiod as varchar(100)) + ''')
    		or
    		(completed_on >= ''' + cast(@fromtimeperiod as varchar(100)) + ''' and completed_on <= ''' + cast(@totimeperiod as varchar(100)) + ''')
    		or
    		(last_accessed_on >= ''' + cast(@fromtimeperiod as varchar(100)) + ''' and last_accessed_on <= ''' + cast(@totimeperiod as varchar(100)) + ''')
    	)
    	and ','')
    	+ iif(@fromtimeperiod is not null and @totimeperiod is null and isnull(@dateperiodtype, 0) = 0, '
    	(
    		published_on >= ''' + cast(@fromtimeperiod as varchar(100)) + '''
    		or
    		completed_on >= ''' + cast(@fromtimeperiod as varchar(100)) + '''
    		or
    		last_accessed_on >= ''' + cast(@fromtimeperiod as varchar(100)) + '''
    	)
    	and ','')
    	+ iif(@totimeperiod is not null and @fromtimeperiod is null and isnull(@dateperiodtype, 0) = 0, '
    	(
    		published_on <= ''' + cast(@totimeperiod as varchar(100)) + '''
    		or
    		completed_on <= ''' + cast(@totimeperiod as varchar(100)) + '''
    		or
    		last_accessed_on <= ''' + cast(@totimeperiod as varchar(100)) + '''
    	) and ','')
    	+ iif(@fromtimeperiod is not null and @totimeperiod is not null and isnull(@dateperiodtype, 0) != 0, '
    	(
    		( ' + @applydatefilteron + ' >= ''' + cast(@fromtimeperiod as varchar(100)) + ''' and ' + @applydatefilteron + ' <= ''' + cast(@totimeperiod as varchar(100)) + ''')
    	)
    	and ','')
    	+ iif(@fromtimeperiod is not null and @totimeperiod is null and isnull(@dateperiodtype, 0) != 0, '
    	(
    		' + @applydatefilteron + ' >= ''' + cast(@fromtimeperiod as varchar(100)) + '''
    	)
    	and ','')
    	+ iif(@totimeperiod is not null and @fromtimeperiod is null and isnull(@dateperiodtype, 0) != 0, '
    	(
    		' + @applydatefilteron + ' <= ''' + cast(@totimeperiod as varchar(100)) + '''
    	) and ','')
    )
    else
    ''
    end
    */
    if par_fetchiltdetails = 1 then
        var_iltdetailsquery := 'outer apply
(
	select
	batch_id,
	totalsessions,
	attendance_status as attendance,
	comments,
	batchstatus,
	sessionsattended,
	case when  issurveyavailable = 1
	then
		case when issurveyattended = 1 then ''submitted'' else ''not submitted'' end
	else 
		''na'' 
	end as survey,
	case when modules.module_type = 4
	then
		case when module_metadata is not null and module_metadata <> ''''
		then 
			case when isnull(json_value(module_metadata,''$.trainingtype''),'''') <> '''' 
			then
				case when json_value(module_metadata,''$.trainingtype'') = 1 then ''internal''
				when json_value(module_metadata,''$.trainingtype'') = 2 then ''external''
				end
			else
				null
			end
		else 
			null
		end 
	end as iltmoduletype,
	issurveyattended
	from
	classroom_module_users where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id
) iltdetails ';
        var_iltactivitydetailsquery := 'outer apply
(
	select
	case 
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_completion on module_activities_mapping.activity_id = learner_activity_completion.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 1
	) then ''completed''
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_analytics on module_activities_mapping.activity_id = learner_activity_analytics.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 1
	) then ''in progress''
	when
	exists
	(
		select 1 from module_activities_mapping
		where module_id =  ' || var_moduleaudiencestable || '.module_id and mapping_type = 1
	) then ''not started''
	else ''na''
	end as preread,
	case 
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_completion on module_activities_mapping.activity_id = learner_activity_completion.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 2
	) then ''completed''
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_analytics on module_activities_mapping.activity_id = learner_activity_analytics.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 2
	) then ''in progress''
	when
	exists
	(
		select 1 from module_activities_mapping
		where module_id =  ' || var_moduleaudiencestable || '.module_id and mapping_type = 2
	) then ''not started''
	else ''na''
	end as inclassmaterial,
	case 
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_completion on module_activities_mapping.activity_id = learner_activity_completion.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 3
	) then ''completed''
	when 
	exists
	(
		select 1 from module_activities_mapping
		inner join learner_activity_analytics on module_activities_mapping.activity_id = learner_activity_analytics.activity_id
		where module_id =  ' || var_moduleaudiencestable || '.module_id and user_id =  ' || var_moduleaudiencestable || '.user_id and mapping_type = 3
	) then ''in progress''
	when
	exists
	(
		select 1 from module_activities_mapping
		where module_id =  ' || var_moduleaudiencestable || '.module_id and mapping_type = 3
	) then ''not started''
	else ''na''
	end as postread
	where  modules.module_type = 4

) iltactivitydetails ';
        var_batchdetailsquery := 'outer apply
(
	select 
	module_batches.batch_id,
	batch_name,
	batch_start_date,
	json_value(batch_metadata,''$.costperlearner'') as costperlearner,
	batch_end_date,
	json_value(batch_metadata,''$.venue'') as venue ' ||
        case coalesce(var_columnencrytpionenabled, 0) = 1
            when true then ' '
            else '	,string_agg(display_name,'','') as instructors,
		string_agg(convert(nvarchar(max),user_name),'','') as instructorids'
        end || '
	from module_batches
	inner join #tblmoduleaudiencebatchmeta on module_batches.module_id = #tblmoduleaudiencebatchmeta.moduleid and module_batches.batch_id = #tblmoduleaudiencebatchmeta.batchid and #tblmoduleaudiencebatchmeta.userid =  ' + var_moduleaudiencestable::numeric || '.user_id
	left join module_batch_instructors on module_batches.batch_id  = module_batch_instructors.batch_id
	left join users on module_batch_instructors.instructor_user_id = users.user_id
	where 
	#tblmoduleaudiencebatchmeta.batchid = iltdetails.batch_id
	group by module_batches.batch_id,batch_name,batch_start_date,batch_end_date,batch_metadata
) batchdetails ';
    end if;

    if (par_fetchcountbystatus = 1) then
        execute concat('insert into t$tblstatuscounts', ' ', var_moduledetailquery);
    end if;

    if exists (select
        1
        from public.organization_information
        where lower(organization_identifier) in (lower('iocl1'), lower('amazon'), lower('amazonindia2022'), lower('ioclqa'), lower('stagingcorp'), lower('disprzindia'), lower('icicibank12'))) and coalesce(var_isjourneyflow, 0) = 0 then
        var_query := '
	insert into #tblfilteredmoduleanduseridswithduplicates
	select user_id,module_id,batch_id,totalcount
	from
	(
		select
		' || var_moduleaudiencestable || '.user_id,
		' || var_moduleaudiencestable || '.module_id,
		' ||
        case var_isclassroommodulesexists = 1
            when true then '#tbluserbatches.batch_id'
            else 'null'
        end || ' as batch_id,
		' +
        case par_fetchtotalcount = 1 and coalesce(par_isreport, 0) = 0
            when true then 'count(1) over() as totalcount'
            else 'null as totalcount'
        end || '
		from ' + var_moduleaudiencestable::numeric || '
		inner join #tblfiltereduserids on ' + var_moduleaudiencestable::numeric || '.user_id = #tblfiltereduserids.user_id
		inner join #tblfilteredmoduleids on ' + var_moduleaudiencestable::numeric || '.module_id = #tblfilteredmoduleids.module_id 
		' +
        case var_isclassroommodulesexists = 1
            when true then 'left join #tbluserbatches on #tbluserbatches.module_id = #tblfilteredmoduleids.module_id and ' || var_moduleaudiencestable || '.user_id = #tbluserbatches.user_id'
            else ''
        end || '
		' + var_moduleaudiencefilter::numeric || '
		order by ' + var_moduleaudiencestable::numeric || '.module_id,' + var_moduleaudiencestable::numeric || '.user_id
		offset ' || coalesce(cast (par_offset as varchar(20)), '0') || ' rows 
		fetch next ' || coalesce(cast (par_fetchcount as varchar(20)), '2000000000') || ' rows only
	)a
	';
    else
        var_query := '
	insert into #tblfilteredmoduleanduseridswithduplicates
	select user_id,module_id,batch_id,totalcount
	from
	(
		select  
		users.user_id,
		modules.module_id,
		' ||
        case var_isclassroommodulesexists = 1
            when true then '#tbluserbatches.batch_id'
            else 'null'
        end || ' as batch_id,
		' +
        case par_fetchtotalcount = 1 and coalesce(par_isreport, 0) = 0
            when true then 'count(1) over() as totalcount,'
            else 'null as totalcount,'
        end || '
		' + (select
            regexp_replace(item, 'module_audiences.', var_moduleaudiencestable || '.', 'gi')
            from public.util_splitstring(var_selectcolumns, ', ')
            where lower(item) like lower('%' || coalesce(par_orderby, 'user_name') || '%')
            limit 1) || '
		from #tblfiltereduserids
		inner join users on #tblfiltereduserids.user_id = users.user_id
		' +
        case
            when par_journeyid is not null or (par_journeyids is not null and par_fetchjourneyspecificdetails = 1) then ('
		inner join #tblmodulejourneynames on #tblmodulejourneynames.user_id = #tblfiltereduserids.user_id
		left outer join ' || var_moduleaudiencestable || ' on ' || var_moduleaudiencestable || '.user_id = #tblmodulejourneynames.user_id and #tblmodulejourneynames.module_id = ' || var_moduleaudiencestable || '.module_id
		inner join #tblfilteredmoduleids on #tblmodulejourneynames.module_id = #tblfilteredmoduleids.module_id 
		inner join modules on #tblmodulejourneynames.module_id = modules.module_id ')::numeric +
            case var_isclassroommodulesexists = 1
                when true then ' left join #tbluserbatches on modules.module_id = #tbluserbatches.module_id and ' || var_moduleaudiencestable || '.user_id = #tbluserbatches.user_id and modules.module_type = 4'
                else ''
            end + +
            case par_fetchmodulespecificdetails = 1
                when true then 'inner join #tblmoduledetails on modules.module_id = #tblmoduledetails.module_id'
                else ''
            end
            else ('
		inner join ' || var_moduleaudiencestable || ' on ' || var_moduleaudiencestable || '.user_id = #tblfiltereduserids.user_id
		inner join #tblfilteredmoduleids on ' || var_moduleaudiencestable || '.module_id = #tblfilteredmoduleids.module_id 
		inner join modules on ' || var_moduleaudiencestable || '.module_id = modules.module_id
		left join #tblmoduleassesmentcount on ' || var_moduleaudiencestable || '.module_id = #tblmoduleassesmentcount.module_id
		')::numeric +
            case var_isclassroommodulesexists = 1
                when true then ' left join #tbluserbatches on modules.module_id = #tbluserbatches.module_id and ' || var_moduleaudiencestable || '.user_id = #tbluserbatches.user_id and modules.module_type = 4'
                else ''
            end + '
		'::numeric +
            case par_fetchmodulespecificdetails = 1
                when true then 'inner join #tblmoduledetails on modules.module_id = #tblmoduledetails.module_id'
                else ''
            end + '
		'::numeric +
            case par_fetchmodulespecificdetails = 1 and par_fetchjourneyspecificdetails = 1
                when true then 'inner join #tblmodulejourneynames on #tblmoduledetails.module_id = #tblmodulejourneynames.module_id and #tblmodulejourneynames.user_id = #tblfiltereduserids.user_id'
                else ''
            end + '
		'::numeric +
            case var_isclassroommodulesexists = 1
                when true then 'left join module_batches on module_batches.module_id = modules.module_id and module_batches.batch_id = #tbluserbatches.batch_id'
                else ''
            end + '
		'::numeric
        end || '
		inner join skills on modules.skill_id = skills.skill_id
		inner join programs on skills.program_id = programs.program_id';

        if (lower(par_orderby) in (lower('programcategoryname'), lower('programcategoryid'), lower('programname'), lower('publishedon'), lower('startedon'), lower('completedon'), lower('lastaccessedon'), lower('iscomplete'), lower('skillid'), lower('skillname'))) then
            var_query := var_query || ' left join program_categories on programs.program_category_id = program_categories.category_id
				inner join constants_module_types on modules.module_type = constants_module_types.type_id';
        end if;

        if ((par_orderby is not null and lower(par_orderby) <> lower('')) and strpos(var_udfsummarycolumnname, '[' || par_orderby || ']') > 0) then
            var_query := var_query::numeric + +
            case par_fetchudfdetails = 1
                when true then ' left join udf_summary on #tblfiltereduserids.user_id = udf_summary.user_id'
                else ''
            end || '
				' +
            case var_managerheadercolumnname is not null or var_managerheadercolumnusername is not null
                when true then 'left join #tblusermanagerdetails on #tblfiltereduserids.user_id = #tblusermanagerdetails.user_id'
                else ''
            end || ' ';
        end if;

        if ((par_orderby is not null and lower(par_orderby) <> lower('')) and lower(par_orderby) in (lower('assesmentcount'), lower('passcount'), lower('averagescore'), lower('assesmentresult'))) then
            var_query := var_query ||
            case
                when par_fetchassesmentdetail = 1 then ' 
		outer apply
		(
			select
			count
			(
				distinct
				(
					case when ((activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like ''%thetrainingarcade.com%'')) then module_activities_mapping.activity_id else null end
				)
			) as assesmentcount,
			count
			(
				distinct
				(
					case when #tblactivityscoresview.result = ''pass'' then module_activities_mapping.activity_id else null end
				)
			) as passcount,
				' ||
                case
                    when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 1 then ' 	case when count(case when activity_type_id = 3 and isjson(activity_meta_information) = 1 and cast(json_value(activity_meta_information, ''$.canhideresults'') as bit) = 1 then module_activities_mapping.activity_id else null end) > 0 then null 
			 else avg(userscorepercentage) 
		end 
	'
                    else ' avg(userscorepercentage)'
                end || ' as averagescore' ||
                case
                    when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 0 then ',case when count(case when ((activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like ''%thetrainingarcade.com%'')) then module_activities_mapping.activity_id else null end)  < 2 then
		max(result)
	else
		cast(count(case when result = ''pass'' then 1 else null end) as varchar(5)) + '' pass ,'' + cast(count(case when result = ''pending evaluation'' then 1 else null end) as varchar(20)) + '' pending evaluation and '' + cast(count(case when result = ''fail'' then 1 else null end) as varchar(5)) + '' fail''
	end'
                    when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 1 then ',case  when count(case when activity_type_id = 3 and isjson(activity_meta_information) = 1 and cast(json_value(activity_meta_information, ''$.canhideresults'') as bit) = 1 then module_activities_mapping.activity_id else null end) > 0 then ''n/a'' 
		    else
			case 
				when 
				count(case when ((activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like ''%thetrainingarcade.com%'')) then module_activities_mapping.activity_id else null end) < 2 then
				max(result)
				else
				cast(count(case when result = ''pass'' then 1 else null end) as varchar(5)) + '' pass ,'' + cast(count(case when result = ''pending evaluation'' then 1 else null end) as varchar(20)) + '' pending evaluation and '' + cast(count(case when result = ''fail'' then 1 else null end) as varchar(5)) + '' fail''
			end
		end'
                    else ',null'
                end || ' as assesmentresult
			from
			module_activities_mapping 
			inner join activities on module_activities_mapping.activity_id = activities.activity_id
			left join #tblactivityscoresview  on module_activities_mapping.activity_id = #tblactivityscoresview.activityid and ' || var_moduleaudiencestable || '.user_id = #tblactivityscoresview.userid
			where module_id = modules.module_id
			group by module_id
		) activitydetail '
                else ' '
            end;
        end if;
        var_query := var_query || ' ' || regexp_replace(var_iltdetailsquery, 'module_audiences.', var_moduleaudiencestable || '.', 'gi') || regexp_replace(var_iltactivitydetailsquery, 'module_audiences.', var_moduleaudiencestable || '.', 'gi') ||
        /* + replace(@batchdetailsquery,'module_audiences.',@moduleaudiencestable+'.') --commenting this for because #tblmoduleaudiencebatchmeta will be executed later. */
        regexp_replace(var_moduleaudiencefilter, 'module_audiences.', var_moduleaudiencestable || '.', 'gi') ||
        case var_isclassroommodulesexists = 1
            when true then
            case lower(var_moduleaudiencefilter) <> lower('')
                when true then ' and'
                else ' where'
            end + ' (modules.module_type <> 4 or (#tbluserbatches.user_id is not null)) '::numeric
            else ''
        end +
        case coalesce(var_columnencrytpionenabled, 0) = 1
            when true then ' order by users.updated_on ' || coalesce(par_orderbytype, 'asc')
            else (' order by ' || ' ')::numeric +
            case lower(par_orderby) = lower('completedon')
                when true then ' case when completed_on is null then case  when (is_complete = 1 and completion_percentage > 0) then 1 when (is_complete = 0 and completion_percentage = 0) then 2 when (is_complete = 0 and completion_percentage > 0 and completion_percentage < 100) then 3 end else completed_on end '
                else ' [' || coalesce(par_orderby, 'user_name') || '] '
            end + coalesce(par_orderbytype, 'asc') +
            case lower(par_orderby) in (lower('assesmentcount'), lower('passcount'), lower('averagescore'), lower('assesmentresult'))
                when true then ',modules.module_id '
                else ''
            end +
            case lower(par_orderby) <> lower('userdisplayname')
                when true then ',display_name '
                else ''
            end
        end || ' offset ' || coalesce(cast (par_offset as varchar(20)), '0') || ' rows 
		fetch next ' || coalesce(cast (par_fetchcount as varchar(20)), '2000000000') || ' rows only
	)a
	';
    end if;
    /*
    [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
    exec(@query)
    */
    insert into t$tblfilteredmoduleanduserids
    select distinct
        *
        from t$tblfilteredmoduleanduseridswithduplicates;
    /* ----changeing classroom_module_users view to this for better performance------------ */
    
    /*
    [7939 - severity critical - aws sct can't convert the json_value(nvarchar,nvarchar) json system function. revise your code to use a user-defined function, and try again., 7940 - severity critical - aws sct can't convert openjson system table-valued functions. revise your code to use a user-defined function, and try again.]
    select m.module_id as moduleid,ma.user_id as userid,audmeta.batchid as batchid
    		into #tblmoduleaudiencebatchmeta
    		from module_audiences ma
    		join modules m on m.module_id = ma.module_id
    		join #tblfilteredmoduleanduserids on ma.module_id = #tblfilteredmoduleanduserids.module_id and ma.user_id = #tblfilteredmoduleanduserids.user_id
    		cross apply
    		(
    			select
    			json_value(audience_metadata,'$.batchid') as batchid
    			union
    			select
    			batchid
    			from openjson(audience_metadata,'$.additionalbatches')
    			with
    			(
    				batchid int '$.batchid'
    			)
    		)as audmeta
    		where m.module_type = 4
    */
    /* ------------------------------ */
    if (par_fetchcount is null and coalesce(par_isreport, 0) = 0) then
        open p_refcur for
        select
            user_id
            from t$tblfilteredmoduleanduseridswithduplicates;
        return;
    end if;

    if var_displaytime = 1 then
        var_datetype := 'datetime';
    else
        var_datetype := 'date';
    end if;
    var_selectcolumns := regexp_replace(var_selectcolumns, 'published_on', 'cast(switchoffset(published_on,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'started_on', 'cast(switchoffset(started_on,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'completed_on', 'cast(switchoffset(completed_on,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'batch_start_date', 'cast(switchoffset(batch_start_date,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'batch_end_date', 'cast(switchoffset(batch_end_date,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'last_accessed_on', 'cast(switchoffset(last_accessed_on,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_selectcolumns := regexp_replace(var_selectcolumns, 'completion_due_date', 'cast(switchoffset(completion_due_date,' || cast (coalesce(par_timezoneoffsetinmins, '330') as varchar(5)) || ') as ' || var_datetype || ')', 'gi');
    var_query := '
select  
' || var_selectcolumns || '
from #tblfilteredmoduleanduserids
inner join users on #tblfilteredmoduleanduserids.user_id = users.user_id
left join #tblstatuscounts on #tblfilteredmoduleanduserids.module_id = #tblstatuscounts.moduleid
left join #tblmoduleassesmentcount on #tblmoduleassesmentcount.module_id = #tblfilteredmoduleanduserids.module_id
' ||
    case
        when par_journeyid is not null or (par_journeyids is not null and par_fetchjourneyspecificdetails = 1) then 'left outer join  ' || var_moduleaudiencestable || ' on #tblfilteredmoduleanduserids.user_id =  ' || var_moduleaudiencestable || '.user_id  and #tblfilteredmoduleanduserids.module_id =  ' || var_moduleaudiencestable || '.module_id'
        else 'inner join  ' || var_moduleaudiencestable || ' on #tblfilteredmoduleanduserids.user_id =  ' || var_moduleaudiencestable || '.user_id  and #tblfilteredmoduleanduserids.module_id =  ' || var_moduleaudiencestable || '.module_id'
    end || '
inner join modules on #tblfilteredmoduleanduserids.module_id = modules.module_id
' ||
    case coalesce(par_fetchiltdetails, 0) = 0
        when true then 'left join module_batches on module_batches.module_id = modules.module_id and module_batches.batch_id = #tblfilteredmoduleanduserids.batch_id'
        else ''
    end || '
' +
    case par_fetchmodulespecificdetails = 1
        when true then 'inner join #tblmoduledetails on #tblfilteredmoduleanduserids.module_id = #tblmoduledetails.module_id'
        else ''
    end || '
' +
    case par_fetchmodulespecificdetails = 1 and par_fetchjourneyspecificdetails = 1
        when true then 'inner join #tblmodulejourneynames on #tblmoduledetails.module_id = #tblmodulejourneynames.module_id and #tblmodulejourneynames.user_id = #tblfilteredmoduleanduserids.user_id'
        else ''
    end || '
inner join skills on modules.skill_id = skills.skill_id
inner join programs on skills.program_id = programs.program_id
left join program_categories on programs.program_category_id = program_categories.category_id
inner join constants_module_types on modules.module_type = constants_module_types.type_id
' +
    case par_fetchudfdetails = 1
        when true then 'left join udf_summary on #tblfilteredmoduleanduserids.user_id = udf_summary.user_id'
        else ''
    end || '
' +
    case par_isreport = 1
        when true then 'left join #tblmoduleattributes on  ' || var_moduleaudiencestable || '.module_id = #tblmoduleattributes.module_id'
        else ''
    end || '
' +
    case var_managerheadercolumnname is not null or var_managerheadercolumnusername is not null
        when true then 'left join #tblusermanagerdetails on #tblfilteredmoduleanduserids.user_id = #tblusermanagerdetails.user_id'
        else ''
    end || ' ' + (case
        when par_fetchassesmentdetail = 1 then '
outer apply
(
	select
	count
	(
		distinct
		(
			case when #tblactivityscoresview.result = ''pass'' then module_activities_mapping.activity_id else null end
		)
	) as passcount,
	' ||
        case
            when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 1 then '   case  when count(case when activity_type_id = 3 and isjson(activity_meta_information) = 1 and cast(json_value(activity_meta_information, ''$.canhideresults'') as bit) = 1 then module_activities_mapping.activity_id else null end) > 0 then null 
			else
				avg(userscorepercentage) 
	  	end 
	'
            else ' avg(userscorepercentage)'
        end || ' as averagescore' ||
        case
            when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 0 then ',case when count(case when ((activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like ''%thetrainingarcade.com%'')) then module_activities_mapping.activity_id else null end)  < 2 then
		max(result)
	else
		cast(count(case when result = ''pass'' then 1 else null end) as varchar(5)) + '' pass ,'' + cast(count(case when result = ''pending evaluation'' then 1 else null end) as varchar(20)) + '' pending evaluation and '' + cast(count(case when result = ''fail'' then 1 else null end) as varchar(5)) + '' fail''
	end'
            when par_fetchassesmentresult = 1 and par_islearnerlevelreport = 1 then ', case when count(case when activity_type_id = 3 and isjson(activity_meta_information) = 1 and cast(json_value(activity_meta_information, ''$.canhideresults'') as bit) = 1 then module_activities_mapping.activity_id else null end) > 0 then ''n/a'' 
			else
			case 
				when 
				count(case when ((activity_type_id = 2 and dbo.isgradingallowedonassignmentactivity(module_activities_mapping.activity_id) = 1) or activity_type_id in (3) or (activity_type_id = 6 and activity_meta_information like ''%thetrainingarcade.com%'')) then module_activities_mapping.activity_id else null end) < 2 then
				max(result)
				else
				cast(count(case when result = ''pass'' then 1 else null end) as varchar(5)) + '' pass ,'' + cast(count(case when result = ''pending evaluation'' then 1 else null end) as varchar(20)) + '' pending evaluation and '' + cast(count(case when result = ''fail'' then 1 else null end) as varchar(5)) + '' fail''
			end
	    end'
            else ',null'
        end || ' as assesmentresult
	from
	module_activities_mapping 
	inner join activities on module_activities_mapping.activity_id = activities.activity_id
	left join #tblactivityscoresview  on module_activities_mapping.activity_id = #tblactivityscoresview.activityid and  ' || var_moduleaudiencestable || '.user_id = #tblactivityscoresview.userid
	where module_id = modules.module_id 
	group by module_id
) activitydetail '
        else ' '
    end)::numeric;

    if (coalesce(var_columnencrytpionenabled, 0) = 1) then
        var_orderbyquery := 'order by users.updated_on ' || coalesce(par_orderbytype, 'asc');
    else
        var_orderbyquery := ' order by ' || ' ' ||
        case lower(par_orderby) = lower('completedon')
            when true then ' case when completed_on is null then case  when (is_complete = 1 and completion_percentage > 0) then 1 when (is_complete = 0 and completion_percentage = 0) then 2 when(is_complete = 0 and completion_percentage > 0 and completion_percentage < 100) then 3 end else completed_on end '
            else ' [' || coalesce(par_orderby, 'user_name') || '] '
        end || '
	' || coalesce(par_orderbytype, 'asc') +
        case lower(par_orderby) <> lower('userdisplayname')
            when true then ',display_name '
            else ' '
        end;
    end if;
    /*
    [7672 - severity critical - postgresql doesn't support execute statements that run a character string. convert your source code manually.]
    exec(@query + @iltdetailsquery + @iltactivitydetailsquery + @batchdetailsquery + @moduleaudiencefilter + @orderbyquery)
    */
    /*
    
    drop table if exists t$tblmoduleattributes;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblstatuscounts;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblactivityscoresview;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoduledetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblusermanagerdetails;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblfiltereduserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblfilteredmoduleids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblfilteredmoduleanduseridswithduplicates;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblfilteredmoduleanduserids;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoduleassesmentcount;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tbluserbatches;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmodulejourneynames;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
    /*
    
    drop table if exists t$tblmoduleaudiencebatchmeta;
    */
    /*
    
    temporary table must be removed before end of the function.
    */
end;
$procedure$
;