CREATE OR ALTER PROCEDURE [dbo].[GETUDFFilterValuesForReportees]
	@userId INT,
	@managerTypeId INT,
	@udfFilterJson NVARCHAR(MAX),
	@searchText NVARCHAR(150),
	@fetchPeerMetrics bit
AS
BEGIN

DECLARE @managerId INT

DECLARE @Query NVARCHAR(MAX)


CREATE TABLE #tblReporteeUserIds
(
	User_Id INT
);



IF ISNULL(@fetchPeerMetrics,0) = 1
BEGIN
		Select @managerId = Manager_Id from User_Managers where User_id = @userId
		IF ISNULL(@managerId,1) = 1
		BEGIN
			SET @managerId = @userId
		END

END 
ELSE
BEGIN
	SET @managerId = @userId
END


insert into #tblReporteeUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,1,null,null,null,null,null,null,null,null,null,null,@searchText,null


IF ISNULL(@fetchPeerMetrics,0) = 1 AND @userId <> @managerId
BEGIN

	delete from #tblReporteeUserIds where User_Id in (select User_Id from User_Managers where Manager_Id = @managerId)
END


	select @Query = ISNULL(@Query + ' UNION ','')
				+ queryText
				from
				(
				select
				'select ' + cast(Field_Id as VARCHAR(10)) + ' as Field_Id,''' + Field_Name + ''' as Field_Name,
				(
					STUFF
					(
						(
							select '','' + UdfValue from
							(
								select  DISTINCT cast(Field_Value_' + cast(Field_ID as VARCHAR(50)) + ' as NVARCHAR(300)) as UdfValue
								from UDF_Summary 
								inner join #tblReporteeUserIds on UDF_Summary.User_Id = #tblReporteeUserIds.User_Id
							)a
							order by UdfValue
							FOR XML PATH('''')
						)
					,1,1,'''')
				) as filteredValues

				' as queryText
				from Organisation_Meta_Data_Definitions
				) queryTable


				EXEC(@Query)
END

GO