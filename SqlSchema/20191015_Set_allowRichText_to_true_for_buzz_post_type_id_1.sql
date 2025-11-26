BEGIN TRANSACTION
--Check if column is not json, if not then update with object with "creation" key
update BuzzPost_Types 
	set Buzz_Post_Type_MetaData = IIF(
		ISJSON(Buzz_Post_Type_MetaData) = 1, 
		Buzz_Post_Type_MetaData, 
		JSON_QUERY('{"creation":{"allowRichText":true}}')
	) where Buzz_Post_Type_Id = 1;

--add json key if there is not key "creation"
update BuzzPost_Types 
	set Buzz_Post_Type_MetaData = IIF(
		ISJSON(JSON_QUERY(Buzz_Post_Type_MetaData, '$.creation')) = 1, 
		Buzz_Post_Type_MetaData, 
		JSON_MODIFY(Buzz_Post_Type_MetaData, 'append $.creation', JSON_QUERY('{"allowRichText":true}'))
	) where Buzz_Post_Type_Id = 1;

--set allowRichText to true
update BuzzPost_Types 
	set Buzz_Post_Type_MetaData = JSON_MODIFY(Buzz_Post_Type_MetaData, '$.creation.allowRichText', cast(1 as bit)) where Buzz_Post_Type_Id = 1;

COMMIT;