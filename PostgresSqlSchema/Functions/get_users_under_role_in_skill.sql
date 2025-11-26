CREATE OR REPLACE FUNCTION public.get_users_under_role_in_skill(par_skillid integer, par_details boolean, par_adminuserid integer, par_rolename text DEFAULT NULL::text, par_limit integer DEFAULT 50, par_offset integer DEFAULT 0, par_firstname character varying DEFAULT NULL::character varying, par_lastname character varying DEFAULT NULL::character varying, par_userid character varying DEFAULT NULL::character varying, par_email character varying DEFAULT NULL::character varying, par_searchstring text DEFAULT NULL::text, par_udffilters text DEFAULT NULL::text, par_userstatus integer DEFAULT '-1'::integer, INOUT par_totalcount integer DEFAULT 0, INOUT par_searchcount integer DEFAULT 0, par_searchstringforencryption character varying DEFAULT NULL::character varying, par_usernameforencryption character varying DEFAULT NULL::character varying, par_emailforencryption character varying DEFAULT NULL::character varying, par_teamfilterids text DEFAULT NULL::text, INOUT p_refcur refcursor DEFAULT NULL::refcursor, INOUT p_refcur1 refcursor DEFAULT NULL::refcursor, INOUT p_refcur2 refcursor DEFAULT NULL::refcursor)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
DECLARE
    var_Query TEXT;
    var_whereQuery TEXT;
    var_udfFilterQuery TEXT;
    var_TableCreateColumns TEXT;
    var_ColumnName TEXT;
    var_FilterApplied NUMERIC(1, 0);
    var_ColumnEncrytpionEnabled NUMERIC(1, 0) := (
        SELECT Setting_Value::jsonb->>'$.piiDataEncyrpted' 
        FROM Application_Settings 
        WHERE Setting_Id = 41
    );
    var_userStatusInfo INTEGER;
    var_udfFilterJson TEXT;
    var_searchCount INT;
    var_totalCount INT;
