namespace WebApiService.Models.Customer
{
    /// <summary>
    /// model to check primary fields exists already
    /// </summary>
    public class UniquePrimaryResponse
    {
        public bool MobileNumberExists { get; set; }
        public bool EmailExists { get; set; }
    }
}