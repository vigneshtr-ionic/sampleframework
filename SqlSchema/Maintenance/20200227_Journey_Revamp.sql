IF COL_LENGTH('Learner_Journeys', 'Duration_Months') IS NOT NULL
BEGIN
	EXEC sp_RENAME 'Learner_Journeys.Duration_Months', 'Duration_Days', 'COLUMN'
END

IF COL_LENGTH('Learner_Journeys', 'Anticipated_start_date') IS NOT NULL
BEGIN
	ALTER TABLE Learner_Journeys DROP CONSTRAINT [DF_Learner_Journeys_Anticipated_Start_Date];
	ALTER TABLE Learner_Journeys DROP COLUMN  Anticipated_start_date
END	
GO


IF COL_LENGTH('Learner_Journeys_DELETED', 'Duration_Months') IS NOT NULL
BEGIN
	EXEC sp_RENAME 'Learner_Journeys_DELETED.Duration_Months', 'Duration_Days', 'COLUMN'
END

IF COL_LENGTH('Learner_Journeys_DELETED', 'Anticipated_start_date') IS NOT NULL
BEGIN
	ALTER TABLE Learner_Journeys_DELETED DROP CONSTRAINT [DF_Learner_Journeys_DELETED_Anticipated_Start_Date];
	ALTER TABLE Learner_Journeys_DELETED DROP COLUMN  Anticipated_start_date
END	
GO

UPDATE Learner_Journeys SET Duration_Days = (Duration_Days*30)



IF COL_LENGTH('Journey_Modules', 'Order_No') IS  NULL
BEGIN
	ALTER TABLE Journey_Modules ADD Order_No int;
	ALTER TABLE Journey_Modules_DELETED ADD Order_No int;
END	
GO
--Update statement below is for - Updating module sequence data for existing Journeys

DROP TABLE IF EXISTS #tmptt
create table #tmptt (
module_key  int,
jounrney_Id int,
order_No int
)

insert into #tmptt
select journey_module_key,Journey_Id,
row_number() over(partition by Journey_Id order by Module_start_date,
	case when ISJSON(MetaData) > 0 AND MetaData IS NOT NULL AND LEN(MetaData) > 0 THEN
		ISNULL(JSON_VALUE(MetaData, '$.order'), 99999 )
	ELSE
		99999 
	END asc
)
from Journey_User_Module_Sequencing  

update Journey_Modules set Journey_Modules.Order_No = tt.Order_No
from Journey_Modules
inner join #tmptt as tt on tt.jounrney_Id = Journey_Modules.Journey_Id and tt.module_key = Journey_Modules.Journey_Module_Key 

GO