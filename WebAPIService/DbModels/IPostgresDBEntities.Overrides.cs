using System.Data.Entity.Infrastructure;

namespace WebApiService.DbModels
{
    /// <summary>
    /// Interface for secondary database db entity
    /// </summary>
    public interface ISecondaryDbEntity
    {
        /// <summary>
        /// Insert records to the secondary db
        /// </summary>
        /// <param name="inputValues"></param>
        /// <param name="dbContext"></param>
        void InsertRecordsToSecondaryDbTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext);
        /// <summary>
        /// Update records to the secondary db
        /// </summary>
        /// <param name="id"></param>
        /// <param name="inputValues"></param>
        /// <param name="dbContext"></param>
        void UpdateRecordsToSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext);
        /// <summary>
        /// Delete records from the secondary db
        /// </summary>
        /// <param name="id"></param>
        /// <param name="inputValues"></param>
        /// <param name="dbContext"></param>
        void DeleteRecordsFromSecondaryDbTable(object id, DbPropertyValues inputValues, Skilltron_ClientConnection dbContext);

    }
}
