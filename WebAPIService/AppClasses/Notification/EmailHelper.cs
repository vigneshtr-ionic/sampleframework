using System;
using System.Collections.Generic;
using System.Configuration;
using System.Net;
using System.Net.Mail;
using System.Net.Mime;
using System.Text;
using Mustache;
using Newtonsoft.Json;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification.emailtemplatehandlers;
using WebApiService.AppClasses.Notification.EmailTemplateHandlers;
using WebApiService.DTOs.Admin.EmailSettings;
using System.IO;
using WebApiService.DbModels;
using System.Linq;
using Amazon.SimpleEmail;
using Amazon.SimpleEmail.Model;
using MimeKit;
using WebApiService.DTOs.Corporate;
using System.Text.RegularExpressions;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs._360Feedback;
using WebApiService.Models;
using MimeKit.Text;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DisprzCommonLibrary.Models.Enums;
using System.Threading;
using System.Net.Sockets;
using Polly;

namespace WebApiService.AppClasses.Notification
{
    public class EmailHelper
    {

        public EmailTypePreference emailTemplate;
        private string _fromTitle;
        private string _fromAddress;
        private readonly string ORACLE_EMAIL_PROVIDER = "oracle";
        public EmailHelper(EmailTypePreference emailTemplateDetail, string fromTitle, string fromAddress)
        {
            emailTemplate = emailTemplateDetail;
            _fromTitle = fromTitle;
            _fromAddress = fromAddress;
        }

