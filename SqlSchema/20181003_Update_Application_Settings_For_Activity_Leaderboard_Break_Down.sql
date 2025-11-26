update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.documentActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.assignmentActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.quizActivityPassCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.quizActivityFailCompletion',-1)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.webLinkActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.videoActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.interactiveActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.youTubeActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.flashCardActivityCompletion',2)  where Setting_Id =  18
update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.pointsTable.firstLogin',1)  where Setting_Id =  18

GO