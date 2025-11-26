IF OBJECT_ID ('Leaderboard_Points_Overrides', 'U') IS NULL
BEGIN
CREATE TABLE Leaderboard_Points_Overrides
(
	Event_Name nvarchar(100),
	Event_Entity_Id INT NOT NULL,
	Points DECIMAL(18,2) NOT NULL,
	Updated_On DATETIME
)

ALTER TABLE [dbo].[Leaderboard_Points_Overrides] ADD  CONSTRAINT [DF_SKI_Leaderboard_Points_Overrides_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END
GO