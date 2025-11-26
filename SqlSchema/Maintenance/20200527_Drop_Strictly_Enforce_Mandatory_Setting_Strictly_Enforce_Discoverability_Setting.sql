DROP TABLE IF EXISTS #DeleteColumns

CREATE TABLE #DeleteColumns
(
ColName VARCHAR(1000)
)

INSERT INTO #DeleteColumns
select 'Strictly_Enforce_Discoverability_Targets'
union
select 'Strictly_Enforce_Mandatory_Setting'



declare @indexName varchar(1000)
declare @indexDeletionScript nvarchar(max)
declare @indexCreationScript nvarchar(max)
declare @indexTableName nvarchar(max)
declare indexFindingCursor cursor For
SELECT
    distinct i.Name
FROM
    sys.indexes i
INNER JOIN
    sys.index_columns ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
INNER JOIN
    sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE
c.Name in (select ColName from #DeleteColumns)

OPEN indexFindingCursor  
FETCH NEXT FROM indexFindingCursor INTO @indexName

WHILE @@FETCH_STATUS = 0  
BEGIN

SELECT  
@indexTableName = '[' + Tab.[name] + ']',
@indexCreationScript = CONCAT
(
'CREATE NONCLUSTERED INDEX NclIndx_',
Tab.[name],
'_',
SUBSTRING(( SELECT  '_' + AC.name
FROM    sys.[tables] AS T
INNER JOIN sys.[indexes] I ON T.[object_id] = I.[object_id]
INNER JOIN sys.[index_columns] IC ON I.[object_id] = IC.[object_id]
AND I.[index_id] = IC.[index_id]
INNER JOIN sys.[all_columns] AC ON T.[object_id] = AC.[object_id]
  AND IC.[column_id] = AC.[column_id]
WHERE   Ind.[object_id] = I.[object_id]
AND Ind.index_id = I.index_id
AND IC.is_included_column = 0
AND AC.Name not in (select ColName from #DeleteColumns)
ORDER BY IC.key_ordinal  
 FOR
XML PATH('') ), 2, 8000),
' ON ',
Tab.[name],
' (',
SUBSTRING(( SELECT  ',' + AC.name
FROM    sys.[tables] AS T
INNER JOIN sys.[indexes] I ON T.[object_id] = I.[object_id]
INNER JOIN sys.[index_columns] IC ON I.[object_id] = IC.[object_id]
AND I.[index_id] = IC.[index_id]
INNER JOIN sys.[all_columns] AC ON T.[object_id] = AC.[object_id]
  AND IC.[column_id] = AC.[column_id]
WHERE   Ind.[object_id] = I.[object_id]
AND Ind.index_id = I.index_id
AND IC.is_included_column = 0
AND AC.Name not in (select ColName from #DeleteColumns)
ORDER BY IC.key_ordinal  
 FOR
XML PATH('') ), 2, 8000),
') ',
IIF(
SUBSTRING(( SELECT  ', ' + AC.name
                    FROM    sys.[tables] AS T
                            INNER JOIN sys.[indexes] I ON T.[object_id] = I.[object_id]
                            INNER JOIN sys.[index_columns] IC ON I.[object_id] = IC.[object_id]
                                                                 AND I.[index_id] = IC.[index_id]
                            INNER JOIN sys.[all_columns] AC ON T.[object_id] = AC.[object_id]
                                                               AND IC.[column_id] = AC.[column_id]
                    WHERE   Ind.[object_id] = I.[object_id]
                            AND Ind.index_id = I.index_id
                            AND IC.is_included_column = 1
AND AC.Name not in (select ColName from #DeleteColumns)
                    ORDER BY IC.key_ordinal  
                  FOR
                    XML PATH('') ), 2, 8000) is not null,
CONCAT
(
' INCLUDE ',
'(',
SUBSTRING(( SELECT  ',' + AC.name
FROM    sys.[tables] AS T
INNER JOIN sys.[indexes] I ON T.[object_id] = I.[object_id]
INNER JOIN sys.[index_columns] IC ON I.[object_id] = IC.[object_id]
AND I.[index_id] = IC.[index_id]
INNER JOIN sys.[all_columns] AC ON T.[object_id] = AC.[object_id]
  AND IC.[column_id] = AC.[column_id]
WHERE   Ind.[object_id] = I.[object_id]
AND Ind.index_id = I.index_id
AND IC.is_included_column = 1
AND AC.Name not in (select ColName from #DeleteColumns)
ORDER BY IC.key_ordinal  
 FOR
XML PATH('') ), 2, 8000),
')'
),
'')

)
FROM    sys.[indexes] AS Ind
        INNER JOIN sys.[tables] AS Tab ON Tab.[object_id] = Ind.[object_id]
        INNER JOIN sys.[schemas] AS Sch ON Sch.[schema_id] = Tab.[schema_id]
        LEFT OUTER JOIN sys.dm_db_index_usage_stats AS usg_stats ON  Ind.index_id = usg_stats.index_id
                                    AND Ind.[OBJECT_ID] = usg_stats.[OBJECT_ID]  and usg_stats.database_id = DB_ID()
WHERE Ind.name = @indexName

SET @indexDeletionScript = 'DROP INDEX ' + @indexName + ' ON ' + @indexTableName + ';'
print 'Recreating ' + @indexName + ' index.'
print @indexDeletionScript
print @indexCreationScript
exec(@indexDeletionScript)
exec(@indexCreationScript)

FETCH NEXT FROM indexFindingCursor INTO @indexName
END

CLOSE indexFindingCursor  
DEALLOCATE indexFindingCursor

GO

if exists(select 1 from sys.default_constraints where name = 'DF_Modules_Strictly_Enforce_Target_Parameters')
BEGIN
ALTER TABLE Modules DROP CONSTRAINT DF_Modules_Strictly_Enforce_Target_Parameters
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_Strictly_Enforce_Discoverability_Targets1')
BEGIN
ALTER TABLE Modules DROP CONSTRAINT DF_Modules_Strictly_Enforce_Discoverability_Targets1
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_Strictly_Enforce_Discoverability_Targets')
BEGIN
ALTER TABLE Modules DROP CONSTRAINT DF_Modules_Strictly_Enforce_Discoverability_Targets
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_Strictly_Enforce_Discoverability_Targets1')
BEGIN
ALTER TABLE Modules DROP CONSTRAINT DF_Modules_Strictly_Enforce_Discoverability_Targets1
END
GO

IF COL_LENGTH('Modules', 'Strictly_Enforce_Discoverability_Targets') IS NOT NULL
BEGIN
ALTER TABLE Modules DROP COLUMN Strictly_Enforce_Discoverability_Targets
END
GO

IF COL_LENGTH('Modules', 'Strictly_Enforce_Mandatory_Setting') IS NOT NULL
BEGIN
ALTER TABLE Modules DROP COLUMN Strictly_Enforce_Mandatory_Setting
END
GO



-- Deleted Table

if exists(select 1 from sys.default_constraints where name = 'DF_Modules_DELETED_Strictly_Enforce_Target_Parameters')
BEGIN
ALTER TABLE Modules_DELETED DROP CONSTRAINT DF_Modules_DELETED_Strictly_Enforce_Target_Parameters
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_DELETED_Strictly_Enforce_Mandatory_Setting')
BEGIN
ALTER TABLE Modules_DELETED DROP CONSTRAINT DF_Modules_DELETED_Strictly_Enforce_Mandatory_Setting
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_DELETED_Strictly_Enforce_Discoverability_Targets')
BEGIN
ALTER TABLE Modules_DELETED DROP CONSTRAINT 
	DF_Modules_DELETED_Strictly_Enforce_Discoverability_Targets
END
GO
if exists(select 1 from sys.default_constraints where name = 'DF_Modules_DELETED_Strictly_Enforce_Discoverability_Targets1')
BEGIN
ALTER TABLE Modules_DELETED DROP CONSTRAINT
	DF_Modules_DELETED_Strictly_Enforce_Discoverability_Targets1
END
GO

IF COL_LENGTH('Modules_DELETED', 'Strictly_Enforce_Discoverability_Targets') IS NOT NULL
BEGIN
ALTER TABLE Modules_DELETED DROP COLUMN Strictly_Enforce_Discoverability_Targets
END
GO

IF COL_LENGTH('Modules_DELETED', 'Strictly_Enforce_Mandatory_Setting') IS NOT NULL
BEGIN
ALTER TABLE Modules_DELETED DROP COLUMN Strictly_Enforce_Mandatory_Setting
END
GO