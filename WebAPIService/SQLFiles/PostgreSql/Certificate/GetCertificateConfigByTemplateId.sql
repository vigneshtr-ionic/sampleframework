SELECT 
    Template_Id AS templateId,
    Design_Configuration AS designConfiguration,
    Template_Name AS name,
    Template_Url AS templateUrl,
    Thumbnail_Image_Url AS thumbnailImageUrl
FROM 
    Certificate_Designs
WHERE 
    Template_Id = :templateId;