BEGIN
    DROP TABLE IF EXISTS t$tbluserids;
    DROP TABLE IF EXISTS t1$tblfiltereduserids;
	    DROP TABLE IF EXISTS t$tmpfilteredusers;

    
    CREATE TEMPORARY TABLE t$tbluserids (
        userid INTEGER
    );
	  CREATE TEMPORARY TABLE t1$tblfiltereduserids
    (user_id INTEGER);
	 CREATE TEMPORARY TABLE t$tmpfilteredusers (
        userid INTEGER,
        skill_user_role_name VARCHAR(400),
        searchscore INTEGER
    );

    INSERT INTO t$tbluserids
    SELECT
        user_id
    FROM
        public.get_allowed_userids_for_admin_access(par_adminUserId);

    /* Has subadmin users */
    IF EXISTS (
        SELECT *
        FROM t$tbluserids
        LIMIT 1
    ) THEN
        IF NOT EXISTS (
            SELECT userid
            FROM t$tbluserids
            WHERE userid = par_adminUserId
        ) THEN
            INSERT INTO t$tbluserids (userid)
            VALUES (par_adminUserId);
        END IF;
    ELSE
	raise notice 'Line 87';
        INSERT INTO t$tbluserids
        SELECT
            user_id
        FROM
            public.skill_users_mapping
        WHERE
            skill_id = par_skillId;
    END IF;

    var_userStatusInfo :=
    CASE
        WHEN par_userStatus <> - 1 THEN par_userStatus
        ELSE NULL
    END;

    IF (
        par_udfFilters IS NOT NULL 
        AND par_udfFilters IS JSON
    ) OR par_searchString IS NOT NULL 
        OR par_userId IS NOT NULL 
        OR par_email IS NOT NULL 
        OR par_searchStringForEncryption IS NOT NULL 
        OR par_userNameForEncryption IS NOT NULL 
        OR par_emailForEncryption IS NOT NULL 
        OR var_userStatusInfo IS NOT NULL 
        OR par_teamFilterIds IS NOT NULL
    THEN
        var_FilterApplied := 1;

        var_udfFilterJson := (
            SELECT jsonb_agg(jsonb_build_object(
                'fieldId', key,
                'fieldValue', value
            ))
            FROM jsonb_each_text(par_udfFilters::jsonb)
        );
        RAISE NOTICE 'udfFilter: %', var_udfFilterJson;

        IF COALESCE(var_ColumnEncrytpionEnabled, 0) = 1 THEN
            INSERT INTO t1$tblfiltereduserids
            SELECT * FROM filter_user_ids_for_encrypted_db(
                var_udfFilterJson,
                NULL,
                NULL,
                NULL,
                par_userId::integer,
                NULL,
                par_firstName,
                par_lastName,
                par_userNameForEncryption,
                par_emailForEncryption,
                NULL,
                var_userStatusInfo,
                NULL,
                1,
                par_searchStringForEncryption,
                NULL,
                NULL,
                NULL,
                NULL,
                NULL,
                par_teamFilterIds
            );
        ELSE
		        RAISE NOTICE 'udfFilter in filter_user_ids: %', var_udfFilterJson;

            INSERT INTO t1$tblfiltereduserids
            SELECT
                *
            FROM
                public.filter_user_ids(
                    var_udfFilterJson,
                    NULL,
                    NULL,
                    NULL,
                    par_userId::integer,
                    NULL,
                    par_firstName,
                    par_lastName,
                    NULL,
                    par_email,
                    NULL,
                    var_userStatusInfo,
                    NULL,
                    1,
                    par_searchstring,
                    NULL,
					NULL,
					NULL,
					NULL,
					NULL,
					NULL,
					par_teamfilterids
                );
        END IF;
    END IF;

    var_whereQuery := ' ';
    var_udfFilterQuery := ' ';

    IF par_roleName IS NOT NULL OR LOWER(par_roleName) != LOWER('') THEN
        var_whereQuery := var_whereQuery || ' and Skill_User_Role_Name = ''' || par_roleName || '''';
    END IF;
    
    var_Query := '(SELECT COUNT(DISTINCT User_Id) FROM Skill_Users_Mapping INNER JOIN t$tbluserids tui ON Skill_Users_Mapping.User_Id = tui.UserId WHERE skill_id = ' || par_skillId::TEXT || ' ' || var_whereQuery || ' )';
	var_Query :='select * from t$tbluserids';
    OPEN p_refcur1 FOR
    EXECUTE var_Query;
    
   
    
    var_Query := '
        INSERT INTO t$tmpfilteredusers
        SELECT
            Skill_Users_Mapping.User_Id AS UserId,
            COALESCE(STRING_AGG(Skill_User_Role_Name, '',''), ''''),
            0 AS searchScore
        FROM
            Skill_Users_Mapping
        INNER JOIN
            t$tbluserids
        ON
            t$tbluserids.UserId = Skill_Users_Mapping.User_Id
    ' || CASE COALESCE(var_FilterApplied, 0) = 1
        WHEN TRUE THEN ' INNER JOIN t1$tblfiltereduserids ON t1$tblfiltereduserids.User_Id = t$tbluserids.UserId '
        ELSE ' '
    END || '
        WHERE
            Skill_Id = ' || CAST (par_skillId AS VARCHAR(20)) || ' ' || var_whereQuery || '
        GROUP BY
            Skill_Users_Mapping.User_Id
        ORDER BY
            Skill_Users_Mapping.User_Id
        OFFSET
            ' || CAST (par_offset AS VARCHAR(20)) || ' ROWS 
        FETCH NEXT
            ' || CAST (par_limit AS VARCHAR(20)) || ' ROWS ONLY';
 EXECUTE var_Query;
    var_Query := '
        SELECT
            COUNT(1)
        FROM
            (
                SELECT
                    Skill_Users_Mapping.User_Id
                FROM
                    Skill_Users_Mapping
                INNER JOIN
                    t$tbluserids
                ON
                    t$tbluserids.UserId = Skill_Users_Mapping.User_Id
    ' || CASE COALESCE(var_FilterApplied, 0) = 1
        WHEN TRUE THEN ' INNER JOIN t1$tblfiltereduserids  ON t1$tblfiltereduserids.User_Id = t$tbluserids.UserId '
        ELSE ' '
    END || '
                WHERE
                    Skill_Id = ' || CAST (par_skillId AS VARCHAR(20)) || ' ' || var_whereQuery || '
                GROUP BY
                    Skill_Users_Mapping.User_Id
            ) AS a';

    OPEN p_refcur2 FOR
    EXECUTE var_Query;

    var_Query := '
        SELECT
            userid,
            users.first_name AS firstname,
            users.last_name AS lastname,
            users.profile_pic AS profilepic,
            users.email,
            users.user_name AS username,
            users.display_name AS userfullname,
            users.user_profile_links AS userprofilelinks,
            users.user_status AS userstatus,
            searchscore,
            skill_user_role_name AS rolename
        FROM
            t$tmpfilteredusers
        INNER JOIN
            public.users
        ON
            users.user_id = t$tmpfilteredusers.userid
    ';

    IF par_details = FALSE THEN
	raise notice 'Line 274';
        var_Query := '
            SELECT
                userid AS userid,
                users.display_name AS userfullname,
                users.user_profile_links AS profilepic,
                COALESCE(skill_user_role_name, '''') AS rolename
            FROM
                t$tmpfilteredusers
            INNER JOIN
                public.users
            ON
                users.user_id = t$tmpfilteredusers.userid
        ';
    END IF;
	var_Query:= 'select * from t$tmpfilteredusers';

    OPEN p_refcur FOR
    EXECUTE var_Query;
END;
$function$
;