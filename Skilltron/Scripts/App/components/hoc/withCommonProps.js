import React, { Component } from "react";

/**
 * This component is used for sharing common props to the MFEs.
 * It is currently used in `FederatedMFEStrangler`, and can be extended to other components as well.
 * Make sure you add only the common props for the MFE.
 */

const withCommonProps = function (ComponentToWrap) {
    class WrappedComponent extends Component {
        render() {
            return (
                <ComponentToWrap
                    {...this.props}
                    isFederatedUI
                    accessToken={Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}
                    apiUrls={{
                        skilltronApiUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        skilltronModularApiUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                        analyticsMicroServiceApiUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                        analyticsDotNet5MicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl(""),
                        skillLearningServiceApiUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                        metricsMicroServiceApiUrl: Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl(""),
                        coachingMicroServiceApiUrl: Skilltron.app.AppHelper.getCoachingMicroServiceAPIUrl(""),
                        fileUploadMicroServiceApiUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        videoUploadMicroServiceApiUrl: Skilltron.app.AppHelper.getVideoUploadServiceApiUrl(""),
                        workflowServiceUrl: Skilltron.app.AppHelper.getWorkflowServiceUrl(""),
                        universalFeedbackApiUrl: Skilltron.app.AppHelper.getUniversalFeedbackApiUrl(),
                        auditlogApiUrl: Skilltron.app.AppHelper.getAuditlogAPIUrl(""),
                        creatorEconomyApiUrl: Skilltron.app.AppHelper.getCreatorEconomyApiUrl(),
                        evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        modularQuizMicroServiceAPIUrl: Skilltron.app.AppHelper.getModularQuizMicroServiceAPIUrl(""),
                        searchServiceUrl: Skilltron.app.AppHelper.getSearchServiceUrl(""),
                        lxpSkillServiceAPIUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(""),
                        assessmentGenerationApiUrl: Skilltron.app.AppHelper.getAssessmentGenerationApiUrl(""),
                        parserSubmissionApiUrl: Skilltron.app.AppHelper.getParserSubmissionApiUrl(""),
                        selfpacedModuleApiUrl: Skilltron.app.AppHelper.getSelfpacedModuleApiUrl(""),
                        contentGenerationAPIUrl: Skilltron.app.AppHelper.getContentGenerationApiUrl(""),
                        reelPlayerWebUrl: Skilltron.app.AppHelper.getReelPlayerWebUrl(""),
                        reelServerApiUrl: Skilltron.app.AppHelper.getReelServerApiUrl("")
                    }}
                    languageKey={Skilltron.app.AppHelper.retrieveUserLanguage()}
                    userLanguage={Skilltron.app.AppHelper.retrieveUserLanguage()}
                    terminologyInfo={Skilltron.app.TerminologyHelper.getAllTerminology()}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    isNSFWContentManagementEnabled={this.props?.user?.isNSFWContentManagementEnabled()}
                    isContentRetirementEnabled={this.props?.user?.isContentRetirementEnabled()}
                    isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled()}
                    themeColor={LogoLoader.getLogoConfig().themeColor}
                    getSearchV2={LogoLoader.getSearchV2}
                    configuredProgramCategoriesForLXP={this.props?.user?.getConfiguredProgramCategoriesForLXP()}
                    skilltronIsLearner={Skilltron.model.User.isLearner} 
                    skilltronLearnerSkillModule={Skilltron.model.skill.LearnerSkillModule} 
                    skilltronSkillModule={Skilltron.model.skill.SkillModule}
                    skilltronArtifactModule={Skilltron.model.ArtifactModule}
                    organizationalMetaDataFields={this.props.user?.organizationalMetaDataFields}
                    isLiveFeatureEnabled={this.props.user?.isLiveFeatureEnabled()}
                    skilltronLiveModuleOperationsHelper={Skilltron.ui.skilldetail.LiveModuleOperationsHelper}
                    isAllSessionsAttendanceImportant={this.props.user?.isAllSessionsAttendanceImportant()}
                    lxpConfigurations={this.props.user?.getLxpConfigurations()}
                    skilltronNavigateToUrl={Skilltron.app.AppHelper.navigateToUrl}
                    skilltronReplaceUrl={Skilltron.app.AppHelper.replaceUrl}
                    cdnUrl={Skilltron.app.AppHelper.getCdnUrl()}
                />
            )
        }
    }
    return WrappedComponent;
}

export default withCommonProps;
