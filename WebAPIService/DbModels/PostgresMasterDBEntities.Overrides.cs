using System;
using System.Data.Entity.Infrastructure;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DbModels
{
    public partial class AspNetRole : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetRole record = dbContext.AspNetRoles.Create();
            Type type = typeof(AspNetRole);
            record = (AspNetRole)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.AspNetRoles.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetRole record = dbContext.AspNetRoles.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(AspNetRole), inputValues);
        }
    }
    public partial class AspNetUser : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUser record = dbContext.AspNetUsers.Create();
            Type type = typeof(AspNetUser);
            record = (AspNetUser)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.AspNetUsers.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUser record = dbContext.AspNetUsers.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(AspNetUser), inputValues);
        }
    }
    public partial class AspNetUserClaim : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUserClaim record = dbContext.AspNetUserClaims.Create();
            Type type = typeof(AspNetUserClaim);
            record = (AspNetUserClaim)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.AspNetUserClaims.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUserClaim record = dbContext.AspNetUserClaims.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(AspNetUserClaim), inputValues);
        }
    }
    public partial class AspNetUserLogin : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUserLogin record = dbContext.AspNetUserLogins.Create();
            Type type = typeof(AspNetUserLogin);
            record = (AspNetUserLogin)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.AspNetUserLogins.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            AspNetUserLogin record = dbContext.AspNetUserLogins.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(AspNetUserLogin), inputValues);
        }
    }
    public partial class Constants_Auth_Types : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Constants_Auth_Types record = dbContext.Constants_Auth_Types.Create();
            Type type = typeof(Constants_Auth_Types);
            record = (Constants_Auth_Types)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Constants_Auth_Types.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Constants_Auth_Types record = dbContext.Constants_Auth_Types.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Constants_Auth_Types), inputValues);
        }
    }
    public partial class Job : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Job record = dbContext.Jobs.Create();
            Type type = typeof(Job);
            record = (Job)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Jobs.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Job record = dbContext.Jobs.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Job), inputValues);
        }
    }
    public partial class Jobs_DELETED : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Jobs_DELETED record = dbContext.Jobs_DELETED.Create();
            Type type = typeof(Jobs_DELETED);
            record = (Jobs_DELETED)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.Jobs_DELETED.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            Jobs_DELETED record = dbContext.Jobs_DELETED.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(Jobs_DELETED), inputValues);
        }
    }
    public partial class User_Collection : IPostgreMasterDBEntity
    {
        /// <inheritdoc/>
        public void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            User_Collection record = dbContext.User_Collection.Create();
            Type type = typeof(User_Collection);
            record = (User_Collection)AppHelpers.PopulateDbPropertyValues(record, type, inputValues);
            dbContext.User_Collection.Add(record);

        }

        /// <inheritdoc/>
        public void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext)
        {
            User_Collection record = dbContext.User_Collection.Find(id);
            AppHelpers.PopulateDbPropertyValues(record, typeof(User_Collection), inputValues);
        }
    }
}