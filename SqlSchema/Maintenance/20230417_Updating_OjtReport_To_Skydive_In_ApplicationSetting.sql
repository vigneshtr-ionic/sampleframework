WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Supervised OJT Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', 'Skydive Report') where Setting_Id = 48
 GO