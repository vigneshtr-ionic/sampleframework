-- New App Setting for feature walkthrough configuration under System Settings JSON - Setting 42
-- By Vignesh

-- Sample configuration for slides given below
--{"trainer":{"allowNextOnVideoCompletion":"true","id":1,"dismissable":true,"slides":[{"orientationTitle":"We are so excited to introduce you to your brand new learning homepage!","message":"Here is a quick walkthrough of what to look out for on your new page.","title":"Welcome {0} {1}"},{"message":"Look out for exciting courses, events and promotions from your company.","image":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/banner.png"},{"message":"","video":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/petronas/demo.mp4","videoThumbnailUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/whats-new.png"},{"image":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/my-learning-progress.png","message":"Your learning overview has a new look, plus we added your rank, your individual analytics and more about your skills and social learning!"}]},"admin":{},"learner":{"allowNextOnVideoCompletion":"true","id":1,"dismissable":true,"orientationMessage":"","slides":[{"message":"","video":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/petronas/demo.mp4","videoThumbnailUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/screenshots/whats-new.png"}]}}

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.walkthroughSlidesConfig') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for feature walkthrough configuration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.walkthroughSlidesConfig', 
			JSON_QUERY('{"trainer":{},"admin":{},"learner":{}}}')
		)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for disprz workflow already present under Setting_Id = 42';
GO