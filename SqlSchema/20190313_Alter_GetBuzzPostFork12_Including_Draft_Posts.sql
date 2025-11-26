ALTER PROCEDURE [dbo].[GetBuzzPostsForK12]
	@programId INT,
	@userId INT,
	@courseId INT,
	@latestBuzzId INT
AS
BEGIN

with cteCourseIds
as
(
	select Courses.Course_Id from Courses
	where Program_Id = @programId and @courseId is null
	union 
	select @courseId 
	union
	select Course_Id from Course_User_Mapping where User_Id = @userId and (@programId is null or @programId = 0) and @courseId is null
	union
	select Course_Id from Batches_User_Mapping where User_Id = @userId and (@programId is null or @programId = 0) and @courseId is null
)
select 
buzzPostId,
buzzPostContent,
buzzPostContextId,
buzzPostShareType,
buzzPostContextType,
buzzPostType,
buzzPostMetaData,
createdOn,
updatedOn,
createdBy,
status,
viewCount,
audioReplyCount,
videoReplyCount,
textReplyCount,
HasCurrentUserAssigned,
contextName,
batchName,
Attachments as attachmentsJson,
cast(isUnRead as bit) as isUnRead,
(First_Name + ' ' + Last_Name) as authorName,
Profile_Pic as authorProfileImage 
from
(
		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id in
							(
								select Course_Id from cteCourseIds where Course_Id is not null
							)
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where Batches.Course_Id in 
							(
								select Course_Id from cteCourseIds  where Course_Id is not null
							) and User_Id = @userId 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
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

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id = @programId  and @courseId is null and BuzzPost_Share_Type =1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id = BuzzPosts.Buzz_Context_Id
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where User_Id = @userId and Batches.Course_Id = BuzzPosts.Buzz_Context_Id
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		(select Course_Name from Courses where Course_Id = BuzzPosts.Buzz_Context_Id) as contextName,
		null as batchName,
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
		) as Attachments,
		(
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

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id in
		(
			select Course_Id from cteCourseIds where Course_Id is not null
		) and BuzzPost_Share_Type = 3 and Buzz_Context_Type != 3 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from BuzzPost_Batches 
							inner join Batches_User_Mapping on BuzzPost_Batches.Batch_Id = Batches_User_Mapping.Batch_Id and Batches_User_Mapping.User_Id = @userId
							where BuzzPost_Batches.BuzzPost_Id = BuzzPosts.BuzzPost_Id and BuzzPost_Batches.Course_Id = BuzzPosts.Buzz_Context_Id 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		(select Course_Name from Courses where Course_Id = BuzzPosts.Buzz_Context_Id) as contextName,
		(
			select Batch_Name from Batches where Batch_Id in
			(
				(
					select top 1 BuzzPost_Batches.Batch_Id from BuzzPost_Batches 
					inner join Batches_User_Mapping on BuzzPost_Batches.Batch_Id = Batches_User_Mapping.Batch_Id and Batches_User_Mapping.User_Id = @userId
					where BuzzPost_Batches.BuzzPost_Id = BuzzPosts.BuzzPost_Id and BuzzPost_Batches.Course_Id = BuzzPosts.Buzz_Context_Id 
				)
			)
		) as batchName,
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
		) as Attachments,
		(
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

		) as isUnRead
		from BuzzPosts
		where 
		BuzzPosts.Buzz_Context_Id in
		(
			select Course_Id from cteCourseIds where Course_Id is not null
		) and BuzzPost_Share_Type = 3 and Buzz_Context_Type = 3 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union 

		select 
		BuzzPosts.BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		BuzzPosts.Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		1 as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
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

		) as isUnRead
		from BuzzPosts inner join
		BuzzPost_Audience on BuzzPosts.BuzzPost_Id = BuzzPost_Audience.BuzzPost_Id
		where User_Id = @userId and @courseId is null and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0)

		union

		select 
		BuzzPost_Id as buzzPostId,
		BuzzPost_Content as buzzPostContent,
		Buzz_Context_Id as buzzPostContextId,
		BuzzPost_Share_Type as buzzPostShareType,
		Buzz_Context_Type as buzzPostContextType,
		BuzzPost_Type as buzzPostType,
		BuzzPost_MetaData as buzzPostMetaData,
		Created_On createdOn,
		Updated_On as updatedOn,
		Created_By as createdBy,
		Status as status,
		View_Count as viewCount,
		Audio_Reply_Count as audioReplyCount,
		Video_Reply_Count as videoReplyCount,
		Text_Reply_Count as textReplyCount,
		case when exists(
							select User_Id from Course_User_Mapping 
							where User_Id = @userId and Course_Id in
							(
								select Course_Id from cteCourseIds where Course_Id is not null
							)
						) then 1
			 when exists(
							select User_Id from Batches 
							inner join Batches_User_Mapping on Batches.Batch_Id = Batches_User_Mapping.Batch_Id
							where Batches.Course_Id in 
							(
								select Course_Id from cteCourseIds  where Course_Id is not null
							) and User_Id = @userId 
						) then 1
			 else 0
		end as HasCurrentUserAssigned,
		null as contextName,
		null as batchName,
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
		) as Attachments,
		(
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

		) as isUnRead
		from BuzzPosts
		where 
		(@programId is null or @programId = 0) and @courseId is null and BuzzPost_Share_Type = 1 and BuzzPosts.BuzzPost_Id > ISNULL(@latestBuzzId,0) and
		BuzzPosts.Buzz_Context_Id in
		(
			select Programs.Program_Id from Course_User_Mapping
			inner join Courses on Course_User_Mapping.Course_Id = Courses.Course_Id
			inner join Programs on Courses.Program_Id = Programs.Program_Id
			where User_Id = @userId

			union

			select Programs.Program_Id from Batches_User_Mapping
			inner join Courses on Batches_User_Mapping.Course_Id = Courses.Course_Id
			inner join Programs on Courses.Program_Id = Programs.Program_Id
			where User_Id = @userId
		)
)a 
inner join Users on a.createdBy = Users.User_Id
where ((HasCurrentUserAssigned = 1 and Status != 1) OR a.createdBy = @userId)
order by createdOn desc

END