        public string generateEmailPreview()
        {
            IEmailTemplateHandler templateHandler = null;

            switch ((EmailTemplateTypes)this.emailTemplate.EmailTypeId)
            {
                case EmailTemplateTypes.LEARNER_SKILL_ASSIGNMENT_INVITE:
                    templateHandler = new LearnerSkillAssignmentEmail();
                    break;
                case EmailTemplateTypes.LEARNER_MODULE_PUBLISHED_INTIMATION:
                case EmailTemplateTypes.SELFPACED_SELF_ENROLLMENT_NOTIFICATION:
                case EmailTemplateTypes.MOOC_MODULE_PUBLISHED_NOTIFICATION:
                    templateHandler = new LearnerSelfPacedModulePublishedEmail();
                    break;
                case EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE:
                case EmailTemplateTypes.PRESENTER_LIVE_SESSION_INVITE:
                case EmailTemplateTypes.MODERATOR_LIVE_SESSION_INVITE:
                case EmailTemplateTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION:
                case EmailTemplateTypes.LEARNER_LIVE_SESSION_UPDATE:
                case EmailTemplateTypes.PRESENTER_LIVE_SESSION_UPDATE:
                case EmailTemplateTypes.MODERATOR_LIVE_SESSION_UPDATE:
                case EmailTemplateTypes.LEARNER_LIVE_SESSION_DELETE:
                case EmailTemplateTypes.PRESENTER_LIVE_SESSION_DELETE:
                case EmailTemplateTypes.MODERATOR_LIVE_SESSION_DELETE:
                    templateHandler = new LearnerLiveSessionInviteEmail();
                    break;
                case EmailTemplateTypes.LEARNER_LIVE_SESSION_STARTED_INTIMATION:
                    templateHandler = new LearnerLiveSessionStartedEmail();
                    break;
                case EmailTemplateTypes.NEW_USER_WELCOME_NOTIFICATION:
                case EmailTemplateTypes.SECURE_USER_ACCOUNT_CREATED:
                    templateHandler = new NewUserWelcomeNotification();
                    break;
                case EmailTemplateTypes.FORGOT_PASSWORD_NOTIFICATION:
                case EmailTemplateTypes.FORGOT_USERNAME_EMAIL:
                case EmailTemplateTypes.PASSWORD_RESET_LINK_EMAIL:
                case EmailTemplateTypes.PASSWORD_EXPIRED_NOTIFICATION:
                    templateHandler = new ForgotPasswordNotification();
                    break;
                case EmailTemplateTypes.DAILY_USAGE_REPORT_EMAIL:
                    templateHandler = new DailyUsageReportEmail();
                    break;
                case EmailTemplateTypes.WEEKLY_USAGE_REPORT_EMAIL:
                    templateHandler = new WeeklyUsageReportEmail();
                    break;
                case EmailTemplateTypes.UPCOMING_CLASSES_EMAIL_FOR_TEACHERS:
                case EmailTemplateTypes.UPCOMING_CLASSES_EMAIL_FOR_STUDENTS:
                    templateHandler = new UpcomingClassesEmail();
                    break;
                case EmailTemplateTypes.END_OF_CLASS_EMAIL:
                    templateHandler = new EndOfclassReportEmail();
                    break;
                case EmailTemplateTypes.EMAIL_VERIFICATION:
                    templateHandler = new EmailVerification();
                    break;
                case EmailTemplateTypes.CLASSROOM_MODULE_LEARNER_SELF_ENROL_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_STATUS_CHANGED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED:
                case EmailTemplateTypes.CLASSROOM_MODULE_SELF_ENROLL_NOTIFICATION:

                case EmailTemplateTypes.CLASSROOM_MODULE_BATCH_CREATED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_PUBLISH_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE:
                case EmailTemplateTypes.CLASSROOM_MODULE_NOMINATION_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_NOMINATED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_OPEN_SPOT_AVAILABLE_FOR_NOMINATED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_BATCH_INVITE:
                case EmailTemplateTypes.CLASSROOM_MODULE_POST_READ_NOTIFICATION:
                    templateHandler = new ClassroomEmailNotification();
                    break;
                case EmailTemplateTypes.CLASSROOM_MODULE_SELF_ENROLL_WAITLIST_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_DELETE:
                case EmailTemplateTypes.CLASSROOM_MODULE_BATCH_DELETED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_LEARNER_REMOVED_NOTIFICATION:
                case EmailTemplateTypes.CLASSROOM_INSTRUCTOR_REMOVED_NOTIFICATION:
                    templateHandler = new ClassroomNotificationWithoutBatch();
                    break;
                case EmailTemplateTypes.MODULE_DUE_REMINDER_NOTIFICATION:
                    templateHandler = new ModuleDueReminderEmail();
                    break;
                case EmailTemplateTypes.MODULE_SUMMARY:
                    templateHandler = new ModuleSummaryEmail();
                    break;
                case EmailTemplateTypes.MODULE_UNENROLL:
                case EmailTemplateTypes.MODULE_PROGRESS_RESET:
                case EmailTemplateTypes.MODULE_DUEDATE_CHANGE:
                case EmailTemplateTypes.SELFPACED_MODULE_COMPLETION_REMINDER:
                case EmailTemplateTypes.MOOC_COMPLETION_REMINDER:
                    templateHandler = new SelfPacedModuleChangesNotificationEmail();
                    break;
                case EmailTemplateTypes.JOURNEY_ASSIGNED_NOTIFICATION:
                    templateHandler = new JourneyAssignedNotification();
                    break;
                case EmailTemplateTypes.JOURNEY_REMINDER_NOTIFICATION:
                    templateHandler = new JourneyRemainderNotification();
                    break;
                case EmailTemplateTypes.JOURNEY_UNASSIGNED_NOTIFICATION:
                    templateHandler = new JourneyUnassignedNotification();
                    break;
                case EmailTemplateTypes.LEARNER_RECOMMENDATION_EMAIL:
                    templateHandler = new LearnerRecommendationEmail();
                    break;
                case EmailTemplateTypes.JOURNEY_UPDATED_NOTIFICATION:
                    templateHandler = new JourneyUpdatedNotification();
                    break;
                case EmailTemplateTypes.ASSIGNMENT_GRADING_INVITE:
                    templateHandler = new AssignmentGradingInviteEmail();
                    break;
                case EmailTemplateTypes.ASSIGNMENT_SUBMITTED_NOTIFICATION:
                    templateHandler = new AssignementResponseReceived();
                    break;
                case EmailTemplateTypes.ASSIGNMENT_GRADED_NOTIFICATION:
                    templateHandler = new AssignmentGradeReceivedEmail();
                    break;
                case EmailTemplateTypes.ASSIGN_MANAGER_LEVEL_EVALUATION:
                case EmailTemplateTypes.ASSIGN_PEER_LEVEL_EVALUATION:
                case EmailTemplateTypes.ASSIGN_REPORTEE_EVALUATION:
                case EmailTemplateTypes.ASSIGN_SELF_EVALUATION:
                case EmailTemplateTypes.REMINDER_MANAGER_LEVEL_EVALUATION:
                case EmailTemplateTypes.REMINDER_PEER_LEVEL_EVALUATION:
                case EmailTemplateTypes.REMINDER_REPORTEE_EVALUATION:
                case EmailTemplateTypes.REMINDER_SELF_EVALUATION:
                    templateHandler = new Feedback360EmailTemplate();
                    break;
                case EmailTemplateTypes.ASSIGN_SURVEY:
                case EmailTemplateTypes.REMINDER_STANDALONE_SURVEY:
                    templateHandler = new SurveyPreviewEmailTemplate();
                    break;
                case EmailTemplateTypes.USER_NAME_CHANGE_NOTIFICATION:
                    templateHandler = new UserNameUpdateNotification();
                    break;
                case EmailTemplateTypes.QUIZ_SCORE_CHANGED_NOTIFICATION:
                    templateHandler = new QuizScoreChangedEmail();
                    break;
                case EmailTemplateTypes.JOURNEY_SUMMARY:
                    templateHandler = new JourneySummaryEmail();
                    break;
                case EmailTemplateTypes.BUZZ_POST_NOTIFICATION:
                    templateHandler = new BuzzPostNotification();
                    break;
                case EmailTemplateTypes.LEARNER_JOURNEY_CERTIFICATE:
                    templateHandler = new LearnerJourneyCertificate();
                    break;
                case EmailTemplateTypes.SELF_JOURNEY_ASSIGNMENT:
                    templateHandler = new SelfJourneyAssignmentNotification();
                    break;
                case EmailTemplateTypes.UNUSED_USER_NOTIFICATION:
                    templateHandler = new UnusedUserNotification();
                    break;
                case EmailTemplateTypes.CLASSROOM_MODULE_CERTIFICATE_NOTIFICATION:
                    templateHandler = new ClassroomModuleNotification();
                    break;
                case EmailTemplateTypes.SELFPACED_MODULE_CERTIFICATE_NOTIFICATION:
                    templateHandler = new SelfpacedModuleNotification();
                    break;
                case EmailTemplateTypes.LAUNCH_DRIP_NOTIFICATION:
                    templateHandler = new LaunchDayEmail();
                    break;
                case EmailTemplateTypes.CONTENT_RETIREMENT_TRAINER:
                    templateHandler = new ContentRetirementTrainerEmail();
                    break;
                case EmailTemplateTypes.CONTENT_RETIREMENT_ADMIN:
                    templateHandler = new ContentRetirementAdminEmail();
                    break;
                case (EmailTemplateTypes)105:
                    templateHandler = new OJTCompletionNotification();
                    break;
                case (EmailTemplateTypes)106:
                    templateHandler = new ReportHubExportProcessedEmail();
                    break;
                case (EmailTemplateTypes)107:
                    templateHandler = new ReportHubExportProcessedEmail();
                    break;
            }

            string emailPreviewString = "";
            if (templateHandler != null)
            {
                Object previewData = templateHandler.getSampleDataForPreviewGeneration();
                emailPreviewString = getEmailBody(previewData);
                // Use previewData to generate emailPreviewString using mustache#
            }

            return emailPreviewString;
        }

