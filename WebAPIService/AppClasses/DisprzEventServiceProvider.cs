using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using DisprzEventCore.Helpers;
using DisprzEventCore.Extentions;
using Microsoft.Extensions.DependencyInjection;
using System.Configuration;
using Newtonsoft.Json;
using DisprzEventCore.Models;
using Microsoft.Extensions.Logging;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses
{
    public static class DisprzEventServiceProvider
    {
        private static ServiceProvider _disprzEventServiceProvider;
        private static ICloudEventHelper _cloudEventHelper;
        public static ServiceProvider EventServiceProvider
        {
            get
            {
                if (_disprzEventServiceProvider == null)
                {
                    List<string> serviceBusConnectionStrings = new List<string>();
                    var eventConfig = AppHelpers.getEventConfig();
                    var serviceBusDetails = eventConfig.ServiceBusDetails;
                    foreach (ServiceBusDetails topicDetail in serviceBusDetails)
                    {
                        serviceBusConnectionStrings.Add(topicDetail.ConnectionString);
                    }
                    var serviceCollection = new ServiceCollection();
                    serviceCollection.ConfigureDisprzEventCoreDependencies(serviceBusConnectionStrings);
                    serviceCollection.AddLogging(builder => builder
                        .AddProvider(new Log4NetProvider())
                        .AddFilter(level => level >= LogLevel.Warning)
                    );
                    _disprzEventServiceProvider = serviceCollection.BuildServiceProvider();
                }
                return _disprzEventServiceProvider;
            }
        }
        public static ICloudEventHelper CloudEventHelper
        {
            get
            {
                if (_cloudEventHelper == null)
                {
                    _cloudEventHelper = EventServiceProvider.GetService<ICloudEventHelper>();
                }
                return _cloudEventHelper;
            }
        }
    }
}