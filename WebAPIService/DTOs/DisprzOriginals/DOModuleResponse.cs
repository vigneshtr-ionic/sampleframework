namespace WebApiService.DTOs.DisprzOriginals
{
    public class DOModuleResponse 
    {
        public string moduleUrl { get; set; }
    }

    public class DisprzOriginalEnrollRequest
    {
        public string userName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string email { get; set; }
        public string company { get; set; }
        public int moduleId { get; set; }
        public string region { get; set; }
    }
}