import React, { Component } from "react";
import {
    clearHistory,
    navigateToUrl,
    getLxpSkillServiceAPIUrl,
    getLxpSelfServiceWebUrl,
    getCacheInvalidatedUrl,
    getServerUrl,
    getCurrentHashPath,
} from "../../../AppHelper";

class CareerAdvancement extends Component {
    constructor(props) {
        super(props);
    }

    componentDidMount = () => {};

    componentWillUnmount = () => {};

    getRouteType = () => {
        switch (parseInt(this.props.viewType)) {
            case 1:
                return CareerAdvancement.MFERouteTypes.LEARNER_CAREER_PROGRESSION_LANDINGPAGE;
            case 2:
                return CareerAdvancement.MFERouteTypes.LEARNER_CAREER_PROGRESSION_PROGRESS;
            case 3:
                return CareerAdvancement.MFERouteTypes.MANAGER_CAREER_PROGRESSION_LANDINGPAGE;
        }
    };

    render = () => {
        return (
            <SkilltronUI.view.admin.ExternalPageView
                ref={"careerProgression"}
                ctrCls="career-advancement-iframe"
                user={this.props.user}
                onMessageReceive={this.reactToMessage}
                pageUrl={getCacheInvalidatedUrl(getLxpSelfServiceWebUrl())}
            />
        );
    };

    reactToMessage = (data) => {
        data = data || {};
        var requestType = data.type || data.source;
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        
        switch (requestType) {
            case "growth-onboarding-data-request":
                this.refs.careerProgression.sendMessage({
                    type: "user-career-data-response",
                    msg: {
                        accessToken:
                            Skilltron.app.StaticDataHelper.getDataFromCache(
                                "accessToken"
                            ),
                        languageKey:
                            Skilltron.app.AppHelper.retrieveUserLanguage(),
                        skilltronAPIUrl:
                            Skilltron.app.AppHelper.getServerUrl(""),
                        user: JSON.stringify({
                            userId: this.props.user.userId,
                            userName: this.props.user.userName,
                            displayName: this.props.user.getFullName(),
                            dbPointer: this.props.user.dbPointer,
                            profileImageUrl: this.props.user.userImage,
                        }),
                        terminologyInfoString: JSON.stringify(
                            Skilltron.app.TerminologyHelper.getAllTerminology()
                        ),
                        lxpSkillServiceAPIUrl:
                            Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(
                                ""
                            ),
                        isLxpProClient: this.props.user.isLxpProClient() && !this.props.user.isLxpEssentialsClient(),
                        routeToLoad: this.getRouteType(),
                        learnerUserId: this.props.learnerUserId,
                        themeColor: themeColor,
                    },
                });
                break;
            case "lxpskillsservice-iframe-close":
                clearHistory(getCurrentHashPath());
                navigateToUrl("/l/landingpage", false, true);
                Skilltron.app.AppHelper.fire("corporateflow:refreshNotificationCount", null);
                if(parseInt(this.props.viewType) === 1) {
                    Skilltron.app.StaticDataHelper.clearCacheForPersonalisedSkills({
                        userName: this.props.user.userName,
                        loggingEnabled: this.props.user.isLoggingEnabled(),
                        logSender: "MyPersonalisedSkillsListing",
                        dbPointer: this.props.user.dbPointer,
                        includeAssessmentDetails: this.props.user.isLxpProClient() || this.props.user.isSkillAssessmentsEnabled(),
                        excludeNonDisprzSkills: !!this.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
                        includeUserRoleInfo: this.props.user.isLxpProClient() && !!this.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile
                    });
                }
                break;
        }
    };
}

export default CareerAdvancement;

CareerAdvancement.MFERouteTypes = {
    LEARNER_CAREER_PROGRESSION_LANDINGPAGE: 'LEARNER_CAREER_PROGRESSION_LANDING',
    LEARNER_CAREER_PROGRESSION_PROGRESS: 'LEARNER_CAREER_PROGRESSION_PROGRESS',
    MANAGER_CAREER_PROGRESSION_LANDINGPAGE:
        'MANAGER_CAREER_PROGRESSION_LANDINGPAGE',
};
  