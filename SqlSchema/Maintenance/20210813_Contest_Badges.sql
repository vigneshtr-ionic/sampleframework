IF OBJECT_ID('Contest_Badge_Mapping', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badge_Mapping]
        (
            [Mapping_Id] [int] IDENTITY (1,1) NOT NULL,
            [Contest_Id] [int]                NOT NULL,
            [Badge_Id]   [int]                NOT NULL,
            [Job_Id]     [uniqueidentifier]   NOT NULL,
            CONSTRAINT [PK_Contest_Badge_Mapping] PRIMARY KEY CLUSTERED
                (
                 [Mapping_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Badges]
        (
            [Badge_Id]               [int] IDENTITY (1,1) NOT NULL,
            [Badge_Name]             [nvarchar](300)      NOT NULL,
            [Periodicity]            [nvarchar](50)       NOT NULL,
            [Winner_Allocation]      [int]                NOT NULL,
            [Evaluation_Criteria_Id] [int]                NOT NULL,
            [Badge_Image_Url]        [nvarchar](max)      NULL,
            [Created_On]             [datetime]           NOT NULL,
            [Created_By]             [int]                NOT NULL,
            [Updated_On]             [datetime]           NOT NULL,
            [Updated_By]             [int]                NOT NULL,
            CONSTRAINT [PK_Contest_Badges] PRIMARY KEY CLUSTERED
                (
                 [Badge_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            ADD CONSTRAINT [DF_Contest_Badges_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contest_Badges]
    END
GO

IF OBJECT_ID('Contest_Criteria_Definitions', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Criteria_Definitions]
        (
            [Contest_Criteria_Definition_Id] [int]           NOT NULL,
            [Name]                           [nvarchar](300) NOT NULL,
            [Description]                    [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Criteria_Definitions] PRIMARY KEY CLUSTERED
                (
                 [Contest_Criteria_Definition_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions] FOREIGN KEY ([Evaluation_Criteria_Id])
                REFERENCES [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id])
        ALTER TABLE [dbo].[Contest_Badges]
            CHECK CONSTRAINT [FK_Contest_Badges_Contest_Criteria_Definitions]
    END
GO

IF OBJECT_ID('Contest_Scoring_Types', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Scoring_Types]
        (
            [Scoring_Type_Id]   [int]           NOT NULL,
            [Scoring_Type_Name] [nvarchar](300) NOT NULL,
            [Description]       [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Scoring_Types] PRIMARY KEY CLUSTERED
                (
                 [Scoring_Type_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contest_Themes', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_Themes]
        (
            [Contest_Theme_Id]   [int]           NOT NULL,
            [Contest_Theme_Name] [nvarchar](300) NOT NULL,
            [Theme_Data]         [nvarchar](max) NOT NULL,
            CONSTRAINT [PK_Contest_Themes] PRIMARY KEY CLUSTERED
                (
                 [Contest_Theme_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
    END
GO

IF OBJECT_ID('Contests', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contests]
        (
            [Contest_Id]      [int] IDENTITY (1,1) NOT NULL,
            [Contest_Name]    [nvarchar](300)      NOT NULL,
            [Start_Date]      [datetime]           NOT NULL,
            [End_Date]        [datetime]           NOT NULL,
            [Theme_Id]        [int]                NOT NULL,
            [Scoring_Type_Id] [int]                NOT NULL,
            [Created_On]      [datetime]           NOT NULL,
            [Created_By]      [nchar](10)          NOT NULL,
            [Updated_On]      [datetime]           NOT NULL,
            [Updated_By]      [int]                NOT NULL,
            CONSTRAINT [PK_Contests] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contests]
            ADD CONSTRAINT [DF_Table_1_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            WITH CHECK ADD CONSTRAINT [FK_Contest_Badge_Mapping_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])
        ALTER TABLE [dbo].[Contest_Badge_Mapping]
            CHECK CONSTRAINT [FK_Contest_Badge_Mapping_Contests]
    END
GO

IF OBJECT_ID('Contest_User_Badges', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Badges]
        (
            [Contest_Id]      [int]           NOT NULL,
            [User_Id]         [int]           NOT NULL,
            [Badge_Id]        [int]           NOT NULL,
            [Badge_Earned_On] [datetime]      NOT NULL,
            [MetaData]        [nvarchar](max) NULL
        ) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Badges]
            ADD CONSTRAINT [DF_Contest_User_Badges_Badge_Earned_On] DEFAULT (getutcdate()) FOR [Badge_Earned_On]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contest_Badges] FOREIGN KEY ([Badge_Id])
                REFERENCES [dbo].[Contest_Badges] ([Badge_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contest_Badges]

        ALTER TABLE [dbo].[Contest_User_Badges]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Badges_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Badges]
            CHECK CONSTRAINT [FK_Contest_User_Badges_Contests]

    END
GO

IF OBJECT_ID('Contest_User_Points', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Points]
        (
            [Contest_Id]        [int]            NOT NULL,
            [User_Id]           [int]            NOT NULL,
            [Points_Earned]     [decimal](18, 2) NOT NULL,
            [Contest_User_Rank] [int]            NOT NULL,
            [Created_On]        [datetime]       NOT NULL,
            [Updated_On]        [datetime]       NOT NULL,
            CONSTRAINT [PK_Contest_User_Points] PRIMARY KEY CLUSTERED
                (
                 [Contest_Id] ASC,
                 [User_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Points]
            ADD CONSTRAINT [DF_Contest_User_Points_Created_On] DEFAULT (getutcdate()) FOR [Created_On]

        ALTER TABLE [dbo].[Contest_User_Points]
            WITH CHECK ADD CONSTRAINT [FK_Contest_User_Points_Contests] FOREIGN KEY ([Contest_Id])
                REFERENCES [dbo].[Contests] ([Contest_Id])

        ALTER TABLE [dbo].[Contest_User_Points]
            CHECK CONSTRAINT [FK_Contest_User_Points_Contests]
    END
GO

IF OBJECT_ID('Contest_User_Points_History', 'U') IS NULL
    BEGIN
        CREATE TABLE [dbo].[Contest_User_Points_History]
        (
            [Contest_Points_History_Id] [int] IDENTITY (1,1) NOT NULL,
            [Contest_Id]                [int]                NOT NULL,
            [User_Id]                   [int]                NOT NULL,
            [Points_Earned]             [decimal](18, 2)     NOT NULL,
            [Contest_User_Rank]         [int]                NOT NULL,
            [Created_On]                [datetime]           NOT NULL,
            [Updated_On]                [datetime]           NOT NULL,
            CONSTRAINT [PK_Contest_User_Points_History] PRIMARY KEY CLUSTERED
                (
                 [Contest_Points_History_Id] ASC
                    ) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
        ) ON [PRIMARY]

        ALTER TABLE [dbo].[Contest_User_Points_History]
            ADD CONSTRAINT [DF_Contest_User_Points_History_Created_On] DEFAULT (getutcdate()) FOR [Created_On]
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Criteria_Definitions)
    BEGIN
        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (1, N'Completed all pushed Modules till the end of the previous week', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (2, N'Taking maximum Modules and Artefacts outside one''s Skills', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (3, N'Maximum learning hours on the weekend', N'')

        INSERT [dbo].[Contest_Criteria_Definitions] ([Contest_Criteria_Definition_Id], [Name], [Description])
        VALUES (4, N'A Learner has spent at least 15 minutes on the platform on every day of the week.', N'')

    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Badges)
    BEGIN
        SET IDENTITY_INSERT [dbo].[Contest_Badges] ON

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (1, N'Serial Winners Award', N'Weekly', 100, 1,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-1.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)


        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (2, N'Explorers Shield', N'Weekly', 25, 2,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-2.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (3, N'Weekend Giants Medal', N'Weekly', 25, 3,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-3.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        INSERT [dbo].[Contest_Badges] ([Badge_Id], [Badge_Name], [Periodicity], [Winner_Allocation],
                                       [Evaluation_Criteria_Id],
                                       [Badge_Image_Url], [Created_On], [Created_By], [Updated_On], [Updated_By])
        VALUES (4, N'Energiser Bunny Award', N'Weekly', 100, 4,
                N'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/assets/images/badge-4.svg',
                GETUTCDATE(), 0, GETUTCDATE(), 0)

        SET IDENTITY_INSERT [dbo].[Contest_Badges] OFF
    END

GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Scoring_Types)
    BEGIN
        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (1, N'Ease Out High',
                N'Very easy to climb or fall in lower ranks; Very hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (2, N'Ease Out Moderate',
                N'Moderately easy to climb or fall in lower ranks; Moderately hard to climb or fall in higher ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (3, N'Linear', N'Equally easy to climb or fall in all ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (4, N'Ease In Moderate',
                N'Moderately easy to climb or fall in higher ranks; Moderately hard to climb or fall in lower ranks')

        INSERT [dbo].[Contest_Scoring_Types] ([Scoring_Type_Id], [Scoring_Type_Name], [Description])
        VALUES (5, N'Ease In High',
                N'Very easy to climb or fall in higher ranks; Very hard to climb or fall in lower ranks')
    END
GO

IF NOT EXISTS(SELECT 1
              FROM Contest_Themes)
    BEGIN
        INSERT [dbo].[Contest_Themes] ([Contest_Theme_Id], [Contest_Theme_Name], [Theme_Data])
        VALUES (1, N'Roman Army Rank',
                N'{"url":"https://disprzcdn.disprz.com/skilltronassetspublic/appassets/disprzproductassets/contentfeature/romantheme/badge-learner.mustache?v=1","ranks":[{"id":1,"title":"Commander","description":"CONGRATULATIONS! You are the now the overall legion commander. You are at the highest rank and the most respected. This post is filled by a senator and appointed by the emperor himself."},{"id":2,"title":"Lieutenant","description":"The position of a legate is a highly lucrative one. Not only do you receive very large shares of military rewards, you will also influence high-ranking political figures in Roman politics."},{"id":3,"title":"Quaestor","description":"You enjoy unrestricted access and command to the public treasury, the military chest and the supplies."},{"id":4,"title":"Cohors Pretoria","description":"The Praetorian Guard is an elite unit of the Imperial Roman Army. As a member of this, you serve as the personal bodyguard and intelligence for Roman Emperors."},{"id":5,"title":"Tribuni Militum","description":"Achieving a military tribune''s rank is a great stepping stone to the Senate. You are now a commander of a legion of 3000. Congratulations!"},{"id":6,"title":"Centurion","description":"You are in an important role in the Roman Army and will have a 100 men in your command."},{"id":7,"title":"Immunes","description":"Finally, a respectable position! The higher officials think you have special skills. You will be immune from combat and have a specialised role in the army."},{"id":8,"title":"Beneficiarii","description":"Your confidential reference note reads, \"The bearer of this letter is an orderly assigned to run errands and perform various services for higher army officials and their families. Not for combat.\""},{"id":9,"title":"Conicen","description":"As a Musician er.. Horn-blower, you have a critical role in the century. It''s a rare position where everyone''s waiting to hear from you."},{"id":10,"title":"Munifex","description":"Being a Private in the Roman Army, you are entitled to a basic pay and fatigue duties. Don''t feel shy to ask for your entitlements!"}]}')
    END
GO

