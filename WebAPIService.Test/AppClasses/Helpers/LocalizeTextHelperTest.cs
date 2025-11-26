using FluentAssertions;
using System.Configuration;
using System.Threading.Tasks;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using Xunit;

namespace WebAPIService.Test.AppClasses.Helpers
{
    public class LocalizeTextHelperTest
    {
        string _dbPointer;

        public LocalizeTextHelperTest()
        {
            _dbPointer = ConfigurationManager.AppSettings["dbPointer"];
        }


        [Fact]
        public async Task GetLocalizedJsonDataAsync_ReturnsLocalizeTextForValidJSONPath()
        {
            // Arrange
            string userLanguage = "en";
            string jsonPath = "common.activity";
            string expectedResult = "Activity";

            // Act
            var localizeTextMaster = await LocalizeTextHelper.GetLocalizedJsonDataAsync(userLanguage, _dbPointer);
            var localeText = localizeTextMaster.GetLocaleText(jsonPath);

            // Assert

            localizeTextMaster.Should().NotBeNull();
            localizeTextMaster.UserLanguage.Should().Be(userLanguage);
            localizeTextMaster.LocalizedJson.Should().NotBeNullOrEmpty();
            localizeTextMaster.TerminologyMaster.Should().NotBeNull();
            localeText.Should().Be(expectedResult);
        }

        [Fact]
        public async Task GetLocalizedJsonDataAsync_ReturnsEmptyTextForJSONPath()
        {
            // Arrange
            string validJsonPath = "common.activity";
            string invalidJsonPath = "common.pathNotAvailable";
            string expectedResult = "";

            var localizeTextMaster = await LocalizeTextHelper.GetLocalizedJsonDataAsync("", _dbPointer);

            // Act
            //For invalid json path
            var invalidJsonPathValue = localizeTextMaster.GetLocaleText(invalidJsonPath);

            //For valid json path with empty LocalizedJson object
            localizeTextMaster.LocalizedJson = null;
            var validJsonPathValue = localizeTextMaster.GetLocaleText(validJsonPath);

            // Assert
            localizeTextMaster.Should().NotBeNull();
            localizeTextMaster.LocalizedJson.Should().BeNullOrEmpty();
            validJsonPathValue.Should().Be(expectedResult);
            invalidJsonPathValue.Should().Be(expectedResult);
        }
    }
}
