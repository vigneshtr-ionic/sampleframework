using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Corporate.Interface;

namespace WebApiService.DTOs.Corporate
{

    [Serializable]
    public class ProgramInfo
    {
        public int programId { get; set; }
        [FormulaInjectionValidtor]
        public string name { get; set; }
        [FormulaInjectionValidtor]
        public string description { get; set; }
        public int? deliveryModel { get; set; }
    }

    [Serializable]
    public class ProgramEntity : ProgramInfo
    {
        public string imageUrl { get; set; }
        public int authorUserId { get; set; }
        public int skillCount { get; set; }
        public int programType { get; set; } = (int)ProgramTypes.WORKSPACE;
        public int programCategoryId { get; set; }
        public string programCategoryName { get; set; }
        public bool isAccessible { get; set; }
		public DateTime updatedOn { get; set; }
		public float searchScore { get; set; }
    }

    [Serializable]
    public class ProgramTrainerSearchingResult : ProgramEntity, ISearchScorable
    {
        public float searchScore { get; set; } = 0;
    }

    [Serializable]
    public class ProgramApiResult : ProgramInfo
    {
        public string programUrl { get; set; }

        public List<SkillCreationRequest> skills { get; set; }
    }

    public class ProgramCategory
    {
        public int categoryId { get; set; }
        public string categoryName { get; set; }
        public bool isSystemGenerated { get; set; }
    }

    public class ProgramImport
    {
        public int rowId { get; set; }
        public string programName { get; set; }
        public string skillName { get; set; }
        public string categoryName { get; set; }
    }

    public class ProgramImportRequest
    {
        public List<ProgramImport> programImports { get; set; }
    }

}