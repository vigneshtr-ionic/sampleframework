using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class LearnerRecommendationEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new LearnerRecommendations
            {
                learnerFirstName= "John",
                learnerLastName="Doe",
                recommendationViewUrl="#",
                modules=new List<RecommendationModule>
                {
                    new RecommendationModule
                    {
                        name="HIPAA Rules and Compliance - Spanish Language",
                        skill = "Compliance Management",
                        provider="TJ Walker",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    },
                    new RecommendationModule {
                        name="What Millennial Workers Have That Everyone Else is Ignoring",
                        skill="Enterprise IT Management",
                        provider="Forbes",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    },
                    new RecommendationModule
                    {
                        name="Organise Your Client Relationships with Evernote",
                        skill="Consumer Marketing",
                        provider="Creative Live",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    }
                },
                moreModules = new List<RecommendationModule>
                {
                    new RecommendationModule
                    {
                        name="Using Pinterest to Grow Your Business",
                        description="Pinterest might not be the biggest social platform out there, but some argue it’s the best for translating your marketing efforts into actual sales",
                        provider="Course Provider",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    },
                    new RecommendationModule
                    {
                        name="Digital Sports Photography",
                        description="When starting out in Sports Photography it’s difficult to begin finding your creative style",
                        provider="Course Provider",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    },
                    new RecommendationModule
                    {
                        name="Create an Effective Wholesale Catalog",
                        description="An effective product catalog is a must-have tool in the arsenal of any business with a wholesale arm.",
                        provider="Course Provider",
                        thumbnailUrl="https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg"
                    }
                },
                headerTag = "Change is the end result of all true learning ",
                headerTagAuthor = "Leo Buscaglia",
                headerLabel = "Recommendations from your search",
                subHeaderLabel = "TOP RECOMMENDATIONS BASED ON YOUR SEARCH",
                headerImageUrl = "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group%2069.png"
            };
        }
    }
}