IF NOT EXISTS (
select providerType from Application_Settings 
                CROSS APPLY 
                (
                        select providerType
                        from OPENJSON(Setting_Value,'$.imageProviderConfig')
                        WITH 
                        (
                                providerType int '$.providerType'
                        )
                )temp
                where Setting_Id = 42
)
BEGIN
        DECLARE @imageCofig NVARCHAR(max) = N'{"providerType":2}';
        Update Application_Settings
        set 
        Setting_Value = JSON_MODIFY(Setting_Value,'$.imageProviderConfig',JSON_QUERY(@imageCofig))
        where Setting_Id = 42
END
Go