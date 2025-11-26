namespace WebApiService.DTOs.Corporate
{
    public class SkillAnalytic
    {
        public int userId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public int completedModules { get; set; }
        public int totalModules { get; set; }
    }
}