        public bool sendEmail(List<EmailRecipients> recipients, Object data, string dbPointer, List<Attachment> attachments = null, List<EmailRecipients> bccRecepient = null, bool skipBlacklistedEmails = false)
        {
            try
            {
                var newmsg = new MailMessage()
                {
                    Subject = getEmailSubject(data),
                    Body = getEmailBody(data)
                };

                var message = new MimeMessage();
                message.From.Add(new MailboxAddress(_fromTitle, _fromAddress));

                foreach (var recepient in recipients)
                {
                    if (AppHelpers.IsValidEmail(recepient.emailAddress))
                    {
                        message.To.Add(new MailboxAddress(recepient.displayName, recepient.emailAddress));
                    }
                    foreach (var cc in recepient.ccAddresses)
                    {
                        if (!string.IsNullOrEmpty(cc) && AppHelpers.IsValidEmail(cc))
                        {
                            message.Cc.Add(new MailboxAddress("", cc));
                        }
                    }
                }

                if (message.To.Count == 0)
                {
                    //No need to send email as there is no valid email address to send
                    return false;
                }
                if (bccRecepient != null && bccRecepient.Count > 0)
                {
                    bccRecepient.ForEach(s =>
                    {
                        if (AppHelpers.IsValidEmail(s.emailAddress))
                        {
                            message.Bcc.Add(new MailboxAddress(s.displayName, s.emailAddress));
                        }
                    });
                }

                message.Subject = newmsg.Subject;
                var builder = new CustomEmailBodyBuilder();
                builder.HtmlBody = newmsg.Body;
                if (attachments != null && attachments.Count > 0)
                {
                    foreach (var attachment in attachments)
                    {

                        if (attachment.ContentDisposition.Inline)
                        {
                            var filePath = attachment.Name;
                            var image = builder.LinkedResources.Add(filePath);
                            image.ContentId = Guid.NewGuid().ToString();
                            builder.HtmlBody = newmsg.Body + @"<table align='center'><img style='width:100%' src='cid:" + image.ContentId + @"'/></table>";
                        }
                        else
                        {
                            attachment.ContentStream.Seek(0, SeekOrigin.Begin); // This is needed when a single attachment stream is send for multiple users. For example when a buzzpost attachment is send to multiple users.
                            builder.Attachments.Add(attachment.Name, attachment.ContentStream);
                        }
                    }
                }

                message.Body = builder.ToMessageBody();

                try
                {
                    LogHelper.logInfo($"Sending '{newmsg.Subject}' email to {recipients[0].emailAddress}", new { data = data });
                    var emailRegion = AppHelpers.GetEmailRegion(dbPointer);
                    if(!string.IsNullOrWhiteSpace(emailRegion) && emailRegion.ToLower() == ORACLE_EMAIL_PROVIDER.ToLower()) 
                    {
                        sendEmailFromOracleCI(message, dbPointer);
                    }
                    else
                    {
                        var stream = new MemoryStream();
                        message.WriteTo(stream);
                        var sendRequest = new SendRawEmailRequest { RawMessage = new RawMessage { Data = stream } };

                        SendRawEmail(sendRequest, message, emailRegion, dbPointer, this.emailTemplate.EmailTypeId, skipBlacklistedEmails);
                    }
                    return true;
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Error on sending email", ex, new { recepient = recipients, data = data });
                    return false;
                }
            }
            catch (Exception e)
            {
                LogHelper.logError("Error on formating email", e, new { recepient = recipients, data = data });
                return false;
            }
        }

