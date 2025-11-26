const { SearchVersions } = require("../../model/enum/SearchVersions");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpJourneySequencer = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        journeyData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        isJourneyPublished: React.PropTypes.bool,
        onElementCountUpdate: React.PropTypes.func,
        onTabSelection: React.PropTypes.func,
        handleJourneyForRetiredModules: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isJourneyPublished: false,
            moduleTypes: [],
            onElementCountUpdate: Utils.emptyFn,
            onTabSelection: Utils.emptyFn,
            handleJourneyForRetiredModules: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            isMOOCEnabled: false
        };
    },

    componentDidMount: function () {
      this.checkIfMOOCEnabled();
    },

    componentDidUpdate: function (prevProps) {
        if(prevProps.journeyData?.searchText !== this.props.journeyData?.searchText){
            this.postMessageToMFE();
        }
    },

    componentWillReceiveProps: function(nextProps){
        if(this.props.isJourneyPublished != nextProps.isJourneyPublished){
            this.postMessageToMFE();
        }
    },

    checkIfMOOCEnabled: function () {
        const me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            const moocData = allMoocPartners.find(partner=> {
                const moocPartner = new Skilltron.model.MoocPartner(partner);
                return moocPartner.isMoocPartner() || moocPartner.considerAsMoocModule();
            });

            me.setState({
                isMOOCEnabled : !!moocData
            },me.getModuleTerminologies)
        });
    },

    getModuleTerminologies: function () {
        var me = this;
        var getModuleTerminologies = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/journey/getModuleTerminologiesForSearch"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                me.setState({
                    moduleTypes: result,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })
            }
        });
        getModuleTerminologies.submitRequest();
    },

    showData: function () {

        return <div className="journey-sequence-view"><SkilltronUI.view.admin.ExternalPageView key={"journey-sequence"}
                                                                                               pageUrl={Skilltron.app.AppHelper.getStandardJourneyWebUrl("#/sequence-modules")}
                                                                                               user={this.props.user} ref={"journeyView"}
                                                                                               onMessageReceive={this.reactToMessage}/></div>
    },

    getModuleData: function (moduleId) {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var moduleData = new Skilltron.model.skill.SkillModule(JSON.parse(data));
                moduleData.activities = [];
                moduleData.discoverabilityData.moduleTags = moduleData.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                me.renderModuleDetails(moduleData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    getArtifactData: function(moduleId){
        var me = this;
        var getArtifactDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var responseData = JSON.parse(data);
                var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
                me.renderModuleDetails(moduleData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getArtifactDataOperation.submitRequest();
    },

    getOJTData: function(ojtId){
        var me = this;
        var getOJTDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl("/{0}".format(ojtId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: function(data){
                var responseData = JSON.parse(data);
                responseData.moduleType = Skilltron.model.skill.SkillModule.ModuleTypes.OJT;
                responseData.moduleId = responseData.id;

                var ojtData = new Skilltron.model.Ojt(responseData);
                me.renderModuleDetails(ojtData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        })
        getOJTDataOperation.submitRequest();
    },

    postMessageToMFE: function(){
        var reportViewFrame = this.refs.journeyView;
        var moduleTerminologies  ={};
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(window.appContainer.state.appUser.getPeopleEvaluationConfig());

                var moduleConfigs ={
                    isClassroomEnabled: true,
                    isSelfPacedEnabled: true,
                    isLiveEnabled: this.props.user.getPlatformModuleConfiguration().isLiveEnabled(),
                    isMOOCEnabled: this.state.isMOOCEnabled,
                    learningWalletConfig:this.props.user.getLearningWalletConfig(),
                    isArtifactsEnabled: this.props.user.isArtifactSearchEnabled(), // to be updated based on platform setting this.props.user.isArtifactSearchEnabled(),
                    is360DegreeFeedbackEnabled: peopleEvalConfig.isSkillBasedAssessmentEnabled(),
                    isStandaloneSurveysEnabled: peopleEvalConfig.isStandaloneSurveysEnabled(),
                    ojtConfig: this.props.user.getOjtConfig()
                }

                var moduleTerminologies  ={};

                if(this.state.moduleTypes) {
                    this.state.moduleTypes.forEach(function (item) {
                        switch(item.typeId){
                            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                                moduleTerminologies["selfPaced"] = item.typeName;
                                break;
                            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                                moduleTerminologies["classroom"] = item.typeName;
                                break;
                            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                                moduleTerminologies["mooc"] = item.typeName;
                                break;
                            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                                moduleTerminologies["live"] = item.typeName;
                                break;
                        }
                    })
                }

                var msg = {};
                msg.accessToken =  Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.reportConfiguration = this.props.reportConfiguration;
                msg.exportInProgress = Skilltron.app.AppHelper.isExportInProgress();
                msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");  //needed in user filter for reports
                msg.modularMonolithApiUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("");
                msg.analyticsMicroServiceAPIUrl=Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""); // needed for report downloads
                msg.skillOrientedLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""); // needed for journey analytics
                msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                msg.ojtMicroServiceApiUrl = Skilltron.app.AppHelper.getOjtMicroServiceApiUrl("");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.themeColor = LogoLoader.getLogoConfig().themeColor;
                msg.logoIdentifier = LogoLoader.getLogoIdentifier();
                msg.toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForJourney();
                msg.isQuizV2Enabled = this.props.user.isQuizV2Enabled();
                msg.user = { //passing basic user info to report view, needed for filter request
                    userId:this.props.user.userId,
                    dbPointer:this.props.user.dbPointer,
                    userName:this.props.user.userName,
                    firstName:this.props.user.firstName,
                    lastName:this.props.user.lastName
                }
                msg.journeyData = this.props.journeyData;
                msg.moduleConfigs = moduleConfigs;
                msg.moduleTerminologies = moduleTerminologies;
                msg.searchServiceUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
                msg.trainerSearchPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                msg.searchWebUrl = LogoLoader.getSearchWebUrl();
                msg.isArtifactSearchV2Enabled = this.props.user.isArtifactSearchV2Enabled();
                msg.isArtifactSearch = this.props.user.isArtifactSearchEnabled();
                msg.isMultiTaggingEnabledLxpClient = this.props.user.isMultiTaggingEnabledLxpClient();
                if (reportViewFrame) {
                    reportViewFrame.sendMessage({
                        type: "journey-data-response",
                        msg: JSON.parse(JSON.stringify(msg))
                    });
                }
    },

    showUserAlert: function(message, canNavigateToScorecard = false){
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                                                             yesButtonText={"common.okay"}
                                                             displayNoButton={false}
                                                             onSubmit={function () {
                                                                Skilltron.app.AppHelper.hideUserAlert();
                                                                if(canNavigateToScorecard){
                                                                    me.props.onTabSelection(null, 11)
                                                                }
                                                            }}
                                                             messageText={
                                                                <div className="journey-list-msg">
                                                                    <div className="popup-header">
                                                                        {S.getLocaleText("common.confirmButton")}
                                                                    </div>
                                                                    <div className="popup-content">
                                                                        {message}
                                                                    </div>
                                                                </div>
                                                             }
                                                             />
        </SkilltronUI.util.LocalizedOverlay>
        })
    },

    reactToMessage: function (data) {
        data = data || {};
        switch(data.type){
            case "journey-data-request":
                this.postMessageToMFE();
            break;
            case "journey-module-preview":
                var previewModule = data.msg;
                if(previewModule.moduleId){
                    Skilltron.app.AppHelper.showLoadingMask({
                        text: S.getLocaleText("common.loading")
                    });
                    if(previewModule.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS){
                        this.getArtifactData(previewModule.moduleId);
                    }
                    else if(previewModule.learningItemType === Skilltron.model.Journey.LearningItemType.OJT){
                        this.getOJTData(previewModule.moduleId);
                    }
                    else{
                        var moduleId = parseInt(previewModule.moduleId);
                        this.getModuleData(moduleId);
                    }
                }
                else if(previewModule.moduleData){
                    var moduleData = {};
                    if(previewModule.moduleData?.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.OJT){
                        moduleData = new Skilltron.model.skill.SkillModule(data.msg.moduleData);
                    }
                    else{
                        moduleData = new Skilltron.model.Ojt(data.msg.moduleData);
                    }
                    this.renderModuleDetails(moduleData);
                }
            break;
            case "journey-element-update":
                var updatedElementCount = data.elementCount;
                if(updatedElementCount != this.props.journeyData.elementsCount){
                    this.props.onElementCountUpdate(updatedElementCount);
                }
            break;
            case "last-element-delete":
                this.showUserAlert(S.getLocaleText("skillDetailedView.journey.deleteElementinJourneyMsg"));
            break;
            case "removed-element-in-scorecard":
                this.showUserAlert(S.getLocaleText("skillDetailedView.journey.elementMappedToScorecard"), true);
            case "journey-has-retired-modules":
                this.props.handleJourneyForRetiredModules(data.msg);
            break;
        }
    },
    
    renderModuleDetails: function (module) {
        var isReadOnly = (!module.isAccessible || !module.canUserEditThisModule(this.props.user.userId) || module.isMOOCMOdule()) && !module.isOJT();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isReadOnly={isReadOnly}
                                                                                openInNewTab={true}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                includeFiltersInResponse={true}
                                                                                />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("loadingMask.defaultLoadingMessage");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                displayMsg={S.getLocaleText("widgets.common.noDataFound")}/>);
    },

});
