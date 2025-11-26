
GO
update MOOC_Partners set Meta_Data = JSON_Modify(Meta_Data,'$.isBasicGmeet',CAST(0 AS BIT))
WHERE Partner_Id = 50005
GO