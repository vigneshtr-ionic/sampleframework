using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Enums
{
    enum CosmosPartitionKey
    {
        SPOC_WEBSITE_DOCUMENTS = 1001,
        LEARNING_HISTORY_AND_IDAP_DOCUMENTS = 1002,
        SIMILAR_COURSES_DOCUMENTS = 1003
    }
}