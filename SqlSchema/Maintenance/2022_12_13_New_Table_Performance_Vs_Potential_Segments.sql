SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Performance_Vs_Potential_Segments', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Performance_Vs_Potential_Segments](
	[Segment_Id] [int] IDENTITY(1,1) NOT NULL,
	[Segment_Code] [nvarchar](200) NOT NULL,
	[Segment_Name] [nvarchar](200) NOT NULL,
	[Performance_Score_Id] int NOT NULL,
	[Potential_Score_Id] int NOT NULL,
 CONSTRAINT [PK_Performance_Vs_Potential_Segments] PRIMARY KEY CLUSTERED 
(
	[Segment_Id] ASC
)
) ON [PRIMARY]

ALTER TABLE [dbo].[Performance_Vs_Potential_Segments]  WITH CHECK ADD CONSTRAINT [FK_Performance_Vs_Potential_Segments_Scores_Performance] FOREIGN KEY([Performance_Score_Id])
REFERENCES [dbo].[Scores] ([Score_Id])

ALTER TABLE [dbo].[Performance_Vs_Potential_Segments] CHECK CONSTRAINT [FK_Performance_Vs_Potential_Segments_Scores_Performance]

ALTER TABLE [dbo].[Performance_Vs_Potential_Segments]  WITH CHECK ADD CONSTRAINT [FK_Performance_Vs_Potential_Segments_Scores_Potential] FOREIGN KEY([Potential_Score_Id])
REFERENCES [dbo].[Scores] ([Score_Id])

ALTER TABLE [dbo].[Performance_Vs_Potential_Segments] CHECK CONSTRAINT [FK_Performance_Vs_Potential_Segments_Scores_Potential]

Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('TALENT_RISK','Talent Risk',1,4)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('FENCE_SITTERS','Fence Sitters',1,5)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('POTENTIAL_GEMS','Potential Gems',1,6)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('EFFECTIVE_PROFESSIONALS','Effective Professionals',2,4)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('CORE_EMPLOYEES','Core Employees',2,5)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('BUDDING_EMPLOYEES','Budding Employees',2,6)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('TRUSTED_PROFESSIONALS','Trusted Professionals',3,4)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('IMPACT_PERFORMERS','Impact Performers',3,5)
Insert into Performance_Vs_Potential_Segments(Segment_Code,Segment_Name,Performance_Score_Id,Potential_Score_Id) values('FUTURE_LEADERS','Future Leaders',3,6)

END
GO