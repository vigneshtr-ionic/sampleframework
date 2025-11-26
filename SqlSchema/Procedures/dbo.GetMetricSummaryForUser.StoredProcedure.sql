CREATE OR ALTER PROCEDURE [dbo].[GetMetricSummaryForUser]
	@userId INT,
	@managerTypeId INT,
	@udfFilterJson NVARCHAR(MAX),
	@searchText NVARCHAR(150),
	@fetchPeerMetrics bit,
	@skipCount INT,
	@takeCount INT,
	@minMetric INT,
	@maxMetric INT,
	@fetchPriorityCoaching BIT,
	@count INT OUTPUT
AS
BEGIN

DECLARE @managerId INT

CREATE TABLE #tblTimeStampIDs
(
	TimeStamp_Id INT
);

CREATE TABLE #tblReporteeUserIds
(
	User_Id INT
);



IF ISNULL(@fetchPeerMetrics,0) = 1
BEGIN
		Select @managerId = Manager_Id from User_Managers where User_id = @userId
		IF ISNULL(@managerId,1) = 1
		BEGIN
			SET @managerId = @userId
		END

END 
ELSE
BEGIN
	SET @managerId = @userId
END


insert into #tblReporteeUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,1,null,null,null,null,null,null,null,null,null,null,@searchText,null


IF ISNULL(@fetchPeerMetrics,0) = 1 AND @userId <> @managerId
BEGIN

	delete from #tblReporteeUserIds where User_Id in (select User_Id from User_Managers where Manager_Id = @managerId)
END

insert into #tblTimeStampIDs
select top 1 Metric_TimeStamp_Id from Metrics_TimeStamps order By Metric_Date desc

Select @count= count(U.User_Id)   FROM
							users as U
							join 
						   #tblReporteeUserIds as TEMP_User_Ids
						   on U.User_Id = TEMP_User_Ids.User_Id
						   left outer join 
                          Metrics_Summary  AS MS 
						   ON TEMP_User_Ids.User_Id = MS.User_Id and  MS.Metric_Timestamp_Id in (select TimeStamp_Id from #tblTimeStampIDs)
                           left outer join
                              Metrics_TimeStamps AS Mt 
                              ON MT.Metric_TimeStamp_Id = MS.Metric_TimeStamp_Id 
							  left outer join
							  Coaching_Sessions as C 
							  ON C.Coaching_Id = MS.Action_Record_Id

							  WHERE (@minMetric IS NULL OR MS.Metric_Score >=@minMetric) AND (@maxMetric IS NULL OR MS.Metric_Score <= @maxMetric)
							  AND (@fetchPriorityCoaching = 0 OR ( @fetchPriorityCoaching = 1 AND MS.Metric_Target > MS.Metric_Score AND MS.Action_Record_Id = 0 ))
							  


							SELECT
							   TEMP_User_Ids.User_Id as userId,
						   U.User_Name as userName,
						   U.First_Name as firstName,
						   U.Last_Name as lastName,
                           MT.Metric_TimeStamp_Id as MetricTimeStampId,
                           MS.Metric_Summary_Id as MetricSummaryId,
                           MT.Metric_TimeStamp_Display as MetricTimeStampDisplay,
                           MS.Metric_Score as MetricScore,
                           MS.Metric_Target as MetricTarget,
                           MS.Is_Action_Taken as isActionTaken,
                           MS.Action_Type as actionType,
                         MS.Action_record_Id as actionRecordId,
                           MT.Metric_TimeStamp as MetricTimeStamp,
                           MT.Metric_Date as MetricDate,
						   C.Is_Coaching_Accepted as IsCoachingAccepted

                        FROM
							users as U
							join 
						   #tblReporteeUserIds as TEMP_User_Ids
						   on U.User_Id = TEMP_User_Ids.User_Id
						   left outer join 
                          Metrics_Summary  AS MS 
						   ON TEMP_User_Ids.User_Id = MS.User_Id and  MS.Metric_Timestamp_Id in (select TimeStamp_Id from #tblTimeStampIDs)
                           left outer join
                              Metrics_TimeStamps AS Mt 
                              ON MT.Metric_TimeStamp_Id = MS.Metric_TimeStamp_Id 
							  left outer join
							  Coaching_Sessions as C 
							  ON C.Coaching_Id = MS.Action_Record_Id

							  WHERE (@minMetric IS NULL OR MS.Metric_Score >=@minMetric) AND (@maxMetric IS NULL OR MS.Metric_Score <= @maxMetric)
							  AND (@fetchPriorityCoaching = 0 OR ( @fetchPriorityCoaching = 1 AND MS.Metric_Target > MS.Metric_Score ))
							  Order by IsNULL(ms.Metric_Score,99)
							  OFFSET @skipCount ROWS
							  FETCH NEXT @takeCount ROWS ONLY

END

GO