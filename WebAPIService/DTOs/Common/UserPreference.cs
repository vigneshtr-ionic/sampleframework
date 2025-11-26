namespace WebApiService.DTOs.Common
{
    public class UserPreference
    {
        public int lastLoggedInMode { get; set; }

        public int viewPreference {get; set;}

        public int unEnrolledModulesCumulativeTimeSpent { get; set; } = 0;

        public bool autoAssignToNewSkills { get; set; }

        public OnboardingData onboardingData { get; set; } = new OnboardingData();
    }
}