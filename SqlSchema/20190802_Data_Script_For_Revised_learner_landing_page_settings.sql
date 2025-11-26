
-- Script to update banner and widgetsOrdering
DECLARE @TeamsEnabled BIT = 
(select JSON_VAlue(Setting_Value, '$.webEntitlements.isLearningTeamsEnabled') 
FROM Application_Settings where Setting_Id = 33)

DECLARE @DefaultBanners NVARCHAR(4000) = 
'{
	"text": "Everyone is sharing ideas on buzz! You should too!",
	"textStyle": {
	"color": "white",
	"right": "40px",
	"bottom": "40px",
	"fontSize": "40px"
	},
	"imageUrl": "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/disprzbanners/Buzz2.png",
	"actionConfig": {}
},
{
	"text": "You are being noticed! Learn more and get to the top of the Leaderboard!",
	"textStyle": {
	"color": "white",
	"right": "40px",
	"bottom": "40px",
	"fontSize": "40px"
	},
	"imageUrl": "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/disprzbanners/Leaderboard2.png",
	"actionConfig": {}
}';

IF @TeamsEnabled = 1
BEGIN
	SET @DefaultBanners = @DefaultBanners + ',
	{
		"text": "Learning is always better in teams! Go ahead and make a team.",
		"textStyle": {
		"color": "white",
		"right": "40px",
		"bottom": "40px",
		"fontSize": "40px"
		},
		"imageUrl": "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/disprzbanners/Teams1.png",
		"actionConfig": {}
	}';
END

UPDATE Application_settings
set Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.banners', JSON_QUERY('
[' + @DefaultBanners + ']'))
WHERE setting_Id = 34 

-- Updating widgetsOrdering
DECLARE @json NVARCHAR(4000) = (
SELECT JSON_QUERY(Setting_Value, '$.learnerLandingPage.default.widgets') 
FROM Application_settings WHERE setting_Id = 34
)
DECLARE @ComponentIds TABLE (Component_ID NVARCHAR(500));
INSERT INTO @ComponentIds 
SELECT cid from openjson(@json) with (cid varchar(200) '$.componentId')

IF @TeamsEnabled = 1 AND NOT EXISTS (SELECT * FROM @ComponentIds WHERE Component_ID = 'learningTeamsView') 
BEGIN
	SET @json = JSON_MODIFY(@json, 'append $', JSON_QUERY(N'{
		"componentId": "learningTeamsView",
		"title": "Social Learning"
    }'));
END
IF NOT EXISTS (SELECT * FROM @ComponentIds WHERE Component_ID = 'buzzView') 
BEGIN
	SET @json = JSON_MODIFY(@json, 'append $', JSON_QUERY(N'{
		"componentId": "buzzView",
		"title": "Social Feed"
    }'));
END

DECLARE @widgetsOrdering NVARCHAR(4000) = (
SELECT ('["' + STRING_AGG(cid, '","') + '"]') FROM OPENJSON(@json)
WITH (cid varchar(200)   '$.componentId')
)
SET @widgetsOrdering = REPLACE(@widgetsOrdering, 'skillsView', 'categorizedSkillsView');

UPDATE Application_settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.learnerLandingPage.default.widgetsOrdering', JSON_QUERY(@widgetsOrdering))
WHERE setting_Id = 34

GO
