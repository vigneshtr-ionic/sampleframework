using System;
using System.Collections.Generic;
using Microsoft.WindowsAzure.Storage.Blob.Protocol;

namespace WebApiService.DTOs.Common
{
    [Serializable]
    public class UserConfig
    {
        public List<OrganizationMetaField> OrganizationMetas { get; set; }
        public List<string> roleNames { get; set; }
    }

    

}