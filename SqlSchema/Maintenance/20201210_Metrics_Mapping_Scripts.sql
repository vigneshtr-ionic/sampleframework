IF OBJECT_ID ('Metrics_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Mapping
	(
		Mapping_Id INT IDENTITY(1,1),
		Mapping_Name NVARCHAR(300),
		Updated_On DATETIME
	);
END

GO

IF OBJECT_ID ('Metrics_Udf_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Udf_Mapping
	(
		Mapping_Id INT,
		Field_Id INT,
		List_Item_Id varchar(800),
		Updated_On DATETIME
	);
	CREATE CLUSTERED INDEX ClIndx_Metrics_Udf_Mapping_Mapping_Id_Field_Id_List_Item_Id ON Metrics_Udf_Mapping (Mapping_Id,Field_Id,List_Item_Id);
END

GO

IF OBJECT_ID ('Metrics_Master_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Metrics_Master_Mapping
	(
		Mapping_Id INT,
		Metric_Id INT,
		Updated_On DATETIME
	);
	CREATE CLUSTERED INDEX ClIndx_Metrics_Master_Mapping_Mapping_Id_Metric_Id ON Metrics_Master_Mapping (Mapping_Id,Metric_Id);
	ALTER TABLE Metrics_Master_Mapping ADD FOREIGN KEY (Metric_Id) REFERENCES Metrics_Master(Metric_Id);
END

GO

