using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class JourneyModuleUsersRequest
    {
        /// <summary>
        /// Store  module id
        /// </summary>
        public int moduleId { get; set; }
        /// <summary>
        /// store user Id
        /// </summary>
        public int userId { get; set; }
        /// <summary>
        /// Store db pointer
        /// </summary>
        public string dbPointer { get; set; }
    }
}