using System.Data.Entity.Infrastructure;

namespace WebApiService.DbModels
{
    /// <summary>
    /// Interface for postgre sql db entity
    /// </summary>
    public interface IPostgreMasterDBEntity
    {
        /// <summary>
        /// Insert records to the postgre db
        /// </summary>
        /// <param name="inputValues"></param>
        /// <param name="dbContext"></param>
        void InsertRecordsToPostgreTable(DbPropertyValues inputValues, SkilltronMasterEntities dbContext);
        /// <summary>
        /// Update records to the postgre db
        /// </summary>
        /// <param name="id"></param>
        /// <param name="inputValues"></param>
        /// <param name="dbContext"></param>
        void UpdateRecordsToPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext);
        ///// <summary>
        ///// Delete records from the postgre db
        ///// </summary>
        ///// <param name="id"></param>
        ///// <param name="inputValues"></param>
        ///// <param name="dbContext"></param>
        //void DeleteRecordsFromPostgreTable(object id, DbPropertyValues inputValues, SkilltronMasterEntities dbContext);

    }
}
