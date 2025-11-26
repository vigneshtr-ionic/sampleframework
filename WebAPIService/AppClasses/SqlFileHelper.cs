using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using WebApiService.Utils;

namespace WebApiService.AppClasses
{
    public class SqlFileHelper : ISqlFileHelper
    {
        private readonly ISqlFileQueryHelper _sqlFileQueryHelper;
        public SqlFileHelper(ISqlFileQueryHelper sqlFileQueryHelper)
        {
            _sqlFileQueryHelper = sqlFileQueryHelper;
        }
        //Inheritdoc
        public Func<string, Dictionary<DatabaseConnectionType, string>> GetSqlFile()
        {
            return _sqlFileQueryHelper.GetSqlFolderLocation("WebApiService.SQLFiles");
        }
        //Inheritdoc
        public T ExecuteQuery<T>(Dictionary<DatabaseConnectionType, string> resourceNames, Func<SqlQueries, T> func)
        {

            return _sqlFileQueryHelper.ExecuteQuery(resourceNames, func);
        }
    }
}