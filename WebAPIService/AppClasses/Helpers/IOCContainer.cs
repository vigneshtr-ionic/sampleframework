using System.Collections.Generic;
using Unity;
using WebApiService.App_Start;


namespace WebApiService.AppClasses.Helpers
{
    public static class IOCContainer
    {
        public static IEnumerable<T> getAll<T>() where T : class
        {
            return UnityConfig.GetAllServices<T>();
        }

        public static T get<T>(string type)
        {
            var container = UnityConfig.GetConfiguredContainer();
            return container.Resolve<T>(type);
        }
    }
}