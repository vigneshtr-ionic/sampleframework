IF COL_LENGTH('Learner_Journeys', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO

IF COL_LENGTH('Learner_Journeys_Deleted', 'Allow_Self_Enrollment') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Learner_Journeys_Deleted]
            ADD Allow_Self_Enrollment bit not null DEFAULT 0
    END
GO

IF COL_LENGTH('Journey_Users_Deleted', 'Enrollment_Type') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Journey_Users_Deleted]
            ADD Enrollment_Type int  not null DEFAULT 1
    END
GO