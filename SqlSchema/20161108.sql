---update from users where Profile_Pic like  'https://heuristixapac.blob.core.windows.net/%'

update		Users 
SET			Profile_Pic = REPLACE(Profile_Pic,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Profile_Pic 
LIKE		'https://heuristixapac.blob.core.windows.net/%'


update		Skills 
SET			Skill_Image_URL = REPLACE(Skill_Image_URL,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Skill_Image_URL 
LIKE		'https://heuristixapac.blob.core.windows.net/%'

update		Document_Activity_Details 
SET			Original_File_Url = REPLACE(Original_File_Url,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Original_File_Url 
LIKE		'https://heuristixapac.blob.core.windows.net/%'


update		Document_Activity_Pages 
SET			Page_Url = REPLACE(Page_Url,'https://heuristixapac.blob.core.windows.net/skilltronassets/',''),
			Page_Preview_Url = REPLACE(Page_Preview_Url,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Page_Preview_Url 
LIKE		'https://heuristixapac.blob.core.windows.net/%'


update		BuzzPost_Attachments 
SET			Orginal_File_Url = REPLACE(Orginal_File_Url,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Orginal_File_Url 
LIKE		'https://heuristixapac.blob.core.windows.net/%'


update		BuzzPost_Attachment_Pages
SET			Page_Url = REPLACE(Page_Url,'https://heuristixapac.blob.core.windows.net/skilltronassets/','')
WHERE		Page_Url 
LIKE		'https://heuristixapac.blob.core.windows.net/%'
