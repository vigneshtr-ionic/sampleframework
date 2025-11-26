using System.Data.Entity.Infrastructure;

namespace WebApiService.DbModels
{
    public interface IDbEntity
    {
        void pushDeletionRecordintoCloneTable(DbPropertyValues inputValues, Skilltron_ClientConnection dbContext); 
    }
    
}
