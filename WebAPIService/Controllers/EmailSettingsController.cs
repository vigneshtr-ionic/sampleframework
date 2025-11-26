using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Common;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Drawing;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Helpers;
using System.Web.Mvc;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.EmailSettings;
using WebApiService.DTOs.MyJourney;
using WebApiService.Errors;
using WebApiService.SQLFiles;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
namespace WebApiService.Controllers
{
    public class EmailSettingsController : AppApiController
    {

        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public EmailSettingsController(ISqlFileHelper sqlFileHelper, IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        /// <summary>
        /// To get all the Email Preferences with the status [enabled/disabled]
        /// </summary>
        /// <returns></returns>
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/emailsettings/getAllEmailTypePreferences")]
        public List<EmailTypePreference> getAllEmailTypePreferences()
        {
            var emailPreferences = (from emailType in Db.Constants_Email_Types
                                    join clientSettings in Db.Client_Email_Settings on emailType.Email_Type_Id equals
                                        clientSettings.Email_Type_Id into clientSettingsCollectionset
                                    from clientSettingCollection in clientSettingsCollectionset.DefaultIfEmpty()
                                    select new EmailTypePreference
                                    {
                                        EmailTypeId = emailType.Email_Type_Id,
                                        EmailTypeDescription = emailType.Email_Type_Description,
                                        IsCustomized = (clientSettingCollection != null) && clientSettingCollection.Is_Customized,
                                        IsEnabled = (clientSettingCollection != null) && clientSettingCollection.Is_Enabled,
                                        ConfigurationMetaData = emailType.Configuration_MetaData,
                                        localeSettings = emailType.Locale_Settings
                                    }).ToList();

            // Get translations from Lokalise
            var textTranslations = AppHelpers.getTranslationsForSkilltronDBObjects("Constants_Email_Types", currLanguage, dbPointer);

            emailPreferences.ForEach(e =>
            {
                e.textTranslations = textTranslations;
                e.initLocale(currLanguage);
            });

            foreach (var item in emailPreferences)
            {
                if(item.EmailTypeId == (int)EmailTemplateTypes.JOURNEY_SUMMARY)
                {
                    if (!String.IsNullOrWhiteSpace(item.ConfigurationMetaData))
                    {
                        JObject jObject = JObject.Parse(item.ConfigurationMetaData);
                        List<int> specificJourneys = jObject["specificJourneys"]?.ToObject<List<int>>() ?? new List<int>();
                        if (specificJourneys.Any())
                        {
                            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                            {

                               var journeyInfoList = _sqlFileHelper.ExecuteQuery<List<JourneyInfo>>(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetJourneyInfo), queries =>
                                            {
                                                return _dapperHelper.QueryList<JourneyInfo>(queries, new { jsonIds = JsonConvert.SerializeObject(specificJourneys) }, Db.DbPointer);
                                            });
                                jObject["specificJourneys"] = new JArray(specificJourneys.OrderBy(x=>x));
                                jObject["selectedJourneys"] = JArray.Parse(JsonConvert.SerializeObject(journeyInfoList.OrderBy(x => x.journeyId)));
                                jObject["specificJourneyNames"] = new JArray(journeyInfoList.OrderBy(x => x.journeyId).Select(x=> x.journeyName));

                                item.ConfigurationMetaData = JsonConvert.SerializeObject(jObject);
                            }
                        }
                    }
                    break;
                }
            }
            return emailPreferences;
        }

        /// <summary>
        /// To Save/Update the Email Preference detail of the Client
        /// </summary>
        /// <param name="saveEmailRequest"></param>
        /// <returns></returns>
        [DoesUserHasAdminContext]
        [HttpPost, Route("api/emailsettings/saveClientEmailPreference")]
        public bool saveClientEmailPreference(EmailTypePreference saveEmailRequest)
        {
            var isCreation = false;
            var clientEmailTypePreference =
                Db.Client_Email_Settings.FirstOrDefault(a => a.Email_Type_Id == saveEmailRequest.EmailTypeId);
            if (clientEmailTypePreference == null)
            {
                clientEmailTypePreference = Db.Client_Email_Settings.Create();
                isCreation = true;
                ///Columns are not null field, adding empty string for column for prevent error
                clientEmailTypePreference.Email_Subject = "";
                clientEmailTypePreference.Email_Header_Text = "";
                clientEmailTypePreference.Email_Footer_Text = "";
                clientEmailTypePreference.Email_Footer_Image = "";
            }
            clientEmailTypePreference.Updated_On = DateTime.UtcNow;
            clientEmailTypePreference.Email_Type_Id = saveEmailRequest.EmailTypeId;
            clientEmailTypePreference.Is_Enabled = saveEmailRequest.IsEnabled ?? true;
            clientEmailTypePreference.Is_Customized = saveEmailRequest.IsCustomized ?? true;
            clientEmailTypePreference.Template_File_Path = saveEmailRequest.TemplateFilePath;
            if (!String.IsNullOrEmpty(saveEmailRequest.EmailSubject))
            {
                clientEmailTypePreference.Email_Subject = saveEmailRequest.EmailSubject;
            }
            if (!String.IsNullOrEmpty(saveEmailRequest.EmailHeaderText))
            {
                clientEmailTypePreference.Email_Header_Text = saveEmailRequest.EmailHeaderText;
            }
            if (!String.IsNullOrEmpty(saveEmailRequest.EmailFooterText))
            {
                clientEmailTypePreference.Email_Footer_Text = saveEmailRequest.EmailFooterText;
            }
            if (isCreation)
            {
                Db.Client_Email_Settings.Add(clientEmailTypePreference);
            }

            Db.SaveChanges();
            return true;
        }

