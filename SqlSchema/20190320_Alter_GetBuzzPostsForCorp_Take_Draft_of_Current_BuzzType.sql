ALTER   PROCEDURE [dbo].[GetBuzzPostsForCorp]
	@userId INT,
	@programId INT,
	@contextId INT,
	@latestBuzzId INT,
	@buzzPostType INT,
	@offset INT,
	@rowCount INT
AS
BEGIN

WITH tblProgramIds
AS
(
	select @programId as Program_Id

	union

	select Program_Id from Skill_Users_Mapping
	inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
	where User_Id = @userId and @programId is null
),
tblBuzzPosts
AS
(
		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		(
			select top 1 Program_Name from Programs where Program_Id = BuzzPosts.Buzz_Context_Id
		)  as contextName
		from BuzzPosts
		where BuzzPost_Share_Type = 1 and Buzz_Context_Id in (select Program_Id from tblProgramIds)
		and ISNULL(@contextId,0) = 0
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		Skill_Name as contextName
		from BuzzPosts
		inner join Skill_Users_Mapping on BuzzPosts.Buzz_Context_Id = Skill_Users_Mapping.Skill_ID and BuzzPost_Share_Type = 3
		inner join Skills on Skill_Users_Mapping.Skill_Id = Skills.Skill_Id
		where BuzzPost_Share_Type = 3 and Skill_Users_Mapping.User_Id = @userId and  (ISNULL(@contextId,0) = 0 or Buzz_Context_Id = @contextId)
		and Program_Id in (select Program_Id from tblProgramIds)
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		null as contextName
		from BuzzPosts
		inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
		where BuzzPost_Share_Type = 2 and (BuzzPost_Audience.User_Id = @userId or BuzzPosts.Created_By = @userId)
		and ISNULL(@contextId,0) = 0 
		and (BuzzPost_Type != 1 or Buzz_Context_Id in (select Program_Id from tblProgramIds))
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		Team_Name as contextName
		from BuzzPosts
		inner join Team_Members on BuzzPosts.Buzz_Context_Id = Team_Members.Team_Id and BuzzPost_Share_Type = 4
		inner join Teams on Team_Members.Team_Id = Teams.Team_Id
		where BuzzPost_Share_Type =  4 and Member_Id = @userId and Member_Status = 2 
		and  (ISNULL(@contextId,0) = 0 or Buzz_Context_Id = @contextId)
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		null as contextName
		from BuzzPosts
		where BuzzPost_Share_Type = 5 and ISNULL(@contextId,0) = 0 
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		null as contextName
		from BuzzPosts
		inner join BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
		where BuzzPost_Share_Type = 6 and ISNULL(@contextId,0) = 0 
		and (BuzzPost_Audience.User_Id = @userId or (BuzzPosts.Created_By = @userId and BuzzPost_MetaData not like '%journey%'))
		and Status = 2 and BuzzPost_Type = @buzzPostType and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPosts.BuzzPost_Id,
		BuzzPosts.Updated_On,
		null as contextName
		from BuzzPosts
		where BuzzPosts.Created_By = @userId and BuzzPost_Type = @buzzPostType
)

select 
BuzzPosts.BuzzPost_Id as buzzPostId,
BuzzPost_Content as buzzPostContent,
Buzz_Context_Id as buzzPostContextId,
BuzzPost_Share_Type as buzzPostShareType,
Buzz_Context_Type as buzzPostContextType,
BuzzPost_Type as buzzPostType,
BuzzPost_MetaData as buzzPostMetaData,
BuzzPosts.Created_On createdOn,
BuzzPosts.Updated_On as updatedOn,
Created_By as createdBy,
Status as status,
View_Count as viewCount,
Audio_Reply_Count as audioReplyCount,
Video_Reply_Count as videoReplyCount,
Text_Reply_Count as textReplyCount,
( 
	select 
	BuzzPost_Id as buzzPostId,
	Attachment_Id as attachmentId,
	Attachment_MetaData as attachmentMetaData,
	File_Extn as fileExtension,
	Orginal_File_Url as fileUrl,
	Is_Downloadable as isDownloadable
	from BuzzPost_Attachments
	where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	FOR JSON PATH
) as attachmentsJson,
cast((
	case when not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	) then 0
	when not exists
	(
		select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id
	) then 0
	when not exists
	(
		select View_Id from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id and User_Id = @userId
	) and
	exists
	(
		select Comment_Id from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id 
	)
	then 1
	when
	(select top 1 Viewed_On from BuzzPost_Views where BuzzPost_Id = BuzzPosts.BuzzPost_Id  and User_Id = @userId order by Viewed_On desc)
	<
	(select top 1 Commented_On from BuzzPost_Comments where BuzzPost_Id = BuzzPosts.BuzzPost_Id  order by Commented_On desc)
	then 1
	else 0
	end

) as bit) as isUnRead,
(First_Name + ' ' + Last_Name) as authorName,
Profile_Pic as authorProfileImage,
contextName,
(
	select Role_Name from Business_Roles
	where Role_Id in
	(
		select Role_Id from User_Business_Role_Mapping where User_Id = Users.User_Id
	)
) as businessRoleName
from tblBuzzPosts
inner join BuzzPosts  on tblBuzzPosts.BuzzPost_Id = BuzzPosts.BuzzPost_Id
inner join Users on BuzzPosts.Created_By = Users.User_Id
order by BuzzPosts.Updated_On desc
OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY

END