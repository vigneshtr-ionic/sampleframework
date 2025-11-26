import React, { Component } from "react";
import {connect} from "react-redux";

import { setRefreshModule } from "../../../redux/actions/module/ModuleActions";

class TrainerSkillsViewV2 extends Component {
    constructor(props) {
        super(props);

        this.state = {
            showLoader: true,
            metaData: null
        }
    }
    componentDidMount = () => {
        const trainerViewMeta = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SKILLS_VIEWV2));
        if(trainerViewMeta)
        {
            sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SKILLS_VIEWV2);
            this.setState({
                metaData: trainerViewMeta
            });
        }

        ReactDOM.findDOMNode(this.refs.trainerSkills).addEventListener('load', this.hideLoader);
    };

    componentWillUnmount = () => {
        ReactDOM.findDOMNode(this.refs.trainerSkills).removeEventListener('load', this.hideLoader);
    };
    
    render = () => {
        return (
            <div className="corp-trainer-skills-iframe-container">
                <SkilltronUI.view.admin.ExternalPageView
                    ctrCls={"corp-trainer-skills-container"}
                    ref={"trainerSkills"}
                    user={this.props.user} 
                    onMessageReceive={this.reactToTrainerSkillsViewMsgs}
                    pageUrl={Skilltron.app.AppHelper.getLxpSelfServiceWebUrl("")}
                />
                <div className={`loading-mask ${this.state.showLoader ? "show" : "hide"}`}>
                    <div className='loader'/>
                    <div className="message">{S.getLocaleText("common.settingThingsUpMessage")}</div>
                </div>
            </div>
        );
    };
            
    reactToTrainerSkillsViewMsgs = (data) => {
        data = data || {};
        var themeColor = LogoLoader.getLogoConfig().themeColor;

        const trainerMetaDataToSend = this.state.metaData && {
            skillId: this.state.metaData?.skillId || 0,
            skillFamilyId: this.state.metaData?.skillFamilyId || 0,
            skillCategoryId: this.state.metaData?.skillCategoryId || 0,
        };

        switch (data.type) {
            case "growth-onboarding-data-request":
                this.refs.trainerSkills.sendMessage({
                    type: "trainer-skills-response",
                    msg: {
                        type: "trainer-skills-response",
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: JSON.stringify({
                            userId: this.props.user.userId,
                            userName: this.props.user.userName,
                            dbPointer: this.props.user.dbPointer,
                            productPermissions: this.props.user.productPermissions,
                            isBuzzEnabled: this.props.user.isBuzzEnabled(),
                            visualStyle : this.props.user.visualStyle 
                        }),
                        availableLanguages: this.props.user.getAllowedContentLanguages(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                        lxpSkillServiceAPIUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(""),
                        adminWebUrl : Skilltron.app.AppHelper.getAdminWebUrl(""),
                        imageSearchMicroServiceAPIUrl : Skilltron.app.AppHelper.getImageSearchMicroServiceAPIUrl(""),
                        isSkillBuilderEnabled : this.props.user.isSkillBuilderEnabled(),
                        themeColor: themeColor,
                        routeToLoad: this.state.metaData?.listingType === "skillFamily" 
                                        ? "TRAINER_SKILLFAMILIES_LISTING_VIEW" 
                                        : "TRAINER_SKILLS_LISTING_VIEW",
                        skillCategoryIds: JSON.stringify(this.props.user.getConfiguredProgramCategoriesForLXP()),
                        metaData: trainerMetaDataToSend,
                        fileUploadServiceUrl : Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        isLxpProClient: this.props.user.isLxpProClient(),
                        isLxpEssentialsClient: this.props.user.isLxpEssentialsClient(),
                        isArtifactSearchV2Enabled:this.props.user.isArtifactSearchV2Enabled(),
                        isArtifactSearch:this.props.user.isArtifactSearchEnabled(),
                    }
                });
                break;

            case "lxpskillsservice-iframe-close":
                const { routeType, metaData } = data.msg;
                this.handleNavigation(routeType, metaData);
                break;

            case "lxpskillsservice-open-trainer-sidebar":
                this.props.toggleFullScreenView(false);
                break;
                
            case "lxpskillsservice-close-trainer-sidebar":
                this.props.toggleFullScreenView(true);
                break;
        }
    }

    handleNavigation = (routeType, metaData) => {
        switch(routeType)
        {
            case "SKILL_FAMILY_BUZZ_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskillsview/buzz/{0}".format(metaData.skillFamilyId));
                break;
            case "SKILL_BUZZ_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskilldetailsview/{0}/buzz".format(metaData.skillId), true);
                break;
            case "SKILL_ANALYTICS_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskilldetailsview/{0}/analytics".format(metaData.skillId), true);
                break;
            case "SKILL_MODULE_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskilldetailsview/{0}/modules".format(metaData.skillId), true);
                break;
            case "SKILL_ARTEFACT_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskilldetailsview/{0}/artefacts".format(metaData.skillId), true);
                break;
            case "SKILL_AUDIENCE_VIEW":
                this.navigateWithCacheRefresh("/t/trainerskilldetailsview/{0}/users".format(metaData.skillId), true);
                break;
        }
    }

    hideLoader = () => {
        this.setState({
            showLoader: false,
        });
    }

    navigateWithCacheRefresh = (url, refreshCache = false) => {
        if(refreshCache)
        {
            this.props.setRefreshModule({
                refreshModule: true
            })
        }
        Skilltron.app.AppHelper.navigateToUrl(url);
    }
}


const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})

export default connect(null, mapDispatchToProps)(TrainerSkillsViewV2);