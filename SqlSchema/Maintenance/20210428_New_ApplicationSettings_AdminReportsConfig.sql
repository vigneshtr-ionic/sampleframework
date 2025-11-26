-- Adding new report configuration in Application Settings  

IF NOT EXISTS(Select top 1 * from Application_Settings where Setting_Id = 48) 
BEGIN
INSERT into Application_Settings (Setting_Id, Setting_Name, Setting_Value, Updated_On) values (48, 'Admin Reports Configuration', '{
"sections":[],"adminReportItems":[{"name":"Product Request","iconCls":"icon-report-jira","reportId":"productrequest","reportViewType":"reports","sectionName":"","enabled":false,"url":"https://disprzanalyticsweb.azurewebsites.net/#productrequest","metaData":"{\"jqlQuery\":\"\"}"}
]}', GETDATE())
END

GO