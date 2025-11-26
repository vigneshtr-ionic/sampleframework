
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.AppClasses;

namespace WebApiService.Controllers
{
    /// <summary>
    /// Health check controller
    /// </summary>
    [System.Web.Mvc.AllowAnonymous]
    public class HealthCheckController : ApiController
    { 
        public HealthCheckController()
        { 
        }
        /// <summary>
        /// Health check for api server
        /// </summary>
        /// <returns></returns>
        [System.Web.Http.HttpGet, System.Web.Http.Route("api/healthcheck")]
        public HttpResponseMessage HealthCheck()
        {
            return new HttpResponseMessage(HttpStatusCode.OK);
        } 
    }
}