        public static void SendRawEmail(SendRawEmailRequest sendRequest, MimeMessage message, string awsRegion, string dbPointer, int emailTypeId, bool skipBlacklistedEmails = false)
        {
            var webClient = new WebClient
            {
                Headers =
                    {
                        ["Content-type"] = "application/json",
                        ["x-api-key"] = CustomConfigurationProvider.AppSettings("EmailQueueServiceApiKey")
                    },
                Encoding = Encoding.UTF8
            };
            var response = webClient.UploadString(
                CustomConfigurationProvider.AppSettings("EmailQueueServiceEndPoint"),
                JsonConvert.SerializeObject(new
                {
                    from = message.From.Cast<MailboxAddress>().Select(m => new
                    {
                        label = m.Name,
                        address = m.Address
                    }).FirstOrDefault(),
                    to = message.To
                        .Concat(message.Bcc)
                        .Concat(message.Cc)
                        .Cast<MailboxAddress>().Select(
                        m => new
                        {
                            label = m.Name,
                            address = m.Address
                        }
                    ),
                    subject = message.Subject,
                    rawContent = Convert.ToBase64String(sendRequest.RawMessage.Data.ToArray()),
                    awsRegion,
                    dbPointer = dbPointer.ToLower(),
                    type = emailTypeId.ToString()
                })
            );
        }
        /// <summary>
        /// Send email via SMTP
        /// </summary>
        /// <param name="message"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public bool sendEmailFromOracleCI(MimeMessage message, string dbPointer)
        {
            try
            {
                var SmtpCredentials = AppHelpers.GetSmtpCredential(dbPointer);

                if (SmtpCredentials == null || string.IsNullOrWhiteSpace(SmtpCredentials.Host))
                {
                    throw new Exception("SMTP credentials not found in the database");
                }

                // email retry count and delays
                int.TryParse(CustomConfigurationProvider.AppSettings("EmailRetryCount")?? "5", out int maxRetries);
                int.TryParse(CustomConfigurationProvider.AppSettings("EmailRetryInitialDelay") ?? "2000", out int initialDelayMilliseconds);
                int.TryParse(CustomConfigurationProvider.AppSettings("EmailRetryMaxDelay") ?? "21000", out int maxDelayMilliseconds);

                // Define Polly retry policy with exponential backoff
                var retryPolicy = Policy
                    .Handle<Exception>(ex => IsTransientNetworkOrSmtpError(ex))
                    .WaitAndRetry(
                        retryCount: maxRetries,
                        sleepDurationProvider: attempt =>
                {
                            int delay = Math.Min(initialDelayMilliseconds * (int)Math.Pow(2, attempt - 1), maxDelayMilliseconds);
                            return TimeSpan.FromMilliseconds(delay);
                        },
                        onRetry: (exception, timeSpan, retryCount, context) =>
                    {
                            LogHelper.logTrace($"Retry {retryCount} after {timeSpan.TotalMilliseconds}ms due to: {exception.Message}", null, dbPointer);
                        });

                // Execute the email sending within the Polly retry policy
                retryPolicy.Execute(() =>
                {
                        using (var smtpClient = new MailKit.Net.Smtp.SmtpClient())
                        {
                            smtpClient.Connect(SmtpCredentials.Host, Convert.ToInt32(SmtpCredentials.Port), false);
                            smtpClient.Authenticate(SmtpCredentials.UserName, SmtpCredentials.Password);
                            var smtpResponse = smtpClient.Send(message);
                            smtpClient.Disconnect(true);

                            LogHelper.logTrace($"Email request sent - {message.Subject} to {message.To[0]}", new { data = smtpResponse }, dbPointer);
                        }
                });
                return true;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error on sending email", ex, new { message });
                return false;
            }
        }
        /// <summary>
        /// Check whether exception is transient smtp error or network error
        /// </summary>
        /// <param name="ex"></param>
        /// <returns></returns>
        private static bool IsTransientNetworkOrSmtpError(Exception ex)
        {
            if (ex is MailKit.Net.Smtp.SmtpCommandException smtpEx)
            {
                int statusCode = (int)smtpEx.StatusCode;
                if (statusCode >= 400 && statusCode < 500)
                {
                    return true;
                }
            }
            return ex is MailKit.Net.Smtp.SmtpProtocolException || ex is IOException || ex is TimeoutException || ex is SocketException;
        }

