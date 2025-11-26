ALTER   PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@offset INT,
	@recordCount INT,
	@searchText NVARCHAR(100),
	@currentUserId INT,
	@totalUsersCount INT OUTPUT
AS

BEGIN

DECLARE @Query AS NVARCHAR(MAX)

--IF OBJECT_ID('tempdb..#tblFilterUserIds') IS NOT NULL
--    DROP TABLE #tblFilterUserIds

--IF OBJECT_ID('tempdb..#tblSearchUserIds') IS NOT NULL
--    DROP TABLE #tblSearchUserIds

--IF OBJECT_ID('tempdb..#tblLeaderboardDetails') IS NOT NULL
--    DROP TABLE #tblLeaderboardDetails


CREATE TABLE #tblFilterUserIds
(
User_Id INT
)

CREATE TABLE #tblSearchUserIds
(
User_Id INT
)


CREATE TABLE #tblLeaderboardDetails
(
userRank INT,
userId INT,
userScore DECIMAL(18,2),
userFullName NVARCHAR(1000),
userImage NVARCHAR(1000),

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

insert into #tblLeaderboardDetails
select 
DENSE_RANK () OVER (ORDER BY Score DESC) AS userRank,
Leaderboard.User_Id as userId,
Score as userScore,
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

SET @totalUsersCount = (select COUNT(1) from #tblLeaderboardDetails)

select * from
(
	select * from #tblLeaderboardDetails 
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
) a
UNION
select 
userRank,
User_Id as userId,
ISNULL
(
userScore,
(
	select Score from Leaderboard where User_Id = Users.User_Id
)
) as userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from Users  
left join #tblLeaderboardDetails on Users.User_Id = #tblLeaderboardDetails.userId
where Users.User_Id = @currentUserId


END


GO