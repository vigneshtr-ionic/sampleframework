using System.Collections.Generic;
using System.Web.Http;
using System.Web.Http.Description;

namespace WebApiService.Controllers
{
    [ApiExplorerSettings(IgnoreApi = true)]
    public class SampleController : ApiController
    {

        [HttpGet, Route("api/sample/hello")]
        public IEnumerable<string> GetHelloMessage()
        {
            return new[] { "Hello", "World"  };
        }

    }
}