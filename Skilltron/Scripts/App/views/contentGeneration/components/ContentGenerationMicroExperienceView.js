import React, { Component } from 'react'
import FederatedMfeStrangler from '../../../components/FederatedMfeStrangler';
import { triggerFeatureFeedbackEvent } from "../../../AppHelper";

class ContentGenerationMicroExperienceView extends Component {
  
    getLanguageOptions = () => {
        var contentLanguages = this.props.user.getAllowedContentLanguages();
        var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        return contentLanguageOptions.filter(lang => contentLanguages.some(allowedLanguage => allowedLanguage === lang.lang));
    }

    onClose = () => {
        Skilltron.app.AppHelper.navigateToUrl('/t/trainerprogramsview/contentAuthoring');
    }
  
    render() {
        const {user, userContext } = this.props;
        const isEasyGeneratorEnabled = user.getPlatformModuleConfiguration().isEasyGeneratorEnabled();
        return (
            <FederatedMfeStrangler
                mfeImportName={Skilltron.model.FederatedMicroFrontendName.CONTENT_AUTHORING_WEB}
                user={user}
                userContext={userContext}
                ctrCls="content-generation-web"
                expectedComponent={Skilltron.model.FederatedMicroFrontendName.ContentGenerationComponents.CONTENT_GENERATION_VIEW}
                additionalProps={{
                    userPreferedLanguage: Skilltron.app.AppHelper.retrieveUserLanguage() || 'en',
                }}>
                {(ContentGenerationWrapper, commonProps) =>
                    <ContentGenerationWrapper
                        languageOptions={this.getLanguageOptions()}
                        onClose={this.onClose}
                        accessToken={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                        terminologyInfo={Skilltron.app.TerminologyHelper.getAllTerminology()}
                        isEasyGeneratorEnabled={isEasyGeneratorEnabled}
                        microServiceUrls = {{
                            contentGenerationAPIUrl: Skilltron.app.AppHelper.getContentGenerationApiUrl(""),
                            reelPlayerWebUrl: Skilltron.app.AppHelper.getReelPlayerWebUrl(""),
                            skilltronModularApiUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                            skilltronApiUrl: Skilltron.app.AppHelper.getServerUrl("")
                        }}
                        triggerFeedbackEvent={(urlString,eventName)=>{triggerFeatureFeedbackEvent(urlString,{Event_Name:eventName},null)}}
                        {...commonProps}
                        {...this.props}
                    />
                }
            </FederatedMfeStrangler>

        )
    }
}

export default ContentGenerationMicroExperienceView
