using MimeKit.Utils;
using MimeKit;

namespace WebApiService.AppClasses.Notification
{
    /// <summary>
    /// A custom email body builder class that creates email bodies, including HTML and Plain-Text content, linked resources, and attachments. 
    /// This class replicates the functionality of the `BodyBuilder` class from MimeKit and additionally provides support for setting the content transfer encoding to `ContentEncoding.QuotedPrintable`, which can be helpful in handling special characters in emails.
    /// </summary>
    public class CustomEmailBodyBuilder
    {
        /// <summary>
        /// Gets the attachments
        /// </summary>
        public AttachmentCollection Attachments { get; private set; }
        /// <summary>
        /// Gets the linked resources.
        /// </summary>
        public AttachmentCollection LinkedResources { get; private set; }
        /// <summary>
        ///  Represents the html formatted version of the message body
        /// </summary>
        public string HtmlBody { get; set; }
        /// <summary>
        ///  Represents the plain-text formatted version of the message body.
        /// </summary>
        public string TextBody { get; set; }

        /// <summary>
        /// Initializes a new instance of the LinkedResources and Attachments Properties.
        /// </summary>
        public CustomEmailBodyBuilder()
        {
            LinkedResources = new AttachmentCollection(linkedResources: true);
            Attachments = new AttachmentCollection();
        }

        /// <summary>
        /// Constructs the message body based on the html and plain-Text bodies, the linked resources and the attachments.
        /// Added a encoding type (ContentEncoding.QuotedPrintable) to avoid special character issue in email
        /// </summary>
        /// <returns>The message body</returns>
        public MimeEntity ToMessageBody()
        {
            MultipartAlternative multipartAlternative = null;
            MimeEntity messageContent = null;

            if (TextBody != null)
            {
                TextPart plainTextPart = new TextPart("plain");
                plainTextPart.Text = TextBody;
                if (!string.IsNullOrEmpty(HtmlBody))
                {
                    multipartAlternative = new MultipartAlternative();
                    multipartAlternative.Add(plainTextPart);
                    messageContent = multipartAlternative;
                }
                else
                {
                    messageContent = plainTextPart;
                }
            }

            if (HtmlBody != null)
            {
                TextPart htmlTextPart = new TextPart("html");
                htmlTextPart.ContentId = MimeUtils.GenerateMessageId();
                htmlTextPart.Text = HtmlBody;
                htmlTextPart.ContentTransferEncoding = ContentEncoding.QuotedPrintable; // Added this encoding type to avoid special character issue in email

                MimeEntity htmlMimeContent;
                if (LinkedResources.Count > 0)
                {
                    MultipartRelated multipartRelated = new MultipartRelated
                    {
                        Root = htmlTextPart
                    };
                    foreach (MimeEntity linkedResource in LinkedResources)
                    {
                        multipartRelated.Add(linkedResource);
                    }

                    htmlMimeContent = multipartRelated;
                }
                else
                {
                    htmlMimeContent = htmlTextPart;
                }

                if (multipartAlternative != null)
                {
                    multipartAlternative.Add(htmlMimeContent);
                }
                else
                {
                    messageContent = htmlMimeContent;
                }
            }

            if (Attachments.Count > 0)
            {
                if (messageContent == null && Attachments.Count == 1)
                {
                    return Attachments[0];
                }

                Multipart multipart = new Multipart("mixed");
                if (messageContent != null)
                {
                    multipart.Add(messageContent);
                }

                foreach (MimeEntity attachment in Attachments)
                {
                    multipart.Add(attachment);
                }

                messageContent = multipart;
            }

            return messageContent ?? new TextPart("plain")
            {
                Text = string.Empty
            };
        }
    }
}