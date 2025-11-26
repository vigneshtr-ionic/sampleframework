IF COL_LENGTH('Live_Session_To_Entity_Module_Audiences','Participant_Duration') is not null
BEGIN 
 
	DECLARE  @parent_object_id INT, @parent_column_id INT, @constraintName nvarchar(max),@cmd nvarchar(max)
	SET @parent_object_id  = (Select object_id From sys.objects where name='Live_Session_To_Entity_Module_Audiences')
	SET @parent_column_id  = (Select column_id From sys.columns where object_id = @parent_object_id AND name = 'Participant_Duration')

	SET @constraintName = (SELECT name FROM sys.default_constraints where  parent_object_id = @parent_object_id and parent_column_id = @parent_column_id)

	IF(@constraintName is not null)
	BEGIN
		SET @cmd = 'ALTER TABLE Live_Session_To_Entity_Module_Audiences DROP CONSTRAINT ' + @constraintName
	    
		EXEC(@cmd)
 
		ALTER TABLE Live_Session_To_Entity_Module_Audiences ALTER COLUMN Participant_Duration DECIMAL(18,2) 

		ALTER TABLE Live_Session_To_Entity_Module_Audiences ADD CONSTRAINT DF_Live_Session_To_Entity_Module_Audiences_Participant_Duration DEFAULT 0 FOR Participant_Duration;

	END
END
GO
