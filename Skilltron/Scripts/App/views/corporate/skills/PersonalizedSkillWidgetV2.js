import { triggerFeatureFeedbackEvent } from "../../../AppHelper";
import CustomMenu from "../../../components/CustomMenu";
import FederatedMfeStrangler from "../../../components/FederatedMfeStrangler";
import Toast from "../../../components/Toast";
import ReportContent from "../../exploration/nsfw/ReportContent";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2 = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleFiltersRendererMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        onContentReport: React.PropTypes.func.isRequired,
    },

    getDefaultProps: function () {
        return {
            onRendered: () => {},
            onContentReport: () => {},
        };
    },

    getInitialState: function () {
        return {
            showReportContentPopup: false,
            entityId: null,
            showToast: false,
            showChatExplorePopUp : false,
            refreshSkillWheel : false
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.fireEventOnModuleEnrollment);
         var me = this;
        Skilltron.app.StaticDataHelper.getAllProgramCategories()
        .then(function (data) {
            me.setState({
                skillCategoryDetails: data || []
            })
        });
    },
    
    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.fireEventOnModuleEnrollment);
    },
    
    fireEventOnModuleEnrollment: function () {
        const evt = new Event("lxpskillsweb:corporateflow:enrolledToModule");
        window.dispatchEvent(evt, { bubbles: true, cancelable: true,});
    },

    onAddSkillsMenuClick: function (item) {
        if(item.value == 1){
            this.setState({
                showChatExplorePopUp : true,
                refreshSkillWheel : false
            })
        } else Skilltron.app.AppHelper.navigateToUrl('/l/allPersonalizedSkillsListingView')     
    },

    addSkillBtn: function () {
        return this.props.user.isChatStyleLxpOnboarding() ? 
        <CustomMenu
        ctrCls={'add-skills-dropdown-button'}
        items={[
          {
            label : (
                <div
                  title={S.getLocaleText('personalisedSkillsView.convoSkillExplore')}
                >
                  <img src="Images/StarIcon.svg"
                 alt=" " style={{padding:6}}/>
                  <span>
                    {S.getLocaleText('personalisedSkillsView.convoSkillExplore')}
                  </span>
                </div>
              ),
            value : 1
          },
          {
            label : S.getLocaleText('personalisedSkillsView.browseLibrary'),
            value : 2
          }
        ]}
        uniqueId={1742158344400}
        onItemClick={this.onAddSkillsMenuClick}
        popperCtrCls={'personalized-add-skills-menu'}
      >
        <div className='personalized-add-skills-cta'>
            <div className='menu-label'>{S.getLocaleText('personalisedSkillsView.addSkillsLabel')}</div>
            <div className='menu-icon'>
              <AppIcon isNewIcon={true} iconCls={'down-arrow'} ctrCls={"down-arrow-icon"}/>
            </div>
        </div>
      </CustomMenu>
        : 
         <AppButton
                clickHandler={function() { 
                    Skilltron.app.AppHelper.navigateToUrl('/l/allPersonalizedSkillsListingView')
                 }}
                buttonLabel={S.getLocaleText("personalisedSkillsView.addSkillsLabel")}
                buttonCls="primary-button"
                key={"add-skill-btn"}
            />;
    },

    onWidgetRendered: function (params) {
        this.props.onRendered({
            additionalItemsToRender: params?.hideAddBtn ?[]:[this.addSkillBtn()],
            fullscreenAdditionalItems: [this.addSkillBtn()],
            ...params,
        })
    },

    moduleCardRenderer: function(isLoading, moduleInfo, ctrCls) {
        var isExternalProvider = moduleInfo.isExternalProvider();
        var showUnEnrollButton = moduleInfo.isUserSelfEnrolledToModule() && !moduleInfo.isComplete;
        if (moduleInfo.isClassRoomModule() && (moduleInfo.batchInfo && moduleInfo.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED)) {
            showUnEnrollButton = false;
        }
        // var moduleItemCls = "user-skill-detail";
        if (moduleInfo.isLiveModule()) {
            moduleInfo.isEnrolledInSkill = true; // Since enrolled in skill only can be listed here, marking it as true
        }
        return (
            <SkilltronUI.view.corporate.ModuleListItem 
                key={moduleInfo.moduleId}
                ctrCls={ctrCls + " user-skill-detail"}
                user={this.props.user}
                userContext={this.props.userContext}
                showUnEnrolledButton={false}
                showModuleImage={true}
                moduleData={moduleInfo}
                renderLoadingItem={isLoading}
                onUnEnrolling={Utils.emptyFn}
                isDueDateNeeded={true}
                isStatusInfoNeeded={true}
                canAccessModule={!moduleInfo.isInWaitlist}
                isProgressBarNeeded={true}
                isTypeDurationNeeded={true}
                isExternalProvider={isExternalProvider}
                isActivityAsPopup={false}
                showModuleActivity={false}
                getActivities={Utils.emptyFn}
                storeActivities={Utils.emptyFn}
                showLockModuleMsg={false}
                excludeUniqueId={true}
                canShowVersionTag={true}/>
        );
    },

    renderArtifactCard: function (isLoading, artifact) {
        return (
            <SkilltronUI.view.exploration.ModuleExplorationItemView 
                user={this.props.user}
                userContext={this.props.userContext}
                includeFiltersInResponse={false}
                moduleData={artifact}
                toAllowActivitySelection={false}
                isJourneyMode={false}
                showSkillInfo={true}
                onModuleItemClick={this.openModule.bind(null,artifact)}
                isLearnerJourney={false}
                isPersonalizedSkillsView={false}
            />
        )
    },

    openModule: function (module) {
        if(module.isArtifact()) {
            Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH, true);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    getModuleDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}?isJourneyMode={1}".format(moduleId,false)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleResponse = JSON.parse(response);
                if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                        okButtonClickHandler: Utils.emptyFn
                    });
                } else {
                    var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                    me.showContentDetails(moduleData);
                }

            }
        });
        getSharedModule.submitRequest();
    },

    getArtefactDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var responseData = JSON.parse(data);
                var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
                moduleData.shareLink = null;
                me.showContentDetails(moduleData);
            }
        });
        getSharedModule.submitRequest();
    },

    showContentDetails: function(moduleData) {
        var me = this;
        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay skill-widget-module-details"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                onModuleOpen={me.openModule.bind(null,moduleData)}
                                                                                isJourneyMode={false}
                                                                                user={me.props.user}
                                                                                isLearnerSearchView = {isLearner}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openSuggestionItem : function (e){
        if(isNaN(e.detail.id)){
            this.getArtefactDetails(e.detail.id)
        }
        else{
            this.getModuleDetails(e.detail.id)
        }
    },

    openItemClicked:function(e){
        if(e.detail.type == 1) this.getModuleDetails(e.detail.id)
        else if (e.detail.type == 2 ) this.getArtefactDetails(e.detail.id)
    },

    goBack: function (onBeforeBackNav, onAfterBackNav, toEnforceNavigate) {
        var currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        Skilltron.app.AppHelper.clearHistory(currentUrl);
        var isPrevHistoryEmpty = Skilltron.app.AppHelper.isPrevHistoryStateEmpty() || Skilltron.app.AppHelper.getLastPrevHistoryURL() === "";
        if (isPrevHistoryEmpty) {
            Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
        }
        else {
            if (typeof onBeforeBackNav === "function") {
                onBeforeBackNav();
            }
            this.navBackToPrevHistory(toEnforceNavigate);
            if (typeof onAfterBackNav === "function") {
                onAfterBackNav();
            }
        }
    },

    navBackToPrevHistory: function (toEnforceNavigate) {
        var prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
        var isPrevHistURLAuthVerification = Skilltron.app.AppHelper.getLastPrevHistoryURL() && Skilltron.app.AppHelper.getLastPrevHistoryURL().includes("/auth");
        Skilltron.app.AppHelper.clearPrevHistory(prevHistoryUrl);
        if (isPrevHistURLAuthVerification) {
            Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
        }
        else {
            if (toEnforceNavigate){
                if(!prevHistoryUrl){
                    Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
                } else {
                    Skilltron.app.AppHelper.navigateToUrl(prevHistoryUrl, true, true);
                }
            } else {
                window.history.back();
            }
        }
    },

    openModuleDetailsCard: function (id, isModule) {
        if(isModule) this.getModuleDetails(id);
        else this.getArtefactDetails(id);
    },

    closeModuleDetailsCard: function () {
        this.setState({moduleData: null})
    },

    onSubmitReport: function(reasonText) {
        this.props.onContentReport(reasonText);

        const data = {
            reasonText: reasonText
        }
        const evt = new CustomEvent("lxpskillsweb:corporateflow:onNSFWContentReport", {"detail": data});
        window.dispatchEvent(evt, { bubbles: true, cancelable: true,});
    },

    renderReportContent: function () {
        return (
            <ReportContent 
                toggleShowReportContent={this.hideReportContentPopup}
                entityId={this.state.entityId}
                entityType={Skilltron.model.Journey.LearningItemType.ARTIFACTS}
                toggleShowToast={this.toggleShowToast}
                onSubmit={this.onSubmitReport}
            />
        )
    },

    renderReportToast: function () {
        if(!this.state.showToast) {
            return null;
        }
        
        return (
            <Toast
                toastId={new Date().valueOf()}
                message={S.getLocaleText("nsfwReportContent.miscellaneous.toastSuccess")}
                autoDismiss={true}
                autoDismissTime={2000}
                type={Toast.Type.SUCCESS}
                position={Toast.Position.BOTTOM_LEFT}
                showTitle={false}
                onClose={this.toggleShowToast}
            />
        );
    },

    toggleShowToast: function () {
        this.setState((prevState) => (
            { showToast: !prevState.showToast }
        ));
    },

    hideReportContentPopup: function () {
        this.setState({
            showReportContentPopup: false,
        })
    },
    
    showReportContentPopup: function (id) {
        this.setState({
            showReportContentPopup: true,
            entityId: id,
        })
    },

    refreshSkillWheel: function(shouldRefresh) {
        this.setState({
            showChatExplorePopUp : false,
            refreshSkillWheel : shouldRefresh
        })
    },

    renderOnboardingOverlay: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="lxp-onboarding-view">
                    <SkilltronUI.view.onboarding.EssentialsUserOnboarding
                        user={this.props.user}
                        userContext={2}
                        isFullScreen={true}
                        refreshSkillWheel={this.refreshSkillWheel}
                        showLoadingMask={false}
                        >
                    </SkilltronUI.view.onboarding.EssentialsUserOnboarding>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    render: function () {
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        return (
        <div className="personalised-skills-container full-height">
            {this.state.showReportContentPopup && this.renderReportContent()}
            {this.renderReportToast()}
            <FederatedMfeStrangler
                mfeImportName={Skilltron.model.FederatedMicroFrontendName.LXP_SKILLS_WEB}
                user={this.props.user}
                userContext={this.props.userContext}>
                {(LxpSKillsWebUI, commonProps) =>
                    <LxpSKillsWebUI
                        {...commonProps}
                        apiBaseUrls={{
                            lxpSkillsServiceApi: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(""),
                            evaluationsApi: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                            skillLearningServiceApi: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""),
                            skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                            fileUploadServiceApiUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                            lxpOnboardingServiceApiUrl:Skilltron.app.AppHelper.getLxpEssentialsOnboardingAPIUrl("")
                        }}
                        assessmentUrls={{
                            adaptiveAssessment: Skilltron.app.AppHelper.getAdaptiveAssessmentsWebUrl(""),
                            evaluationsWeb:peopleEvalConfig.evaluationsWebUrl
                        }}
                        terminologyInfoString={Skilltron.app.TerminologyHelper.getAllTerminology()}
                        skillCategoryColor={this.props.user.getPersonalisedSkillsWidgetConfig()?.programCategoryColorCodes}
                        excludeNonDisprzSkills={!!this.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills}
                        lxpSkillCategories={this.props.user.getConfiguredProgramCategoriesForLXP()}
                        careerProgressionConfiguration={this.props.user.getCareerProgressionConfiguration()}
                        openSuggestionItem={this.openSuggestionItem}
                        openItemClicked={this.openItemClicked}
                        openModuleDetailsCard={this.openModuleDetailsCard}
                        moduleCardRenderer={this.moduleCardRenderer}
                        renderArtifactCard={this.renderArtifactCard}
                        navigateBack={this.goBack}
                        onRendered={this.onWidgetRendered}
                        onClickReportContent={this.showReportContentPopup}
                        landingPageRoute={this.props.landingPageRoute || LandingPageRoutes.SKILL_WIDGET}
                        basedOnSkillGapData={this.props.basedOnSkillGapData}
                        postToSkillTron={this.props.postToSkillTron}
                        isFrontlineUsecase={peopleEvalConfig.isFrontlineUsecaseEnabled()}
                        isFirstLoginAfterOnboarding={this.props.user.isFirstLoginAfterOnboarding}
                        isChatStyleOnboarding={this.props.user.isChatStyleLxpOnboarding()}
                        openChatBasedExploration={() => {
                            this.setState({
                                showChatExplorePopUp : true,
                                refreshSkillWheel : false
                            })
                        }}
                        refreshSkillWheel={this.state.refreshSkillWheel}
                        triggerFeedbackEvent={(urlString,eventName)=>{triggerFeatureFeedbackEvent(urlString,{Event_Name:eventName},null)}}                        
                        hidePrioritizationStep={this.props.user.shouldHidePrioritizationStep()}
                        skillCategoryDetails={this.state.skillCategoryDetails}
                    />
                }
            </FederatedMfeStrangler>
            {this.state.showChatExplorePopUp && this.renderOnboardingOverlay()}
        </div>
        );
    }
});

const LandingPageRoutes = {
    SKILL_WIDGET: 'SKILL_WIDGET',
    SKILL_GAP: 'SKILL_GAP',
    MY_SKILL_ASSESSMENT:'MY_SKILL_ASSESSMENT',
    SKILL_WIDGETV2:'SKILL_WIDGET_V2',
    SKILL_WIDGET_FULL_SCREEN : 'SKILL_WIDGET_FULL_SCREEN'
};

SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes = LandingPageRoutes;