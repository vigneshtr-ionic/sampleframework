Update Application_Settings 
set Setting_Value = 
JSON_MODIFY(Setting_Value,'$.learnerLandingPage.default.recommendationCategories','[{"id":1,"value":"Your Recent Search","iconCls":"icon-search-v2"},{"id":2,"value":"Topics you like","iconCls":"icon-thumbs-up"},{"id":4,"value":"What is trending on your {term_skill_short_n}","iconCls":"icon-doc-add"},{"id":6,"value":"What your manager likes","iconCls":"icon-laptop-computer"},{"id":5,"value":"Newly added on your {term_skill_short_n}","iconCls":"icon-brain"}]') 
where Setting_Id = 34
GO

