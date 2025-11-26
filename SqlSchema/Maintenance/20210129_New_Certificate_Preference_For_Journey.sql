Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'append $', JSON_QUERY('{"moduleType":100,"preferredCertificateDesignIds":[]}')) where Setting_Id = 38
GO