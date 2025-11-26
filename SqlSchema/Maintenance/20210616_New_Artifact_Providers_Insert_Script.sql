IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'forbes' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60000,'forbes',N'Forbes','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mckinsey' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60001,'mckinsey',N'Mckinsey','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'fb' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60002,'fb',N'Facebook','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'harvardbusiness' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60003,'harvardbusiness',N'Harvard Business','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ey' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60004,'ey',N'Ernst & Young','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'google' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60005,'google',N'Google','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'scienceofpeople' and Provider_Type = 'Article')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60006,'scienceofpeople',N'Science of People','Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ted' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60007,'ted',N'TED','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'goalcast' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60008,'goalcast',N'Goalcast','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'automationstepbystep' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60009,'automationstepbystep',N'Automation Step by Step','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'beinganengineer' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60010,'beinganengineer',N'Being an Engineer','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'besanttechnologies' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60011,'besanttechnologies',N'Besant Technologies','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'bestdotnettraining' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60012,'bestdotnettraining',N'BestDotNetTraining','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'chrishawkes' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60013,'chrishawkes',N'Chris Hawkes','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'codebasics' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60014,'codebasics',N'codebasics','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'codingentrepreneurs' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60015,'codingentrepreneurs',N'CodingEntrepreneurs','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'coreyschafer' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60016,'coreyschafer',N'Corey Schafer','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'dailytuition' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60017,'dailytuition',N'Daily Tuition','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'dangitschooldude' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60018,'dangitschooldude',N'Dan Gitschooldude','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'danikrossing' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60019,'danikrossing',N'Dani Krossing','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'derekbanas' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60020,'derekbanas',N'Derek Banas','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'easytutorials' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60021,'easytutorials',N'Easy Tutorials','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edraak' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60022,'edraak',N'إدراك للتعليم الإلكتروني','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'eduonixlearningsolutions' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60023,'eduonixlearningsolutions',N'Eduonix Learning Solutions','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edureka' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60024,'edureka',N'edureka!','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'edutechional' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60025,'edutechional',N'edutechional','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ehabmesallum' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60026,'ehabmesallum',N'Ehab Mesallum','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'freecodecamporg' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60027,'freecodecamporg',N'freeCodeCamp.org','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'intellipaat' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60028,'intellipaat',N'Intellipaat','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'jakedaywilliams' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60029,'jakedaywilliams',N'Jake Day Williams','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'keepittechie' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60030,'keepittechie',N'KeepItTechie','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'krishnaik' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60031,'krishnaik',N'Krish Naik','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'kudvenkat' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60032,'kudvenkat',N'kudvenkat','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'learncodeacademy' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60033,'learncodeacademy',N'LearnCode.academy','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'leveluptuts' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60034,'leveluptuts',N'LevelUpTuts','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mckinsey' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60035,'mckinsey',N'Mckinsey','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'michaelhyatt' and Provider_Type = 'Podcast')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60036,'michaelhyatt',N'Lead to Win - Michael Hyatt','Podcast')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mikedane' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60037,'mikedane',N'Mike Dane','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'nesoacademy' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60038,'nesoacademy',N'Neso Academy','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'okayjava' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60039,'okayjava',N'okay java','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingknowledge' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60040,'programmingknowledge',N'ProgrammingKnowledge','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingtutorials' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60041,'programmingtutorials',N'Programming Tutorials','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'programmingwithmosh' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60042,'programmingwithmosh',N'Programming with Mosh','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'simplilearn' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60043,'simplilearn',N'Simplilearn','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'smartherd' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60044,'smartherd',N'Smartherd','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'techmakertv' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60045,'techmakertv',N'TechmakerTV','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'techsith' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60046,'techsith',N'techsith','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'telusko' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60047,'telusko',N'Telusko','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'thenetninja' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60048,'thenetninja',N'The Net Ninja','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'thenewboston' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60049,'thenewboston',N'thenewboston','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'traversymedia' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60050,'traversymedia',N'Traversy Media','Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'webpwnized' and Provider_Type = 'Video')
BEGIN
    insert into constants_artifact_providers (provider_id, provider_code, provider_name, Provider_type) values (60051,'webpwnized',N'webpwnized','Video')
END
GO

