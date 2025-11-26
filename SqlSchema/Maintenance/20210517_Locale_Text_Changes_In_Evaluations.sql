IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluations'))

BEGIN

ALTER TABLE Evaluations 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluations_Locale_Text DEFAULT '{}'
END
GO




IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluations_Deleted'))

BEGIN
ALTER TABLE Evaluations_Deleted 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluations_Deleted_Locale_Text DEFAULT '{}'

END
GO




IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluation_Questions'))

BEGIN

ALTER TABLE Evaluation_Questions 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluation_Questions_Locale_Text DEFAULT '{}'

END
GO




IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluation_Questions_Deleted'))

BEGIN
ALTER TABLE Evaluation_Questions_Deleted 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluation_Questions_Deleted_Locale_Text DEFAULT '{}'

END
GO



IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluation_Runs'))

BEGIN
ALTER TABLE Evaluation_Runs 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluation_Runs_Locale_Text DEFAULT '{}'

END
GO




IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Locale_Text'

          AND Object_ID = Object_ID(N'dbo.Evaluation_Runs_Deleted'))

BEGIN

ALTER TABLE Evaluation_Runs_Deleted 

ADD Locale_Text [nvarchar](max) NOT NULL

CONSTRAINT DF_Evaluation_Runs_Deleted_Locale_Text DEFAULT '{}'

END
GO 