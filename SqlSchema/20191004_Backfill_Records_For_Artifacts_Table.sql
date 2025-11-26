insert into Artifacts
(Artifact_Id, [Views], Unique_Views, Update_On)
select distinct artifact_id, 0, 0, GETUTCDATE() from Artifact_Audiences
where artifact_id not in (select Artifact_Id from Artifacts);

update Artifacts
set [Views] = (select count(1) from Learner_Artifact_Analytics where Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id);

update Artifacts
set [Unique_Views] = (select count(1) from Artifact_Audiences where Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id);


update Artifacts
set Rating = NULLIF(Convert(Decimal(2,1), (select sum(ISNULL(Rating, 0)) from Artifact_Audiences where Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id)
	/ ISNULL(NULLIF((select count(Rating) from Artifact_Audiences where Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id 
		and Rating is not null and Rating > 0), 0), 1)), 0.0);


update Artifacts
set Total_Time_Spent = (select sum(Cumulative_Time_Spent) from Artifact_Audiences where Artifact_Audiences.Artifact_Id = Artifacts.Artifact_Id);