import React, { Component, PropTypes } from "react";
import LxpSkillsWebPostMessageType from "../../../model/skill/LxpSkillsWebPostMessageType";

class LxpSkillsWebExternalPageView extends Component {
    constructor(props) {
        super(props);
        this.lxpSkillsWebRef = null;
        this.skillAssessmentRef = null;
    }

    componentDidMount() {
        const text = S.getLocaleText("common.loading");
        Skilltron.app.AppHelper.showLoadingMask({ text });
        var me = this;
        Skilltron.app.StaticDataHelper.getAllProgramCategories()
            .then(function (data) {
                me.setState({
                    skillCategoryDetails: data || []
                })
            });
    }

    clearLearnerAssessmentCache = () => {
        const { user } = this.props;
        Skilltron.app.StaticDataHelper.clearManagerAssignedStatus();
        Skilltron.app.StaticDataHelper.clearCacheForCompletionMetrics();
        Skilltron.app.StaticDataHelper.clearCacheForPersonalisedSkills({
            userName: user.userName,
            loggingEnabled: user.isLoggingEnabled(),
            logSender: "MyPersonalisedSkillsListing",
            dbPointer: user.dbPointer,
            includeAssessmentDetails:
                user.isLxpProClient() || user.isSkillAssessmentsEnabled(),
            excludeNonDisprzSkills:
                !!user.getPersonalisedSkillsWidgetConfig()
                    ?.excludeNonDisprzSkills,
            includeUserRoleInfo:
                user.isLxpProClient() &&
                !!user.getPersonalisedSkillsWidgetConfig()?.showRoleTile,
        });
    };