        private static int getSleepDuration(int currentTry, int minSleepMillis, int maxSleepMillis)
        {
            currentTry = Math.Max(0, currentTry);
            int currentSleepMillis = (int)(minSleepMillis * Math.Pow(2, currentTry));
            return Math.Min(currentSleepMillis, maxSleepMillis);
        }

        private List<dynamic> getwhitelistedEmailaddresses(List<EmailRecipients> recipients)
        {
            try
            {

                var webClient = new WebClient
                {
                    Headers =
                    {
                        ["Content-type"] = "application/json",
                        ["x-api-key"] = CustomConfigurationProvider.AppSettings("EmailBlacklistStatusServiceApiKey")
                    },
                    Encoding = Encoding.UTF8
                };

                var response = webClient.UploadString(
                    CustomConfigurationProvider.AppSettings("EmailBlacklistStatusServiceEndPoint"),
                    JsonConvert.SerializeObject(new
                    {
                        action = "STATUS",
                        emails = recipients.Select(l => l.emailAddress).ToList()
                    })
                );

                return JsonConvert.DeserializeObject<List<dynamic>>(response).Where(l => !(bool)l.isBlacklisted).ToList();
            }
            catch (Exception e)
            {
                LogHelper.logError("Error on checking blacklisted email", e, new { recepient = recipients });
            }
            return new List<dynamic>();
        }


