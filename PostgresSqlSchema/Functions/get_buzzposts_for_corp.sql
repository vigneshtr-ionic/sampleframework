CREATE OR REPLACE FUNCTION public.get_buzzposts_for_corp(par_userid integer, par_programid integer, par_latestbuzzid integer, par_buzzposttype integer, par_offset integer, par_rowcount integer, par_totalbuzzcount integer DEFAULT 0, par_returndata boolean DEFAULT true, par_contextids text DEFAULT NULL::text, par_relevancefilters text DEFAULT NULL::text, par_sharetype integer DEFAULT NULL::integer, par_isdraftincluded boolean DEFAULT true, par_sorttype integer DEFAULT 0, par_datefiltertype integer DEFAULT 0, par_searchtext text DEFAULT NULL::text, INOUT p_refcur refcursor DEFAULT NULL::refcursor, INOUT p_refcur_2 refcursor DEFAULT NULL::refcursor,par_fromtimeperiod timestamp without time zone DEFAULT NULL,par_totimeperiod timestamp without time zone DEFAULT NULL)
 RETURNS record
 LANGUAGE plpgsql
AS $function$
#variable_conflict use_column
DECLARE
    var_inludeAllShareTypes NUMERIC(1, 0);
    var_Query TEXT;
    var_OrderByQuery TEXT;
    var_OrdeByType VARCHAR(100);
    var_DateFilterQuery TEXT;
    var_RelevanceQuery TEXT;
    var_CommentedQuery TEXT;
    var_searchQuery TEXT;
    var_getAllPosts NUMERIC(1, 0);
    var_tblContextIdsCount INTEGER;
    var_canIncludeMyPosts NUMERIC(1, 0);
    var_canIncludeOtherPosts NUMERIC(1, 0);
    var_canIncludeCommentedPosts NUMERIC(1, 0);
    var_isTimeperiodFilterApplied NUMERIC(1, 0);
