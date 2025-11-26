SELECT 
Template_Id as templateId,
Design_Configuration as designConfiguration,
Template_Name as name,
Template_Url as templateUrl,
Thumbnail_Image_Url as thumbnailImageUrl
FROM Certificate_Designs
WHERE Template_Id = @templateId