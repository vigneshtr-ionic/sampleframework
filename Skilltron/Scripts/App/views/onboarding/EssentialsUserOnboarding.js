import React from "react/lib/React";
import FederatedMfeStrangler from "../../components/FederatedMfeStrangler";
import { triggerFeatureFeedbackEvent } from "../../AppHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.onboarding");
SkilltronUI.view.onboarding.EssentialsUserOnboarding = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleFiltersRendererMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        isFullScreen : React.PropTypes.bool,
        showLoadingMask : React.PropTypes.bool
    },
    getDefaultProps:function(){
        return {
            user:{},
            isFullScreen : true,
            refreshSkillWheel: () => {},
            showLoadingMask : true,
            onCloseOnboarding : () => {},
            proceedToSaveUser : () => {}
        }
    },
    getInitialState:function(){
        return {

        }
    },

    componentDidMount : function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getAllProgramCategories()
            .then(function (data) {
                me.setState({
                    skillCategoryDetails: data || []
                })
            });
    },

    uploadAvatar : function (avatarDataUrl) {
        var uploadAvatarAndSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/profile-image"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                userImage: avatarDataUrl,
              })
        });
        if(avatarDataUrl)
         uploadAvatarAndSkill.submitRequest();
        else
        this.props.proceedToSaveUser({
            url : ""
        }, false)
        this.props.onUserImageOrStyleUpdate(avatarDataUrl);
    },
    updateLanguagePreference: function () {
        var me = this,
        preferredLanguage = Skilltron.app.AppHelper.retrieveUserLanguage() || "en";
    Skilltron.app.AppHelper.showLoadingMask();
    var updateUserLanguage = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/updateUserLanguage"),
        parameterString: JSON.stringify({language: preferredLanguage}),
        callType: Heuristix.AjaxCaller.MethodTypes.POST,
        callback: function () {
            me.handleLandingPageRedirection(me,preferredLanguage)
        }
    });
    updateUserLanguage.submitRequest();
    },

    onStyleAndAvatarSelection: function(data, isAvatarUpdation){
        if(isAvatarUpdation){
            this.uploadAvatar(data.avatar ? data.avatar : null);
        }
        if(data?.visualStyle) {
            this.props.user.setVisualStyle(data.visualStyle.toLowerCase());
            this.props.onUserImageOrStyleUpdate(null, data.visualStyle, true);
        }
        this.props.onCloseOnboarding();
    },

    onCompleteOnBoarding:function(data){
        this.props.onClose(false);
        this.props.user.setIsUserOnboarded(true);
        this.props.refreshSkillWheel(true)
        this.props.user.setIsFirstLoginAfterOnboarding(true);
        if(data?.visualStyle){
            this.props.user.setVisualStyle(data.visualStyle.toLowerCase())
        }
        if(data?.avatar) {
            this.uploadAvatar(data.avatar);
        }
        this.updateLanguagePreference();
    },

    closeAndRouteToSkillsWidget : function (isSkillMapped) {
        Skilltron.app.AppHelper.hideUserAlert();
        this.props.refreshSkillWheel(isSkillMapped)
    },

    handleLandingPageRedirection :  function (me,preferredLanguage) {
        Skilltron.app.AppHelper.navigateToUrl('/l/landingpage');
        Skilltron.app.AppHelper.hideLoadingMask();
        Skilltron.app.AppHelper.storeUserLanguage(preferredLanguage);
        Skilltron.app.AppHelper.checkAndSetDefaultLanguageAndTheme(preferredLanguage);
        let widget = 'personalizedSkillsView';
        if(me.props.user.isNewLearnerLandingPageEnabled()){
            Skilltron.app.AppHelper.setLatestViewedWidget(widget)
            setTimeout(() => {
                Skilltron.app.AppHelper.fire("corporateflow:scrollToWidget", Skilltron.app.AppHelper.getLatestViewedWidget());
            }, 600);
        }

    },

    render:function (){
        return (
        <div className={`lxp-essentials-user-onboarding-container  ${this.props.isFullScreen ? 'full-width full-height' : '' } ${this.props.ctrCls}`}>
            <FederatedMfeStrangler
             ctrCls={'lxp-essentials-onboarding-mfe'}
             mfeImportName={Skilltron.model.FederatedMicroFrontendName.LXP_ONBOARDING_WEB}
             user={this.props.user}
             userContext={this.props.userContext}
             showLoadingMask={this.props.showLoadingMask}>
                  {(LxpEssentialsOnboardingWebUI, commonProps) =>
                    <LxpEssentialsOnboardingWebUI
                        baseName={'l'}
                        {...commonProps}
                        apiBaseUrls={{
                            lxpOnboardingServiceApi: Skilltron.app.AppHelper.getLxpEssentialsOnboardingAPIUrl(""),
                            skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                            lxpSkillsServiceApi: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("")
                        }}
                        lxpSkillCategories={this.props.user.getConfiguredProgramCategoriesForLXP()}
                        onCompleteOnBoarding={this.onCompleteOnBoarding}
                        onStyleAndAvatarSelection={this.onStyleAndAvatarSelection}
                        user={
                            {
                                ...commonProps.user,
                                roleUdfId :  this.props.user.getUserRoleUdfId() || 0,
                                departmentUdfId : this.props.user.getDepartmentUDFId() || 0,
                                visualStyle : this.props.user.visualStyle,
                                region : this.props.user.region
                            }
                        }
                        pageContext={this.props.pageContext}
                        closeMfe={this.closeAndRouteToSkillsWidget}
                        canPickInterestSkillsInOnboarding={this.props.user.canPickInterestSkillsInOnboarding()}
                        hidePrioritizationStep={this.props.user.shouldHidePrioritizationStep()}
                        triggerFeedbackEvent={(eventName)=>{triggerFeatureFeedbackEvent(null,{Event_Name:eventName},null)}}
                        skillCategoryDetails={this.state.skillCategoryDetails}
                    />
                }

            </FederatedMfeStrangler>
            {this.props.fromUserProfile &&
             <div className="close-alert-button"
             onClick={() => {
                 Skilltron.app.AppHelper.hideUserAlert();
                 this.props.onCloseOnboarding();
             }}><AppIcon ctrCls="profile-close-icon" iconCls="profile-close-icon" isNewIcon={true}/> </div>
            }
        </div>);

    }
});


const LandingPageRoutes = {
    SKILL_WIDGET: 'SKILL_WIDGET',
    SKILL_GAP: 'SKILL_GAP',
    MY_SKILL_ASSESSMENT:'MY_SKILL_ASSESSMENT',
    SKILL_WIDGETV2:'SKILL_WIDGET_V2'
};

SkilltronUI.view.onboarding.EssentialsUserOnboarding.LandingPageRoutes = LandingPageRoutes;