        public bool sendEmailWithOutlookOptimization(List<EmailRecipients> recipients, Object data, int moduleType, string dbPointer, List<Attachment> attachments = null, List<EmailRecipients> bccRecepient = null, AmazonSimpleEmailServiceClient awsEmailClient = null)
        {
            var emailRegion = AppHelpers.GetEmailRegion(dbPointer);
            if (!string.IsNullOrWhiteSpace(emailRegion) && emailRegion.ToLower() == ORACLE_EMAIL_PROVIDER.ToLower())
            {
                return sendEmailWithOutlookOptimizationFromOracleCI(recipients, data, moduleType, dbPointer, attachments, bccRecepient);
            }
            else
            {
                return sendEmailWithOutlookOptimizationFromAWS(recipients, data, moduleType, dbPointer, attachments, bccRecepient, awsEmailClient);
            }
        }
        public bool sendEmailWithOutlookOptimizationFromAWS(List<EmailRecipients> recipients, Object data, int moduleType, string dbPointer, List<Attachment> attachments = null, List<EmailRecipients> bccRecepient = null, AmazonSimpleEmailServiceClient awsEmailClient = null)
        {
            try
            {
                var mailfrom = new MailAddress(_fromAddress, _fromTitle);

                var newmsg = new MailMessage()
                {
                    Subject = getEmailSubject(data),
                    From = mailfrom
                };
                var emailStatus = getwhitelistedEmailaddresses(recipients);
                if (emailStatus?.Count > 0)
                {
                    foreach (var recepient in emailStatus)
                    {
                        newmsg.To.Add((string)recepient.email);
                    }


                    if (moduleType == (int)ModuleTypes.CLASSROOM)
                    {
                        var emailContent = (ClassroomEmailNotifications)data;
                        //emailContent.invitations.ForEach(invitation =>
                        //{
                        var invitation = emailContent.invitations[0];
                        // Creating the HTML Alternateview for the email body
                        newmsg.AlternateViews.Add(AlternateView.CreateAlternateViewFromString($"{invitation.alterNateViewContent}", null, MediaTypeNames.Text.Html));
                        AlternateView avCal = null;
                        System.Net.Mime.ContentType contype = new System.Net.Mime.ContentType($"text/calendar; method={invitation.method}");
                        emailContent.invitationString = invitation.invitationString.Replace("X-ALT-DESC:FMTTYPE=text/html", "X-ALT-DESC;FMTTYPE=text/html");
                        // Creating Alternateview for RSVP 
                        avCal = AlternateView.CreateAlternateViewFromString(invitation.invitationString, contype);
                        avCal.TransferEncoding = TransferEncoding.SevenBit;
                        newmsg.AlternateViews.Add(avCal);
                        newmsg.Headers.Add("Content-class", "urn:content-classes:calendarmessage");

                        // });
                    }
                    else if (moduleType == (int)ModuleTypes.LIVE)
                    {
                        var emailContent = (LearnerLiveSessionInvitationData)data;
                        newmsg.AlternateViews.Add(AlternateView.CreateAlternateViewFromString($"{emailContent.alterNateViewContent}", null, MediaTypeNames.Text.Html));
                        AlternateView avCal = null;
                        System.Net.Mime.ContentType contype = new System.Net.Mime.ContentType($"text/calendar; method={emailContent.method}");
                        emailContent.invitationString = emailContent.invitationString.Replace("X-ALT-DESC:FMTTYPE=text/html", "X-ALT-DESC;FMTTYPE=text/html");
                        avCal = AlternateView.CreateAlternateViewFromString(emailContent.invitationString, contype);
                        avCal.TransferEncoding = TransferEncoding.SevenBit;
                        newmsg.AlternateViews.Add(avCal);
                    }
                    try
                    {
                        LogHelper.logInfo($"Sending '{newmsg.Subject}' outlook-optimized email to {recipients[0].emailAddress}", new { data = data });

                        var SmtpCredentials = AppHelpers.GetSmtpCredential(dbPointer);
                        if(SmtpCredentials == null || string.IsNullOrWhiteSpace(SmtpCredentials.Host))
                        {
                            throw new Exception("SMTP credentials not found in the database");
                        }
                        var smtp = new SmtpClient(SmtpCredentials.Host, Convert.ToInt32(SmtpCredentials.Port))
                        {
                            UseDefaultCredentials = true,
                            Credentials = new NetworkCredential(SmtpCredentials.UserName, SmtpCredentials.Password),
                            EnableSsl = true
                        };
                        smtp.Send(newmsg);

                        return true;
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError("Error on sending email", ex, new { recepient = recipients, data = data });
                    }
                }
            }
            catch (Exception e)
            {
                LogHelper.logError("Error on formating email", e, new { recepient = recipients, data = data });
            }
            return false;
        }
        public bool sendEmailWithOutlookOptimizationFromOracleCI(List<EmailRecipients> recipients, Object data, int moduleType, string dbPointer, List<Attachment> attachments = null, List<EmailRecipients> bccRecepient = null)
        {
            try
            {
                var mailfrom = new MailboxAddress(_fromTitle, _fromAddress);

                var newmsg = new MimeMessage()
                {
                    Subject = getEmailSubject(data)
                };
                newmsg.From.Add(mailfrom);

                if (recipients?.Count > 0)
                {
                    foreach (var recipient in recipients)
                    {
                        newmsg.To.Add(MailboxAddress.Parse(recipient.emailAddress));
                    }

                    if (moduleType == (int)ModuleTypes.CLASSROOM)
                    {
                        var emailContent = (ClassroomEmailNotifications)data;
                        var multipart = new Multipart("mixed");

                        // HTML content
                        var html = new TextPart(TextFormat.Html)
                        {
                            Text = emailContent.invitations[0].alterNateViewContent
                        };
                        multipart.Add(html);

                        // Calendar content
                        var calendar = new TextPart("calendar")
                        {
                            Text = emailContent.invitations[0].invitationString
                        };
                        calendar.ContentType.Parameters.Add("method", emailContent.invitations[0].method);
                        multipart.Add(calendar);

                        newmsg.Body = multipart;
                    }
                    else if (moduleType == (int)ModuleTypes.LIVE)
                    {
                        var emailContent = (LearnerLiveSessionInvitationData)data;
                        var multipart = new Multipart("mixed");

                        // HTML content
                        var html = new TextPart(TextFormat.Html)
                        {
                            Text = emailContent.alterNateViewContent
                        };
                        multipart.Add(html);

                        // Calendar content
                        var calendar = new TextPart("calendar")
                        {
                            Text = emailContent.invitationString
                        };
                        calendar.ContentType.Parameters.Add("method", emailContent.method);
                        multipart.Add(calendar);

                        newmsg.Body = multipart;
                    }

                    LogHelper.logInfo($"Sending '{newmsg.Subject}' outlook-optimized email to {recipients[0].emailAddress}", new { data = data });
                    return sendEmailFromOracleCI(newmsg, dbPointer);
                }
            }
            catch (Exception e)
            {
                LogHelper.logError("Error on formatting outlook optimized email in sendEmailWithOutlookOptimizationFromOracleCI helper", e, new { recipient = recipients, data = data });
            }
            return false;
        }

