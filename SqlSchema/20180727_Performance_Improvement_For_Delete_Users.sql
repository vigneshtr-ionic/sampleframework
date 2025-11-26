CREATE PROCEDURE DeleteUsers
	@userIds NVARCHAR(max),
	@isK12 INT
AS

BEGIN


DECLARE @adminUserId INT
DECLARE @tblUserIds TABLE (UserId INT)
INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')
SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))


UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)
UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)
UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)

		IF @isK12 = 1
		BEGIN
				-- check if user has created courses and transfer ownership
				UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)

				-- check if user has created batches and transfer ownership
				UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)

				UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)

				UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)

				DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);
		END
		ELSE
		BEGIN
				UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)

				DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
                DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));
                DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));
                DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));
                DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);
                DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);
		END

		UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)
		UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)

		DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Document_Activity_Details WHERE Created_By IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));
        DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));
        DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);
        DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

END

GO


