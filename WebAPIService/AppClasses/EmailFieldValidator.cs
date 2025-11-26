using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses
{
    public class EmailFieldValidator: RequiredAttribute
    {
        public override bool IsValid(object value)
        {
            var inputValue = value as string;
            var isValid = true;
            if (!string.IsNullOrEmpty(inputValue))
            {
                isValid = AppHelpers.IsValidEmail(inputValue);
            }
            return isValid;
        }
    }
}