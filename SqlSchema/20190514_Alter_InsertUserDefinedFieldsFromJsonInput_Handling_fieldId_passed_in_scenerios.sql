ALTER PROCEDURE [dbo].[InsertUserDefinedFieldsFromJsonInput]
	@userId INT,
	@inputJson NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
		--	DROP TABLE #tblUdfDetails

		--IF OBJECT_ID('tempdb..#insertedListItemIds') IS NOT NULL
		--	DROP TABLE #insertedListItemIds


	
		CREATE TABLE #tblUdfDetails
		(
		fieldId INT,
		fieldName NVARCHAR(300),
		fieldType NVARCHAR(100),
		fieldValue NVARCHAR(300),
		listItemId NVARCHAR(300)
		)

		CREATE TABLE #insertedListItemIds
		(
		fieldId INT,
		listItemId INT,
		listItemValue NVARCHAR(1000)
		)

		INSERT INTO #tblUdfDetails
		SELECT 
		(
			select Field_Id from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldId,
		fieldName,
		(
			select Field_Type from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
		) as fieldType,
		fieldValue,
		(
			case when ISNULL(fieldValue,'') = '' then ''
			when (select Field_Type from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))) = 'List'
			then
				(
					select cast(List_Item_Id as NVARCHAR(300)) from User_Defined_Fields_List_Master where Field_Id =
					(
						select Field_Id from Organisation_Meta_Data_Definitions where Field_ID = fieldId or RTRIM(LTRIM(Field_Name)) = RTRIM(LTRIM(fieldName))
					) 
					and List_Item_Value =  RTRIM(LTRIM(fieldValue))
				)
			else
			null
			end
		) as listItemId
		FROM OPENJSON(@inputJson) 
		WITH
		(
		fieldId INT '$.fieldId',
		fieldName NVARCHAR(300) '$.fieldName',
		fieldValue NVARCHAR(300) '$.fieldValue'
		)

		IF EXISTS 
		(
			select 1 from #tblUdfDetails where fieldId is null
		)
		BEGIN
			RAISERROR ('User defined field dosen''t exist',11,-1);  
		END


		INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,Updated_On)
		OUTPUT INSERTED.Field_Id,INSERTED.List_Item_Id,INSERTED.List_Item_Value Into #insertedListItemIds(fieldId,listItemId,listItemValue)
		select fieldId,RTRIM(LTRIM(fieldValue)),GETUTCDATE() from #tblUdfDetails where fieldType = 'List' and listItemId is null

		update #tblUdfDetails set listItemId = #insertedListItemIds.listItemId from #insertedListItemIds
		where #tblUdfDetails.fieldId = #insertedListItemIds.fieldId and fieldValue = #insertedListItemIds.listItemValue

		IF @userId is null
		BEGIN
			select 
			Field_ID as fieldId,
			Field_Name as fieldName,
			Field_Type as fieldType,
			ISNULL(
			(
			case when Field_Type = 'String' then fieldValue
			else listItemId
			end
			)
			,'') as fieldValue,
			Is_Mandatory as isMandatory
			from Organisation_Meta_Data_Definitions 
			left join #tblUdfDetails on Organisation_Meta_Data_Definitions.Field_ID = #tblUdfDetails.fieldId
		END
		ELSE
		BEGIN
			select 
			Organisation_Meta_Data_Definitions.Field_Id as fieldId,
			Field_Name as fieldName,
			Field_Type as fieldType,
			ISNULL(
			(
				case when Field_Type = 'String' then 
				(
					ISNULL
					(
						(
							select fieldValue from #tblUdfDetails where fieldId = Organisation_Meta_Data_Definitions.Field_Id 
						),
						(
							select Field_Value from User_Meta_Data where Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
						)
					)
				)
				else 
				(
					ISNULL
					(
						(
							select listItemId from #tblUdfDetails where fieldId = Organisation_Meta_Data_Definitions.Field_Id 
						),
						(
							select Field_Value from User_Meta_Data where Field_Id = Organisation_Meta_Data_Definitions.Field_Id and User_Id = @userId
						)
					)
				)
				end
			)
			,'') as fieldValue,
			Is_Mandatory as isMandatory
			from Organisation_Meta_Data_Definitions
		END
	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END