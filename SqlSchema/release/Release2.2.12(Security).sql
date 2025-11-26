update Application_Settings set setting_value = JSON_MODIFY(setting_value,'$."webEntitlements"."isBuzzEnabled"',Cast(1 as bit)) where Setting_Id = 33
GO



UPDATE File_Attachments SET Is_Downloadable = 1 WHERE Attachment_Context_Type = 4 AND Is_Downloadable = 0
GO