        public Attachment generateEmailAttachmentFromString(string attachmentFileName, string iCalString)
        {
            attachmentFileName = Regex.Replace(attachmentFileName, @"[^0-9a-zA-Z]+", "-");//Removing special characters from module name and replacing it with '-'.
            System.Net.Mail.Attachment attachment = Attachment.CreateAttachmentFromString(iCalString, new System.Net.Mime.ContentType("text/calendar"));
            attachment.TransferEncoding = TransferEncoding.Base64;
            attachment.Name = $"{attachmentFileName}.ics";
            return attachment;
        }

        private string getEmailBody(Object data)
        {
            var templateFilePathToRead = this.emailTemplate.TemplateFilePath;
            // adding encoding methode to support different languages
            Encoding encoding = Encoding.UTF8;
            WebClient webClient = new WebClient();
            webClient.Encoding = encoding;

            string bodyContent = webClient.DownloadString(templateFilePathToRead);
            bodyContent = replaceCommonFields(bodyContent);
            FormatCompiler compiler = new FormatCompiler();
            Generator generator = compiler.Compile(bodyContent);
            bodyContent = generator.Render(data);
            return bodyContent;
        }

        public string getEmailBodyForOutlookOptimization(Object data)
        {
            return getEmailBody(data);
        }

        private string getEmailSubject(Object data)
        {
            string subjectContent = this.emailTemplate.EmailSubject;
            FormatCompiler compiler = new FormatCompiler();
            Generator generator = compiler.Compile(subjectContent);
            subjectContent = generator.Render(data);
            subjectContent = Regex.Replace(subjectContent, @"\n|\r", " "); //Removing new line from Subject and replacing it with ' '.
            return subjectContent;
        }

        private string replaceCommonFields(string fileContent)
        {
            var footerImageUrl = this.emailTemplate.EmailFooterImageUrl;
            if (!footerImageUrl.StartsWith("http") && !footerImageUrl.StartsWith("data:")) // to ensure footer is not a dataURL to base64 encoded image
            {
                var ioHelper = AppHelpers.getIoHelper();
                footerImageUrl = ioHelper.getAbsoluteUrl(this.emailTemplate.EmailFooterImageUrl, false);
            }

            return new StringBuilder(fileContent)
                .Replace("{{emailHeaderText}}", this.emailTemplate.EmailHeaderText)
                .Replace("{{emailFooterText}}", this.emailTemplate.EmailFooterText)
                .Replace("{{emailFooterAlignment}}", this.emailTemplate.EmailFooterAlignment)
                .Replace("{{emailFooterImageUrl}}", footerImageUrl)
                .ToString();
        }
    }
}