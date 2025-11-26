using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses
{
    [AttributeUsage(AttributeTargets.Property, AllowMultiple = false, Inherited = false)]
    public class FormulaInjectionValidtor : ValidationAttribute
    {
        public override bool IsValid(object value)
        {
            if (value == null) //UDF Value will be null if they don't select any value
            {
                return true;
            }
            var inputValue = value as string;
            inputValue = inputValue.Trim();
            var isValid = true;

            //https://owasp.org/www-community/attacks/CSV_Injection
            if (!string.IsNullOrEmpty(inputValue))
            {
                List<string> vulerableChars = new List<string>() { "@", "=", "+", "-" };
                var firstCharacter = inputValue.Substring(0, 1);
                if (vulerableChars.Contains(firstCharacter))
                {
                    //return "String starts with unsafe character. Ex.@,-,+,=";
                    isValid = false;
                }
            }
            return isValid;
        }
    }
}