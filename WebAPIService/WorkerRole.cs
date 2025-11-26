using System;
using Microsoft.WindowsAzure.ServiceRuntime;
using Unity;
using WebApiService.App_Start;
using WebApiService.AppClasses.Helpers;

namespace WebApiService
{
    public class WorkerRole : RoleEntryPoint
    {
        private const string customTempPathResource = "CustomTempPath";

        public override bool OnStart()
        {
            if (AppHelpers.isCloudServiceDeployment())
            {
                string customTempPath = RoleEnvironment.GetLocalResource(customTempPathResource).RootPath;
                Environment.SetEnvironmentVariable("TMP", customTempPath);
                Environment.SetEnvironmentVariable("TEMP", customTempPath);
            }
            return base.OnStart();
        }

    }
}