using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Cosmos
{
    public class WhereClauseParameters
    {
        public string name { get; set; }
        public string paramName { get; set; }
        public object value { get; set; }
        public string logicalCondition { get; set; }
        public string compareOperator { get; set; }
        public string logicalConditionForGroup { get; set; }
        public List<WhereClauseParameters> groupedConditions { get; set; }
    }
}