        /// <summary>
        /// To save enable/disable status of each EmailTypePreference
        /// </summary>
        /// <param name="saveEmailStatusRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/emailsettings/saveEmailPreferenceStatus")]
        public bool saveEmailPreferenceStatus(EmailTypePreference saveEmailStatusRequest)
        {
            var clientEmailTypePreference =
                Db.Client_Email_Settings.FirstOrDefault(a => a.Email_Type_Id == saveEmailStatusRequest.EmailTypeId);

            if (clientEmailTypePreference == null)
            {
                clientEmailTypePreference = Db.Client_Email_Settings.Create();
                clientEmailTypePreference.Email_Type_Id = saveEmailStatusRequest.EmailTypeId;
                clientEmailTypePreference.Email_Subject = "";
                clientEmailTypePreference.Email_Header_Text = "";
                clientEmailTypePreference.Email_Footer_Text = "";
                clientEmailTypePreference.Email_Footer_Image = "";
                Db.Client_Email_Settings.Add(clientEmailTypePreference);
            }
            clientEmailTypePreference.Updated_On = DateTime.UtcNow;
            clientEmailTypePreference.Is_Enabled = saveEmailStatusRequest.IsEnabled ?? true;
            clientEmailTypePreference.Is_Customized = saveEmailStatusRequest.IsCustomized ?? true;
            Db.SaveChanges();
            return true;
        }

