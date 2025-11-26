GO

-- UPDATE BuzzPosts TABLE
-- Drop the default constraint
ALTER TABLE BuzzPosts
DROP CONSTRAINT DF_BuzzPosts_BuzzPost_MetaData;

-- Alter the column data type
ALTER TABLE BuzzPosts
ALTER COLUMN BuzzPost_MetaData NVARCHAR(MAX) NOT NULL;

-- Recreate the default constraint
ALTER TABLE BuzzPosts
ADD CONSTRAINT DF_BuzzPosts_BuzzPost_MetaData DEFAULT ('') FOR BuzzPost_MetaData;
GO

-- UPDATE BuzzPosts_DELETED TABLE
-- Drop the default constraint
ALTER TABLE BuzzPosts_DELETED
DROP CONSTRAINT DF_BuzzPosts_DELETED_BuzzPost_MetaData;

-- Alter the column data type
ALTER TABLE BuzzPosts_DELETED
ALTER COLUMN BuzzPost_MetaData NVARCHAR(MAX) NOT NULL;

-- Recreate the default constraint
ALTER TABLE BuzzPosts_DELETED
ADD CONSTRAINT DF_BuzzPosts_DELETED_BuzzPost_MetaData DEFAULT ('') FOR BuzzPost_MetaData;
GO