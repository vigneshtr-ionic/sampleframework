USE [Skilltron_Dev]
GO

/****** Object:  StoredProcedure [dbo].[AssessModuleAccessibilityForLearners]    Script Date: 27-05-2019 18:00:55 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [dbo].[AssessModuleAccessibilityForLearners]  
@moduleIds NVARCHAR(max),
@userId int
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblModuleIds') IS NOT NULL
--    DROP TABLE #tblModuleIds

CREATE TABLE #tblModuleIds (Module_Id INT NOT NULL)

INSERT INTO #tblModuleIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@moduleIds, ',')

select Module_ID as moduleId from Modules where Module_Id in ( select Module_Id from #tblModuleIds ) 
and 
(select COUNT(Distinct Field_Id) 
from Module_User_Defined_Field_Associations 
where Module_Id = Modules.Module_Id) = 
( select COUNT(Distinct Module_User_Defined_Field_Associations.Field_Id) 
from Module_User_Defined_Field_Associations 
inner join User_Meta_Data on Module_User_Defined_Field_Associations.Field_Id = User_Meta_Data.Field_Id 
and cast(Module_User_Defined_Field_Associations.List_Item_Id as varchar(300)) = User_Meta_Data.Field_Value 
where User_Id = @userId and Module_Id = Modules.Module_Id)
END
GO