        /// <summary>
        /// To save email footer settings
        /// </summary>
        /// <param name="emailFooterSettings"></param>
        /// <returns></returns>
        [DoesUserHasAdminContext]
        [HttpPost, Route("api/emailsettings/saveEmailFooterSettings")]
        public bool saveEmailFooterSettings(FooterImageRequestDTO footerImageRequest)
        {
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var imagePath = AppHelpers.saveDataUriToFile(footerImageRequest.emailFooterImageUrl, "EmailFooterImages", new Size(0, 0));
                var logo = AppHelpers.getIoHelper().getAbsoluteUrl(imagePath, false);

                _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.SaveEmailFooterSettings), queries =>
                {
                    return _dapperHelper.Execute(queries, new { footerImageRequest.imageAlignment, logo }, Db.DbPointer);
                });
            }

            return true;
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/emailsettings/getEmailFooterSettings")]
        public FooterImageRequestDTO getEmailFooterSettings()
        {
            FooterImageRequestDTO emailFooterSettings = new FooterImageRequestDTO();
            var organizationInformation = Db.Organization_Information.FirstOrDefault();
            var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
            var emailServiceConfiguration = systemConfig.EmailServiceConfiguration;
            if (emailServiceConfiguration != null)
            {
                emailFooterSettings.imageAlignment = emailServiceConfiguration.FooterImageAlignment;
            }

            emailFooterSettings.emailFooterImageUrl = organizationInformation.Logo;
            return emailFooterSettings;
        }

        [DoesUserHasTrainerOrAdminContext]
        [HttpGet, Route("api/emailsettings/getEmailPreferenceDetail/{id}")]
        public EmailTypePreference getEmailPreferenceDetail(int id)
        {
            var clientEmailSettingsDetail = (from preferenceTypeDetail in Db.Constants_Email_Types
                                             join clientEmailSettings in Db.Client_Email_Settings on preferenceTypeDetail.Email_Type_Id equals clientEmailSettings.Email_Type_Id into clientEmailPreferenceCollection
                                             from clientEmailPreference in clientEmailPreferenceCollection.DefaultIfEmpty()
                                             where preferenceTypeDetail.Email_Type_Id.Equals(id)
                                             select new EmailTypePreference
                                             {
                                                 EmailTypeDescription = preferenceTypeDetail.Email_Type_Description,
                                                 EmailTypeId = preferenceTypeDetail.Email_Type_Id,
                                                 EmailPlaceHolders = preferenceTypeDetail.Email_Placeholders,
                                                 EmailSubject = (clientEmailPreference != null && clientEmailPreference.Is_Customized && clientEmailPreference.Email_Subject != "") ? clientEmailPreference.Email_Subject : preferenceTypeDetail.Email_Subject,
                                                 EmailHeaderText = (clientEmailPreference != null && clientEmailPreference.Is_Customized && clientEmailPreference.Email_Header_Text != "") ? clientEmailPreference.Email_Header_Text : preferenceTypeDetail.Email_Header_Text,
                                                 EmailFooterText = (clientEmailPreference != null && clientEmailPreference.Is_Customized && clientEmailPreference.Email_Footer_Text != "") ? clientEmailPreference.Email_Footer_Text : preferenceTypeDetail.Email_Footer_Text,
                                                 EmailFooterImageUrl = (clientEmailPreference != null && clientEmailPreference.Is_Customized && clientEmailPreference.Email_Footer_Image != "") ? clientEmailPreference.Email_Footer_Image : preferenceTypeDetail.Email_Footer_Image,
                                                 IsCustomized = clientEmailPreference != null && clientEmailPreference.Is_Customized,
                                                 IsEnabled = clientEmailPreference != null && clientEmailPreference.Is_Enabled,
                                                 TemplateFilePath = preferenceTypeDetail.Template_File_Path,
                                                 localeSettings = preferenceTypeDetail.Locale_Settings
                                             }).FirstOrDefault();

            if (clientEmailSettingsDetail != null)
            {
                clientEmailSettingsDetail.initLocale(currLanguage);

                if (!clientEmailSettingsDetail.EmailFooterImageUrl.StartsWith("http"))
                {
                    clientEmailSettingsDetail.EmailFooterImageUrl =
                        AppHelpers.getIoHelper().getAbsoluteUrl(clientEmailSettingsDetail.EmailFooterImageUrl, false);
                }
                var emailServiceConfiguration = DBEntityHelper.getSystemConfiguration(Db).EmailServiceConfiguration;
                if (emailServiceConfiguration != null && !string.IsNullOrEmpty(emailServiceConfiguration.FooterImageAlignment))
                {
                    clientEmailSettingsDetail.EmailFooterAlignment = emailServiceConfiguration.FooterImageAlignment;
                }
            }

            return clientEmailSettingsDetail;
        }

        /// <summary>
        /// Delete client email settings
        /// </summary>
        /// <param name="id"></param>
        /// <returns></returns>
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/emailsettings/revertEmailPreferenceToDefault/{id}")]
        public EmailTypePreference revertEmailPreferenceToDefault(int id)
        {
            if (id == 0)
            {
                return null;
            }
            var clientEmailPreference = Db.Client_Email_Settings.FirstOrDefault(a => a.Email_Type_Id == id);
            if (clientEmailPreference != null)
            {
                if (!string.IsNullOrEmpty(clientEmailPreference.Email_Footer_Image))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(clientEmailPreference.Email_Footer_Image, false, false);
                }
                clientEmailPreference.Is_Customized = false;
                clientEmailPreference.Email_Subject = "";
                clientEmailPreference.Email_Header_Text = "";
                clientEmailPreference.Email_Footer_Text = "";
                clientEmailPreference.Email_Footer_Image = "";
                clientEmailPreference.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();
            }

            var constantEmailDetail = getEmailPreferenceDetail(id);

            return constantEmailDetail;
        }


        /// <summary>
        /// 
        /// </summary>
        /// <param name="previewEmailTypePreference"></param>
        /// <returns></returns>
        [HttpPost, Route("api/emailsettings/fetchEmailTemplateString")]
        public HttpResponseMessage fetchEmailTemplateString(EmailTypePreference previewEmailTypePreference)
        {
            if (previewEmailTypePreference.EmailTypeId == 0)
            {
                return null;
            }
            var emailType = DBEntityHelper.getEmailTypePreference(previewEmailTypePreference.EmailTypeId, Db);
            previewEmailTypePreference.TemplateFilePath = emailType.TemplateFilePath;
            if (!string.IsNullOrEmpty(emailType.EmailFooterAlignment))
            {
                previewEmailTypePreference.EmailFooterAlignment = emailType.EmailFooterAlignment;
            }
            previewEmailTypePreference.EmailFooterImageUrl = emailType.EmailFooterImageUrl;
            EmailHelper emailHelper = new EmailHelper(previewEmailTypePreference, "", "");
            var emailTemplateString = emailHelper.generateEmailPreview();
            var emailTemplateResponse = this.Request.CreateResponse(HttpStatusCode.OK);
            emailTemplateResponse.Content = new StringContent(emailTemplateString, Encoding.UTF8);
            return emailTemplateResponse;
        }


        [DoesUserHasAdminContext]
        [HttpPost, Route("api/emailsettings/saveEmailSettings")]
        public bool saveEmailSettings(EmailTypePreference emailTypePreference)
        {
            try
            {
                if (emailTypePreference.EmailTypeId == 0)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No Email Type Id Provided");
                }
                var currentEmailRow = Db.Constants_Email_Types.FirstOrDefault(a => a.Email_Type_Id == emailTypePreference.EmailTypeId);
                if (currentEmailRow != null)
                {
                    //Modifying the settings in db with updated config
                    currentEmailRow.Configuration_MetaData = emailTypePreference.ConfigurationMetaData;
                    Db.SaveChanges();
                    return true;
                }
                return false;
            }
            catch(System.Data.Entity.Validation.DbEntityValidationException sqlEx) // this will occur if they mapp more or lenghty named journey in the periodic journey remainder 
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_011.ErrorCode, APIResponseErrors.DIS_Common_011.Message);
            }
            catch (Exception ex)
            {
                throw APIResponseErrors.DynamicMessage(ex.Message).CustomException(HttpStatusCode.InternalServerError);
            }

        }
    }
}