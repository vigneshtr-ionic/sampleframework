IF NOT EXISTS(SELECT 1 FROM sys.columns 
          WHERE Name = N'All_Skill_Ids'
          AND Object_ID = Object_ID(N'dbo.modules'))
BEGIN

ALTER TABLE modules
ADD All_Skill_Ids nvarchar(MAX);


ALTER TABLE Modules_Deleted
ADD All_Skill_Ids nvarchar(MAX);

END
GO


Update Modules
set All_Skill_Ids = '['+ Convert(nvarchar(50),Disprz_Skill_id)+']'
from Modules as m
join Skills as s on M.skill_id = s.skill_id
where s.Disprz_Skill_id is not null and All_Skill_Ids is null
GO