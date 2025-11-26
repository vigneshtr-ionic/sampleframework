IF OBJECT_ID ('Contest_Points_Range', 'U') IS NULL
BEGIN
	Create table Contest_Points_Range(
	Contest_Points_Range_Id Int Primary Key Identity(1,1),
	Contest_Id int references Contests(Contest_Id),
	PointData varchar(max) null,
	Updated_On datetime DEFAULT GETUTCDATE())
END
GO
