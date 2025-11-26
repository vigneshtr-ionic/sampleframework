using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using System.Web;

namespace WebApiService.Utils
{    
    /// <summary>
     /// Assembly helper to read content from file
     /// </summary>
    public class AssemblyHelper:IAssemblyHelper
    {
        /// <inheritdoc />
        public async Task<string> GetContentFromManifestAsync<T>(string resourceName)
        {
            return await typeof(T).Assembly.ReadResourceAsync(resourceName);
        }
        /// <inheritdoc />
        public async Task<string> GetContentFromManifestAsync(string assemblyName, string resourceName)
        {
            return await Assembly.Load(assemblyName).ReadResourceAsync(resourceName);
        }
    }
}