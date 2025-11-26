using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Reflection;
using System.Web;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.Extensions
{
    public static class EncodingExtensions
    {
        public static string Encode(this string plainText)
        {
            return EncodingHelper.Encode(plainText);
        }
        public static string Decode(this string textToDecode)
        {
            return EncodingHelper.Decode(textToDecode);
        }
    }
}