using Dapper;
using System;
using System.Collections.Generic;
using System.Data;
using System.Text.Json;

namespace WebApiService.DTOs.Common
{
    public class FieldListModel
    {
        public int fieldId { get; set; }
        public int listItemId { get; set; }
        public string listItemValue { get; set; }
        public string listItemCondition { get; set; }
    }

}