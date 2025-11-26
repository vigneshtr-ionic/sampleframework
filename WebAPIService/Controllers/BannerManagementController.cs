using DisprzCommonLibrary.Models.Enums;
using DisprzCommonLibrary.Extensions;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Net;
using System.Web.Http;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Admin.BannerManagement;
using WebApiService.Errors;

namespace WebApiService.Controllers
{

    [SkilltronAuthFilter]
    public class BannerManagementController : AppApiController
    {
        [IsUserSuperAdmin]
        [HttpPost, Route("api/bannermanagement/deleteBanner")]
        public bool deleteBanner(BannerConfiguration bannerData)
        {
            // Set the new values in the DB entities

            var learnerLandingPageConfig = (from setting in Db.Application_Settings
                                            where setting.Setting_Id == (int)ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION
                                            select setting).FirstOrDefault();

            dynamic learnerLandingConfig = JsonConvert.DeserializeObject(learnerLandingPageConfig.Setting_Value);

            var bannerDetails = learnerLandingConfig["learnerLandingPage"]["default"]["banners"];
            var bannerDetailsString = JsonConvert.SerializeObject(bannerDetails);
            List<BannerConfiguration> bannerList = JsonConvert.DeserializeObject<List<BannerConfiguration>>(bannerDetailsString);

            //Delete image from blob
            if (bannerData.imageUrl.Contains(dbPointer.ToLower()))
            {
                AppHelpers.getIoHelper().deleteFilesFromBlobPath(bannerData.imageUrl, false, false);
            }

            if ((bannerData.imageUrl != bannerData.mobileImageUrl) && (!string.IsNullOrEmpty(bannerData.mobileImageUrl)) && (bannerData.mobileImageUrl.Contains(dbPointer.ToLower())))
            {
                AppHelpers.getIoHelper().deleteFilesFromBlobPath(bannerData.mobileImageUrl, false, false);
            }
            //Delete image from DB
            var bannerToDelete = bannerList.Single(banner => banner.imageUrl == bannerData.imageUrl);
            bannerList.Remove(bannerToDelete);

            string updatedBannersList = JsonConvert.SerializeObject(bannerList);
            learnerLandingConfig["learnerLandingPage"]["default"]["banners"] = JToken.Parse(JsonConvert.DeserializeObject(updatedBannersList).ToString());
            learnerLandingPageConfig.Setting_Value = JsonConvert.SerializeObject(learnerLandingConfig);

            // Delete any target audience associated with this Banner
            if (bannerData.bannerId > 0) {
                TargetAudienceDBHelper.deleteTargetAudienceCriteria(Db, bannerData.bannerId, (int)TargetAudienceEntityContextTypes.BANNERS);
            }

            // Trigger a save
            Db.SaveChanges();

            return true;
        }

        [IsUserSuperAdmin]
        [HttpPost, Route("api/bannermanagement/saveBanner")]
        public List<BannerConfiguration> saveBanner(BannerRequestDTO bannerConfigurationDetails)
        {
            var learnerLandingPageConfig = (from setting in Db.Application_Settings
                                            where setting.Setting_Id == (int)ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION
                                            select setting).FirstOrDefault();

            dynamic learnerLandingConfig = JsonConvert.DeserializeObject(learnerLandingPageConfig.Setting_Value);
            var bannerDetails = learnerLandingConfig["learnerLandingPage"]["default"]["banners"];
            List<BannerConfiguration> bannerList = new List<BannerConfiguration>();
            if (bannerDetails != null)
            {
                var bannerDetailsString = JsonConvert.SerializeObject(bannerDetails);
                bannerList = JsonConvert.DeserializeObject<List<BannerConfiguration>>(bannerDetailsString);
            }
            var isBannerNameExists = false;
            if (bannerConfigurationDetails.bannerData.bannerId == 0)
            {
                isBannerNameExists = bannerList.Any(banner => banner.bannerName.Trim().ToLower() == bannerConfigurationDetails.bannerData.bannerName.Trim().ToLower());
            }
            else
            {
                var filteredList = bannerList.Where(banner => banner.bannerId != bannerConfigurationDetails.bannerData.bannerId).ToList();
                isBannerNameExists = filteredList.Any(banner => banner.bannerName.Trim().ToLower() == bannerConfigurationDetails.bannerData.bannerName.Trim().ToLower());
            }
            if (isBannerNameExists)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "INVALID_INPUT", "Banner name already exists!");
            }

            var currentBannerPosition = -1;
            if (!string.IsNullOrEmpty(bannerConfigurationDetails.imageUrlToDelete))
            {
                var bannerToDelete = bannerList.Single(banner => banner.imageUrl == bannerConfigurationDetails.imageUrlToDelete);
                currentBannerPosition = bannerList.IndexOf(bannerToDelete);
                bannerList.Remove(bannerToDelete);
                if (bannerConfigurationDetails.imageUrlToDelete.Contains(dbPointer.ToLower()))
                {
                    if (bannerConfigurationDetails.bannerData.imageUrl.Contains("base64"))
                    {
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(bannerToDelete.imageUrl, false, false);
                    }
                    if ((bannerToDelete.imageUrl != bannerToDelete.mobileImageUrl) && !string.IsNullOrEmpty(bannerToDelete.mobileImageUrl)
                        && bannerConfigurationDetails.bannerData.mobileImageUrl.Contains("base64"))
                    {
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(bannerToDelete.mobileImageUrl, false, false);
                    }
                }
            }

