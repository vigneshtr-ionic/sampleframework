

update users set First_Name = '' where First_Name is null
update users set Last_Name = '' where Last_Name is null

IF((SELECT COLUMNPROPERTY(OBJECT_ID('Users'),'First_Name','AllowsNull')) = 1)
    ALTER TABLE Users ALTER COLUMN First_Name NVARCHAR(100) NOT NULL;

IF NOT EXISTS(select 1 FROM sys.default_constraints WHERE name = 'DF_Users_First_Name')
    ALTER TABLE Users ADD  CONSTRAINT DF_Users_First_Name  DEFAULT ('') FOR [First_Name] WITH VALUES;

IF((SELECT COLUMNPROPERTY(OBJECT_ID('Users'),'Last_Name','AllowsNull')) = 1)
    ALTER TABLE Users ALTER COLUMN Last_Name NVARCHAR(100) NOT NULL;

IF NOT EXISTS(select 1 FROM sys.default_constraints WHERE name = 'DF_Users_Last_Name')
    ALTER TABLE Users ADD  CONSTRAINT DF_Users_Last_Name  DEFAULT ('') FOR [Last_Name] WITH VALUES;

GO
---- End of Script 1
