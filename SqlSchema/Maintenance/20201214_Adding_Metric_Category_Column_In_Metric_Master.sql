IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Category'
          AND Object_ID = Object_ID(N'dbo.Metrics_Master'))
BEGIN
 ALTER TABLE Metrics_Master
ADD Metric_Category nvarchar(200) 
END

IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Periodicity'
          AND Object_ID = Object_ID(N'dbo.Metrics_Mapping'))
BEGIN
ALTER TABLE Metrics_Mapping
ADD Metric_Periodicity nvarchar(200) 
END


IF  EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'Metric_Periodicity'
          AND Object_ID = Object_ID(N'dbo.Metrics_Master_Mapping'))
BEGIN
ALTER TABLE Metrics_Master_Mapping
DROP COLUMN Metric_Periodicity 
END