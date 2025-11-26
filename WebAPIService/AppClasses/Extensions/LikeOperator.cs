using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Extensions
{

    public static class LikeOperator
    {
        //REF: http://jendaperl.blogspot.com/2011/02/like-in-linq-to-entities.html
        [System.Data.Entity.DbFunction("Skilltron_ClientModel", "String_Like")]
        public static Boolean Like(this string input, string pattern)
        {
            //Function is mapped to DBFunction String_Like in EDMX no need to provide implementation here.
            throw new Exception("Not implemented");
        }
    }
 
}