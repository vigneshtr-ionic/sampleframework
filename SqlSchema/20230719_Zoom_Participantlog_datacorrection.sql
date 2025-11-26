UPDATE l
SET l.Audience_Metadata =INPUT.modifiedValue
FROM
	Live_Session_To_Entity_Module_Audiences l

INNER JOIN (
	SELECT 
		la.Global_Row_Id AS Id,
		JSON_MODIFY(la.Audience_Metadata, '$.patricipationLogs', JSON_QUERY('['+STRING_AGG(B.pl, ',')+']')) AS modifiedValue 
	
	FROM Live_Session_To_Entity_Module_Audiences la
	join Live_Session_To_Entity_Mappings lsem on la.Entity_ID = lsem.Entity_Id
	CROSS APPLY 
		OPENJSON(JSON_QUERY(Audience_Metadata, '$.patricipationLogs')) 
		WITH (
			startTime VARCHAR(100),
			endTime VARCHAR(100),
			join_time VARCHAR(100),
			leave_time VARCHAR(100),
			duration int,
			user_email nvarchar(max),
			callRecordId nvarchar(max)
		) A
	OUTER APPLY
	(
		SELECT 
			(
				SELECT 
					A.startTime,  
					A.endTime, 
					A.join_time,
					A.leave_time,
					datediff(minute, A.startTime, A.endTime) AS duration,
					A.user_email,
					A.callRecordId
				FOR JSON PATH, INCLUDE_NULL_VALUES, WITHOUT_ARRAY_WRAPPER
			) AS pl
	) B
	WHERE 
		isjson(Audience_Metadata) = 1
		and JSON_QUERY(Audience_Metadata, '$.patricipationLogs') is not null
		and lsem.Live_Session_Provider_Type = 50001
	GROUP BY 
		la.Audience_Metadata, la.Global_Row_Id 
) INPUT ON INPUT.Id = l.Global_Row_Id
GO