SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE CanUserAccessBuzzPost
(
   @userId INT,
   @buzzId INT
)
AS
BEGIN

DECLARE @isAccessible BIT = 0

CREATE TABLE #tblBuzzDetail
(
  created_by INT,
  share_type INT,
  context_id INT,
  context_type INT,
  buzz_meta NVARCHAR(MAX)
)

-- Basic detail of buzzPosts --
INSERT INTO #tblBuzzDetail
   Select TOP 1 Created_By,BuzzPost_share_type,Buzz_Context_Id,Buzz_Context_Type,BuzzPost_MetaData
   from BuzzPosts where BuzzPost_Id = @buzzId

-- Program Level Buzz Posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 1)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select su.User_Id from Skill_Users_Mapping su
                     JOIN Skills s on su.Skill_ID = s.Skill_ID AND su.User_Id = @userId
					 where s.Program_Id IN (Select context_id from #tblBuzzDetail) group by su.user_id)
					 THEN 1 ELSE 0 END AS BIT)
 END

-- Direct buzzpost -- 
IF ((Select top 1 share_type from #tblBuzzDetail) = 2 OR (Select top 1 share_type from #tblBuzzDetail) = 6)
 BEGIN
  SET @isAccessible =  CAST(CASE WHEN EXISTS(Select User_Id from BuzzPost_Audience 
						where BuzzPost_Id = @buzzId 
						AND User_Id = @userId AND ((Select top 1 buzz_meta from #tblBuzzDetail) not like '%journey%'))
						THEN 1 ELSE 0 END AS BIT)
 END

-- Skill Level buzz posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 3)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select User_Id from Skill_Users_Mapping 
					 where User_Id = @userId AND Skill_ID = (Select top 1 context_id from #tblBuzzDetail))
					 THEN 1 ELSE 0 END AS BIT)
 END

-- Team Level buzz posts --
IF ((Select top 1 share_type from #tblBuzzDetail) = 4)
 BEGIN
  SET @isAccessible = CAST(CASE WHEN EXISTS(Select Member_Id from Team_Members 
						where Team_Id = (Select top 1 context_id from #tblBuzzDetail) 
						AND Member_Id = @userId AND Member_Status = 2)
						 THEN 1 ELSE 0 END AS BIT)
 END

-- To all --
IF ((Select top 1 share_type from #tblBuzzDetail) = 5)
 BEGIN
  SET @isAccessible = CAST(1 AS BIT);
 END

-- Created by the current user --
IF((Select top 1 created_by from #tblBuzzDetail) = @userId)
BEGIN
  SET @isAccessible = CAST(1 AS BIT);
 END

Select @isAccessible;
END
GO