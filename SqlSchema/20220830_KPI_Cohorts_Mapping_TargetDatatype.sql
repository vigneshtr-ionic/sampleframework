
IF COL_LENGTH('KPI_Cohorts_Metrics_Mapping', 'Target') IS NOT  NULL
BEGIN
Alter table KPI_Cohorts_Metrics_Mapping Alter column [Target] decimal(18,2)
END
GO