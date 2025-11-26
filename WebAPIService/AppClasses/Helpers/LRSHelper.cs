using System;
using System.Collections.Generic;
using System.Configuration;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Helpers
{
    public static class LRSHelper
    {
        public static bool isActivityCompleted(LRSConfigurations lrsConfig, MinimalisticUser user, int activityId)
        {
            List<string> completionStatus = new List<string>()
            {
                "http://adlnet.gov/expapi/verbs/completed","http://adlnet.gov/expapi/verbs/passed"
            };
            Regex reg = new Regex("[*'\",$&#^@ ]"); // email safe replacing special characters
            var lrsQueryObject = new LRSPipeline();
            var emailSafeUserName = reg.Replace(user.UserName, "_");
            var accountName = $"{emailSafeUserName}_{user.UserId}_{user.dbPointer}_{activityId}";
            lrsQueryObject.match.and.Add(new GlobalAnd
            {
                or = new List<object>()
                {
                    new mboxClass
                    {
                        statementactormbox = new EQObject
                        {
                            eq = $"mailto:{accountName}@disprz.com"
                        }
                    },
                    new accountNameClass()
                    {
                        statementactoraccountname = new EQObject
                        {
                            eq = $"{accountName}"
                        }
                    }
                }
            });

            lrsQueryObject.match.and.Add(new statementObjectClass
            {
                statementobjectid = new EQObject
                {
                    eq = lrsConfig.activityId
                }
            });
            var globaland = new GlobalAnd()
            {
                or = new List<object>()
            };

            foreach (var statment in completionStatus)
            {
                globaland.or.Add(new statementVerbClass
                {
                    statementverbid = new EQObject
                    {
                        eq = statment
                    }
                });
            }
            lrsQueryObject.match.and.Add(globaland);
            /*lrsQueryObject.match.and.Add(new GlobalAnd
            {
                or = new List<object>()
                {
                    new statementVerbClass
                    {
                        statementverbid = new EQObject
                        {
                            eq = "http://adlnet.gov/expapi/verbs/completed"
                        }
                    },
                    new statementVerbClass
                    {
                        statementverbid = new EQObject
                        {
                            eq = "http://adlnet.gov/expapi/verbs/passed"
                        }
                    }
                }
            });*/

            var lrsQueryArray = new List<LRSPipeline>()
            {
                lrsQueryObject
            };
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Authorization"] = CustomConfigurationProvider.AppSettings("lrsAuth")
                },
                Encoding = Encoding.UTF8
            };
            string response = "";
            using (webClient)
            {
                response = webClient.DownloadString(
                    $"https://lrs.disprz.com/api/statements/aggregate?pipeline={AppHelpers.encodeUrlComponent(JsonConvert.SerializeObject(lrsQueryArray))}");
            }

            if (!string.IsNullOrEmpty(response))
            {
                var lrsResponse = JsonConvert.DeserializeObject<List<LRSResponse>>(response);
                if (lrsResponse.Count > 0 && lrsResponse[0].statement != null)
                {
                    return completionStatus.Contains(lrsResponse[0].statement.verb.id);
                    /*if (lrsResponse[0].statement.verb.id == "http://adlnet.gov/expapi/verbs/completed" ||
                        lrsResponse[0].statement.verb.id == "http://adlnet.gov/expapi/verbs/passed")
                    {
                        return true;
                    }*/
                    //  var completedOn = Convert.ToDateTime(lrsResponse[0].statement.timestamp).ToUniversalTime();
                }
            }
            return false;
        }
    }


    public class LRSPipeline
    {
        [JsonProperty(PropertyName = "$match")]
        public Match match { get; set; } = new Match();
    }

    public class Match
    {
        [JsonProperty(PropertyName = "$and")]
        public List<object> and { get; set; } = new List<object>();
    }

    public class GlobalAnd
    {
        [JsonProperty(PropertyName = "$or")]
        public List<object> or { get; set; } = new List<object>();
    }

    public class EQObject
    {
        [JsonProperty(PropertyName = "$eq")]
        public string eq { get; set; } = "";
    }

    public class statementObjectClass
    {
        [JsonProperty(PropertyName = "statement.object.id")]
        public EQObject statementobjectid { get; set; } = new EQObject();
    }
    public class statementVerbClass
    {
        [JsonProperty(PropertyName = "statement.verb.id")]
        public EQObject statementverbid { get; set; } = new EQObject();
    }
    public class mboxClass
    {
        [JsonProperty(PropertyName = "statement.actor.mbox")]
        public EQObject statementactormbox { get; set; } = new EQObject();
    }

    public class accountNameClass
    {

        [JsonProperty(PropertyName = "statement.actor.account.name")]
        public EQObject statementactoraccountname { get; set; } = new EQObject();
    }

    #region LRS OutPUT
    public class LRSResponse
    {
        public string _id { get; set; }
        public bool hasGeneratedId { get; set; }
        public string organisation { get; set; }
        public string lrs_id { get; set; }
        public string client { get; set; }
        public Person person { get; set; }
        public bool active { get; set; }
        public bool voided { get; set; }
        public DateTime timestamp { get; set; }
        public DateTime stored { get; set; }
        public string hash { get; set; }
        public string[] agents { get; set; }
        public string[] relatedAgents { get; set; }
        public string[] registrations { get; set; }
        public string[] verbs { get; set; }
        public string[] activities { get; set; }
        public string[] relatedActivities { get; set; }
        public Statement statement { get; set; }
        public object[] processingQueues { get; set; }
        public string[] completedQueues { get; set; }
        public object[] completedForwardingQueue { get; set; }
        public object[] deadForwardingQueue { get; set; }
        public object[] failedForwardingLog { get; set; }
        public object[] pendingForwardingQueue { get; set; }
        public string personaIdentifier { get; set; }
        public int __v { get; set; }
    }

    public class Person
    {
        public string _id { get; set; }
        public string display { get; set; }
    }

    public class Statement
    {
        public string id { get; set; }
        public Actor actor { get; set; }
        public Verb verb { get; set; }
        public Context context { get; set; }
        public DateTime timestamp { get; set; }
        public Object _object { get; set; }
        public DateTime stored { get; set; }
        public Authority authority { get; set; }
        public string version { get; set; }
    }

    public class Actor
    {
        public string objectType { get; set; }
        public string name { get; set; }
        public Account account { get; set; }
    }

    public class Account
    {
        public string name { get; set; }
        public string homePage { get; set; }
    }

    public class Verb
    {
        public string id { get; set; }
        public Display display { get; set; }
    }

    public class Display
    {
        public string en { get; set; }
    }

    public class Context
    {
        public string registration { get; set; }
    }

    public class LRSObject
    {
        public string objectType { get; set; }
        public string id { get; set; }
    }

    public class Authority
    {
        public string objectType { get; set; }
        public string name { get; set; }
        public string mbox { get; set; }
    }
    #endregion
}