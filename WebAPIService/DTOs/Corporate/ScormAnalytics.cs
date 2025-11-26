
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class ScormRawDataOld : ScormUser
    {
        public string metaDataJson { get; set; }
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; }
        public Dictionary<string, string> metaData
        {
            get
            {
                return JsonConvert.DeserializeObject<Dictionary<string, string>>(this.metaDataJson);
            }
        }
    }

    [Serializable]
    public class ScromQuestion
    {
        public string QuestionId { get; set; }
        public int Count { get; set; }
    }

    [Serializable]
    public class ScormUser
    {
        public string userName { get; set; }
        public int userId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string location { get; set; }
        public string region { get; set; }
        public string regionalHR { get; set; }
        public string Manager { get; set; }
    }

    [Serializable]
    public class ScormDetailsByUser : ScormUser
    {
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; }
        public bool isCompleted { get; set; }
        public string quizResult { get; set; }

        public int correctCount { get; set; }
        public decimal rawScore { get; set; }
        public int minScore { get; set; }
        public int maxScore { get; set; }
    }

    [Serializable]
    public class ScormQuestion
    {
        public string QuestionId { get; set; }
        public string Question { get; set; }
    }

    [Serializable]
    public class ScormDetailsByQuestion : ScormQuestion
    {

        public int numberOfUsersAnswered { get; set; }
        public int numberAnsweredFirst { get; set; }
        public int numberNotAnsweredOnFirst { get; set; }
        public int numberOfUsersNotAnswered { get; set; }
        public int numberAnsweredInSecondOrMore { get; set; }
    }

    [Serializable]
    public class ScormQuestionsDrillDown : ScormQuestion
    {
        public List<ScormUserDetailForQuestion> userDetail { get; set; }
        [JsonIgnore]
        public string userDetailJson { get; set; }
    }

    [Serializable]
    public class ScormUserDetailForQuestion : ScormUser
    {
        public int attempts { get; set; }
        public string result { get; set; }
    }

    [Serializable]
    public class ScromMetaData
    {
        public string completion_status { get; set; }
        public List<ScromInteraction> interactions { get; set; }
        public decimal rawScore { get; set; }
        public int minScore { get; set; }
        public int maxScore { get; set; }
    }

    [Serializable]
    public class ScromInteraction
    {
        public string id { get; set; }
        public string result { get; set; }
    }

    [Serializable]
    public class ScormRawData : ScormUser
    {
        public string metaDataJson { get; set; }
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; }
        public DateTime? completionDate { get; set; }

        public string exception { get; set; }
        public ScromMetaData metaData
        {
            get
            {
                if (!string.IsNullOrEmpty(this.metaDataJson))
                {
                    ScromMetaData metaData = new ScromMetaData();
                    JObject jObj = JObject.Parse(this.metaDataJson);
                    metaData.completion_status = (string)jObj["cmi"]["completion_status"];
                    int interactionCount = (int)jObj["cmi"]["interactions"]["_count"];
                    metaData.interactions = new List<ScromInteraction>();
                    for (int i = 0; i < interactionCount; i++)
                    {
                        ScromInteraction interaction = new ScromInteraction();
                        interaction.id = (string)jObj["cmi"]["interactions"][i.ToString()]["id"];
                        interaction.result = (string)jObj["cmi"]["interactions"][i.ToString()]["result"];
                        metaData.interactions.Add(interaction);
                    }

                    metaData.rawScore = decimal.Round(Convert.ToDecimal(jObj["cmi"]["score"]["raw"]), 2);
                    metaData.minScore = (int)jObj["cmi"]["score"]["min"];
                    metaData.maxScore = (int)jObj["cmi"]["score"]["max"];
                    return metaData;
                }
                return null;
            }
        }

    }

    [Serializable]
    public class ScormReportResponse
    {
        public List<ScormDetailsByUser> scormDetailsByUser { get; set; }
        public List<ScormDetailsByQuestion> scormDetailsByQuestion { get; set; }
        public List<ScormQuestionsDrillDown> scormQuestionsDrillDown { get; set; }
    }

    public class ScormExportRequest
    {
        public int activityId { get; set; }
        public int timezoneOffsetInMins { get; set; }
        public List<ContentLanguage> contentLanguages { get; set; }
    }



    public class ScromAnalyticsByUserQueryParams
    {
        public int activityId { get; set; }
        public int offset { get; set; }
        public int limit { get; set; }
        public string sortBy { get; set; }
        public string order { get; set; }
        public bool isReport { get; set; }
        public int?[] fieldId { get; set; }
        public string[] fieldValue { get; set; }
        public string batchId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public string email { get; set; }
        public int? userStatus { get; set; }
        public string searchText { get; set; }
        public int timezoneOffsetInMins { get; set; }
        public int? completionStatus { get; set; }
        public List<ContentLanguage> contentLanguages { get; set; }
    }
}