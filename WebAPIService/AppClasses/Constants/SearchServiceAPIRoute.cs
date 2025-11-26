
namespace WebApiService.AppClasses.Constants
{
    /// <summary>
    /// Constants for search service API routes
    /// </summary>
    public static class SearchServiceAPIRoute
    {
        /// <summary>
        /// Constant for bulk index module api
        /// </summary>
        public const string BULKINDEX = "v1/indexes/modules/bulk";
        /// <summary>
        /// Constant for delete module index api
        /// </summary>
        public const string DELETEINDEX = "v1/indexes/modules/{0}";
    }
}