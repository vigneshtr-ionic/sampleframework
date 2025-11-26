
 WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Skydive Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', '{term_ojt_1} Report') where Setting_Id = 48
 GO


 WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Journey Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', '{term_journey_1} Report') where Setting_Id = 48
 GO


 WITH cteAdmReport as
(
 SELECT * FROM Application_Settings
 CROSS APPLY OPENJSON(Setting_Value,'$.adminReportItems') r
 WHERE Setting_Id = 48
 AND JSON_VALUE(r.value, '$.name') = 'Artifacts Report'
)
 Update cteAdmReport SET 
 Setting_Value = JSON_MODIFY(Setting_Value , '$.adminReportItems[' + cteAdmReport.[key] + '].name', '{term_artefact_n} Report') where Setting_Id = 48
 GO