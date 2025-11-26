using Microsoft.Azure.Search;
using Microsoft.Azure.Search.Models;
using Newtonsoft.Json;
using WebApiService.DbModels;
using System.ComponentModel.DataAnnotations;
using WebApiService.AppClasses.Enums;
using System;

namespace WebApiService.DTOs.Corporate
{
    public class AzureIndexModel {
        [Key]
        [IsRetrievable(true)]
        [JsonProperty("MODULE_ID")]
        public string Module_Id {get; set;}

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("PROGRAM_ID")]
        public string Program_Id { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSearchable]
        [JsonProperty("PROGRAM_NAME")]
        public string Program_Name { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSortable]
        [IsSearchable]
        [JsonProperty("MODULE_STATE")]
        public string Module_State { get; set; }

        [IsRetrievable(true)]
        [IsSearchable]
        [IsSortable]
        [JsonProperty("MODULE_NAME")]
        public string Module_Name { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("MODULE_AUTHOR")]
        public string Module_Author { get; set; }

        [IsRetrievable(true)]
        [IsSearchable]
        [JsonProperty("MODULE_DESCRIPTION")]
        public string Module_Description { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("SKILL_ID")]
        public string Skill_Id { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSearchable]
        [JsonProperty("SKILL_NAME")]
        public string Skill_Name { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSortable]
        [JsonProperty("MODULE_TYPE")]
        public string Module_Type { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSearchable]
        [JsonProperty("PARTNER_NAME")]
        public string Partner_Name { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("PROVIDER_ID")]
        public string Provider_Id { get; set; }

        [IsRetrievable(true)]
        [IsSearchable]
        [JsonProperty("SEARCH_KEYWORDS")]
        public string Search_Keywords { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsSortable]
        [JsonProperty("SEARCH_PRIORITY")]
        public int Search_Priority { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("UDF_ASSOCIATIONS")]
        public string[] UDF_Associations { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("TARGET_COMPETENCY_LEVEL")]
        public string Target_Competency_Level { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("UDF_FIELDS_WITH_RESTRICTION")]
        public string[] UDF_Fields_With_Restriction { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("MODULE_TAGS")]
        public string[] Module_Tags { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsSearchable]
        [IsFacetable]
        [JsonProperty("PRIMARY_MODULE_TAGS")]
        public string[] Primary_Module_Tags { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsSearchable]
        [IsFacetable]
        [JsonProperty("SECONDARY_MODULE_TAGS")]
        public string[] Secondary_Module_Tags { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("MODULE_DATES")]
        public string[] Module_Dates { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("BATCH_END_DATE")]
        public Nullable<DateTime> Batch_End_Date { get; set; }


        [IsRetrievable(true)]
        [IsFilterable]
        [IsSortable]
        [JsonProperty("SELF_ENROLLMENT_COUNT")]
        public int Self_Enrollment_Count { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("IS_LEARNER_SEARCHABLE")]
        public int Is_Learner_Searchable { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("IS_TRAINER_SEARCHABLE")]
        public int Is_Trainer_Searchable { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("CHECK_LEARNER_DISCOVERABILITY")]
        public int Check_Learner_Discoverability { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [JsonProperty("ENROLLED_USER_IDS")]
        public string[] Enrolled_User_Ids { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("LANGUAGES")]
        public string[] Languages { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [JsonProperty("ESTIMATED_DURATION")]
        public double Estimated_Duration { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSortable]
        [JsonProperty("MODULE_PUBLISH_DATE")]
        public Nullable<DateTime> Module_Publish_Date { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSortable]
        [JsonProperty("UPDATED_ON")]
        public Nullable<DateTime> Updated_On { get; set; }

        [IsRetrievable(true)]
        [IsFilterable]
        [IsFacetable]
        [IsSortable]
        [JsonProperty("FIXED_DUE_DATE")]
        public Nullable<DateTime> Fixed_Due_Date { get; set; }

        [IsRetrievable(false)]
        [IsFilterable]
        [JsonProperty("REMOVED_ON")]
        public Nullable<DateTime> Removed_On { get; set; }

        public AzureIndexModel()
        {

        }
        public AzureIndexModel(Modules_View module)
        {
            Module_Id = module.Module_Id.ToString();
            Module_Name = module.Module_Name.ToLower();
            Module_State = module.Module_State.ToString();
            Module_Description = module.Module_Description;
            Module_Type = module.Module_Type.ToLower();
            Skill_Id = module.Skill_Id.ToString();
            Skill_Name = module.Skill_Name;
            Program_Id = module.Program_Id.ToString();
            Program_Name = module.Program_name;
            Partner_Name = module.Partner_Name;
            Provider_Id = module.Provider_Id.ToString();
            Search_Keywords = module.Search_Keywords;
            Search_Priority = module.Search_Priority;
            Target_Competency_Level = module.Target_Competency_Level.ToString();
            Batch_End_Date = module.Batch_End_Date;
            Module_Author = module.Module_Author.ToString();
            Self_Enrollment_Count = module.Self_Enrollment_Count;
            Is_Learner_Searchable = module.Is_Learner_Searchable;
            Is_Trainer_Searchable = module.Is_Trainer_Searchable;
            Module_Publish_Date = module.Module_Publish_Date;
            Updated_On = module.Updated_On;
            Fixed_Due_Date = module.Fixed_Due_Date;
            Check_Learner_Discoverability = module.Check_Learner_Discoverability;
            Removed_On = module.Removed_On;

            if (module.Enrolled_User_Ids != null)
            {
                Enrolled_User_Ids = JsonConvert.DeserializeObject<string[]>(module.Enrolled_User_Ids);
            }
            if (module.UDF_Associations != null)
            {
                UDF_Associations =  JsonConvert.DeserializeObject<string[]>(module.UDF_Associations);
            }
            if(module.UDF_Fields_With_Restriction != null)
            {
                UDF_Fields_With_Restriction = JsonConvert.DeserializeObject<string[]>(module.UDF_Fields_With_Restriction);
            }
            if (module.Module_Tags != null)
            {
                Module_Tags = JsonConvert.DeserializeObject<string[]>(module.Module_Tags);
            }
            if (module.Module_Dates != null)
            {
                Module_Dates = JsonConvert.DeserializeObject<string[]>(module.Module_Dates);
            }
            if(module.Primary_Module_Tags != null)
            {
                Primary_Module_Tags = JsonConvert.DeserializeObject<string[]>(module.Primary_Module_Tags);
            }
            if (module.Secondary_Module_Tags != null)
            {
                Secondary_Module_Tags = JsonConvert.DeserializeObject<string[]>(module.Secondary_Module_Tags);
            }
            if(module.Languages != null)
            {
                Languages = JsonConvert.DeserializeObject<string[]>(module.Languages);
            }
            if (module.Estimated_Duration != null)
            {
                Estimated_Duration = (double)module.Estimated_Duration;
            }
        }
    }

    public class AzureIndexOperationModel
    {
        public AzureIndexModel AzureIndexDocument { get; set; }
        public AzureIndexOpertaionTypes OpertaionType { get; set; }
    }

}