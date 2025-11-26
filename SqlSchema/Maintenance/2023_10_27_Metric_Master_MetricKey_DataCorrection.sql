GO
UPDATE Metrics_Master SET Metric_Key = REPLACE(Metric_Name,' ','_') 
WHERE Metric_Key != REPLACE(Metric_Name,' ','_')
GO