using DisprzApiTesting;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class SystemControllerTest
    {
        DisprzHttpClientHelper<ISystemControllerTest> httpClient;
        public SystemControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<ISystemControllerTest>();
        }

        [Fact]
        public async void get_Froala_editor_Config()
        {
            httpClient.setUserId(15);
            dynamic response = await httpClient.service.getConfig("froala-key");
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void get_Unknown_Config_ResulttoNotFound()
        {
            httpClient.setUserId(15);
            dynamic response = await httpClient.service.getConfig("unknownkey");
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
    }
}