    onMessageReceived = (data) => {
        const logoConfig = LogoLoader.getLogoConfig();
        const {
            postMessage,
            isReporteeAnalytics,
            user,
            learnerId,
            openSelfAssessment,
            openSkillDetailsPopup,
            routeToLoad,
            onCloseIframe,
            routeParams,
            updateInterestBasedSkill,
            open360LearnerAnalytics,
            evaluationInfo
        } = this.props;

        const getInitialPostMessageType = () => {
            switch (routeToLoad) {
                case LxpSkillsWebRouteTypes.ROLE_SCORE_ANALYTICS:
                    return LxpSkillsWebPostMessageType.SKILL_ASSESSMENT_RESPONSE;
                case LxpSkillsWebRouteTypes.SKILL_ASSESSMENT_LISTING:
                    return LxpSkillsWebPostMessageType.SKILL_ASSESSMENT_RESPONSE;
                case LxpSkillsWebRouteTypes.INTEREST_BASED_SKILL_ASSESSMENT:
                    return LxpSkillsWebPostMessageType.INTEREST_BASED_ASSESSMENT_RESPONSE;
                case LxpSkillsWebRouteTypes.MANAGER_ASSESSMENT:
                    return LxpSkillsWebPostMessageType.MANAGER_ASSESSMENT_RESPONSE;
                case LxpSkillsWebRouteTypes.LEARNER_SKILL_ASSESSMENT_ANALYTICS:
                    return LxpSkillsWebPostMessageType.LEARNER_SKILL_ASSESSMENT_ANALYTICS;
                case LxpSkillsWebRouteTypes.ROLE_READINESS_DASHBOARD:
                    return LxpSkillsWebPostMessageType.ROLE_READINESS_DASHBOARD_RESPONSE; 
                default:
                    return "";
            }
        };

        switch (data?.type) {
            case LxpSkillsWebPostMessageType.LXP_SKILLS_WEB_LOADED:
                this.lxpSkillsWebRef.sendMessage({
                    type: getInitialPostMessageType(),
                    message: {
                        languageKey:
                            Skilltron.app.AppHelper.retrieveUserLanguage(),
                        routeToLoad,
                        routeParams,
                        evaluationInfo,
                        user: {
                            userId: user.userId,
                            dbPointer: user.dbPointer,
                            organizationName: user.organizationName,
                            organizationLogo: logoConfig?.toplogo,
                        },
                        terminologyInfoString:
                            Skilltron.app.TerminologyHelper.getAllTerminology(),
                        accessToken:
                            Skilltron.app.StaticDataHelper.getDataFromCache(
                                "accessToken"
                            ),
                        lxpSkillsServiceApi:
                            Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(
                                ""
                            ),
                        evaluationsApi:
                            Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(
                                ""
                            ),
                        skillLearningServiceApi:
                            Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                                ""
                            ),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        fileUploadServiceApiUrl:
                            Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        themeColor: logoConfig.themeColor,
                        skillCategoryColor:
                            user.getPersonalisedSkillsWidgetConfig()
                                ?.programCategoryColorCodes,
                        isReporteeAnalytics: isReporteeAnalytics,
                        learnerIdToShowAnalytics: learnerId,
                        excludeNonDisprzSkills:
                            !!user.getPersonalisedSkillsWidgetConfig()
                                ?.excludeNonDisprzSkills,
                        isManagerAssessmentEnabled:
                            this.props.user.isLxpGrowthManagerAssessmentEnabled(),
                        isManagerMappedToUser: false,
                        ...postMessage,
                        skillCategoryDetails : JSON.stringify(this.state.skillCategoryDetails)
                    },
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                break;
            case LxpSkillsWebPostMessageType.OPEN_MANAGER_ASSESSMENT_FOR_A_REPORTEE:
                const { skillAssessmentGroupId } = data?.message;
                Skilltron.app.AppHelper.replaceUrl(
                    "/l/skill/{0}/{1}".format(
                        LxpSkillsWebExternalPageView.MFERouteTypes
                            .MANAGER_ASSESSMENT,
                        skillAssessmentGroupId
                    ),
                    true
                );
                break;
            case LxpSkillsWebPostMessageType.OPEN_MANAGER_ASSESSMENT:
                Skilltron.app.AppHelper.replaceUrl(
                    "/l/skill/{0}/listing".format(
                        LxpSkillsWebExternalPageView.MFERouteTypes
                            .MANAGER_ASSESSMENT
                    ),
                    true
                );
                break;
            case LxpSkillsWebPostMessageType.OPEN_SELF_SKILL_ASSESSMENT:
                const { assessmentConfig, isSelfAssessment } = data?.message;
                if (isSelfAssessment) {
                    this.skillAssessmentRef.openAssessmentAfterUpdate(
                        assessmentConfig
                    );
                } else {
                    openSelfAssessment(assessmentConfig, this.lxpSkillsWebRef);
                }
                break;
            case LxpSkillsWebPostMessageType.OPEN_SKILL_DETAILS_POPUP:
                const { skillId } = data?.message;
                openSkillDetailsPopup(skillId);
                break;
            case LxpSkillsWebPostMessageType.UPDATE_INTEREST_BASED_SKILL_LEVEL:
                updateInterestBasedSkill(data?.message);
                Skilltron.app.AppHelper.fire("corporateflow:refreshRecommendations");
                break;
            case LxpSkillsWebPostMessageType.SELF_ASSESSMENT_COMPLETED:
                this.clearLearnerAssessmentCache();
                Skilltron.app.AppHelper.fire("corporateflow:refreshRecommendations");
                break;
            case LxpSkillsWebPostMessageType.MANAGER_ASSESSMENT_COMPLETED:
                Skilltron.app.StaticDataHelper.clearCacheForCheckManagerAssessment();
                break;
            case LxpSkillsWebPostMessageType.OPEN_LEARNER_ANALYTICS_360:
                open360LearnerAnalytics(data?.message);
                break;
            case LxpSkillsWebPostMessageType.GO_HOME:
                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage", false);
                break;
            case LxpSkillsWebPostMessageType.SELF_ASSESSMENT_COMPLETED:
                this.clearLearnerAssessmentCache();
                break;
            case LxpSkillsWebPostMessageType.MANAGER_ASSESSMENT_COMPLETED:
                Skilltron.app.StaticDataHelper.clearCacheForCheckManagerAssessment();
                break;
            case LxpSkillsWebPostMessageType.CLOSE_IFRAME:
                onCloseIframe();
                break;
        }
    };

    render() {
        const sendAssessmentCompletedStatus = () => {
            this.lxpSkillsWebRef.sendMessage({
                type: LxpSkillsWebPostMessageType.SELF_ASSESSMENT_COMPLETED,
            });
            this.clearLearnerAssessmentCache();
        };

        return (
            <div>
                <SkilltronUI.view.admin.ExternalPageView
                    user={this.props.user}
                    ref={(ref) => (this.lxpSkillsWebRef = ref)}
                    onMessageReceive={this.onMessageReceived}
                    pageUrl={Skilltron.app.AppHelper.getLxpSkillsWebUrl("")}
                    ctrCls="micro-experience-external-page-iframe lxpSkillsWeb"
                />
                <SkilltronUI.view.corporate.skills.SkillAssessment
                    user={this.props.user}
                    isLoading={false}
                    isSkillAssessmentPage={true}
                    onAssessmentCompleted={sendAssessmentCompletedStatus}
                    ref={(ref) => (this.skillAssessmentRef = ref)}
                />
            </div>
        );
    }
}

LxpSkillsWebExternalPageView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    postMessage: PropTypes.object,
    routeParams: PropTypes.object,
};

LxpSkillsWebExternalPageView.defaultProps = {
    postMessage: {},
    routeParams: {},
};

const LxpSkillsWebRouteTypes = {
    ROLE_SCORE_ANALYTICS: "roleScoreAnalytics",
    SKILL_ASSESSMENT_LISTING: "skillAssessment",
    INTEREST_BASED_SKILL_ASSESSMENT: "interestBasedSkillAssessment",
    MANAGER_ASSESSMENT: "managerAssessment",
    LEARNER_SKILL_ASSESSMENT_ANALYTICS: "learnerSkillAssessmentAnalytics",
    ROLE_READINESS_DASHBOARD:'roleReadinessDashboard'

};

export default LxpSkillsWebExternalPageView;

LxpSkillsWebExternalPageView.MFERouteTypes = LxpSkillsWebRouteTypes;
