CREATE OR ALTER PROCEDURE GetLeaderBoardDetails
	@filterDataCriteria NVARCHAR(MAX) ,
	@offset INT,
	@recordCount INT,
	@searchText NVARCHAR(100)

AS

BEGIN

DECLARE @Query AS NVARCHAR(MAX)

--IF OBJECT_ID('tempdb..#tblFilterUserIds') IS NOT NULL
--    DROP TABLE #tblFilterUserIds

--IF OBJECT_ID('tempdb..#tblSearchUserIds') IS NOT NULL
--    DROP TABLE #tblSearchUserIds


CREATE TABLE #tblFilterUserIds
(
User_Id INT
)

CREATE TABLE #tblSearchUserIds
(
User_Id INT
)



IF @filterDataCriteria is not null
BEGIN

		SELECT @Query= ISNULL(@Query + ' INTERSECT ','') 
			   + filterQuery
		FROM (
		select 'select distinct User_Id from User_Meta_Data where Field_Id = ' + fieldId + ' and Field_Value = '''  + cast(fieldValue as varchar(20)) +  '''' as filterQuery from OPENJSON(@filterDataCriteria)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(20)  '$.fieldValue'
		)
		) AS filters



		SET @Query =
		N'insert into #tblFilterUserIds ' + @Query


		EXEC(@Query)


END

IF @searchText is not null
BEGIN

		insert into #tblSearchUserIds
		select User_Id from Users where 
		First_Name like '%' + @searchText + '%' or
		Last_Name like '%' + @searchText + '%' or
		Email like '%' + @searchText + '%' or
		User_Name like '%' + @searchText + '%'


END



select *,COUNT(1) OVER() as totalCount from
(
		select 
		Leaderboard.User_Id as userId,
		Score as userScore,
		DENSE_RANK () OVER (ORDER BY Score DESC) AS userRank,
		First_Name + ' ' + Last_Name as userFullName,
		Profile_Pic as userImage
		from Leaderboard 
		inner join Users on Leaderboard.User_Id = Users.User_Id
		where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
		and
		(
			@filterDataCriteria is null 
			or
			Leaderboard.User_Id  in
			(
				select User_Id from #tblFilterUserIds
			)
		)
)a
where 
(
	@searchText is null
	or
	userId in
	(
		select User_Id from #tblSearchUserIds
	)
)
order by userRank
OFFSET @offset ROWS 
FETCH NEXT @recordCount ROWS ONLY

END


GO