IF COL_LENGTH('Modules', 'Provider_Meeting_Id') IS NULL
BEGIN
   ALTER TABLE Modules ADD Provider_Meeting_Id NVARCHAR(100);
END

GO

IF COL_LENGTH('Modules_DELETED', 'Provider_Meeting_Id') IS NULL
BEGIN
   ALTER TABLE Modules_DELETED ADD Provider_Meeting_Id NVARCHAR(100);
END

GO

declare @liveEnabled BIT
SET @liveEnabled = (select cast(JSON_VALUE(Setting_Value,'$.liveModuleConfig.enabled') as bit) from Application_Settings where Setting_Id = 44)

IF @liveEnabled = 1
BEGIN
	IF NOT EXISTS (select 1 from MOOC_Partners where Partner_Id = 50000)
	BEGIN
		insert into MOOC_Partners
		(
			Partner_Id,
			Partner_Name,
			Meta_Data
		)
		values
		(
			50000,
			'Disprz Live',
			''
		)
	END
END

--IF NOT EXISTS (select 1 from MOOC_Partners where Partner_Id = 50001)
--BEGIN
--	insert into MOOC_Partners
--	(
--		Partner_Id,
--		Partner_Name,
--		Meta_Data
--	)
--	values
--	(
--		50001,
--		'Zoom',
--		'{"apiKey":"-pH16nmnTbW8TZfjy4ervg","apiSecret":"7kPJ4vZuqCe83gNxunNgD1LYPKU4l4cxNGPL","imageUrl":"https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/ModuleCourseTypes/zoom-logo.png"}'
--	)
--END

GO







