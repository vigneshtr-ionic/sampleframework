using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.Models.UserSession;

namespace WebApiService.Models
{
    /// <summary>
    /// Represents localized text data with support for terminology management.
    /// </summary>
    public class LocalizeText
    {
        /// <summary>
        /// Gets or sets the user's preferred language code.
        /// </summary>
        public string UserLanguage { get; set; } = string.Empty;

        /// <summary>
        /// Gets or sets the terminology master for curating text.
        /// </summary>
        public TerminologyMaster TerminologyMaster { get; set; }

        /// <summary>
        /// Gets or sets the localized JSON data.
        /// </summary>
        public JObject LocalizedJson { get; set; }


        /// <summary>
        /// Gets the localized text for the specified JSON path.
        /// </summary>
        /// <param name="jsonPath">The JSON path to the desired text.</param>
        /// <returns>The localized text.</returns>
        public string GetLocaleText(string jsonPath)
        {
            if (this.LocalizedJson == null)
            {
                return "";
            }

            string localeText = "";

            List<string> propertyNames = jsonPath.Split('.').ToList();

            JObject localizedJsonCopy = (JObject)this.LocalizedJson.DeepClone();

            foreach (string propertyName in propertyNames)
            {
                var propertyValue = localizedJsonCopy[propertyName];

                // Check if the property value is an object
                if (propertyValue is JObject nestedObject)
                {
                    localizedJsonCopy = nestedObject;
                }
                else if (propertyValue != null)
                {
                    // If the property is not an object, return its string representation
                    localeText = propertyValue.ToString();
                }
            }

            if (this.TerminologyMaster != null && !string.IsNullOrEmpty(localeText))
            {
                localeText = this.TerminologyMaster.curateText(localeText, this.UserLanguage);
            }
            return localeText;
        }
    }
}