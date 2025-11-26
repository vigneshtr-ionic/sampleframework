UPDATE Application_Settings
SET Setting_Value = JSON_MODIFY(Setting_Value, '$.moduleRecommendationConfig', ISNULL(JSON_QUERY(Setting_Value, '$.moduleRecommendationConfig'), '{"isAIDriven":false,"additionalFilters":[],"scoringProfiles":[]}')) 
FROM Application_Settings WHERE Setting_Id = 44
GO