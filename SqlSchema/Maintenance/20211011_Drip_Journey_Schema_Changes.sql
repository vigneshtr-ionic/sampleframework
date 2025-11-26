
Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.isDripJourneyEnabled ',CAST(0 AS BIT)) where Setting_Id = 42
GO

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.journeySequenceWebUrl ',N'https://standardjourneys-mfe.disprz.com/#/sequence-modules') where Setting_Id = 42
GO


INSERT INTO Journey_Mandatory_Learning(Journey_Id,Learning_Item_Type,Learning_Item_Id,Meta_Data,Updated_On,Skill_Id,Order_No,Launch_Day)
Select 
jm.Journey_Id,
1,
cast(jm.Module_Id as nvarchar(400)),
'',
jm.Updated_On,
m.Skill_ID,
jm.Order_No,
null
FROM
Journey_Modules jm
INNER JOIN Modules m on m.Module_ID = jm.Module_Id
LEFT OUTER JOIN Journey_Mandatory_Learning jml ON  jml.Journey_Id = jm.Journey_Id where jml.Journey_Id is null
GO