BEGIN
    var_inludeAllShareTypes := 0;
    var_CommentedQuery := '';
    var_getAllPosts := 0;

    var_isTimeperiodFilterApplied := CASE WHEN par_fromtimeperiod IS NOT NULL AND par_totimeperiod IS NOT NULL THEN 1 ELSE 0 
    IF (par_shareType IS NULL) THEN
        var_inludeAllShareTypes := 1;
    END IF;

    IF (par_relevanceFilters IS NULL OR LENGTH(par_relevanceFilters) = 0) THEN
        var_getAllPosts := 1;
    END IF;
    var_tblContextIdsCount := 0;
    CREATE TEMPORARY TABLE tblcontextids$getbuzzpostsforcorp
    (context_id INTEGER);
    CREATE TEMPORARY TABLE tblrelevanceids$getbuzzpostsforcorp
    (relevance_id INTEGER);

    IF (par_contextIds IS NOT NULL AND LENGTH(par_contextIds) > 0) THEN
        INSERT INTO tblcontextids$getbuzzpostsforcorp
        SELECT
            value
            FROM public.string_split(par_contextIds, ',');
        SELECT
            COUNT(*)
            INTO var_tblContextIdsCount
            FROM tblcontextids$getbuzzpostsforcorp;
    END IF;

    IF (par_relevanceFilters IS NOT NULL AND LENGTH(par_relevanceFilters) > 0) THEN
        INSERT INTO tblrelevanceids$getbuzzpostsforcorp
        SELECT
            value
            FROM public.string_split(par_relevanceFilters, ',');
    END IF;
    var_canIncludeMyPosts := 0;
    var_canIncludeOtherPosts := 0;
    var_canIncludeCommentedPosts := 0;

    IF EXISTS (SELECT
        *
        FROM tblrelevanceids$getbuzzpostsforcorp
        WHERE relevance_id = 1
        LIMIT 1) THEN
        var_canIncludeMyPosts := 1;
    END IF;

    IF EXISTS (SELECT
        *
        FROM tblrelevanceids$getbuzzpostsforcorp
        WHERE relevance_id = 2
        LIMIT 1) THEN
        var_canIncludeOtherPosts := 1;
    END IF;

    IF EXISTS (SELECT
        *
        FROM tblrelevanceids$getbuzzpostsforcorp
        WHERE relevance_id = 3
        LIMIT 1) THEN
        var_canIncludeCommentedPosts := 1;
    END IF;

    IF (var_canIncludeMyPosts = 1 AND var_canIncludeOtherPosts = 1) THEN
        var_getAllPosts := 1;
    END IF;
	
	 DROP TABLE IF EXISTS t$tblprogramids;
   
    
    DROP TABLE IF EXISTS t$tblbuzzposts;
    
    DROP TABLE IF EXISTS t$tblprogrambuzzposts;
    
    DROP TABLE IF EXISTS t$tblskillbuzzposts;
    
    DROP TABLE IF EXISTS t$tblmodulebuzzposts;
    
    DROP TABLE IF EXISTS t$tbldirectprogrambuzzposts;
    
    DROP TABLE IF EXISTS t$tblteambuzzposts;
    
    DROP TABLE IF EXISTS t$tblopenbuzzposts;
    DROP TABLE IF EXISTS t$tbldirectbuzzposts;
    
    DROP TABLE IF EXISTS t$tbldraftposts;
    
    DROP TABLE IF EXISTS t$tblrelevanceposts;
    
    DROP TABLE IF EXISTS t$tmpbuzzpostss;
    
    DROP TABLE IF EXISTS t$tmpuniquebuzzpostids;

    

    
    CREATE TEMPORARY TABLE t$tblprogramids
    (program_id INTEGER);
    CREATE TEMPORARY TABLE t$tblbuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblprogrambuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblskillbuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblmodulebuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tbldirectprogrambuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblteambuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblopenbuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tbldirectbuzzposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tbldraftposts
    (buzzpost_id INTEGER,
        contextid INTEGER,
        updated_on TIMESTAMP WITHOUT TIME ZONE,
        created_by INTEGER,
        status INTEGER,
        contextname VARCHAR(300),
        contextimage TEXT);
    CREATE TEMPORARY TABLE t$tblrelevanceposts
    (buzzpost_id INTEGER);
    CREATE TEMPORARY TABLE t$tmpbuzzpostss
    (uniqueid BIGINT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
        buzzpostid INTEGER NOT NULL,
        buzzpostcontent TEXT NOT NULL,
        buzzpostcontextid INTEGER NOT NULL,
        buzzpostsharetype INTEGER NOT NULL,
        buzzpostcontexttype INTEGER NOT NULL,
        buzzposttype INTEGER NOT NULL,
        buzzpostmetadata TEXT NOT NULL,
        createdon TIMESTAMP WITHOUT TIME ZONE NOT NULL,
        updatedon TIMESTAMP WITHOUT TIME ZONE NOT NULL,
        createdby INTEGER NOT NULL,
        status INTEGER NOT NULL,
        viewcount INTEGER NOT NULL,
        audioreplycount INTEGER NOT NULL,
        videoreplycount INTEGER NOT NULL,
        textreplycount INTEGER NOT NULL,
        attachmentsjson TEXT,
        isunread NUMERIC(1, 0) NOT NULL,
        authorid INTEGER,
        authorprofileimage VARCHAR(500),
        commentedtext TEXT,
        contextname VARCHAR(200),
        contextimage TEXT,
        businessrolename VARCHAR(200));
    CREATE TEMPORARY TABLE t$tmpuniquebuzzpostids
    (buzzpostid INTEGER NOT NULL);

    IF par_programId IS NOT NULL THEN
        INSERT INTO t$tblprogramids
        SELECT
            par_programId AS program_id;
    ELSE
        INSERT INTO t$tblprogramids
        SELECT DISTINCT
            program_id
            FROM public.skill_users_mapping
            INNER JOIN public.skills
                ON skill_users_mapping.skill_id = skills.skill_id
            WHERE user_id = par_userId;
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 1 THEN
        INSERT INTO t$tblprogrambuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, (SELECT
                program_name
                FROM public.programs
                WHERE program_id = buzzposts.buzz_context_id
                LIMIT 1) AS contextname, NULL AS contextimage
            FROM public.buzzposts
            WHERE buzzpost_share_type = 1 AND ((var_tblContextIdsCount = 0 AND buzz_context_id IN (SELECT
                program_id
                FROM t$tblprogramids)) OR buzz_context_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp)) AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 3 THEN
        INSERT INTO t$tblskillbuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, skill_name AS contextname, NULL AS contextimage
            FROM public.buzzposts
            INNER JOIN public.skill_users_mapping
                ON buzzposts.buzz_context_id = skill_users_mapping.skill_id AND buzzpost_share_type = 3
            INNER JOIN public.skills
                ON skill_users_mapping.skill_id = skills.skill_id
            WHERE buzzpost_share_type = 3 AND skill_users_mapping.user_id = par_userId AND ((var_tblContextIdsCount = 0) OR buzz_context_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp)) AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 7 THEN
        INSERT INTO t$tblmodulebuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, module_name AS contextname, module_image_url AS moduleimage
            FROM public.buzzposts
            INNER JOIN public.module_audiences
                ON buzzposts.buzz_context_id = module_audiences.module_id AND buzzpost_share_type = 7
            INNER JOIN public.modules
                ON modules.module_id = module_audiences.module_id
            WHERE buzzpost_share_type = 7 AND module_audiences.user_id = par_userId AND ((var_tblContextIdsCount = 0) OR buzz_context_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp)) AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
        INSERT INTO t$tblmodulebuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, module_name AS contextname, module_image_url AS moduleimage
            FROM public.buzzposts
            INNER JOIN public.modules
                ON modules.module_id = buzzposts.buzz_context_id
            INNER JOIN public.skill_users_mapping AS su
                ON su.skill_id = modules.skill_id AND user_context_id = 1
            INNER JOIN public.skills AS s
                ON s.skill_id = su.skill_id
            WHERE buzzpost_share_type = 7 AND su.user_id = par_userId AND ((var_tblContextIdsCount = 0) OR buzz_context_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp)) AND status = 2 AND buzzpost_type = 1 AND buzzposts.buzzpost_id > COALESCE(0, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 2 OR par_shareType = 1 THEN
        INSERT INTO t$tbldirectprogrambuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, NULL AS contextname, NULL AS contextimage
            FROM public.buzzposts
            INNER JOIN public.buzzpost_audience
                ON buzzposts.buzzpost_id = buzzpost_audience.buzzpost_id
            WHERE buzzpost_share_type = 2 AND (buzzpost_audience.user_id = par_userId OR buzzposts.created_by = par_userId) AND (buzzpost_type != 1 OR buzz_context_id IN (SELECT
                program_id
                FROM t$tblprogramids)) AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 4 THEN
        INSERT INTO t$tblteambuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, team_name AS contextname, NULL AS contextimage
            FROM public.buzzposts
            INNER JOIN public.team_members
                ON buzzposts.buzz_context_id = team_members.team_id AND buzzpost_share_type = 4
            INNER JOIN public.teams
                ON team_members.team_id = teams.team_id
            WHERE buzzpost_share_type = 4 AND (var_tblContextIdsCount = 0 OR teams.team_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp)) AND member_id = par_userId AND member_status = 2 AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 5 THEN
        INSERT INTO t$tblskillbuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, NULL AS contextname, NULL AS contextimage
            FROM public.buzzposts
            WHERE buzzpost_share_type = 5 AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF var_inludeAllShareTypes = 1 OR par_shareType = 6 THEN
        INSERT INTO t$tblskillbuzzposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, NULL AS contextname, NULL AS contextimage
            FROM public.buzzposts
            INNER JOIN public.buzzpost_audience
                ON buzzposts.buzzpost_id = buzzpost_audience.buzzpost_id
            WHERE buzzpost_share_type = 6 AND (buzzpost_audience.user_id = par_userId OR (buzzposts.created_by = par_userId AND LOWER(buzzpost_metadata) NOT LIKE LOWER('%journey%'))) AND status = 2 AND buzzpost_type = par_buzzPostType AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    IF par_isDraftIncluded = true THEN
        INSERT INTO t$tbldraftposts
        SELECT
            buzzposts.buzzpost_id, buzzposts.buzz_context_id, buzzposts.updated_on, buzzposts.created_by, buzzposts.status, NULL AS contextname, NULL AS contextimage
            FROM public.buzzposts
            WHERE (var_inludeAllShareTypes = 1 OR buzzposts.buzzpost_share_type = par_shareType) AND (var_tblContextIdsCount = 0 OR (buzzposts.buzz_context_id IN (SELECT
                context_id
                FROM tblcontextids$getbuzzpostsforcorp))) AND buzzposts.created_by = par_userId AND status = 1 AND buzzposts.buzzpost_id > COALESCE(par_latestBuzzId, 0);
    END IF;

    BEGIN
        INSERT INTO t$tblbuzzposts
        SELECT
            *
            FROM t$tblprogrambuzzposts
        UNION
        SELECT
            *
            FROM t$tblskillbuzzposts
        UNION
        SELECT
            *
            FROM t$tbldirectbuzzposts
        UNION
        SELECT
            *
            FROM t$tbldirectprogrambuzzposts
        UNION
        SELECT
            *
            FROM t$tblteambuzzposts
        UNION
        SELECT
            *
            FROM t$tblopenbuzzposts
        UNION
        SELECT
            *
            FROM t$tbldraftposts
        UNION
        SELECT
            *
            FROM t$tblmodulebuzzposts;
        DROP TABLE IF EXISTS tblcontextids$getbuzzpostsforcorp;
        DROP TABLE IF EXISTS tblrelevanceids$getbuzzpostsforcorp;
    END;
    par_totalBuzzCount := (SELECT
        COUNT(1)
        FROM t$tblbuzzposts);
    var_OrdeByType :=
    CASE
        WHEN par_sortType % 2 = 0 THEN 'asc'
        ELSE 'desc'
    END;
    var_OrderByQuery := (CASE
        WHEN par_sortType < 2 THEN 'order by BuzzPosts.Status,isUnRead desc,BuzzPosts.Updated_On desc'
        WHEN par_sortType < 4 THEN 'order by BuzzPosts.Updated_On ' || var_OrdeByType
        WHEN par_sortType < 6 THEN 'order by BuzzPosts.Created_On ' || var_OrdeByType
        WHEN par_sortType < 8 THEN 'order by BuzzPosts.View_Count ' || var_OrdeByType
        WHEN par_sortType < 10 THEN 'order by BuzzPosts.Text_Reply_Count ' || var_OrdeByType
        ELSE ''
    END);

        var_DateFilterQuery := (CASE
            WHEN var_isTimeperiodFilterApplied = 1 THEN 'where BuzzPosts.Created_On > ''' || par_fromtimeperiod || ''' AND BuzzPosts.Created_On < ''' || par_totimeperiod || ''''
            WHEN par_dateFilterType = 2 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)= 0'
            WHEN par_dateFilterType = 1 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)=1'
        WHEN par_dateFilterType = 4 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)<=7'
        WHEN par_dateFilterType = 5 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)<=30'
        WHEN par_dateFilterType = 6 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)<=90'
        WHEN par_dateFilterType = 7 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)<=180'
        WHEN par_dateFilterType = 8 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)<=365'
        WHEN par_dateFilterType = 9 THEN 'where EXTRACT(DAY FROM CURRENT_TIMESTAMP-BuzzPosts.created_On)>365'
        ELSE ''
    END);

    IF (var_canIncludeCommentedPosts = 1 AND var_getAllPosts != 1) THEN
        INSERT INTO t$tblrelevanceposts
        SELECT DISTINCT
            buzzpost_comments.buzzpost_id
            FROM public.buzzpost_comments
            INNER JOIN public.buzzpost_views
                ON buzzpost_comments.view_id = buzzpost_views.view_id
            WHERE buzzpost_views.user_id = par_userId;
    END IF;

    IF (var_canIncludeMyPosts = 1 AND var_getAllPosts != 1) THEN
        INSERT INTO t$tblrelevanceposts
        SELECT
            buzzpost_id
            FROM t$tblbuzzposts
            WHERE created_by = par_userId AND status = 2;
    END IF;

    IF (var_canIncludeOtherPosts = 1 AND var_getAllPosts != 1) THEN
        INSERT INTO t$tblrelevanceposts
        SELECT
            buzzpost_id
            FROM t$tblbuzzposts
            WHERE created_by != par_userId;
    END IF;

    IF ((par_searchText IS NULL OR LOWER(par_searchText) = LOWER(''))) THEN
        var_searchQuery := '';
    ELSE
        IF ((var_DateFilterQuery IS NOT NULL AND LOWER(var_DateFilterQuery) != LOWER(''))) THEN
            var_searchQuery := ' and BuzzPosts.BuzzPost_Content LIKE ''%' || par_searchText || '%'' ';
        ELSE
            var_searchQuery := ' where BuzzPosts.BuzzPost_Content LIKE ''%' || par_searchText || '%'' ';
        END IF;
    END IF;

    IF (var_getAllPosts != 1) THEN
        var_CommentedQuery := ' INNER JOIN t$tblrelevanceposts ON BuzzPosts.BuzzPost_Id = t$tblrelevanceposts.BuzzPost_Id ';
    END IF;
IF (par_returnData = true) THEN
    EXECUTE '
INSERT INTO t$tmpbuzzpostss
(buzzpostid ,
        buzzpostcontent,
        buzzpostcontextid ,
        buzzpostsharetype ,
        buzzpostcontexttype ,
        buzzposttype ,
        buzzpostmetadata,
        createdon,
        updatedon,
        createdby ,
        status ,
        viewcount ,
        audioreplycount ,
        videoreplycount ,
        textreplycount ,
        attachmentsjson ,
        isunread,
        authorid,
        authorprofileimage,
        commentedtext,
        contextname, 
        contextimage,
        businessrolename )
select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
BuzzPosts.Created_By as createdBy,
BuzzPosts.Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
(select
                json_agg(temp1)
                from 
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	
) as temp1)as attachmentsJson,
cast((

	 case when BuzzPosts.Created_By = ' || CAST (par_userId AS VARCHAR(20)) || ' 
	 AND 
	(
		(
			not exists
			(
				select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' || CAST (par_userId AS VARCHAR(20)) || ' 
			) 
			and
			exists
			(
				select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
			)
		) 
		OR 
		(
			(select  Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = ' || CAST (par_userId AS VARCHAR(20)) || '  order by Viewed_On desc limit 1)
			<
			-- Latest comment posted by other users
			(select  buzzcomment.Commented_On from BuzzPost_Comments buzzcomment JOIN BuzzPost_Views buzzView on 
			buzzcomment.View_Id = buzzView.View_Id  where buzzcomment.BuzzPost_Id = BuzzPosts.BuzzPost_Id AND
			buzzView.User_Id != ' || CAST (par_userId AS VARCHAR(20)) || '  order by buzzcomment.Commented_On desc limit 1)
		)
	)
	then 1
	
	
	when Buzzposts.Created_By != ' || CAST (par_userId AS VARCHAR(20)) || ' 
	AND 

	not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = ' || CAST (par_userId AS VARCHAR(20)) || ' 
	)	
	then 1

	else 0

	end
) as numeric) as isUnRead,
User_Id as authorId,
Profile_Pic as authorProfileImage,
null as commentedText,
contextName,
contextImage,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from t$tblbuzzposts
inner join BuzzPosts  on t$tblbuzzposts.BuzzPost_Id = BuzzPosts.BuzzPost_Id 
inner join Users on BuzzPosts.Created_By = Users.User_Id
' || var_CommentedQuery || ' ' || var_DateFilterQuery || var_searchQuery || ' ' || var_OrderByQuery || ' OFFSET ' || CAST (par_offset AS VARCHAR(20)) || ' ROWS FETCH NEXT ' || CAST (par_rowCount AS VARCHAR(20)) || ' ROWS ONLY';

    
       
       
 END IF;
    INSERT INTO t$tmpuniquebuzzpostids
    SELECT DISTINCT
        buzzpostid
        FROM t$tmpbuzzpostss;
    
   open p_refcur for
    SELECT
        t$tmpbuzzpostss.buzzpostid, buzzpostcontent, buzzpostcontextid, buzzpostsharetype, buzzpostcontexttype, buzzposttype, buzzpostmetadata, createdon, updatedon, createdby, status, viewcount, audioreplycount, videoreplycount, textreplycount, attachmentsjson, isunread, (SELECT
            display_name
            FROM public.users
            WHERE user_id = authorid) AS authorname, authorprofileimage, (CASE
            WHEN isunread = 1 THEN (SELECT
                us.display_name AS fullname
                FROM public.buzzpost_comments AS bc
                LEFT OUTER JOIN public.buzzpost_views AS bv
                    ON bv.view_id = bc.view_id
                LEFT OUTER JOIN public.users AS us
                    ON bv.user_id = us.user_id
                WHERE bc.buzzpost_id = t$tmpbuzzpostss.buzzpostid
                ORDER BY bc.commented_on DESC NULLS LAST
                LIMIT 1)
            ELSE NULL
        END) AS commentedname, (CASE
            WHEN isunread = 1 THEN (SELECT
                (CASE
                    WHEN bc.reply_to_comment_id != 0 THEN 0
                    ELSE 1
                END) AS commenttype
                FROM public.buzzpost_comments AS bc
                LEFT OUTER JOIN public.buzzpost_views AS bv
                    ON bv.view_id = bc.view_id
                LEFT OUTER JOIN public.users AS us
                    ON bv.user_id = us.user_id
                WHERE bc.buzzpost_id = t$tmpbuzzpostss.buzzpostid
                ORDER BY bc.commented_on DESC NULLS LAST
                LIMIT 1)
            ELSE NULL
        END) AS commentedtype, (CASE
            WHEN isunread = 1 THEN (SELECT
                bc.commented_on AS commentedon
                FROM public.buzzpost_comments AS bc
                LEFT OUTER JOIN public.buzzpost_views AS bv
                    ON bv.view_id = bc.view_id
                LEFT OUTER JOIN public.users AS us
                    ON bv.user_id = us.user_id
                WHERE bc.buzzpost_id = t$tmpbuzzpostss.buzzpostid
                ORDER BY bc.commented_on DESC NULLS LAST
                LIMIT 1)
            ELSE NULL
        END) AS commentedon, contextname, contextimage, businessrolename
        FROM t$tmpbuzzpostss
        INNER JOIN t$tmpuniquebuzzpostids
            ON t$tmpbuzzpostss.buzzpostid = t$tmpuniquebuzzpostids.buzzpostid
        ORDER BY uniqueid NULLS FIRST;
    open p_refcur_2 for
	select par_totalbuzzcount;
    
   
   
END;
$function$
;