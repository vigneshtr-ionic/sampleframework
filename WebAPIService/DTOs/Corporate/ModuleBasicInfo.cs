namespace WebApiService.DTOs.Corporate
{
    /// <summary>
    /// Data Transfer Object (DTO) representing basic information about a module.
    /// </summary>
    public class ModuleBasicInfo
    {
        /// <summary>
        /// Gets or sets the unique identifier of the module.
        /// </summary>
        public int ModuleId { get; set; }

        /// <summary>
        /// Gets or sets the name of the skill related to the module.
        /// </summary>
        public string SkillName { get; set; }

        /// <summary>
        /// Gets or sets the name of the module.
        /// </summary>
        public string ModuleName { get; set; }
    }

}