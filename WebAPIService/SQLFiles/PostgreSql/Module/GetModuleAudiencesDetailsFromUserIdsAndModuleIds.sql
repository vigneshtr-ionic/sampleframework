WITH tblUserIds AS (
    SELECT
        value AS userId
    FROM
        string_split(@userIds, ',')
),
tblModuleIds AS (
    SELECT
        value AS moduleId 
    FROM
        string_split(@moduleIds, ',')
)
SELECT
    MA.module_id,
	MA.user_id,
	MA.completion_due_date,
	MA.published_on,
	MA.is_complete,
	MA.completed_on,
	MA.updated_on,
	MA.is_replay_accessible,
	MA.participant_duration,
	MA.participation_log,
	MA.audience_metadata,
	MA.completion_percentage,
	MA.cumulative_time_spent,
	MA.enrollment_type,
	MA.started_on,
	MA.last_accessed_on,
	MA.average_score,
	MA.pass_percentage,
	MA.audience_batch_id
FROM
    module_audiences MA
    JOIN tblUserIds uIds ON MA.user_id = uIds.userId
    JOIN tblModuleIds mIds ON MA.module_id = mIds.moduleId;