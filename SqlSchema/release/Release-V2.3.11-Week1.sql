/****** Script for SelectTopNRows command from SSMS  ******/
SELECT TOP (10) [Artifact_Id]
      ,[Rating]
      ,[Views]
      ,[Unique_Views]
      ,[Total_Time_Spent]
      ,[Id]
      ,[Estimated_Duration_Seconds]
      ,[Artifact_Name]
      ,[Artifact_Provider]
      ,[Artifact_Provider_Type]
  FROM [dbo].[Artifacts]

