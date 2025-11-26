using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.DocumentDetails
{
    /// <summary>
    /// Meta Data object for Document
    /// </summary>
    public class DocumentActivityMeta
    {
        /// <summary>
        /// Selected pages
        /// </summary>
        public List<int> selectedPages { get; set; }
    }
}