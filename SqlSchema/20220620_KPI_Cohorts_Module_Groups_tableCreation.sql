GO
IF OBJECT_ID('KPI_Cohorts_Module_Groups', 'U') IS NULL
BEGIN 
CREATE TABLE [dbo].[KPI_Cohorts_Module_Groups](
	[Global_Row_Id] [timestamp] NOT NULL,
	[Mapping_Id] [int] NOT NULL,
	[Metric_Id] [int] NOT NULL,
	[Module_Id] [int] NOT NULL,
	[Module_Group_Id] [int] NOT NULL,
	[Created_On] [datetime] NULL,
	[Updated_on] [datetime] NOT NULL,
	[Module_Type] [int] NOT NULL
) ON [PRIMARY]
ALTER TABLE [dbo].[KPI_Cohorts_Module_Groups] ADD  DEFAULT (getutcdate()) FOR [Created_On]
END
GO

IF COL_LENGTH('Coaching_Sessions', 'Is_Completed') IS  NULL
BEGIN
ALTER TABLE Coaching_Sessions ADD Is_Completed bit   
END
GO