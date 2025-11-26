	/****** Object:  UserDefinedFunction [dbo].[GetAllowedUserIdsForAdminAccess]    Script Date: 1/30/2020 2:43:25 PM ******/
	/* In this function we are taking the allowed users from Both Users and Users_Deleted tables. For Billing count */
	DROP FUNCTION IF EXISTS [dbo].[GetAllAllowedUserIdsForAdminAccess]
	GO
	/****** Object:  UserDefinedFunction [dbo].[GetAllowedUserIdsForAdminAccess]    Script Date: 1/30/2020 2:43:25 PM ******/
	SET ANSI_NULLS ON
	GO
	SET QUOTED_IDENTIFIER ON
	GO

	CREATE FUNCTION [dbo].[GetAllAllowedUserIdsForAdminAccess](
		  @adminUserId INT
	)

	RETURNS @Users TABLE (
		  User_Id INT
	)

	AS
	BEGIN

		DECLARE @fieldIdCount INT
		DECLARE @loopCounter INT = 1
		DECLARE @udfUsers TABLE 
		(
			User_Id INT
		)

		SET @fieldIdCount = (select COUNT(DISTINCT Field_Id) from Admin_User_Data_Access_Restrictions where Admin_User_Id = @adminUserId);

		IF @fieldIdCount = 0
			RETURN

		DECLARE @tblFieldIds TABLE
		(
		Field_Id INT,
		RowNo INT
		)

		insert into @tblFieldIds
		select  
		Field_Id,
		ROW_NUMBER() OVER (ORDER BY Field_Id) AS RowNo
		from
		(
			select DISTINCT Field_Id from Admin_User_Data_Access_Restrictions where Admin_User_Id = @adminUserId
		)a


		WHILE (@loopCounter <= @fieldIdCount)
		BEGIN
					
		
				insert into @udfUsers 
				SELECT DISTINCT User_Id FROM User_Meta_Data 
				where Field_Id =  (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				and Field_Value in 
				(
					select 
					cast(List_Item_Id as varchar(10))
					from Admin_User_Data_Access_Restrictions 
					where Admin_User_Id = @adminUserId and 
					Field_Id = (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				)
				UNION ALL
				SELECT DISTINCT User_Id FROM User_Meta_Data_DELETED
				where Field_Id =  (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				and Field_Value in 
				(
					select 
					cast(List_Item_Id as varchar(10))
					from Admin_User_Data_Access_Restrictions 
					where Admin_User_Id = @adminUserId and 
					Field_Id = (select Field_Id from @tblFieldIds where RowNo = @loopCounter)
				)
			SET @loopCounter = @loopCounter + 1
		END

		INSERT INTO @Users select User_Id from @udfUsers
		group by User_Id having COUNT(User_Id) = @fieldIdCount

		IF NOT EXISTS
		(
			select 1 from @Users
		)
		BEGIN
			INSERT INTO @Users select -1
		END

		RETURN

	END

	GO
