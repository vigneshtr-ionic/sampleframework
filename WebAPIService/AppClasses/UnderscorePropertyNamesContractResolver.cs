using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;
using System.Web;

namespace WebApiService.AppClasses
{
    public class UnderscorePropertyNamesContractResolver : DefaultContractResolver
    {
        public UnderscorePropertyNamesContractResolver() : base()
        {

            //  NamingStrategy = new LowercaseNamingStrategy();

        }
        protected override string ResolvePropertyName(string propertyName)
        {
            var property = ToCamelCase(propertyName);
            return Regex.Replace(property, " ", "_");
        }
        public string ToCamelCase(string s)
        {
            if (string.IsNullOrEmpty(s))
            {
                return string.Empty;
            }

            char[] a = s.ToCharArray();
            a[0] = char.ToLower(a[0]);

            return new string(a);
        }

    }
}