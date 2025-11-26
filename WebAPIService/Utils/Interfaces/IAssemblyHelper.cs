using System.Threading.Tasks;

namespace WebApiService.Utils
{
    /// <summary>
    /// Interface for Assembly Helper
    /// </summary>
    public interface IAssemblyHelper
    {

        /// <summary>
        /// Method to read the content from assembly file
        /// </summary>
        /// <param name="resourceName"></param>
        /// <returns></returns>
        Task<string> GetContentFromManifestAsync<T>(string resourceName);

        /// <summary>
        /// Get the content of the file from the embedded resource when the assembly is different from the current
        /// project
        /// </summary>
        /// <param name="assemblyName"></param>
        /// <param name="resourceName"></param>
        /// <returns>Content of the resource</returns>
        Task<string> GetContentFromManifestAsync(string assemblyName, string resourceName);
    }
}
