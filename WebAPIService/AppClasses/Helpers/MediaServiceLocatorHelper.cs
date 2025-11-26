using System;
using System.Linq;
using System.Threading.Tasks;
using Microsoft.WindowsAzure.MediaServices.Client;

namespace WebApiService.AppClasses.Helpers
{
    public static class MediaServiceLocatorHelper
    {
        public static readonly TimeSpan DefaultExpirationTimeThreshold = TimeSpan.FromMinutes(5);
        public static async Task<ILocator> GetOrCreateAsync(this LocatorBaseCollection locators, LocatorType locatorType, IAsset asset, AccessPermissions permissions, TimeSpan duration, DateTime? startTime = null, TimeSpan? expirationThreshold = null)
        {
            MediaContextBase context = locators.MediaContext;

            ILocator assetLocator = context
                .Locators
                .Where(l => (l.AssetId == asset.Id) && (l.Type == locatorType))
                .OrderByDescending(l => l.ExpirationDateTime)
                .ToList()
                .Where(l => (l.AccessPolicy.Permissions & permissions) == permissions)
                .FirstOrDefault();

            if (assetLocator == null)
            {
                // If there is no locator in the asset matching the type and permissions, then a new locator is created.
                assetLocator = await context.Locators.CreateAsync(locatorType, asset, permissions, duration, startTime).ConfigureAwait(false);
            }
            else if (assetLocator.ExpirationDateTime <= DateTime.UtcNow.Add(expirationThreshold ?? DefaultExpirationTimeThreshold))
            {
                // If there is a locator in the asset matching the type and permissions but it is expired (or near expiration), then the locator is updated.
                await assetLocator.UpdateAsync(startTime, DateTime.UtcNow.Add(duration)).ConfigureAwait(false);
            }

            return assetLocator;
        }

        public static ILocator GetOrCreate(this LocatorBaseCollection locators, LocatorType locatorType, IAsset asset, AccessPermissions permissions, TimeSpan duration, DateTime? startTime = null, TimeSpan? expirationThreshold = null)
        {
            using (Task<ILocator> task = locators.GetOrCreateAsync(locatorType, asset, permissions, duration, startTime, expirationThreshold))
            {
                return task.Result;
            }
        }
    }
}