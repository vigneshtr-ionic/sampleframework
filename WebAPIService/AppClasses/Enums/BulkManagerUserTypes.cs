using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    public enum BulkManagerImportUserStatus
    {
        VAILD_USER = 1,
        INVALID_USER = 2,
        DUPLICATE_USER = 3
    }   

    public enum BulkManagerImportManagerStatus
    {
        VALID_MANAGER = 1,
        USER_ALREADY_MAP_TO_MANAGER = 2,
        DUPLICATE_MANAGER = 3,
        SELF_MAP_TO_MANAGER = 4,
        INVAILD_MANAGER = 5,
        MAPPING_TO_MANAGER_OF_OTHER_TYPE = 6,
        IN_ACTIVE_MANAGER = 7
    }
}