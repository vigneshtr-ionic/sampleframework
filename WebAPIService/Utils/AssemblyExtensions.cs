using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using System.Web;

namespace WebApiService.Utils
{
    /// <summary>
    /// Added extension method to Assembly class
    /// </summary>
    internal static class AssemblyExtensions
    {
        /// <summary>
        /// Read the content from the assembly file
        /// </summary>
        /// <param name="assembly"></param>
        /// <param name="resouceName"></param>
        /// <returns>Content of the resource</returns>
        public static async Task<string> ReadResourceAsync(this Assembly assembly, string resouceName)
        {
            using (Stream stream = assembly.GetManifestResourceStream(resouceName))
            {
                using (StreamReader reader = new StreamReader(stream))
                {
                    return await reader.ReadToEndAsync();
                }
              
            }
            
        }
    }
}