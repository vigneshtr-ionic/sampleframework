DECLARE @appSettingId INT = 34;
DECLARE @appJson NVARCHAR(MAX) = (SELECT Setting_Value FROM Application_Settings WHERE Setting_Id = @appSettingId);
DECLARE @updatedJson NVARCHAR(MAX);

IF ISJSON(JSON_QUERY(@appJson, '$.learnerLandingPage.default.banners')) > 0
BEGIN
    DROP TABLE IF EXISTS #tblBanners;
   
    SELECT value as bannerData
    INTO #tblBanners
    FROM OPENJSON(@appJson, '$.learnerLandingPage.default.banners');

    WITH NumberedRows AS (
        SELECT bannerData, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS RowNum
        FROM #tblBanners
    )
    UPDATE t
    SET bannerData = JSON_MODIFY(
        JSON_MODIFY(n.bannerData, '$.bannerOrder', n.RowNum),
        '$.bannerName',
        CONCAT('Banner ', n.RowNum)
    )
    FROM #tblBanners t
    JOIN NumberedRows n ON n.bannerData = t.bannerData;


	SET @updatedJson = (SELECT JSON_QUERY('['+ STRING_AGG(bannerData,',')+']') FROM #tblBanners)

	Update Application_Settings
	Set Setting_Value = JSON_MODIFY(@appJson, '$.learnerLandingPage.default.banners', JSON_QUERY(@updatedJson))
	WHERE Setting_Id = @appSettingId
END

GO