            //Saving banner image to Blob
            var folderName = $"disprzbanners/{dbPointer.ToLower()}";
            if (!String.IsNullOrEmpty(bannerConfigurationDetails.bannerData.imageUrl) && bannerConfigurationDetails.bannerData.imageUrl.Contains("base64"))
            {
                if (!AppHelpers.isBase64String(bannerConfigurationDetails.bannerData.imageUrl))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                }
                string imageFileName = Guid.NewGuid().ToString();
                //Save the original file url in database
                var imagePath = AppHelpers.saveDataUriToFile(bannerConfigurationDetails.bannerData.imageUrl, folderName, new Size(0, 0),
                    $"{imageFileName}.png");
                bannerConfigurationDetails.bannerData.imageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(imagePath,false);
            }
            //Saving mobile banner image to Blob
            if (!String.IsNullOrEmpty(bannerConfigurationDetails.bannerData.mobileImageUrl) && bannerConfigurationDetails.bannerData.mobileImageUrl.Contains("base64"))
            {
                if (!AppHelpers.isBase64String(bannerConfigurationDetails.bannerData.mobileImageUrl))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
                }
                string imageFileName = Guid.NewGuid().ToString();
                //Save the original file url in database
                var mobileImagePath = AppHelpers.saveDataUriToFile(bannerConfigurationDetails.bannerData.mobileImageUrl, folderName, new Size(0, 0),
                    $"{imageFileName}.png");
                bannerConfigurationDetails.bannerData.mobileImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(mobileImagePath, false);
            }

            if (currentBannerPosition == -1)
            {
                // Means this is a new banner, so add at end
                bannerList.Add(bannerConfigurationDetails.bannerData);
            }
            else {
                bannerList.Insert(currentBannerPosition, bannerConfigurationDetails.bannerData);
            }

            // Assign banner IDs to elements, unassigned so far. Any new banners will get = max + 1.
            var i = 1;
            bannerList.ForEach(banner =>
            {
                if (banner.bannerId == 0)
                {
                    banner.bannerId = i++;
                    banner.bannerOrder = bannerList.Count();
                }
                else
                {
                    i = banner.bannerId + 1;
                }
            });

            learnerLandingConfig["learnerLandingPage"]["default"]["banners"] = JToken.Parse(JsonConvert.SerializeObject(bannerList));
            learnerLandingPageConfig.Setting_Value = JsonConvert.SerializeObject(learnerLandingConfig);

            if (bannerConfigurationDetails.bannerData.bannerId > 0) {
                TargetAudienceDBHelper.updateTargetAudienceCriteria(Db, bannerConfigurationDetails.bannerData.bannerId, 
                    (int) TargetAudienceEntityContextTypes.BANNERS, bannerConfigurationDetails.udfAssociations);
            }

            Db.SaveChanges();
            return bannerList;
        }

        [IsUserSuperAdmin]
        [HttpPost, Route("api/bannermanagement/updateBannersOrder")]
        public bool updateBannersOrder(List<BannerOrderUpdateDTO> updatedBannerOrderDetails)
        {
            var learnerLandingPageConfig = (from setting in Db.Application_Settings
                                            where setting.Setting_Id == (int)ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION
                                            select setting).FirstOrDefault();

            dynamic learnerLandingConfig = JsonConvert.DeserializeObject(learnerLandingPageConfig.Setting_Value);
            var bannerDetails = learnerLandingConfig["learnerLandingPage"]["default"]["banners"];
            var bannerDetailsString = JsonConvert.SerializeObject(bannerDetails);
            List<BannerConfiguration> bannerList = JsonConvert.DeserializeObject<List<BannerConfiguration>>(bannerDetailsString);
            foreach (var updatedBanner in updatedBannerOrderDetails)
            {
                var bannerToUpdate = bannerList.FirstOrDefault(b => b.bannerId == updatedBanner.bannerId);
                if (bannerToUpdate != null)
                {
                    bannerToUpdate.bannerOrder = updatedBanner.bannerOrder;
                }
            }
            learnerLandingConfig["learnerLandingPage"]["default"]["banners"] = JToken.Parse(JsonConvert.SerializeObject(bannerList));
            learnerLandingPageConfig.Setting_Value = JsonConvert.SerializeObject(learnerLandingConfig);
            Db.SaveChanges();
            return true;
        }

        [IsUserSuperAdmin]
        [HttpPost, Route("api/bannermanagement/updateBannersHeight")]
        public bool updateBannersHeight(BannerHeightUpdateDTO bannerHeightUpdateDetails)
        {
            var learnerLandingPageConfig = (from setting in Db.Application_Settings
                                            where setting.Setting_Id == (int)ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION
                                            select setting).FirstOrDefault();

            dynamic learnerLandingConfig = JsonConvert.DeserializeObject(learnerLandingPageConfig.Setting_Value);
            var learnerLandingConfigDefaultDetails = learnerLandingConfig["learnerLandingPage"]["default"];
            if (bannerHeightUpdateDetails?.bannerHeight != 0)
            {
                if (learnerLandingConfigDefaultDetails != null)
                {
                    if (learnerLandingConfigDefaultDetails.ContainsKey("bannerHeight"))
                    {
                        learnerLandingConfigDefaultDetails.bannerHeight = bannerHeightUpdateDetails.bannerHeight;
                    }
                    else
                    {
                        learnerLandingConfigDefaultDetails.Add("bannerHeight", bannerHeightUpdateDetails.bannerHeight);
                    }
                }
                
                learnerLandingConfig["learnerLandingPage"]["default"] = JToken.Parse(JsonConvert.SerializeObject(learnerLandingConfigDefaultDetails));
                learnerLandingPageConfig.Setting_Value = JsonConvert.SerializeObject(learnerLandingConfig);
                Db.SaveChanges();
                return true;
            }
            return false;
        }
    }
}
