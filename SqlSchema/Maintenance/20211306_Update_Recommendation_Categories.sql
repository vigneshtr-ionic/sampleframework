Update Application_Settings 
set Setting_Value = 
JSON_MODIFY(Setting_Value,'$.learnerLandingPage.default.recommendationCategories','[{"id":1,"value":"Your Recent Search","iconCls":"icon-search-v2","headerLbl":"Recommendations from your search","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON YOUR SEARCH"},{"id":2,"value":"Topics you like","iconCls":"icon-thumbs-up","headerLbl":"Enhance your knowledge about your favourite topic","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON TOPICS YOU LIKE"},{"id":4,"value":"What is trending on your {term_skill_short_n}","iconCls":"icon-doc-add","headerLbl":"Trending modules on your {term_skill_short_n}","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON WHAT IS TRENDING ON YOUR { term_skill_short_n}"},{"id":6,"value":"What your manager likes","iconCls":"icon-laptop-computer","headerLbl":"Learn with your manager","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON WHAT YOUR MANAGER LIKES"},{"id":5,"value":"Newly added on your {term_skill_short_n}","iconCls":"icon-brain","headerLbl":"Explore the latest learning content","subHeaderLbl":"TOP RECOMMENDATIONS BASED ON NEWLY ADDED ON YOUR {term_skill_short_n}"}]') 
where Setting_Id = 34
GO

UPDATE Constants_Email_Types SET Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/CorpLearnerRecommendationEmail.html' WHERE Email_Type_Id = 57
GO

