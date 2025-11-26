import { SearchVersions } from "../../../../model/enum/SearchVersions";
import ContentCollectionApi from "../service/ContentCollectionApi";

class ContentCollectionHelper {

    constructor(user, isLearner) {
        this.user = user,
        this.isLearner = isLearner;
    }

    getModuleData (moduleId,callback) {
        var api = new ContentCollectionApi(this.user)
        api.getModuleData(moduleId,function (data) {
         var moduleData = new Skilltron.model.skill.SkillModule(JSON.parse(data));
         moduleData.activities = [];
         moduleData.discoverabilityData.moduleTags = moduleData.discoverabilityData.moduleTags.map(function (moduleTag) {
             moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
             return moduleTag;
         });
         callback(moduleData)
        })
     };
 
     getArtifactData(moduleId,callback){
         var api = new ContentCollectionApi(this.user)
         api.getArtifactData(moduleId, function(data){
             var responseData = JSON.parse(data);
             var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
             callback(moduleData)
         })
     };

     handleInaccessibleCollection() {
        const me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("contentCollectionsView.accessabilityNoPermission"), 
            okButtonClickHandler: function () {
                window.sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.CONTENT_COLLECTION_LEARNER_DETAILED);
                var homeUrl = me.user.getStartPageForUser(me.isLearner ? Skilltron.app.AppHelper.UserContexts.LEARNER : Skilltron.app.AppHelper.UserContexts.SKILLMASTER, false);
                Skilltron.app.AppHelper.replaceUrl(homeUrl);
            }
        });
     }

     getDefaultResponseMessage() {
        return {
                type: "content-collection-response",
                languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                user: JSON.stringify({
                    userId: this.user.userId,
                    userName: this.user.userName,
                    dbPointer: this.user.dbPointer,
                    productPermissions: this.user.productPermissions,
                }),
                availableLanguages: this.user.getAllowedContentLanguages(),
                terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                modularMonolithApiUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                webUrl: window.location.href.replace(window.location.hash,''),
                themeColor:  LogoLoader.getLogoConfig().themeColor,
                journeyServiceUrl : Skilltron.app.AppHelper.getJourneyServiceUrl(""),
                isContentRetirementEnabled : this.user.isContentRetirementEnabled(),
                searchServiceUrl:Skilltron.app.AppHelper.getSearchServiceUrl(""),
                isNewSearchEnabled: this.user.isCerebroSearchEnabled(),
                modularApi:Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                trainerSearchPreference:this.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD,
                isArtifactSearchV2Enabled:this.user.isArtifactSearchV2Enabled(),
                isArtifactSearch:this.user.isArtifactSearchEnabled(),
                searchWebUrl : LogoLoader.getSearchWebUrl(),
                lxpSkillServiceAPIUrl:Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl()
            }
    }

    handleContentPreview(previewModule,handleArtifactPreview,handleModulePreview) {
        if (
            previewModule.learningItemType ===
            Skilltron.model.Journey.LearningItemType.ARTIFACTS
        ) {
            handleArtifactPreview(previewModule.id);
        } else {
            var moduleId = parseInt(previewModule.id);
            handleModulePreview(moduleId);
        }
    }

}

export default ContentCollectionHelper