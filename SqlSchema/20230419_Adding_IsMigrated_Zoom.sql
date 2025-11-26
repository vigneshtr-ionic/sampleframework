UPDATE mooc_partners SET meta_data = JSON_MODIFY(meta_data, '$.isMigrated ', cast(0 as bit)) where partner_id = 50001
GO