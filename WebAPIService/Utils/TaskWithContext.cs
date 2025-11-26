using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Web;

namespace WebApiService.Utils
{
    /// <summary>
    /// Dapper is will not resolve because task is running in new tread so we have to set context during run
    /// </summary>
    public static class TaskWithContext
    {
        //public static void Run(Action func)
        //{
        //    HttpContext context = HttpContext.Current;
        //    Task.Run(() =>
        //    {
        //        HttpContext.Current = context;
        //        func.Invoke();
        //    });
        //}
        public static Task Run(Action func)
        {
            HttpContext context = HttpContext.Current;
            return Task.Run(() =>
            {
                HttpContext.Current = context;
                func.Invoke();
            });
        } 
        public static Task<T> Run<T>(Func<T> func)
        {
            HttpContext context = HttpContext.Current;
            return Task.Run<T>(() =>
            {
               HttpContext.Current = context;
               return func.Invoke();
            });
        }
    }
}