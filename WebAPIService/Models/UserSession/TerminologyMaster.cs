using System;
using System.Collections.Generic;
using Newtonsoft.Json;
using System.Text.RegularExpressions;
using System.Linq;

namespace WebApiService.Models.UserSession
{
    [Serializable]
    public class TerminologyMaster
    {
        public string terminologyJSON { get; set; }

        public string getSingularTerm(TerminologyTypes termType)
        {
            return "";
        }

        public string getPluralTerm(TerminologyTypes termType)
        {
            return "";
        }

        [NonSerialized]
        private Dictionary<string, List<TerminologyItem>> terminology;

        public void init()
        {
            try
            {
                this.terminology = JsonConvert.DeserializeObject<Dictionary<string, List<TerminologyItem>>>(this.terminologyJSON);
            }
            catch (Exception e)
            {
                //Do nothing
            }
        }

        public string curateText(string text, string lang)
        {
            if (this.terminology == null)
            {
                return text;
            }

            // Fallback when the terminology is not available for language
            if (string.IsNullOrEmpty(lang) || !this.terminology.ContainsKey(lang))
            {
                lang = "en";
            }

            var result = text;
            var terminologyForLang = this.terminology[lang];
            if (terminologyForLang != null && terminologyForLang.Count > 0)
            {
                // parse text to extract terms; for each term - lookup in terminologyForLang and replace based on multiplicity
                result = Regex.Replace(text, @"\{(.*?)\}", delegate (Match match)
                {
                    string term = match.ToString();
                    var itemResult = term;
                    var terminologyItem = terminologyForLang.FirstOrDefault(item => term.Contains(item.itemIdentifier));
                    if (terminologyItem != null)
                    {
                        var multipliticity = term.Split('_').Last();
                        if (multipliticity.StartsWith("1"))
                        {
                            itemResult = terminologyItem.singularForm;
                        }
                        else if (multipliticity.StartsWith("n"))
                        {
                            itemResult = terminologyItem.pluralForm;
                        }
                    }
                    return itemResult;
                });
            }

            return result;
        }
    }

    public class TerminologyItem
    {
        public string itemIdentifier { get; set; }
        public string itemName { get; set; }
        public string singularForm { get; set; }
        public string pluralForm { get; set; }
        public List<string> examples { get; set; }
    }

    public enum TerminologyTypes
    {
        SKILL_SHORT = 1,
        SKILL_FULL = 2,
        MODULE = 3,
        SKILL_MASTER_USER = 4,
        LEARNER_USER = 5
    }

}