namespace WebApiService.Models
{
    /// <summary>
    /// Disprz Originals hosted details
    /// </summary>
    public class HostedModuleDetails
    {
        public bool IsHostedModule { get; set; }
        public string HostingServerUrl { get; set; }
        public string HostingdbPointer { get; set; }
        public string HostingModuleId { get; set; }
        public int HostingUserId { get; set; }

    }
}