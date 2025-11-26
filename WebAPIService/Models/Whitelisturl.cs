namespace WebAPIService.Models
{
    public class WebhookRequest
    {
        public string Action { get; set; }
    }
    public enum ActionType
    {
        DeleteWhitelabel,
        Clearcache
    }
}
