using System;
using System.Data.Entity.Infrastructure;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DbModels
{
    public partial class Activities : ISecondaryDbEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activities record = dbContext.Activities.Create();
            Type type = typeof(Activities);
            record = (Activities)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Activities.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activities record = dbContext.Activities.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Activities), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activities record = dbContext.Activities.Find(id);
            dbContext.Activities.Remove(record);
        }
    }

    public partial class User_Password_History : ISecondaryDbEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_History record = dbContext.User_Password_History.Create();
            Type type = typeof(User_Password_History);
            record = (User_Password_History)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Password_History.Add(record);

        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_History record = dbContext.User_Password_History.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Password_History), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_History record = dbContext.User_Password_History.Find(id);
            dbContext.User_Password_History.Remove(record);
        }
    }

    public partial class Password_Reset_Link_Audit_Log : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Password_Reset_Link_Audit_Log record = dbContext.Password_Reset_Link_Audit_Log.Create();
            Type type = typeof(Password_Reset_Link_Audit_Log);
            record = (Password_Reset_Link_Audit_Log)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Password_Reset_Link_Audit_Log.Add(record);

        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Password_Reset_Link_Audit_Log record = dbContext.Password_Reset_Link_Audit_Log.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Password_Reset_Link_Audit_Log), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Password_Reset_Link_Audit_Log record = dbContext.Password_Reset_Link_Audit_Log.Find(id);
            dbContext.Password_Reset_Link_Audit_Log.Remove(record);
        }
    }
    public partial class Learner_Class_Participation : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Class_Participation record = dbContext.Learner_Class_Participation.Create();
            Type type = typeof(Learner_Class_Participation);
            record = (Learner_Class_Participation)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Class_Participation.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Class_Participation record = dbContext.Learner_Class_Participation.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Class_Participation), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Class_Participation record = dbContext.Learner_Class_Participation.Find(id);
            dbContext.Learner_Class_Participation.Remove(record);
        }
    }

    public partial class Programs : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Programs record = dbContext.Programs.Create();
            Type type = typeof(Programs);
            record = (Programs)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Programs.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Programs record = dbContext.Programs.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Programs), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Programs record = dbContext.Programs.Find(id);
            dbContext.Programs.Remove(record);
        }
    }

    public partial class User_Password_Log : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_Log record = dbContext.User_Password_Log.Create();
            Type type = typeof(User_Password_Log);
            record = (User_Password_Log)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Password_Log.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_Log record = dbContext.User_Password_Log.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Password_Log), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Password_Log record = dbContext.User_Password_Log.Find(id);
            dbContext.User_Password_Log.Remove(record);
        }
    }
    public partial class User_Product_Permissions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Product_Permissions record = dbContext.User_Product_Permissions.Create();
            Type type = typeof(User_Product_Permissions);
            record = (User_Product_Permissions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Product_Permissions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Product_Permissions record = dbContext.User_Product_Permissions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Product_Permissions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Product_Permissions record = dbContext.User_Product_Permissions.Find(id);
            dbContext.User_Product_Permissions.Remove(record);
        }
    }
    public partial class Batches : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches record = dbContext.Batches.Create();
            Type type = typeof(Batches);
            record = (Batches)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Batches.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches record = dbContext.Batches.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Batches), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches record = dbContext.Batches.Find(id);
            dbContext.Batches.Remove(record);
        }
    }
    public partial class Classes : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Classes record = dbContext.Classes.Create();
            Type type = typeof(Classes);
            record = (Classes)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Classes.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Classes record = dbContext.Classes.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Classes), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Classes record = dbContext.Classes.Find(id);
            dbContext.Classes.Remove(record);
        }
    }

    public partial class Course_User_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Course_User_Mapping record = dbContext.Course_User_Mapping.Create();
            Type type = typeof(Course_User_Mapping);
            record = (Course_User_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Course_User_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Course_User_Mapping record = dbContext.Course_User_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Course_User_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Course_User_Mapping record = dbContext.Course_User_Mapping.Find(id);
            dbContext.Course_User_Mapping.Remove(record);
        }
    }
    public partial class Batches_Users_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Create();
            Type type = typeof(Batches_User_Mapping);
            record = (Batches_User_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Batches_User_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Batches_User_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Find(id);
            dbContext.Batches_User_Mapping.Remove(record);
        }
    }
    public partial class Client_Email_Settings : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Client_Email_Settings record = dbContext.Client_Email_Settings.Create();
            Type type = typeof(Client_Email_Settings);
            record = (Client_Email_Settings)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Client_Email_Settings.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Client_Email_Settings record = dbContext.Client_Email_Settings.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Client_Email_Settings), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Client_Email_Settings record = dbContext.Client_Email_Settings.Find(id);
            dbContext.Client_Email_Settings.Remove(record);
        }
    }
    public partial class Lesson_Execution : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Execution record = dbContext.Lesson_Execution.Create();
            Type type = typeof(Lesson_Execution);
            record = (Lesson_Execution)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lesson_Execution.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Execution record = dbContext.Lesson_Execution.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lesson_Execution), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Execution record = dbContext.Lesson_Execution.Find(id);
            dbContext.Lesson_Execution.Remove(record);
        }
    }
    public partial class Courses : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Courses record = dbContext.Courses.Create();
            Type type = typeof(Courses);
            record = (Courses)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Courses.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Courses record = dbContext.Courses.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Courses), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Courses record = dbContext.Courses.Find(id);
            dbContext.Courses.Remove(record);
        }
    }
    public partial class Lesson_Plans : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Plans record = dbContext.Lesson_Plans.Create();
            Type type = typeof(Lesson_Plans);
            record = (Lesson_Plans)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lesson_Plans.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Plans record = dbContext.Lesson_Plans.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lesson_Plans), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Plans record = dbContext.Lesson_Plans.Find(id);
            dbContext.Lesson_Plans.Remove(record);
        }
    }
    public partial class Lesson_Sharing : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Sharing record = dbContext.Lesson_Sharing.Create();
            Type type = typeof(Lesson_Sharing);
            record = (Lesson_Sharing)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lesson_Sharing.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Sharing record = dbContext.Lesson_Sharing.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lesson_Sharing), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Sharing record = dbContext.Lesson_Sharing.Find(id);
            dbContext.Lesson_Sharing.Add(record);
        }
    }
    public partial class Lesson_Topics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Topics record = dbContext.Lesson_Topics.Create();
            Type type = typeof(Lesson_Topics);
            record = (Lesson_Topics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lesson_Topics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Topics record = dbContext.Lesson_Topics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lesson_Topics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Topics record = dbContext.Lesson_Topics.Find(id);
            dbContext.Lesson_Topics.Add(record);
        }
    }
    public partial class Lessons : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lessons record = dbContext.Lessons.Create();
            Type type = typeof(Lessons);
            record = (Lessons)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lessons.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lessons record = dbContext.Lessons.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lessons), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lessons record = dbContext.Lessons.Find(id);
            dbContext.Lessons.Remove(record);
        }
    }
    public partial class Topic_Objectives : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Objectives record = dbContext.Topic_Objectives.Create();
            Type type = typeof(Topic_Objectives);
            record = (Topic_Objectives)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Topic_Objectives.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Objectives record = dbContext.Topic_Objectives.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Topic_Objectives), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Objectives record = dbContext.Topic_Objectives.Find(id);
            dbContext.Topic_Objectives.Remove(record);
        }
    }

    public partial class Document_Activity_Pages : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Pages record = dbContext.Document_Activity_Pages.Create();
            Type type = typeof(Document_Activity_Pages);
            record = (Document_Activity_Pages)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Document_Activity_Pages.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Pages record = dbContext.Document_Activity_Pages.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Document_Activity_Pages), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Pages record = dbContext.Document_Activity_Pages.Find(id);
            dbContext.Document_Activity_Pages.Remove(record);
        }
    }


    public partial class Learner_Activity_Analytics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Analytics record = dbContext.Learner_Activity_Analytics.Create();
            Type type = typeof(Learner_Activity_Analytics);
            record = (Learner_Activity_Analytics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Activity_Analytics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Analytics record = dbContext.Learner_Activity_Analytics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Activity_Analytics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Analytics record = dbContext.Learner_Activity_Analytics.Find(id);
            dbContext.Learner_Activity_Analytics.Remove(record);
        }
    }

    public partial class Learner_Activity_Completion : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Completion record = dbContext.Learner_Activity_Completion.Create();
            Type type = typeof(Learner_Activity_Completion);
            record = (Learner_Activity_Completion)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Activity_Completion.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Completion record = dbContext.Learner_Activity_Completion.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Activity_Completion), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Activity_Completion record = dbContext.Learner_Activity_Completion.Find(id);
            dbContext.Learner_Activity_Completion.Remove(record);
        }
    }

    public partial class Learner_Module_Summary : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Module_Summary record = dbContext.Learner_Module_Summary.Create();
            Type type = typeof(Learner_Module_Summary);
            record = (Learner_Module_Summary)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Module_Summary.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Module_Summary record = dbContext.Learner_Module_Summary.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Module_Summary), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Module_Summary record = dbContext.Learner_Module_Summary.Find(id);
            dbContext.Learner_Module_Summary.Remove(record);
        }

    }

    public partial class Module_Prerequisites : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Prerequisites record = dbContext.Module_Prerequisites.Create();
            Type type = typeof(Module_Prerequisites);
            record = (Module_Prerequisites)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Prerequisites.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Prerequisites record = dbContext.Module_Prerequisites.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Prerequisites), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Prerequisites record = dbContext.Module_Prerequisites.Find(id);
            dbContext.Module_Prerequisites.Remove(record);
        }
    }

    public partial class Learning_Context_User_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learning_Context_User_Mapping record = dbContext.Learning_Context_User_Mapping.Create();
            Type type = typeof(Learning_Context_User_Mapping);
            record = (Learning_Context_User_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learning_Context_User_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learning_Context_User_Mapping record = dbContext.Learning_Context_User_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learning_Context_User_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learning_Context_User_Mapping record = dbContext.Learning_Context_User_Mapping.Find(id);
            dbContext.Learning_Context_User_Mapping.Remove(record);
        }
    }

    public partial class Module_Remedial_Courses : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Remedial_Courses record = dbContext.Module_Remedial_Courses.Create();
            Type type = typeof(Module_Remedial_Courses);
            record = (Module_Remedial_Courses)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Remedial_Courses.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Remedial_Courses record = dbContext.Module_Remedial_Courses.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Remedial_Courses), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Remedial_Courses record = dbContext.Module_Remedial_Courses.Find(id);
            dbContext.Module_Remedial_Courses.Remove(record);
        }
    }

    public partial class Live_Module_Configuration : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Live_Module_Configuration record = dbContext.Live_Module_Configuration.Create();
            Type type = typeof(Live_Module_Configuration);
            record = (Live_Module_Configuration)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Live_Module_Configuration.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Live_Module_Configuration record = dbContext.Live_Module_Configuration.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Live_Module_Configuration), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Live_Module_Configuration record = dbContext.Live_Module_Configuration.Find(id);
            dbContext.Live_Module_Configuration.Remove(record);
        }
    }
    public partial class Learner_Skill_Analytics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Skill_Analytics record = dbContext.Learner_Skill_Analytics.Create();
            Type type = typeof(Learner_Skill_Analytics);
            record = (Learner_Skill_Analytics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Skill_Analytics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Skill_Analytics record = dbContext.Learner_Skill_Analytics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Skill_Analytics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Skill_Analytics record = dbContext.Learner_Skill_Analytics.Find(id);
            dbContext.Learner_Skill_Analytics.Remove(record);
        }
    }

    public partial class Module_Activities_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Activities_Mapping record = dbContext.Module_Activities_Mapping.Create();
            Type type = typeof(Module_Activities_Mapping);
            record = (Module_Activities_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Activities_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Activities_Mapping record = dbContext.Module_Activities_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Activities_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Activities_Mapping record = dbContext.Module_Activities_Mapping.Find(id);
            dbContext.Module_Activities_Mapping.Remove(record);
        }
    }

    public partial class Module_Audiences : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Audiences record = dbContext.Module_Audiences.Create();
            Type type = typeof(Module_Audiences);
            record = (Module_Audiences)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Audiences.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Audiences record = dbContext.Module_Audiences.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Audiences), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Audiences record = dbContext.Module_Audiences.Find(id);
            dbContext.Module_Audiences.Add(record);
        }
    }

    public partial class Organisation_Meta_Data_Definitions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organisation_Meta_Data_Definitions record =
                dbContext.Organisation_Meta_Data_Definitions.Create();
            Type type = typeof(Organisation_Meta_Data_Definitions);
            record = (Organisation_Meta_Data_Definitions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Organisation_Meta_Data_Definitions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organisation_Meta_Data_Definitions record = dbContext.Organisation_Meta_Data_Definitions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Organisation_Meta_Data_Definitions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organisation_Meta_Data_Definitions record = dbContext.Organisation_Meta_Data_Definitions.Find(id);
            dbContext.Organisation_Meta_Data_Definitions.Remove(record);
        }
    }

    public partial class Organization_Information : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organization_Information record =
                dbContext.Organization_Information.Create();
            Type type = typeof(Organization_Information);
            record = (Organization_Information)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Organization_Information.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organization_Information record = dbContext.Organization_Information.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Organization_Information), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Organization_Information record = dbContext.Organization_Information.Find(id);
            dbContext.Organization_Information.Remove(record);
        }
    }

    public partial class Modules : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Modules record = dbContext.Modules.Create();
            Type type = typeof(Modules);
            record = (Modules)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Modules.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Modules record = dbContext.Modules.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Modules), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Modules record = dbContext.Modules.Find(id);
            dbContext.Modules.Remove(record);
        }
    }

    public partial class Participant_Activity_Engagement_Analytics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Participant_Activity_Engagement_Analytics record = dbContext.Participant_Activity_Engagement_Analytics.Create();
            Type type = typeof(Participant_Activity_Engagement_Analytics);
            record = (Participant_Activity_Engagement_Analytics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Participant_Activity_Engagement_Analytics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Participant_Activity_Engagement_Analytics record = dbContext.Participant_Activity_Engagement_Analytics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Participant_Activity_Engagement_Analytics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Participant_Activity_Engagement_Analytics record = dbContext.Participant_Activity_Engagement_Analytics.Find(id);
            dbContext.Participant_Activity_Engagement_Analytics.Remove(record);
        }
    }

    public partial class Quiz_Participant_Answers : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers record = dbContext.Quiz_Participant_Answers.Create();
            Type type = typeof(Quiz_Participant_Answers);
            record = (Quiz_Participant_Answers)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quiz_Participant_Answers.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers record = dbContext.Quiz_Participant_Answers.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quiz_Participant_Answers), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers record = dbContext.Quiz_Participant_Answers.Find(id);
            dbContext.Quiz_Participant_Answers.Add(record);
        }
    }

    public partial class Quiz_Participants : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants record = dbContext.Quiz_Participants.Create();
            Type type = typeof(Quiz_Participants);
            record = (Quiz_Participants)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quiz_Participants.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants record = dbContext.Quiz_Participants.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quiz_Participants), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants record = dbContext.Quiz_Participants.Find(id);
            dbContext.Quiz_Participants.Remove(record);
        }
    }

    public partial class Question_User_Responses : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_User_Responses record = dbContext.Question_User_Responses.Create();
            Type type = typeof(Question_User_Responses);
            record = (Question_User_Responses)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Question_User_Responses.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_User_Responses record = dbContext.Question_User_Responses.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Question_User_Responses), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_User_Responses record = dbContext.Question_User_Responses.Find(id);
            dbContext.Question_User_Responses.Remove(record);
        }
    }

    public partial class Question_Collection : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_Collection record = dbContext.Question_Collection.Create();
            Type type = typeof(Question_Collection);
            record = (Question_Collection)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Question_Collection.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_Collection record = dbContext.Question_Collection.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Question_Collection), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Question_Collection record = dbContext.Question_Collection.Find(id);
            dbContext.Question_Collection.Remove(record);
        }
    }
    public partial class Quiz_Question_Objects : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Question_Objects record = dbContext.Quiz_Question_Objects.Create();
            Type type = typeof(Quiz_Question_Objects);
            record = (Quiz_Question_Objects)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quiz_Question_Objects.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Question_Objects record = dbContext.Quiz_Question_Objects.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quiz_Question_Objects), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Question_Objects record = dbContext.Quiz_Question_Objects.Find(id);
            dbContext.Quiz_Question_Objects.Remove(record);
        }
    }

    public partial class Quizzes : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quizzes record = dbContext.Quizzes.Create();
            Type type = typeof(Quizzes);
            record = (Quizzes)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quizzes.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quizzes record = dbContext.Quizzes.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quizzes), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quizzes record = dbContext.Quizzes.Find(id);
            dbContext.Quizzes.Add(record);
        }
    }

    public partial class Skill_Topics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Topics record = dbContext.Skill_Topics.Create();
            Type type = typeof(Skill_Topics);
            record = (Skill_Topics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Skill_Topics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Topics record = dbContext.Skill_Topics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Skill_Topics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Topics record = dbContext.Skill_Topics.Find(id);
            dbContext.Skill_Topics.Remove(record);
        }
    }

    public partial class User_Meta_Data : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Meta_Data record = dbContext.User_Meta_Data.Create();
            Type type = typeof(User_Meta_Data);
            record = (User_Meta_Data)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Meta_Data.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Meta_Data record = dbContext.User_Meta_Data.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Meta_Data), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Meta_Data record = dbContext.User_Meta_Data.Find(id);
            dbContext.User_Meta_Data.Remove(record);
        }
    }

    public partial class User_Preference : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Preference record = dbContext.User_Preference.Create();
            Type type = typeof(User_Preference);
            record = (User_Preference)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Preference.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Preference record = dbContext.User_Preference.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Preference), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Preference record = dbContext.User_Preference.Find(id);
            dbContext.User_Preference.Add(record);
        }
    }

    public partial class User_Roles : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Roles record = dbContext.User_Roles.Create();
            Type type = typeof(User_Roles);
            record = (User_Roles)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Roles.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Roles record = dbContext.User_Roles.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Roles), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Roles record = dbContext.User_Roles.Find(id);
            dbContext.User_Roles.Remove(record);
        }
    }

    public partial class User_Sessions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Sessions record = dbContext.User_Sessions.Create();
            Type type = typeof(User_Sessions);
            record = (User_Sessions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Sessions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Sessions record = dbContext.User_Sessions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Sessions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Sessions record = dbContext.User_Sessions.Find(id);
            dbContext.User_Sessions.Remove(record);
        }
    }

    public partial class Users : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Users record = dbContext.Users.Create();
            Type type = typeof(Users);
            record = (Users)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Users.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Users record = dbContext.Users.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Users), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Users record = dbContext.Users.Find(id);
            dbContext.Users.Remove(record);
        }
    }

    public partial class Admin_User_Data_Access_Restrictions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Admin_User_Data_Access_Restrictions record = dbContext.Admin_User_Data_Access_Restrictions.Create();
            Type type = typeof(Admin_User_Data_Access_Restrictions);
            record = (Admin_User_Data_Access_Restrictions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Admin_User_Data_Access_Restrictions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Admin_User_Data_Access_Restrictions record = dbContext.Admin_User_Data_Access_Restrictions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Admin_User_Data_Access_Restrictions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Admin_User_Data_Access_Restrictions record = dbContext.Admin_User_Data_Access_Restrictions.Find(id);
            dbContext.Admin_User_Data_Access_Restrictions.Add(record);
        }
    }

    public partial class Document_Activity_Details : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Details record = dbContext.Document_Activity_Details.Create();
            Type type = typeof(Document_Activity_Details);
            record = (Document_Activity_Details)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Document_Activity_Details.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Details record = dbContext.Document_Activity_Details.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Document_Activity_Details), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Document_Activity_Details record = dbContext.Document_Activity_Details.Find(id);
            dbContext.Document_Activity_Details.Remove(record);
        }
    }

    public partial class BuzzPost_Audience : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Audience record = dbContext.BuzzPost_Audience.Create();
            Type type = typeof(BuzzPost_Audience);
            record = (BuzzPost_Audience)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Audience.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Audience record = dbContext.BuzzPost_Audience.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Audience), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Audience record = dbContext.BuzzPost_Audience.Find(id);
            dbContext.BuzzPost_Audience.Remove(record);
        }
    }

    public partial class BuzzPost_Comments : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Comments record = dbContext.BuzzPost_Comments.Create();
            Type type = typeof(BuzzPost_Comments);
            record = (BuzzPost_Comments)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Comments.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Comments record = dbContext.BuzzPost_Comments.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Comments), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Comments record = dbContext.BuzzPost_Comments.Find(id);
            dbContext.BuzzPost_Comments.Remove(record);
        }
    }

    public partial class BuzzPost_Views : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Views record = dbContext.BuzzPost_Views.Create();
            Type type = typeof(BuzzPost_Views);
            record = (BuzzPost_Views)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Views.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Views record = dbContext.BuzzPost_Views.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Views), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Views record = dbContext.BuzzPost_Views.Find(id);
            dbContext.BuzzPost_Views.Add(record);
        }
    }

    public partial class BuzzPosts : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPosts record = dbContext.BuzzPosts.Create();
            Type type = typeof(BuzzPosts);
            record = (BuzzPosts)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPosts.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPosts record = dbContext.BuzzPosts.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPosts), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPosts record = dbContext.BuzzPosts.Find(id);
            dbContext.BuzzPosts.Add(record);
        }
    }

    public partial class BuzzPost_Attachment_Pages : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachment_Pages record = dbContext.BuzzPost_Attachment_Pages.Create();
            Type type = typeof(BuzzPost_Attachment_Pages);
            record = (BuzzPost_Attachment_Pages)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Attachment_Pages.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachment_Pages record = dbContext.BuzzPost_Attachment_Pages.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Attachment_Pages), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachment_Pages record = dbContext.BuzzPost_Attachment_Pages.Find(id);
            dbContext.BuzzPost_Attachment_Pages.Add(record);
        }
    }

    public partial class BuzzPost_Attachments : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachments record = dbContext.BuzzPost_Attachments.Create();
            Type type = typeof(BuzzPost_Attachments);
            record = (BuzzPost_Attachments)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Attachments.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachments record = dbContext.BuzzPost_Attachments.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Attachments), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Attachments record = dbContext.BuzzPost_Attachments.Find(id);
            dbContext.BuzzPost_Attachments.Add(record);
        }
    }

    public partial class Notifications : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Notifications record = dbContext.Notifications.Create();
            Type type = typeof(Notifications);
            record = (Notifications)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Notifications.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Notifications record = dbContext.Notifications.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Notifications), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Notifications record = dbContext.Notifications.Find(id);
            dbContext.Notifications.Add(record);
        }
    }

    public partial class User_Restricted_Devices : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Restricted_Devices record = dbContext.User_Restricted_Devices.Create();
            Type type = typeof(User_Restricted_Devices);
            record = (User_Restricted_Devices)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Restricted_Devices.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Restricted_Devices record = dbContext.User_Restricted_Devices.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Restricted_Devices), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Restricted_Devices record = dbContext.User_Restricted_Devices.Find(id);
            dbContext.User_Restricted_Devices.Remove(record);
        }
    }

    public partial class Batches_User_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Create();
            Type type = typeof(Batches_User_Mapping);
            record = (Batches_User_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Batches_User_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Batches_User_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batches_User_Mapping record = dbContext.Batches_User_Mapping.Find(id);
            dbContext.Batches_User_Mapping.Remove(record);
        }
    }

    public partial class Lesson_Inclass_Execution : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Inclass_Execution record = dbContext.Lesson_Inclass_Execution.Create();
            Type type = typeof(Lesson_Inclass_Execution);
            record = (Lesson_Inclass_Execution)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Lesson_Inclass_Execution.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Inclass_Execution record = dbContext.Lesson_Inclass_Execution.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Lesson_Inclass_Execution), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Lesson_Inclass_Execution record = dbContext.Lesson_Inclass_Execution.Find(id);
            dbContext.Lesson_Inclass_Execution.Remove(record);
        }
    }

    public partial class Assignments : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignments record = dbContext.Assignments.Create();
            Type type = typeof(Assignments);
            record = (Assignments)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Assignments.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignments record = dbContext.Assignments.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Assignments), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignments record = dbContext.Assignments.Find(id);
            dbContext.Assignments.Remove(record);
        }
    }

    public partial class Assignment_Participants : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Participants record = dbContext.Assignment_Participants.Create();
            Type type = typeof(Assignment_Participants);
            record = (Assignment_Participants)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Assignment_Participants.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Participants record = dbContext.Assignment_Participants.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Assignment_Participants), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Participants record = dbContext.Assignment_Participants.Find(id);
            dbContext.Assignment_Participants.Remove(record);
        }
    }

    public partial class File_Attachments : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachments record = dbContext.File_Attachments.Create();
            Type type = typeof(File_Attachments);
            record = (File_Attachments)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.File_Attachments.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachments record = dbContext.File_Attachments.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(File_Attachments), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachments record = dbContext.File_Attachments.Find(id);
            dbContext.File_Attachments.Remove(record);
        }
    }

    public partial class File_Attachment_Pages : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachment_Pages record = dbContext.File_Attachment_Pages.Create();
            Type type = typeof(File_Attachment_Pages);
            record = (File_Attachment_Pages)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.File_Attachment_Pages.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachment_Pages record = dbContext.File_Attachment_Pages.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(File_Attachment_Pages), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            File_Attachment_Pages record = dbContext.File_Attachment_Pages.Find(id);
            dbContext.File_Attachment_Pages.Remove(record);
        }
    }

    public partial class Personalisation_Batches : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalisation_Batches record = dbContext.Personalisation_Batches.Create();
            Type type = typeof(Personalisation_Batches);
            record = (Personalisation_Batches)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Personalisation_Batches.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalisation_Batches record = dbContext.Personalisation_Batches.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Personalisation_Batches), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalisation_Batches record = dbContext.Personalisation_Batches.Find(id);
            dbContext.Personalisation_Batches.Remove(record);
        }
    }

    public partial class Personalised_Topics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalised_Topics record = dbContext.Personalised_Topics.Create();
            Type type = typeof(Personalised_Topics);
            record = (Personalised_Topics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Personalised_Topics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalised_Topics record = dbContext.Personalised_Topics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Personalised_Topics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Personalised_Topics record = dbContext.Personalised_Topics.Find(id);
            dbContext.Personalised_Topics.Remove(record);
        }
    }

    public partial class Student_Parent_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Student_Parent_Mapping record = dbContext.Student_Parent_Mapping.Create();
            Type type = typeof(Student_Parent_Mapping);
            record = (Student_Parent_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Student_Parent_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Student_Parent_Mapping record = dbContext.Student_Parent_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Student_Parent_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Student_Parent_Mapping record = dbContext.Student_Parent_Mapping.Find(id);
            dbContext.Student_Parent_Mapping.Remove(record);
        }
    }

    public partial class User_Device_Notification_Register : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Device_Notification_Register record = dbContext.User_Device_Notification_Register.Create();
            Type type = typeof(User_Device_Notification_Register);
            record = (User_Device_Notification_Register)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Device_Notification_Register.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Device_Notification_Register record = dbContext.User_Device_Notification_Register.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Device_Notification_Register), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Device_Notification_Register record = dbContext.User_Device_Notification_Register.Find(id);
            dbContext.User_Device_Notification_Register.Remove(record);
        }
    }

    public partial class User_Content_Download_Log : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Content_Download_Log record = dbContext.User_Content_Download_Log.Create();
            Type type = typeof(User_Content_Download_Log);
            record = (User_Content_Download_Log)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Content_Download_Log.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Content_Download_Log record = dbContext.User_Content_Download_Log.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Content_Download_Log), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Content_Download_Log record = dbContext.User_Content_Download_Log.Find(id);
            dbContext.User_Content_Download_Log.Remove(record);
        }
    }

    public partial class BuzzPost_Batches : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Batches record = dbContext.BuzzPost_Batches.Create();
            Type type = typeof(BuzzPost_Batches);
            record = (BuzzPost_Batches)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.BuzzPost_Batches.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Batches record = dbContext.BuzzPost_Batches.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(BuzzPost_Batches), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            BuzzPost_Batches record = dbContext.BuzzPost_Batches.Find(id);
            dbContext.BuzzPost_Batches.Remove(record);
        }
    }

    public partial class FlashCard_Activity_Pages : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Activity_Pages record = dbContext.FlashCard_Activity_Pages.Create();
            Type type = typeof(FlashCard_Activity_Pages);
            record = (FlashCard_Activity_Pages)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.FlashCard_Activity_Pages.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Activity_Pages record = dbContext.FlashCard_Activity_Pages.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(FlashCard_Activity_Pages), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Activity_Pages record = dbContext.FlashCard_Activity_Pages.Find(id);
            dbContext.FlashCard_Activity_Pages.Remove(record);
        }
    }

    public partial class FlashCard_Page_Items : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Page_Items record = dbContext.FlashCard_Page_Items.Create();
            Type type = typeof(FlashCard_Page_Items);
            record = (FlashCard_Page_Items)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.FlashCard_Page_Items.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Page_Items record = dbContext.FlashCard_Page_Items.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(FlashCard_Page_Items), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            FlashCard_Page_Items record = dbContext.FlashCard_Page_Items.Find(id);
            dbContext.FlashCard_Page_Items.Remove(record);
        }
    }

    public partial class Topic_Resources : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Resources record = dbContext.Topic_Resources.Create();
            Type type = typeof(Topic_Resources);
            record = (Topic_Resources)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Topic_Resources.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Resources record = dbContext.Topic_Resources.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Topic_Resources), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Topic_Resources record = dbContext.Topic_Resources.Find(id);
            dbContext.Topic_Resources.Remove(record);
        }
    }


    public partial class Leaderboard : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard record = dbContext.Leaderboard.Create();
            Type type = typeof(Leaderboard);
            record = (Leaderboard)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Leaderboard.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard record = dbContext.Leaderboard.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Leaderboard), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard record = dbContext.Leaderboard.Find(id);
            dbContext.Leaderboard.Remove(record);
        }
    }

    public partial class Activity_View_Log : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activity_View_Log record = dbContext.Activity_View_Log.Create();
            Type type = typeof(Activity_View_Log);
            record = (Activity_View_Log)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Activity_View_Log.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activity_View_Log record = dbContext.Activity_View_Log.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Activity_View_Log), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Activity_View_Log record = dbContext.Activity_View_Log.Find(id);
            dbContext.Activity_View_Log.Remove(record);
        }
    }

    public partial class Teams : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Teams record = dbContext.Teams.Create();
            Type type = typeof(Teams);
            record = (Teams)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Teams.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Teams record = dbContext.Teams.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Teams), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Teams record = dbContext.Teams.Find(id);
            dbContext.Teams.Remove(record);
        }
    }

    public partial class Team_Members : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Team_Members record = dbContext.Team_Members.Create();
            Type type = typeof(Team_Members);
            record = (Team_Members)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Team_Members.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Team_Members record = dbContext.Team_Members.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Team_Members), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Team_Members record = dbContext.Team_Members.Find(id);
            dbContext.Team_Members.Remove(record);
        }
    }

    //TODO: Can be removed
    public partial class Business_Roles : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Roles record = dbContext.Business_Roles.Create();
            Type type = typeof(Business_Roles);
            record = (Business_Roles)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Business_Roles.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Roles record = dbContext.Business_Roles.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Business_Roles), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Roles record = dbContext.Business_Roles.Find(id);
            dbContext.Business_Roles.Remove(record);
        }
    }

    //TODO: Can be removed
    public partial class Business_Role_Skills_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_Skills_Mapping record = dbContext.Business_Role_Skills_Mapping.Create();
            Type type = typeof(Business_Role_Skills_Mapping);
            record = (Business_Role_Skills_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Business_Role_Skills_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_Skills_Mapping record = dbContext.Business_Role_Skills_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Business_Role_Skills_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_Skills_Mapping record = dbContext.Business_Role_Skills_Mapping.Find(id);
            dbContext.Business_Role_Skills_Mapping.Add(record);
        }
    }

    //TODO: Can be removed
    public partial class User_Business_Role_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Business_Role_Mapping record = dbContext.User_Business_Role_Mapping.Create();
            Type type = typeof(User_Business_Role_Mapping);
            record = (User_Business_Role_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Business_Role_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Business_Role_Mapping record = dbContext.User_Business_Role_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Business_Role_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Business_Role_Mapping record = dbContext.User_Business_Role_Mapping.Find(id);
            dbContext.User_Business_Role_Mapping.Remove(record);
        }
    }


    //TODO: Can be removed
    public partial class Business_Role_User_Defined_Field_Associations : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_User_Defined_Field_Associations record = dbContext.Business_Role_User_Defined_Field_Associations.Create();
            Type type = typeof(Business_Role_User_Defined_Field_Associations);
            record = (Business_Role_User_Defined_Field_Associations)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Business_Role_User_Defined_Field_Associations.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_User_Defined_Field_Associations record = dbContext.Business_Role_User_Defined_Field_Associations.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Business_Role_User_Defined_Field_Associations), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Business_Role_User_Defined_Field_Associations record = dbContext.Business_Role_User_Defined_Field_Associations.Find(id);
            dbContext.Business_Role_User_Defined_Field_Associations.Remove(record);
        }
    }

    public partial class User_Defined_Fields_List_Master : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_List_Master record = dbContext.User_Defined_Fields_List_Master.Create();
            Type type = typeof(User_Defined_Fields_List_Master);
            record = (User_Defined_Fields_List_Master)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Defined_Fields_List_Master.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_List_Master record = dbContext.User_Defined_Fields_List_Master.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Defined_Fields_List_Master), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_List_Master record = dbContext.User_Defined_Fields_List_Master.Find(id);
            dbContext.User_Defined_Fields_List_Master.Remove(record);
        }
    }

    public partial class Competency_Levels : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Competency_Levels record = dbContext.Competency_Levels.Create();
            Type type = typeof(Competency_Levels);
            record = (Competency_Levels)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Competency_Levels.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Competency_Levels record = dbContext.Competency_Levels.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Competency_Levels), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Competency_Levels record = dbContext.Competency_Levels.Find(id);
            dbContext.Competency_Levels.Remove(record);
        }
    }

    public partial class User_Defined_Fields_Skills_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_Skills_Mapping record = dbContext.User_Defined_Fields_Skills_Mapping.Create();
            Type type = typeof(User_Defined_Fields_Skills_Mapping);
            record = (User_Defined_Fields_Skills_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Defined_Fields_Skills_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_Skills_Mapping record = dbContext.User_Defined_Fields_Skills_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Defined_Fields_Skills_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Defined_Fields_Skills_Mapping record = dbContext.User_Defined_Fields_Skills_Mapping.Find(id);
            dbContext.User_Defined_Fields_Skills_Mapping.Remove(record);
        }
    }

    public partial class UDFS_Mapping_Field_Value_Associations : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Field_Value_Associations record = dbContext.UDFS_Mapping_Field_Value_Associations.Create();
            Type type = typeof(UDFS_Mapping_Field_Value_Associations);
            record = (UDFS_Mapping_Field_Value_Associations)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.UDFS_Mapping_Field_Value_Associations.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Field_Value_Associations record = dbContext.UDFS_Mapping_Field_Value_Associations.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(UDFS_Mapping_Field_Value_Associations), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Field_Value_Associations record = dbContext.UDFS_Mapping_Field_Value_Associations.Find(id);
            dbContext.UDFS_Mapping_Field_Value_Associations.Remove(record);
        }
    }

    public partial class UDFS_Mapping_Skill_Associations : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Skill_Associations record = dbContext.UDFS_Mapping_Skill_Associations.Create();
            Type type = typeof(UDFS_Mapping_Skill_Associations);
            record = (UDFS_Mapping_Skill_Associations)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.UDFS_Mapping_Skill_Associations.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Skill_Associations record = dbContext.UDFS_Mapping_Skill_Associations.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(UDFS_Mapping_Skill_Associations), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            UDFS_Mapping_Skill_Associations record = dbContext.UDFS_Mapping_Skill_Associations.Find(id);
            dbContext.UDFS_Mapping_Skill_Associations.Remove(record);
        }
    }

    public partial class GradeBooks : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBooks record = dbContext.GradeBooks.Create();
            Type type = typeof(GradeBooks);
            record = (GradeBooks)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.GradeBooks.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBooks record = dbContext.GradeBooks.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(GradeBooks), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBooks record = dbContext.GradeBooks.Find(id);
            dbContext.GradeBooks.Remove(record);
        }
    }

    public partial class GradeBook_Batches : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Batches record = dbContext.GradeBook_Batches.Create();
            Type type = typeof(GradeBook_Batches);
            record = (GradeBook_Batches)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.GradeBook_Batches.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Batches record = dbContext.GradeBook_Batches.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(GradeBook_Batches), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Batches record = dbContext.GradeBook_Batches.Find(id);
            dbContext.GradeBook_Batches.Remove(record);
        }
    }

    public partial class GradeBook_Components : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Components record = dbContext.GradeBook_Components.Create();
            Type type = typeof(GradeBook_Components);
            record = (GradeBook_Components)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.GradeBook_Components.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Components record = dbContext.GradeBook_Components.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(GradeBook_Components), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Components record = dbContext.GradeBook_Components.Find(id);
            dbContext.GradeBook_Components.Remove(record);
        }
    }

    public partial class GradeBook_Custom_Component_Definitions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Definitions record = dbContext.GradeBook_Custom_Component_Definitions.Create();
            Type type = typeof(GradeBook_Custom_Component_Definitions);
            record = (GradeBook_Custom_Component_Definitions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.GradeBook_Custom_Component_Definitions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Definitions record = dbContext.GradeBook_Custom_Component_Definitions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(GradeBook_Custom_Component_Definitions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Definitions record = dbContext.GradeBook_Custom_Component_Definitions.Find(id);
            dbContext.GradeBook_Custom_Component_Definitions.Remove(record);
        }
    }

    public partial class GradeBook_Custom_Component_Student_Scores : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Student_Scores record = dbContext.GradeBook_Custom_Component_Student_Scores.Create();
            Type type = typeof(GradeBook_Custom_Component_Student_Scores);
            record = (GradeBook_Custom_Component_Student_Scores)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.GradeBook_Custom_Component_Student_Scores.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Student_Scores record = dbContext.GradeBook_Custom_Component_Student_Scores.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(GradeBook_Custom_Component_Student_Scores), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            GradeBook_Custom_Component_Student_Scores record = dbContext.GradeBook_Custom_Component_Student_Scores.Find(id);
            dbContext.GradeBook_Custom_Component_Student_Scores.Remove(record);
        }
    }

    public partial class Feedback_Collection : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Collection record = dbContext.Feedback_Collection.Create();
            Type type = typeof(Feedback_Collection);
            record = (Feedback_Collection)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Feedback_Collection.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Collection record = dbContext.Feedback_Collection.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Feedback_Collection), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Collection record = dbContext.Feedback_Collection.Find(id);
            dbContext.Feedback_Collection.Remove(record);
        }
    }

    public partial class Feedback_Sharing : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Sharing record = dbContext.Feedback_Sharing.Create();
            Type type = typeof(Feedback_Sharing);
            record = (Feedback_Sharing)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Feedback_Sharing.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Sharing record = dbContext.Feedback_Sharing.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Feedback_Sharing), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Sharing record = dbContext.Feedback_Sharing.Find(id);
            dbContext.Feedback_Sharing.Add(record);
        }
    }

    public partial class Feedback_Responses : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Responses record = dbContext.Feedback_Responses.Create();
            Type type = typeof(Feedback_Responses);
            record = (Feedback_Responses)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Feedback_Responses.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Responses record = dbContext.Feedback_Responses.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Feedback_Responses), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Feedback_Responses record = dbContext.Feedback_Responses.Find(id);
            dbContext.Feedback_Responses.Remove(record);
        }
    }

    public partial class User_Managers : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Managers record = dbContext.User_Managers.Create();
            Type type = typeof(User_Managers);
            record = (User_Managers)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Managers.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Managers record = dbContext.User_Managers.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Managers), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Managers record = dbContext.User_Managers.Find(id);
            dbContext.User_Managers.Remove(record);
        }
    }

    public partial class Module_Tags : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tags record = dbContext.Module_Tags.Create();
            Type type = typeof(Module_Tags);
            record = (Module_Tags)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Tags.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tags record = dbContext.Module_Tags.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Tags), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tags record = dbContext.Module_Tags.Find(id);
            dbContext.Module_Tags.Remove(record);
        }
    }

    public partial class Module_User_Defined_Field_Associations : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_User_Defined_Field_Associations record = dbContext.Module_User_Defined_Field_Associations.Create();
            Type type = typeof(Module_User_Defined_Field_Associations);
            record = (Module_User_Defined_Field_Associations)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_User_Defined_Field_Associations.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_User_Defined_Field_Associations record = dbContext.Module_User_Defined_Field_Associations.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_User_Defined_Field_Associations), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_User_Defined_Field_Associations record = dbContext.Module_User_Defined_Field_Associations.Find(id);
            dbContext.Module_User_Defined_Field_Associations.Remove(record);
        }
    }

    public partial class Learner_Journeys : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Journeys record = dbContext.Learner_Journeys.Create();
            Type type = typeof(Learner_Journeys);
            record = (Learner_Journeys)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Journeys.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Journeys record = dbContext.Learner_Journeys.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Journeys), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Journeys record = dbContext.Learner_Journeys.Find(id);
            dbContext.Learner_Journeys.Remove(record);
        }
    }

    public partial class Journey_Modules : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Modules record = dbContext.Journey_Modules.Create();
            Type type = typeof(Journey_Modules);
            record = (Journey_Modules)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Journey_Modules.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Modules record = dbContext.Journey_Modules.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Journey_Modules), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Modules record = dbContext.Journey_Modules.Find(id);
            dbContext.Journey_Modules.Remove(record);
        }
    }

    public partial class Journey_User_Module_Sequencing : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_User_Module_Sequencing record = dbContext.Journey_User_Module_Sequencing.Create();
            Type type = typeof(Journey_User_Module_Sequencing);
            record = (Journey_User_Module_Sequencing)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Journey_User_Module_Sequencing.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_User_Module_Sequencing record = dbContext.Journey_User_Module_Sequencing.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Journey_User_Module_Sequencing), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_User_Module_Sequencing record = dbContext.Journey_User_Module_Sequencing.Find(id);
            dbContext.Journey_User_Module_Sequencing.Remove(record);
        }
    }

    public partial class Journey_Users : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Users record = dbContext.Journey_Users.Create();
            Type type = typeof(Journey_Users);
            record = (Journey_Users)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Journey_Users.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Users record = dbContext.Journey_Users.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Journey_Users), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Journey_Users record = dbContext.Journey_Users.Create();
            dbContext.Journey_Users.Remove(record);
        }
    }

    public partial class Module_Batches : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batches record = dbContext.Module_Batches.Create();
            Type type = typeof(Module_Batches);
            record = (Module_Batches)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Batches.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batches record = dbContext.Module_Batches.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Batches), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batches record = dbContext.Module_Batches.Find(id);
            dbContext.Module_Batches.Remove(record);
        }
    }
    public partial class Module_Batch_Instructors : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batch_Instructors record = dbContext.Module_Batch_Instructors.Create();
            Type type = typeof(Module_Batch_Instructors);
            record = (Module_Batch_Instructors)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Batch_Instructors.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batch_Instructors record = dbContext.Module_Batch_Instructors.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Batch_Instructors), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Batch_Instructors record = dbContext.Module_Batch_Instructors.Find(id);
            dbContext.Module_Batch_Instructors.Remove(record);
        }
    }
    public partial class Module_Tag_Mapping : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tag_Mapping record = dbContext.Module_Tag_Mapping.Create();
            Type type = typeof(Module_Tag_Mapping);
            record = (Module_Tag_Mapping)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Tag_Mapping.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tag_Mapping record = dbContext.Module_Tag_Mapping.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Tag_Mapping), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Tag_Mapping record = dbContext.Module_Tag_Mapping.Find(id);
            dbContext.Module_Tag_Mapping.Remove(record);
        }
    }

    public partial class Leaderboard_Log : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard_Log record = dbContext.Leaderboard_Log.Create();
            Type type = typeof(Leaderboard_Log);
            record = (Leaderboard_Log)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Leaderboard_Log.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard_Log record = dbContext.Leaderboard_Log.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Leaderboard_Log), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Leaderboard_Log record = dbContext.Leaderboard_Log.Find(id);
            dbContext.Leaderboard_Log.Remove(record);
        }
    }

    public partial class Quiz_Participant_Answers_Past_Attempts : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers_Past_Attempts record = dbContext.Quiz_Participant_Answers_Past_Attempts.Create();
            Type type = typeof(Quiz_Participant_Answers_Past_Attempts);
            record = (Quiz_Participant_Answers_Past_Attempts)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quiz_Participant_Answers_Past_Attempts.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers_Past_Attempts record = dbContext.Quiz_Participant_Answers_Past_Attempts.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quiz_Participant_Answers_Past_Attempts), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participant_Answers_Past_Attempts record = dbContext.Quiz_Participant_Answers_Past_Attempts.Find(id);
            dbContext.Quiz_Participant_Answers_Past_Attempts.Remove(record);
        }
    }

    public partial class Quiz_Participants_Past_Attempts : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants_Past_Attempts record = dbContext.Quiz_Participants_Past_Attempts.Create();
            Type type = typeof(Quiz_Participants_Past_Attempts);
            record = (Quiz_Participants_Past_Attempts)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Quiz_Participants_Past_Attempts.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants_Past_Attempts record = dbContext.Quiz_Participants_Past_Attempts.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Quiz_Participants_Past_Attempts), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Quiz_Participants_Past_Attempts record = dbContext.Quiz_Participants_Past_Attempts.Find(id);
            dbContext.Quiz_Participants_Past_Attempts.Remove(record);
        }
    }


    public partial class Certificate_Designs : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Certificate_Designs record = dbContext.Certificate_Designs.Create();
            Type type = typeof(Certificate_Designs);
            record = (Certificate_Designs)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Certificate_Designs.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Certificate_Designs record = dbContext.Certificate_Designs.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Certificate_Designs), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Certificate_Designs record = dbContext.Certificate_Designs.Find(id);
            dbContext.Certificate_Designs.Remove(record);
        }
    }

    public partial class Batch_Sessions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batch_Sessions record = dbContext.Batch_Sessions.Create();
            Type type = typeof(Batch_Sessions);
            record = (Batch_Sessions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Batch_Sessions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batch_Sessions record = dbContext.Batch_Sessions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Batch_Sessions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Batch_Sessions record = dbContext.Batch_Sessions.Find(id);
            dbContext.Batch_Sessions.Remove(record);
        }
    }

    public partial class Module_Nomination_Invitees : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Nomination_Invitees record = dbContext.Module_Nomination_Invitees.Create();
            Type type = typeof(Module_Nomination_Invitees);
            record = (Module_Nomination_Invitees)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Nomination_Invitees.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Nomination_Invitees record = dbContext.Module_Nomination_Invitees.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Nomination_Invitees), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Nomination_Invitees record = dbContext.Module_Nomination_Invitees.Find(id);
            dbContext.Module_Nomination_Invitees.Remove(record);
        }
    }

    public partial class Artifacts : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifacts record = dbContext.Artifacts.Create();
            Type type = typeof(Artifacts);
            record = (Artifacts)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Artifacts.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifacts record = dbContext.Artifacts.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Artifacts), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifacts record = dbContext.Artifacts.Find(id);
            dbContext.Artifacts.Remove(record);
        }
    }

    public partial class Artifact_Audiences : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifact_Audiences record = dbContext.Artifact_Audiences.Create();
            Type type = typeof(Artifact_Audiences);
            record = (Artifact_Audiences)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Artifact_Audiences.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifact_Audiences record = dbContext.Artifact_Audiences.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Artifact_Audiences), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Artifact_Audiences record = dbContext.Artifact_Audiences.Find(id);
            dbContext.Artifact_Audiences.Remove(record);
        }
    }

    public partial class Learner_Artifact_Analytics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Artifact_Analytics record = dbContext.Learner_Artifact_Analytics.Create();
            Type type = typeof(Learner_Artifact_Analytics);
            record = (Learner_Artifact_Analytics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Learner_Artifact_Analytics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Artifact_Analytics record = dbContext.Learner_Artifact_Analytics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Learner_Artifact_Analytics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Learner_Artifact_Analytics record = dbContext.Learner_Artifact_Analytics.Find(id);
            dbContext.Learner_Artifact_Analytics.Remove(record);
        }
    }

    public partial class User_Certificates : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Certificates record = dbContext.User_Certificates.Create();
            Type type = typeof(User_Certificates);
            record = (User_Certificates)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Certificates.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Certificates record = dbContext.User_Certificates.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Certificates), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            User_Certificates record = dbContext.User_Certificates.Find(id);
            dbContext.User_Certificates.Remove(record);
        }
    }

    public partial class Entity_User_Defined_Field_Associations : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Entity_User_Defined_Field_Associations record = dbContext.Entity_User_Defined_Field_Associations.Create();
            Type type = typeof(Entity_User_Defined_Field_Associations);
            record = (Entity_User_Defined_Field_Associations)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Entity_User_Defined_Field_Associations.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Entity_User_Defined_Field_Associations record = dbContext.Entity_User_Defined_Field_Associations.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Entity_User_Defined_Field_Associations), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Entity_User_Defined_Field_Associations record = dbContext.Entity_User_Defined_Field_Associations.Find(id);
            dbContext.Entity_User_Defined_Field_Associations.Remove(record);
        }
    }

    public partial class Assignment_Rubrics : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Rubrics record = dbContext.Assignment_Rubrics.Create();
            Type type = typeof(Assignment_Rubrics);
            record = (Assignment_Rubrics)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Assignment_Rubrics.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Rubrics record = dbContext.Assignment_Rubrics.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Assignment_Rubrics), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Assignment_Rubrics record = dbContext.Assignment_Rubrics.Find(id);
            dbContext.Assignment_Rubrics.Remove(record);
        }
    }

    public partial class Module_Attribute_Definitions : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Definitions record = dbContext.Module_Attribute_Definitions.Create();
            Type type = typeof(Module_Attribute_Definitions);
            record = (Module_Attribute_Definitions)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Attribute_Definitions.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Definitions record = dbContext.Module_Attribute_Definitions.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Attribute_Definitions), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Definitions record = dbContext.Module_Attribute_Definitions.Find(id);
            dbContext.Module_Attribute_Definitions.Remove(record);
        }
    }

    public partial class Module_Attribute_Values : ISecondaryDbEntity
    {
        ///<inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Values record = dbContext.Module_Attribute_Values.Create();
            Type type = typeof(Module_Attribute_Values);
            record = (Module_Attribute_Values)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Module_Attribute_Values.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Values record = dbContext.Module_Attribute_Values.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Module_Attribute_Values), inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Module_Attribute_Values record = dbContext.Module_Attribute_Values.Find(id);
            dbContext.Module_Attribute_Values.Remove(record);
        }
    }
    /// <summary>
    /// Skill user mapping override
    /// </summary>
    public partial class Skill_Users_Mapping : ISecondaryDbEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Users_Mapping newSkillMapping = dbContext.Skill_Users_Mapping.Create();
            Type type = typeof(Skill_Users_Mapping);
            newSkillMapping = (Skill_Users_Mapping)AppHelpers.PopulateDbPropertyValues(newSkillMapping, type, inputValues);
            dbContext.Skill_Users_Mapping.Add(newSkillMapping);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Users_Mapping newSkillMapping = dbContext.Skill_Users_Mapping.Find(id);
            Type type = typeof(Skill_Users_Mapping);
            newSkillMapping = (Skill_Users_Mapping)AppHelpers.PopulateDbPropertyValues(newSkillMapping, type, inputValues);
            dbContext.Skill_Users_Mapping.Add(newSkillMapping);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skill_Users_Mapping newSkillMapping = dbContext.Skill_Users_Mapping.Find(id);
            dbContext.Skill_Users_Mapping.Remove(newSkillMapping);
        }
    }
    /// <summary>
    /// Skills data entity override
    /// </summary>
    public partial class Skills : ISecondaryDbEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skills record = dbContext.Skills.Create();
            Type type = typeof(Skills);
            record = (Skills)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Skills.Add(record);
        }
        /// <inheritdoc/>
        public void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skills record = dbContext.Skills.Find(id);
            Type type = typeof(Skills);
            AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
        }
        /// <inheritdoc/>
        public void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext)
        {
            Skills record = dbContext.Skills.Find(id);
            dbContext.Skills.Remove(record);
        }
    }
}