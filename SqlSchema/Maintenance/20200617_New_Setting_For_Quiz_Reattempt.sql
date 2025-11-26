Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.archiveQuizResponsesOnReattemptSubmission ',CAST(0 AS BIT)) where Setting_Id = 33
GO