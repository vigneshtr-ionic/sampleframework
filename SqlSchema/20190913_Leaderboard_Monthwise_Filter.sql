drop table IF EXISTS Leaderboard_Monthly_Summary

GO

CREATE TABLE Leaderboard_Monthly_Summary
(
	User_Id INT,
	Year INT,
	Month INT,
	Points_Earned DECIMAL(18,2),
	Updated_On DATETIME DEFAULT GETUTCDATE()
)
GO

CREATE CLUSTERED INDEX Cl_Index_Leaderboard_Monthly_Summary_User_Id_Year_Month
    ON Leaderboard_Monthly_Summary (User_Id,Year,Month);   
GO  

CREATE NONCLUSTERED INDEX NonCl_Index_Leaderboard_Monthly_Summary_Year_Month
    ON Leaderboard_Monthly_Summary (Year,Month) INCLUDE(User_Id,Points_Earned);   
GO  

insert into Leaderboard_Monthly_Summary
select User_Id,DATEPART(YEAR, Event_Date),DATEPART(MONTH, Event_Date),SUM(Points_Earned) as Points_Earned,GETUTCDATE() from Leaderboard_Log
group by User_Id,DATEPART(YEAR, Event_Date),DATEPART(MONTH, Event_Date)

GO

drop trigger IF EXISTS TrgAfterInsert_Leaderboard_Log 

GO

CREATE TRIGGER TrgAfterInsert_Leaderboard_Log ON Leaderboard_Log
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);

select @userId = User_Id,@eventDate = Event_Date from INSERTED

SET @pointsEarned = (
						select SUM(Points_Earned) as Points_Earned from Leaderboard_Log
						WHERE User_Id = @userId AND DATEPART(YEAR, Event_Date) =  DATEPART(YEAR, @eventDate) AND DATEPART(MONTH, Event_Date) = DATEPART(MONTH, @eventDate) 
						group by User_Id,DATEPART(YEAR, Event_Date),DATEPART(MONTH, Event_Date)
					)

IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
BEGIN
	
	INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,GETUTCDATE())
END
ELSE
BEGIN
	UPDATE Leaderboard_Monthly_Summary set Points_Earned = @pointsEarned,Updated_On = GETUTCDATE()
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
END


  
GO  


ALTER PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@offset INT,
	@recordCount INT,
	@searchText NVARCHAR(100),
	@currentUserId INT,
	@totalUsersCount INT OUTPUT,
	@fromYear INT = null,
	@fromMonth INT = null,
	@toYear INT = null,
	@toMonth INT = null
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
DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
Leaderboard_Monthly_Summary.User_Id as userId,
SUM(Points_Earned) as userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from Leaderboard_Monthly_Summary 
inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
and
(
	@filterDataCriteria is null 
	or
	Leaderboard_Monthly_Summary.User_Id  in
	(
		select User_Id from #tblFilterUserIds
	)
)
and
(
	@fromYear is null
	or
	(
		Leaderboard_Monthly_Summary.Year >= @fromYear and Leaderboard_Monthly_Summary.Month >= @fromMonth and Leaderboard_Monthly_Summary.Year <= @toYear and Leaderboard_Monthly_Summary.Month <= @toMonth
	)
)
group by Leaderboard_Monthly_Summary.User_Id,First_Name,Last_Name,Profile_Pic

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


