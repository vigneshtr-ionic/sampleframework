SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

IF OBJECT_ID ('Scores', 'U') IS NULL
BEGIN
CREATE TABLE [dbo].[Scores](
	[Score_Id] [int] NOT NULL,
	[Type_Id] int NOT NULL,
	[Score_Code] [nvarchar](200) NOT NULL,
	[Score_Name] [nvarchar](200) NOT NULL,
	[Min_Score_Range] int NOT NULL,
	[Max_Score_Range] int NOT NULL,
 CONSTRAINT [PK_Scores] PRIMARY KEY CLUSTERED 
(
	[Score_Id] ASC
)
) ON [PRIMARY]

Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(1,1,'PERFORMANCE_LOW','Low',0,30)
Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(2,1,'PERFORMANCE_MODERATE','Moderate',30,70)
Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(3,1,'PERFORMANCE_HIGH','High',70,100)
Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(4,2,'POTENTIAL_LOW','Low',0,30)
Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(5,2,'POTENTIAL_MODERATE','Moderate',30,70)
Insert into Scores(Score_Id,Type_Id,Score_Code,Score_Name,Min_Score_Range,Max_Score_Range) values(6,2,'POTENTIAL_HIGH','High',70,100)

END
GO