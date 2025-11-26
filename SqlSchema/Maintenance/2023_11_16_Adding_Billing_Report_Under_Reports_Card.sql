IF NOT EXISTS (SELECT 1 FROM Application_Settings CROSS APPLY OPENJSON(Setting_Value, '$.adminReportItems') WHERE Setting_id = 48 and JSON_VALUE(value, '$.reportId') = 'billingreport')
BEGIN
	UPDATE Application_settings
    SET Setting_Value = JSON_MODIFY(Setting_Value, 'append $.adminReportItems',
    JSON_QUERY(N'{"name":"Billing Report","iconCls":"","enabled":true,"reportViewType":"reports","sectionName":"","url":"https://disprzanalytics-mfe.disprz.com/#billingReport","reportId":"billingreport"}'))
    WHERE Setting_Id = 48;
END
GO