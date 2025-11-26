using System;
using System.Collections.Generic;
using System.Data.Entity.Infrastructure;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DbModels
{
    public partial class Activities : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activities_DELETED deleted = dbContext.Activities_DELETED.Create();
            Type type = typeof(Activities_DELETED);
            deleted = (Activities_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Activities_DELETED.Add(deleted);

        }
    }

    public partial class User_Password_History : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_History_Deleted deleted = dbContext.User_Password_History_Deleted.Create();
            Type type = typeof(User_Password_History_Deleted);
            deleted = (User_Password_History_Deleted)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Password_History_Deleted.Add(deleted);

        }
    }

    public partial class Password_Reset_Link_Audit_Log : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Password_Reset_Link_Audit_Log_Deleted deleted = dbContext.Password_Reset_Link_Audit_Log_Deleted.Create();
            Type type = typeof(Password_Reset_Link_Audit_Log_Deleted);
            deleted = (Password_Reset_Link_Audit_Log_Deleted)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Password_Reset_Link_Audit_Log_Deleted.Add(deleted);

        }
    }
    public partial class Learner_Class_Participation : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Class_Participation_DELETED deleted = dbContext.Learner_Class_Participation_DELETED.Create();
            Type type = typeof(Learner_Class_Participation_DELETED);
            deleted = (Learner_Class_Participation_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Class_Participation_DELETED.Add(deleted);
        }
    }

    public partial class Programs : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Programs_DELETED deleted = dbContext.Programs_DELETED.Create();
            Type type = typeof(Programs_DELETED);
            deleted = (Programs_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Programs_DELETED.Add(deleted);
        }
    }

    public partial class User_Password_Log : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_Log_Deleted deleted = dbContext.User_Password_Log_Deleted.Create();
            Type type = typeof(User_Password_Log_Deleted);
            deleted = (User_Password_Log_Deleted)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Password_Log_Deleted.Add(deleted);
        }
    }
    public partial class User_Product_Permissions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Product_Permissions_DELETED deleted = dbContext.User_Product_Permissions_DELETED.Create();
            Type type = typeof(User_Product_Permissions_DELETED);
            deleted = (User_Product_Permissions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Product_Permissions_DELETED.Add(deleted);
        }
    }
    public partial class Batches : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_DELETED deleted = dbContext.Batches_DELETED.Create();
            Type type = typeof(Batches_DELETED);
            deleted = (Batches_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Batches_DELETED.Add(deleted);
        }
    }
    public partial class Classes : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Classes_DELETED deleted = dbContext.Classes_DELETED.Create();
            Type type = typeof(Classes_DELETED);
            deleted = (Classes_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Classes_DELETED.Add(deleted);
        }
    }

    public partial class Course_User_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Course_User_Mapping_DELETED deleted = dbContext.Course_User_Mapping_DELETED.Create();
            Type type = typeof(Course_User_Mapping_DELETED);
            deleted = (Course_User_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Course_User_Mapping_DELETED.Add(deleted);
        }
    }
    public partial class Batches_Users_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping_DELETED deleted = dbContext.Batches_User_Mapping_DELETED.Create();
            Type type = typeof(Batches_User_Mapping_DELETED);
            deleted = (Batches_User_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Batches_User_Mapping_DELETED.Add(deleted);
        }
    }
    public partial class Client_Email_Settings : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Client_Email_Settings_DELETED deleted = dbContext.Client_Email_Settings_DELETED.Create();
            Type type = typeof(Client_Email_Settings_DELETED);
            deleted = (Client_Email_Settings_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Client_Email_Settings_DELETED.Add(deleted);
        }
    }
    public partial class Lesson_Execution : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Execution_DELETED deleted = dbContext.Lesson_Execution_DELETED.Create();
            Type type = typeof(Lesson_Execution_DELETED);
            deleted = (Lesson_Execution_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lesson_Execution_DELETED.Add(deleted);
        }
    }
    public partial class Courses : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Courses_DELETED deleted = dbContext.Courses_DELETED.Create();
            Type type = typeof(Courses_DELETED);
            deleted = (Courses_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Courses_DELETED.Add(deleted);
        }
    }
    public partial class Lesson_Plans : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Plans_DELETED deleted = dbContext.Lesson_Plans_DELETED.Create();
            Type type = typeof(Lesson_Plans_DELETED);
            deleted = (Lesson_Plans_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lesson_Plans_DELETED.Add(deleted);
        }
    }
    public partial class Lesson_Sharing : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Sharing_DELETED deleted = dbContext.Lesson_Sharing_DELETED.Create();
            Type type = typeof(Lesson_Sharing_DELETED);
            deleted = (Lesson_Sharing_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lesson_Sharing_DELETED.Add(deleted);
        }
    }
    public partial class Lesson_Topics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Topics_DELETED deleted = dbContext.Lesson_Topics_DELETED.Create();
            Type type = typeof(Lesson_Topics_DELETED);
            deleted = (Lesson_Topics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lesson_Topics_DELETED.Add(deleted);
        }
    }
    public partial class Lessons : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lessons_DELETED deleted = dbContext.Lessons_DELETED.Create();
            Type type = typeof(Lessons_DELETED);
            deleted = (Lessons_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lessons_DELETED.Add(deleted);
        }
    }
    public partial class Topic_Objectives : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Objectives_DELETED deleted = dbContext.Topic_Objectives_DELETED.Create();
            Type type = typeof(Topic_Objectives_DELETED);
            deleted = (Topic_Objectives_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Topic_Objectives_DELETED.Add(deleted);
        }
    }

    public partial class Document_Activity_Pages : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Pages_DELETED deleted = dbContext.Document_Activity_Pages_DELETED.Create();
            Type type = typeof(Document_Activity_Pages_DELETED);
            deleted = (Document_Activity_Pages_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Document_Activity_Pages_DELETED.Add(deleted);
        }
    }

    public partial class Learner_Activity_Analytics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Analytics_DELETED deleted = dbContext.Learner_Activity_Analytics_DELETED.Create();
            Type type = typeof(Learner_Activity_Analytics_DELETED);
            deleted = (Learner_Activity_Analytics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Activity_Analytics_DELETED.Add(deleted);
        }
    }

    public partial class Learner_Activity_Completion : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Completion_DELETED deleted = dbContext.Learner_Activity_Completion_DELETED.Create();
            Type type = typeof(Learner_Activity_Completion_DELETED);
            deleted = (Learner_Activity_Completion_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Activity_Completion_DELETED.Add(deleted);
        }
    }

    public partial class Learner_Module_Summary : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Module_Summary_DELETED deleted = dbContext.Learner_Module_Summary_DELETED.Create();
            Type type = typeof(Learner_Module_Summary_DELETED);
            deleted = (Learner_Module_Summary_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Module_Summary_DELETED.Add(deleted);
        }
    }

    public partial class Module_Prerequisites : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Prerequisites_deleted deleted = dbContext.Module_Prerequisites_deleted.Create();
            Type type = typeof(Module_Prerequisites_deleted);
            deleted = (Module_Prerequisites_deleted)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Prerequisites_deleted.Add(deleted);
        }
    }

    public partial class Learning_Context_User_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learning_Context_User_Mapping_DELETED deleted = dbContext.Learning_Context_User_Mapping_DELETED.Create();
            Type type = typeof(Learning_Context_User_Mapping_DELETED);
            deleted = (Learning_Context_User_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learning_Context_User_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class Module_Remedial_Courses : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Remedial_Courses_DELETED deleted = dbContext.Module_Remedial_Courses_DELETED.Create();
            Type type = typeof(Module_Remedial_Courses_DELETED);
            deleted = (Module_Remedial_Courses_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Remedial_Courses_DELETED.Add(deleted);
        }
    }

    public partial class Live_Module_Configuration : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Live_Module_Configuration_DELETED deleted = dbContext.Live_Module_Configuration_DELETED.Create();
            Type type = typeof(Live_Module_Configuration_DELETED);
            deleted = (Live_Module_Configuration_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Live_Module_Configuration_DELETED.Add(deleted);
        }
    }
    public partial class Learner_Skill_Analytics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Skill_Analytics_DELETED deleted = dbContext.Learner_Skill_Analytics_DELETED.Create();
            Type type = typeof(Learner_Skill_Analytics_DELETED);
            deleted = (Learner_Skill_Analytics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Skill_Analytics_DELETED.Add(deleted);
        }
    }

    public partial class Module_Activities_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Activities_Mapping_DELETED deleted = dbContext.Module_Activities_Mapping_DELETED.Create();
            Type type = typeof(Module_Activities_Mapping_DELETED);
            deleted = (Module_Activities_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Activities_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class Module_Audiences : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Audiences_DELETED deleted = dbContext.Module_Audiences_DELETED.Create();
            Type type = typeof(Module_Audiences_DELETED);
            deleted = (Module_Audiences_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Audiences_DELETED.Add(deleted);
        }
    }


    public partial class Organization_Information : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organization_Information_DELETED deleted =
                dbContext.Organization_Information_DELETED.Create();
            Type type = typeof(Organization_Information_DELETED);
            deleted = (Organization_Information_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Organization_Information_DELETED.Add(deleted);
        }
    }

    public partial class Modules : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Modules_DELETED deleted = dbContext.Modules_DELETED.Create();
            Type type = typeof(Modules_DELETED);
            deleted = (Modules_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Modules_DELETED.Add(deleted);
        }
    }

    public partial class Participant_Activity_Engagement_Analytics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Participant_Activity_Engagement_Analytics_DELETED deleted = dbContext.Participant_Activity_Engagement_Analytics_DELETED.Create();
            Type type = typeof(Participant_Activity_Engagement_Analytics_DELETED);
            deleted = (Participant_Activity_Engagement_Analytics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Participant_Activity_Engagement_Analytics_DELETED.Add(deleted);
        }
    }

    public partial class Quiz_Participant_Answers : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers_DELETED deleted = dbContext.Quiz_Participant_Answers_DELETED.Create();
            Type type = typeof(Quiz_Participant_Answers_DELETED);
            deleted = (Quiz_Participant_Answers_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quiz_Participant_Answers_DELETED.Add(deleted);
        }
    }

    public partial class Quiz_Participants : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants_DELETED deleted = dbContext.Quiz_Participants_DELETED.Create();
            Type type = typeof(Quiz_Participants_DELETED);
            deleted = (Quiz_Participants_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quiz_Participants_DELETED.Add(deleted);
        }
    }

    public partial class Question_User_Responses : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_User_Responses_DELETED deleted = dbContext.Question_User_Responses_DELETED.Create();
            Type type = typeof(Question_User_Responses_DELETED);
            deleted = (Question_User_Responses_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Question_User_Responses_DELETED.Add(deleted);
        }
    }

    public partial class Question_Collection : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_Collection_DELETED deleted = dbContext.Question_Collection_DELETED.Create();
            Type type = typeof(Question_Collection_DELETED);
            deleted = (Question_Collection_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Question_Collection_DELETED.Add(deleted);
        }
    }
    public partial class Quiz_Question_Objects : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Question_Objects_DELETED deleted = dbContext.Quiz_Question_Objects_DELETED.Create();
            Type type = typeof(Quiz_Question_Objects_DELETED);
            deleted = (Quiz_Question_Objects_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quiz_Question_Objects_DELETED.Add(deleted);
        }
    }

    public partial class Quizzes : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quizzes_DELETED deleted = dbContext.Quizzes_DELETED.Create();
            Type type = typeof(Quizzes_DELETED);
            deleted = (Quizzes_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quizzes_DELETED.Add(deleted);
        }
    }

    public partial class Skill_Topics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Topics_DELETED deleted = dbContext.Skill_Topics_DELETED.Create();
            Type type = typeof(Skill_Topics_DELETED);
            deleted = (Skill_Topics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Skill_Topics_DELETED.Add(deleted);
        }
    }

    public partial class Skill_Users_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Users_Mapping_DELETED deleted = dbContext.Skill_Users_Mapping_DELETED.Create();
            Type type = typeof(Skill_Users_Mapping_DELETED);
            deleted = (Skill_Users_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Skill_Users_Mapping_DELETED.Add(deleted);
        }
    }
    

    public partial class Skills : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skills_DELETED deleted = dbContext.Skills_DELETED.Create();
            Type type = typeof(Skills_DELETED);
            deleted = (Skills_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Skills_DELETED.Add(deleted);
        }
    }
    

    public partial class User_Meta_Data : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Meta_Data_DELETED deleted = dbContext.User_Meta_Data_DELETED.Create();
            Type type = typeof(User_Meta_Data_DELETED);
            deleted = (User_Meta_Data_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Meta_Data_DELETED.Add(deleted);
        }
    }

    public partial class User_Preference : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Preference_DELETED deleted = dbContext.User_Preference_DELETED.Create();
            Type type = typeof(User_Preference_DELETED);
            deleted = (User_Preference_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Preference_DELETED.Add(deleted);
        }
    }

    public partial class User_Roles : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Roles_DELETED deleted = dbContext.User_Roles_DELETED.Create();
            Type type = typeof(User_Roles_DELETED);
            deleted = (User_Roles_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Roles_DELETED.Add(deleted);
        }
    }

    public partial class User_Sessions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Sessions_DELETED deleted = dbContext.User_Sessions_DELETED.Create();
            Type type = typeof(User_Sessions_DELETED);
            deleted = (User_Sessions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Sessions_DELETED.Add(deleted);
        }
    }

    public partial class Users : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Users_DELETED deleted = dbContext.Users_DELETED.Create();
            Type type = typeof(Users_DELETED);
            deleted = (Users_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Users_DELETED.Add(deleted);
        }
    }

    public partial class Admin_User_Data_Access_Restrictions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Admin_User_Data_Access_Restrictions_DELETED deleted = dbContext.Admin_User_Data_Access_Restrictions_DELETED.Create();
            Type type = typeof(Admin_User_Data_Access_Restrictions_DELETED);
            deleted = (Admin_User_Data_Access_Restrictions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Admin_User_Data_Access_Restrictions_DELETED.Add(deleted);
        }
    }

    public partial class Document_Activity_Details : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Details_DELETED deleted = dbContext.Document_Activity_Details_DELETED.Create();
            Type type = typeof(Document_Activity_Details_DELETED);
            deleted = (Document_Activity_Details_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Document_Activity_Details_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Audience : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Audience_DELETED deleted = dbContext.BuzzPost_Audience_DELETED.Create();
            Type type = typeof(BuzzPost_Audience_DELETED);
            deleted = (BuzzPost_Audience_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Audience_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Comments : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Comments_DELETED deleted = dbContext.BuzzPost_Comments_DELETED.Create();
            Type type = typeof(BuzzPost_Comments_DELETED);
            deleted = (BuzzPost_Comments_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Comments_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Views : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Views_DELETED deleted = dbContext.BuzzPost_Views_DELETED.Create();
            Type type = typeof(BuzzPost_Views_DELETED);
            deleted = (BuzzPost_Views_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Views_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPosts : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPosts_DELETED deleted = dbContext.BuzzPosts_DELETED.Create();
            Type type = typeof(BuzzPosts_DELETED);
            deleted = (BuzzPosts_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPosts_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Attachment_Pages : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachment_Pages_DELETED deleted = dbContext.BuzzPost_Attachment_Pages_DELETED.Create();
            Type type = typeof(BuzzPost_Attachment_Pages_DELETED);
            deleted = (BuzzPost_Attachment_Pages_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Attachment_Pages_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Attachments : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachments_DELETED deleted = dbContext.BuzzPost_Attachments_DELETED.Create();
            Type type = typeof(BuzzPost_Attachments_DELETED);
            deleted = (BuzzPost_Attachments_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Attachments_DELETED.Add(deleted);
        }
    }

    public partial class Notifications : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Notifications_DELETED deleted = dbContext.Notifications_DELETED.Create();
            Type type = typeof(Notifications_DELETED);
            deleted = (Notifications_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Notifications_DELETED.Add(deleted);
        }
    }

    public partial class User_Restricted_Devices : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Restricted_Devices_DELETED deleted = dbContext.User_Restricted_Devices_DELETED.Create();
            Type type = typeof(User_Restricted_Devices_DELETED);
            deleted = (User_Restricted_Devices_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Restricted_Devices_DELETED.Add(deleted);
        }
    }

    public partial class Batches_User_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping_DELETED deleted = dbContext.Batches_User_Mapping_DELETED.Create();
            Type type = typeof(Batches_User_Mapping_DELETED);
            deleted = (Batches_User_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Batches_User_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class Lesson_Inclass_Execution : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Inclass_Execution_DELETED deleted = dbContext.Lesson_Inclass_Execution_DELETED.Create();
            Type type = typeof(Lesson_Inclass_Execution_DELETED);
            deleted = (Lesson_Inclass_Execution_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Lesson_Inclass_Execution_DELETED.Add(deleted);
        }
    }

    public partial class Assignments : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignments_DELETED deleted = dbContext.Assignments_DELETED.Create();
            Type type = typeof(Assignments_DELETED);
            deleted = (Assignments_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Assignments_DELETED.Add(deleted);
        }
    }

    public partial class Assignment_Participants : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Participants_DELETED deleted = dbContext.Assignment_Participants_DELETED.Create();
            Type type = typeof(Assignment_Participants_DELETED);
            deleted = (Assignment_Participants_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Assignment_Participants_DELETED.Add(deleted);
        }
    }

    public partial class File_Attachments : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachments_DELETED deleted = dbContext.File_Attachments_DELETED.Create();
            Type type = typeof(File_Attachments_DELETED);
            deleted = (File_Attachments_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.File_Attachments_DELETED.Add(deleted);
        }
    }

    public partial class File_Attachment_Pages : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachment_Pages_DELETED deleted = dbContext.File_Attachment_Pages_DELETED.Create();
            Type type = typeof(File_Attachment_Pages_DELETED);
            deleted = (File_Attachment_Pages_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.File_Attachment_Pages_DELETED.Add(deleted);
        }
    }

    public partial class Personalisation_Batches : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalisation_Batches_DELETED deleted = dbContext.Personalisation_Batches_DELETED.Create();
            Type type = typeof(Personalisation_Batches_DELETED);
            deleted = (Personalisation_Batches_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Personalisation_Batches_DELETED.Add(deleted);
        }
    }

    public partial class Personalised_Topics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalised_Topics_DELETED deleted = dbContext.Personalised_Topics_DELETED.Create();
            Type type = typeof(Personalised_Topics_DELETED);
            deleted = (Personalised_Topics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Personalised_Topics_DELETED.Add(deleted);
        }
    }

    public partial class Student_Parent_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Student_Parent_Mapping_DELETED deleted = dbContext.Student_Parent_Mapping_DELETED.Create();
            Type type = typeof(Student_Parent_Mapping_DELETED);
            deleted = (Student_Parent_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Student_Parent_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class User_Device_Notification_Register : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Device_Notification_Register_DELETED deleted = dbContext.User_Device_Notification_Register_DELETED.Create();
            Type type = typeof(User_Device_Notification_Register_DELETED);
            deleted = (User_Device_Notification_Register_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Device_Notification_Register_DELETED.Add(deleted);
        }
    }

    public partial class User_Content_Download_Log : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Content_Download_Log_DELETED deleted = dbContext.User_Content_Download_Log_DELETED.Create();
            Type type = typeof(User_Content_Download_Log_DELETED);
            deleted = (User_Content_Download_Log_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Content_Download_Log_DELETED.Add(deleted);
        }
    }

    public partial class BuzzPost_Batches : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Batches_DELETED deleted = dbContext.BuzzPost_Batches_DELETED.Create();
            Type type = typeof(BuzzPost_Batches_DELETED);
            deleted = (BuzzPost_Batches_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.BuzzPost_Batches_DELETED.Add(deleted);
        }
    }

    public partial class FlashCard_Activity_Pages : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Activity_Pages_DELETED deleted = dbContext.FlashCard_Activity_Pages_DELETED.Create();
            Type type = typeof(FlashCard_Activity_Pages_DELETED);
            deleted = (FlashCard_Activity_Pages_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.FlashCard_Activity_Pages_DELETED.Add(deleted);
        }
    }

    public partial class FlashCard_Page_Items : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Page_Items_DELETED deleted = dbContext.FlashCard_Page_Items_DELETED.Create();
            Type type = typeof(FlashCard_Page_Items_DELETED);
            deleted = (FlashCard_Page_Items_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.FlashCard_Page_Items_DELETED.Add(deleted);
        }
    }

    public partial class Topic_Resources : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Resources_DELETED deleted = dbContext.Topic_Resources_DELETED.Create();
            Type type = typeof(Topic_Resources_DELETED);
            deleted = (Topic_Resources_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Topic_Resources_DELETED.Add(deleted);
        }
    }


    public partial class Leaderboard : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard_DELETED deleted = dbContext.Leaderboard_DELETED.Create();
            Type type = typeof(Leaderboard_DELETED);
            deleted = (Leaderboard_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Leaderboard_DELETED.Add(deleted);
        }
    }

    public partial class Activity_View_Log : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activity_View_Log_DELETED deleted = dbContext.Activity_View_Log_DELETED.Create();
            Type type = typeof(Activity_View_Log_DELETED);
            deleted = (Activity_View_Log_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Activity_View_Log_DELETED.Add(deleted);
        }
    }

    public partial class Teams : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Teams_DELETED deleted = dbContext.Teams_DELETED.Create();
            Type type = typeof(Teams_DELETED);
            deleted = (Teams_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Teams_DELETED.Add(deleted);
        }
    }

    public partial class Team_Members : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Team_Members_DELETED deleted = dbContext.Team_Members_DELETED.Create();
            Type type = typeof(Team_Members_DELETED);
            deleted = (Team_Members_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Team_Members_DELETED.Add(deleted);
        }
    }

    //TODO: Can be removed
    public partial class Business_Roles : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Roles_DELETED deleted = dbContext.Business_Roles_DELETED.Create();
            Type type = typeof(Business_Roles_DELETED);
            deleted = (Business_Roles_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Business_Roles_DELETED.Add(deleted);
        }
    }

    //TODO: Can be removed
    public partial class Business_Role_Skills_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_Skills_Mapping_DELETED deleted = dbContext.Business_Role_Skills_Mapping_DELETED.Create();
            Type type = typeof(Business_Role_Skills_Mapping_DELETED);
            deleted = (Business_Role_Skills_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Business_Role_Skills_Mapping_DELETED.Add(deleted);
        }
    }

    //TODO: Can be removed
    public partial class User_Business_Role_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Business_Role_Mapping_DELETED deleted = dbContext.User_Business_Role_Mapping_DELETED.Create();
            Type type = typeof(User_Business_Role_Mapping_DELETED);
            deleted = (User_Business_Role_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Business_Role_Mapping_DELETED.Add(deleted);
        }
    }

    //TODO: Can be removed
    public partial class Business_Role_User_Defined_Field_Associations : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_User_Defined_Field_Associations_DELETED deleted = dbContext.Business_Role_User_Defined_Field_Associations_DELETED.Create();
            Type type = typeof(Business_Role_User_Defined_Field_Associations_DELETED);
            deleted = (Business_Role_User_Defined_Field_Associations_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Business_Role_User_Defined_Field_Associations_DELETED.Add(deleted);
        }
    }

    public partial class User_Defined_Fields_List_Master : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_List_Master_DELETED deleted = dbContext.User_Defined_Fields_List_Master_DELETED.Create();
            Type type = typeof(User_Defined_Fields_List_Master_DELETED);
            deleted = (User_Defined_Fields_List_Master_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Defined_Fields_List_Master_DELETED.Add(deleted);
        }
    }

    public partial class Competency_Levels : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Competency_Levels_DELETED deleted = dbContext.Competency_Levels_DELETED.Create();
            Type type = typeof(Competency_Levels_DELETED);
            deleted = (Competency_Levels_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Competency_Levels_DELETED.Add(deleted);
        }
    }

    public partial class User_Defined_Fields_Skills_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_Skills_Mapping_DELETED deleted = dbContext.User_Defined_Fields_Skills_Mapping_DELETED.Create();
            Type type = typeof(User_Defined_Fields_Skills_Mapping_DELETED);
            deleted = (User_Defined_Fields_Skills_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Defined_Fields_Skills_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class UDFS_Mapping_Field_Value_Associations : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Field_Value_Associations_DELETED deleted = dbContext.UDFS_Mapping_Field_Value_Associations_DELETED.Create();
            Type type = typeof(UDFS_Mapping_Field_Value_Associations_DELETED);
            deleted = (UDFS_Mapping_Field_Value_Associations_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.UDFS_Mapping_Field_Value_Associations_DELETED.Add(deleted);
        }
    }

    public partial class UDFS_Mapping_Skill_Associations : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Skill_Associations_DELETED deleted = dbContext.UDFS_Mapping_Skill_Associations_DELETED.Create();
            Type type = typeof(UDFS_Mapping_Skill_Associations_DELETED);
            deleted = (UDFS_Mapping_Skill_Associations_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.UDFS_Mapping_Skill_Associations_DELETED.Add(deleted);
        }
    }

    public partial class GradeBooks : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBooks_DELETED deleted = dbContext.GradeBooks_DELETED.Create();
            Type type = typeof(GradeBooks_DELETED);
            deleted = (GradeBooks_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.GradeBooks_DELETED.Add(deleted);
        }
    }

    public partial class GradeBook_Batches : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Batches_DELETED deleted = dbContext.GradeBook_Batches_DELETED.Create();
            Type type = typeof(GradeBook_Batches_DELETED);
            deleted = (GradeBook_Batches_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.GradeBook_Batches_DELETED.Add(deleted);
        }
    }

    public partial class GradeBook_Components : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Components_DELETED deleted = dbContext.GradeBook_Components_DELETED.Create();
            Type type = typeof(GradeBook_Components_DELETED);
            deleted = (GradeBook_Components_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.GradeBook_Components_DELETED.Add(deleted);
        }
    }

    public partial class GradeBook_Custom_Component_Definitions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Definitions_DELETED deleted = dbContext.GradeBook_Custom_Component_Definitions_DELETED.Create();
            Type type = typeof(GradeBook_Custom_Component_Definitions_DELETED);
            deleted = (GradeBook_Custom_Component_Definitions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.GradeBook_Custom_Component_Definitions_DELETED.Add(deleted);
        }
    }

    public partial class GradeBook_Custom_Component_Student_Scores : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Student_Scores_DELETED deleted = dbContext.GradeBook_Custom_Component_Student_Scores_DELETED.Create();
            Type type = typeof(GradeBook_Custom_Component_Student_Scores_DELETED);
            deleted = (GradeBook_Custom_Component_Student_Scores_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.GradeBook_Custom_Component_Student_Scores_DELETED.Add(deleted);
        }
    }

    public partial class Feedback_Collection : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Collection_DELETED deleted = dbContext.Feedback_Collection_DELETED.Create();
            Type type = typeof(Feedback_Collection_DELETED);
            deleted = (Feedback_Collection_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Feedback_Collection_DELETED.Add(deleted);
        }
    }

    public partial class Feedback_Sharing : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Sharing_DELETED deleted = dbContext.Feedback_Sharing_DELETED.Create();
            Type type = typeof(Feedback_Sharing_DELETED);
            deleted = (Feedback_Sharing_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Feedback_Sharing_DELETED.Add(deleted);
        }
    }

    public partial class Feedback_Responses : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Responses_DELETED deleted = dbContext.Feedback_Responses_DELETED.Create();
            Type type = typeof(Feedback_Responses_DELETED);
            deleted = (Feedback_Responses_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Feedback_Responses_DELETED.Add(deleted);
        }
    }

    public partial class User_Managers : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Managers_DELETED deleted = dbContext.User_Managers_DELETED.Create();
            Type type = typeof(User_Managers_DELETED);
            deleted = (User_Managers_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Managers_DELETED.Add(deleted);
        }
    }

    public partial class Module_Tags : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tags_DELETED deleted = dbContext.Module_Tags_DELETED.Create();
            Type type = typeof(Module_Tags_DELETED);
            deleted = (Module_Tags_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Tags_DELETED.Add(deleted);
        }
    }

    public partial class Module_User_Defined_Field_Associations : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_User_Defined_Field_Associations_DELETED deleted = dbContext.Module_User_Defined_Field_Associations_DELETED.Create();
            Type type = typeof(Module_User_Defined_Field_Associations_DELETED);
            deleted = (Module_User_Defined_Field_Associations_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_User_Defined_Field_Associations_DELETED.Add(deleted);
        }
    }

    public partial class Learner_Journeys : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Journeys_DELETED deleted = dbContext.Learner_Journeys_DELETED.Create();
            Type type = typeof(Learner_Journeys_DELETED);
            deleted = (Learner_Journeys_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Journeys_DELETED.Add(deleted);
        }
    }

    public partial class Journey_Modules : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Modules_DELETED deleted = dbContext.Journey_Modules_DELETED.Create();
            Type type = typeof(Journey_Modules_DELETED);
            deleted = (Journey_Modules_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Journey_Modules_DELETED.Add(deleted);
        }
    }

    public partial class Journey_User_Module_Sequencing : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_User_Module_Sequencing_DELETED deleted = dbContext.Journey_User_Module_Sequencing_DELETED.Create();
            Type type = typeof(Journey_User_Module_Sequencing_DELETED);
            deleted = (Journey_User_Module_Sequencing_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Journey_User_Module_Sequencing_DELETED.Add(deleted);
        }
    }

    public partial class Journey_Users : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Users_DELETED deleted = dbContext.Journey_Users_DELETED.Create();
            Type type = typeof(Journey_Users_DELETED);
            deleted = (Journey_Users_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Journey_Users_DELETED.Add(deleted);
        }
    }

    public partial class Module_Batches : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batches_DELETED deleted = dbContext.Module_Batches_DELETED.Create();
            Type type = typeof(Module_Batches_DELETED);
            deleted = (Module_Batches_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Batches_DELETED.Add(deleted);
        }
    }
    public partial class Module_Batch_Instructors : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batch_Instructors_DELETED deleted = dbContext.Module_Batch_Instructors_DELETED.Create();
            Type type = typeof(Module_Batch_Instructors_DELETED);
            deleted = (Module_Batch_Instructors_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Batch_Instructors_DELETED.Add(deleted);
        }
    }

    public partial class Module_Tag_Mapping : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tag_Mapping_DELETED deleted = dbContext.Module_Tag_Mapping_DELETED.Create();
            Type type = typeof(Module_Tag_Mapping_DELETED);
            deleted = (Module_Tag_Mapping_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Tag_Mapping_DELETED.Add(deleted);
        }
    }

    public partial class Leaderboard_Log : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard_Log_DELETED deleted = dbContext.Leaderboard_Log_DELETED.Create();
            Type type = typeof(Leaderboard_Log_DELETED);
            deleted = (Leaderboard_Log_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Leaderboard_Log_DELETED.Add(deleted);
        }
    }

    public partial class Quiz_Participant_Answers_Past_Attempts : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers_Past_Attempts_DELETED deleted = dbContext.Quiz_Participant_Answers_Past_Attempts_DELETED.Create();
            Type type = typeof(Quiz_Participant_Answers_Past_Attempts_DELETED);
            deleted = (Quiz_Participant_Answers_Past_Attempts_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quiz_Participant_Answers_Past_Attempts_DELETED.Add(deleted);
        }
    }

    public partial class Quiz_Participants_Past_Attempts : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants_Past_Attempts_DELETED deleted = dbContext.Quiz_Participants_Past_Attempts_DELETED.Create();
            Type type = typeof(Quiz_Participants_Past_Attempts_DELETED);
            deleted = (Quiz_Participants_Past_Attempts_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Quiz_Participants_Past_Attempts_DELETED.Add(deleted);
        }
    }


    public partial class Certificate_Designs : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Certificate_Designs_DELETED deleted = dbContext.Certificate_Designs_DELETED.Create();
            Type type = typeof(Certificate_Designs_DELETED);
            deleted = (Certificate_Designs_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Certificate_Designs_DELETED.Add(deleted);
        }
    }

    public partial class Batch_Sessions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batch_Sessions_DELETED deleted = dbContext.Batch_Sessions_DELETED.Create();
            Type type = typeof(Batch_Sessions_DELETED);
            deleted = (Batch_Sessions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Batch_Sessions_DELETED.Add(deleted);
        }
    }

    public partial class Module_Nomination_Invitees : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Nomination_Invitees_Deleted deleted = dbContext.Module_Nomination_Invitees_Deleted.Create();
            Type type = typeof(Module_Nomination_Invitees_Deleted);
            deleted = (Module_Nomination_Invitees_Deleted)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Nomination_Invitees_Deleted.Add(deleted);
        }
    }

    public partial class Artifacts : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifacts_DELETED deleted = dbContext.Artifacts_DELETED.Create();
            Type type = typeof(Artifacts_DELETED);
            deleted = (Artifacts_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Artifacts_DELETED.Add(deleted);
        }
    }

    public partial class Artifact_Audiences : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifact_Audiences_DELETED deleted = dbContext.Artifact_Audiences_DELETED.Create();
            Type type = typeof(Artifact_Audiences_DELETED);
            deleted = (Artifact_Audiences_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Artifact_Audiences_DELETED.Add(deleted);
        }
    }

    public partial class Learner_Artifact_Analytics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Artifact_Analytics_DELETED deleted = dbContext.Learner_Artifact_Analytics_DELETED.Create();
            Type type = typeof(Learner_Artifact_Analytics_DELETED);
            deleted = (Learner_Artifact_Analytics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Learner_Artifact_Analytics_DELETED.Add(deleted);
        }
    }

    public partial class User_Certificates : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Certificates_DELETED deleted = dbContext.User_Certificates_DELETED.Create();
            Type type = typeof(User_Certificates_DELETED);
            deleted = (User_Certificates_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.User_Certificates_DELETED.Add(deleted);
        }
    }

    public partial class Entity_User_Defined_Field_Associations : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Entity_User_Defined_Field_Associations_DELETED deleted = dbContext.Entity_User_Defined_Field_Associations_DELETED.Create();
            Type type = typeof(Entity_User_Defined_Field_Associations_DELETED);
            deleted = (Entity_User_Defined_Field_Associations_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Entity_User_Defined_Field_Associations_DELETED.Add(deleted);
        }
    }

    public partial class Assignment_Rubrics : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Rubrics_DELETED deleted = dbContext.Assignment_Rubrics_DELETED.Create();
            Type type = typeof(Assignment_Rubrics_DELETED);
            deleted = (Assignment_Rubrics_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Assignment_Rubrics_DELETED.Add(deleted);
        }
    }

    public partial class Module_Attribute_Definitions : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Definitions_DELETED deleted = dbContext.Module_Attribute_Definitions_DELETED.Create();
            Type type = typeof(Module_Attribute_Definitions_DELETED);
            deleted = (Module_Attribute_Definitions_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Attribute_Definitions_DELETED.Add(deleted);
        }
    }

    public partial class Module_Attribute_Values : IDbEntity
    {
        public void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Values_DELETED deleted = dbContext.Module_Attribute_Values_DELETED.Create();
            Type type = typeof(Module_Attribute_Values_DELETED);
            deleted = (Module_Attribute_Values_DELETED)AppHelpers.populateValues(deleted, type, inputValues);
            dbContext.Module_Attribute_Values_DELETED.Add(deleted);
        }
    }
}