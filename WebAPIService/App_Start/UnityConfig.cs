using DisprzCoreLibrary.NetFramework.Installer; 
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Http;
using Unity;
using Unity.Lifetime;
using Unity.WebApi;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Observables;
using WebApiService.Utils;
using WebGrease.Css.Extensions;

namespace WebApiService.App_Start
{
    /// <summary>
    /// Specifies the Unity configuration for the main container.
    /// </summary>
    public static class UnityConfig
    {
        private static UnityContainer _container { get; set; }
        public static ConcurrentDictionary<string, object> registrations { get; set; } = new ConcurrentDictionary<string, object>();
        public static ConcurrentDictionary<string, IEnumerable<object>> unityMultipleRegistrations { get; set; } = new ConcurrentDictionary<string, IEnumerable<object>>();

        public static void RegisterComponents()
        {
           _container = new UnityContainer();

            RegisterTypes(_container); 
            GlobalConfiguration.Configuration.DependencyResolver = new UnityDependencyResolver(_container);

           
        }
        #region Unity Container

        public static void SetContainerCache()
        {
            _container.Registrations.ForEach((a) =>
            {
                var type = a.RegisteredType;
                try
                { 
                    if (type != typeof(IUnityContainer) && type != typeof(IApplicationEvents)
                    && type != typeof(IModuleEvents) && 
                    type != typeof(IContentFolderEvents) && 
                    type != typeof(IContentFolderEvents) &&
                    type != typeof(IUserEvents) && 
                    type != typeof(ICertificate)
                    && !registrations.ContainsKey(type.Name))
                    {
                        registrations.TryAdd(type.Name, _container.Resolve(type));
                    }
                }
                catch (Exception ex)
                {

                }
            });
            unityMultipleRegistrations.TryAdd("IApplicationEvents", _container.ResolveAll<IApplicationEvents>());
            unityMultipleRegistrations.TryAdd("IModuleEvents", _container.ResolveAll<IModuleEvents>()); 
            unityMultipleRegistrations.TryAdd("IContentFolderEvents", _container.ResolveAll<IContentFolderEvents>()); 
            unityMultipleRegistrations.TryAdd("IUserEvents", _container.ResolveAll<IUserEvents>());
            unityMultipleRegistrations.TryAdd("ICertificate", _container.ResolveAll<ICertificate>());
        }

        /// <summary>
        /// Gets the configured Unity container.
        /// </summary>
        public static IUnityContainer GetConfiguredContainer()
        {
            return _container;
        }
        #endregion

        /// <summary>Registers the type mappings with the Unity container.</summary>
        /// <param name="container">The unity container to configure.</param>
        /// <remarks>There is no need to register concrete types such as controllers or API controllers (unless you want to 
        /// change the defaults), as Unity allows resolving a concrete type even if it was not previously registered.</remarks>
        public static void RegisterTypes(IUnityContainer container)
        {
            // NOTE: To load from web.config uncomment the line below. Make sure to add a Microsoft.Practices.Unity.Configuration to the using statements.
            // container.LoadConfiguration();

            // TODO: Register your types here
            // container.RegisterType<IProductRepository, ProductRepository>();
            container.RegisterType<IApplicationEvents, EventGrid>("eventGridActions");
            container.RegisterType<IApplicationEvents, LeaderBoardActions>("leaderBoardActions");
            container.RegisterType<IApplicationEvents, ApplicationEventsLogger>("applicationEventLogger");
            container.RegisterType<IApplicationEvents, IntegrationActions>("integrationActions");
            container.RegisterType<IApplicationEvents, ApplicationWebhookActions>("applicationWebhookActions"); 
            container.RegisterType<IModuleEvents, AzureIndexerActions>("azureIndexerActions");
            container.RegisterType<IModuleEvents, ModuleOperations>("ModuleOperations");

            container.RegisterType<IContentFolderEvents, ContentFolderOperations>("contentFolderOperations");

            container.RegisterType<IUserEvents, UserEventLogger>("userEventLogger");
            container.RegisterType<IUserEvents, AzureIndexerActions>("azureIndexerActions");
            container.RegisterType<IUserEvents, ModuleEventActions>("moduleEventActions");
            container.RegisterType<IUserEvents, ArtifactEventActions>("artifactEventActions");
            container.RegisterType<IUserEvents, ApplicationWebhookActions>("applicationWebhookActions");

            container.RegisterType<IApplicationEvents, ModuleCertificateActions>("moduleCertificateActions");
            container.RegisterType<IApplicationEvents, JourneyActions>("journeyActions");

            container.RegisterType<ICertificate, Certificate>("certificateActions");
            container.RegisterType<ISqlFileHelper, SqlFileHelper>();
            container.RegisterType<IAssemblyHelper, AssemblyHelper>();
            container.RegisterType<ISqlFileQueryHelper, SqlFileQueryHelper>();
            container.ConfigureCoreLibDependencies();
            
        }
        /// <summary>
        /// Resolve the respective service
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <returns></returns>
        public static T GetService<T>() where T : class
        {
           
            bool isInteractiveMode = Convert.ToBoolean(ConfigurationManager.AppSettings["isInteractiveMode"]);
            if (!isInteractiveMode)
            {
                object clsObject;
                  registrations.TryGetValue(typeof(T).Name,out clsObject);
                return  clsObject as T;
            }
            else
            {
                return _container.Resolve<T>();
            }

        }
        /// <summary>
        /// Resolve all services
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <returns></returns>
        public static IEnumerable<T> GetAllServices<T>() where T : class
        {
            bool isInteractiveMode = Convert.ToBoolean(ConfigurationManager.AppSettings["isInteractiveMode"]);
            if (!isInteractiveMode)
            {
                IEnumerable<object> clsObject;
                unityMultipleRegistrations.TryGetValue(typeof(T).Name, out clsObject);
                return  clsObject as IEnumerable<T>;
            }
            else
            {
                return _container.ResolveAll<T>();
            }
         
        }

    }
}
