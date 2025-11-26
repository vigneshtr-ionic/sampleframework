namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class BuzzPostNotification :IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new 
            {
                learnerName = "John",
                senderName = "Alex",
                buzzPostData = "<p>Buzz post from John</p>",
                buzzPostUrl = "#"
            };
        }
    }
}