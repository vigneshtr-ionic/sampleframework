ALTER TABLE Content_Provider_Permissions
DROP CONSTRAINT UK_Content_Provider_Permissions_Name;

ALTER TABLE Content_Provider_Permissions ALTER COLUMN [Name] NVARCHAR(255);

ALTER TABLE Content_Provider_Permissions ADD
 CONSTRAINT UK_Content_Provider_Permissions_Name UNIQUE ([Name]);

GO




