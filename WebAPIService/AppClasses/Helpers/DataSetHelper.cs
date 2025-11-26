using System;
using System.Data;
using System.Linq;

namespace WebApiService.AppClasses.Helpers
{
    public static class DataSetHelper
    {
        /// <summary>
        /// Removes all the rows that doesnt have any value in any of the column
        /// </summary>
        /// <param name="dataset"></param>
        public static void ClearBoundaries(this DataSet dataset)
        {
            for (var i = 0; i < dataset.Tables.Count; i++)
            {
                var table = dataset.Tables[i];
                for (var j = 0; j < table.Rows.Count; j++)
                {
                    if (table.Rows[j].ItemArray.All(rec => String.IsNullOrWhiteSpace(rec.ToString())))
                    {
                        table.Rows[j].Delete();
                    }
                }
                table.AcceptChanges();
            }
        }
    }
}