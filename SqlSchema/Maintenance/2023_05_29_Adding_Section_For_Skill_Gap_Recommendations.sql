DECLARE @recommendationSkillGap NVARCHAR(max) =
N'{"id": 8,"value": "Based on your Skill Gap","iconCls": "icon-skill-gap","headerLbl": "Trending modules on your {term_skill_short_n}","subHeaderLbl": "TOP RECOMMENDATIONS BASED ON WHAT IS TRENDING ON YOUR {term_skill_short_n}"}'
;
DECLARE @skillAssessmentsEnabled BIT = ~Cast(
           (SELECT Isnull(Json_value(w.value, '$.disableSkillAssessments'), 0)
         FROM   application_settings
                CROSS apply Openjson(setting_value,
                            '$.learnerLandingPage.default.widgets') AS w
         WHERE  setting_id = 34
                AND Json_value(w.value, '$.componentId') =
                    'personalizedSkillsView'
		 ) AS BIT)

IF @skillAssessmentsEnabled = 1
  BEGIN
		DROP TABLE IF EXISTS #tbl
		create table #tbl
		(
			id INT,
			value nvarchar(max),
			iconCls nvarchar(max),
			headerLbl nvarchar(max),
			subHeaderLbl nvarchar(max)
		)

		Insert Into #tbl
		Select id,value,iconCls,headerLbl,subHeaderLbl from 
		OpenJSON((Select JSON_VALUE(Setting_Value,'$.learnerLandingPage.default.recommendationCategories') from Application_Settings where Setting_Id = 34))
		with (
				id INT,
				value nvarchar(max),
				iconCls nvarchar(max),
				headerLbl nvarchar(max),
				subHeaderLbl nvarchar(max)    
			)
		UNION 
		Select id,value,iconCls,headerLbl,subHeaderLbl from OPENJSON(@recommendationSkillGap)
		with (
				id INT,
				value nvarchar(max),
				iconCls nvarchar(max),
				headerLbl nvarchar(max),
				subHeaderLbl nvarchar(max)    
			)

		DECLARE @updatedRecommendationCategories NVARCHAR(MAX)
		SET @updatedRecommendationCategories= (
			Select * from #tbl for json path
		)
      UPDATE application_settings
      SET    setting_value = Json_modify(setting_value,
             '$.learnerLandingPage.default.recommendationCategories',
             @updatedRecommendationCategories)
      WHERE  setting_id = 34
  END
go 

