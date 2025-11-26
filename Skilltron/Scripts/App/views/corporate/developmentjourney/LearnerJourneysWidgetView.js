const { default: PendingJourneyView } = require("./PendingJourneyView");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.LearnerJourneysWidgetView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        backToLanding: React.PropTypes.func,
        userContext: React.PropTypes.number,
        journeyIdToPreview: React.PropTypes.number,
        changeUserContext: React.PropTypes.func,
        isDashboardView: React.PropTypes.bool,
        showOnlyPendingJourney: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            viewState: 1,
            backToLanding:Utils.emptyFn,
            accordionState: 0,
            journeyIdToPreview: 0,
            changeUserContext: Utils.emptyFn,
            isDashboardView: false,
            showOnlyPendingJourney: false
        }
    },

    getInitialState: function () {
        return {
            journeyData: null,
            fetched: false,
            journeys: [],
            allJourneysList: [],
            accordionState: this.props.accordionState,
            isStandardJourneyLoaded: false,
            isAdaptiveJourneyLoaded: false,
            searchText:"",
            viewState: this.props.viewState,
            isSelfEnrollableJourneyAvailabe: false,
            isMOOCEnabled: false,
            unEnrollJourneyId: 0,
            enrollJourneyId: 0,
            journeyFetchCompletedCount: 0,
            canExploreJourney: false,
            isSkillAssesmentCompleted : false,
            isDashboardView: false
        };
    },

    onWidgetInView: function (widgetId,isSkillAssesmentCompleted) {
        if (widgetId === "developmentPlan") {
            if (!this.state.fetched || (this.state.fetched && this.props.user.isAutoCreatePersonalizedJourneyEnabled() && isSkillAssesmentCompleted)) {
                this.setState({
                    isSkillAssesmentCompleted: isSkillAssesmentCompleted
                },() => {
                    this.checkIsSelfEnrollableJourneyAvailable()
                })
            }
        }
    },

    componentDidMount: function () {
        if(this.props.journeyIdToPreview != 0){
            this.getJourneyData(this.props.journeyIdToPreview);
        }
        else if(this.props.isDashboardView && !this.props.isFullScreen) {
            this.onWidgetInView("developmentPlan");
        }
        else{
            if (!this.props.isFullScreen) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
            } else {
                this.checkIsSelfEnrollableJourneyAvailable();
            }
            this.checkIfMOOCEnabled();
        }
        Skilltron.app.AppHelper.fire("corporateflow:journeyWidgetRendered",true);
    },

    componentWillUnmount: function () {
        if (!this.props.isFullScreen) {
            Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        }
    },

    checkIfMOOCEnabled: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var moocdata = allMoocPartners.find(function (p) {
                return p.partnerId > 0  && p.partnerId < 100
            });

            me.setState({
                isMOOCEnabled : moocdata ? true: false
            })
        });
    },

    checkIsSelfEnrollableJourneyAvailable: function(){
        var loadingStates = { "fetched" : true}
        if(this.state.isSkillAssesmentCompleted) {
            loadingStates = {
                ...loadingStates,
                loadingState:
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
                        .FETCHING,
                journeys : []
            };
        }
        this.setState(loadingStates);
        var me = this;
        var isSelfEnrollableJourneyAvailabe =  new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/journey/isSelfEnrollableJourneyAvailabe"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var isSelfEnrollableJourneyAvailabe = JSON.parse(data);
                me.setState({
                    isSelfEnrollableJourneyAvailabe: isSelfEnrollableJourneyAvailabe
                },function(){
                    me.getJourneyListing();
                })
            }
        })
        isSelfEnrollableJourneyAvailabe.submitRequest();
    },

    getJourneyListing: function () {
        var me = this;
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys"),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var journeyListing = JSON.parse(responseText);
                if (journeyListing.length > 0) {
                    journeyListing = journeyListing.map(function (journey) {
                        var journeyItem = new Skilltron.model.Journey(journey);
                        journeyItem.completedPercentage = journey.completedPercentage;
                        journeyItem.completedHours = journey.completedHours;
                        journeyItem.journeyUserMetaData = journey.journeyUserMeta;
                        journeyItem.enrollmentType = journey.enrollmentType;
                        journeyItem.publishedOn = journey.publishedOn;
                        var metaData = JSON.parse(journey.journeyMetaData);
                        journeyItem.assignmentType = metaData.assignmentType;
                        journeyItem.assignmentFlow = metaData.assignmentFlow;
                        journeyItem.isDataFetched = false;
                        journeyItem.personalizedLearningItems = {
                            modules:[],
                            artifacts: [],
                            evaluations: []
                        }
                        return journeyItem
                    });
                    let journeys = me.getSortedOrderForJourneys(journeyListing);
                    var isMandatoryJourneyAvaliable = journeys.find(function(journey){
                        return journey.enrollmentType === Skilltron.model.Journey.EnrollmentType.PUSH;
                    })
                    var toRenderSelfTab = me.state.viewState === Skilltron.model.Journey.EnrollmentType.SELF 
                                        || !isMandatoryJourneyAvaliable && me.state.viewState === Skilltron.model.Journey.EnrollmentType.PUSH && me.props.journeyIdToPreview === 0; 
                    me.setState({
                        journeys: journeys,
                        allJourneysList: journeyListing,
                        journeyData: journeys[0],
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        viewState: toRenderSelfTab ? Skilltron.model.Journey.EnrollmentType.SELF : me.state.viewState
                    },function(){
                        if(!me.props.showOnlyPendingJourney && me.props.isFullScreen){
                            me.scrollToJourney()
                            if(toRenderSelfTab){
                                Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/developmentPlan/{0}/{1}".format(this.state.viewState,this.state.accordionState), true);
                            }
                            var isSelfEnrolledAndJourneyIsAvailable = this.state.journeys.find(function(journey){
                                return journey.enrollmentType === Skilltron.model.Journey.EnrollmentType.SELF
                            })
                            this.props.onRendered({
                                fullscreenAdditionalItems: this.state.isSelfEnrollableJourneyAvailabe && isSelfEnrolledAndJourneyIsAvailable ? [this.renderExploreBtn()] : [],
                                includeSearchFilter: true,
                            })
                        }
                    })
                } else {
                    me.setState({
                        journeys: journeyListing,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                    if(me.props.isFullScreen && !me.props.showOnlyPendingJourney){
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillDetailedView.journey.noAccesToJourney"),
                            okButtonClickHandler: me.props.backToLanding
                        });
                    }

                    me.props.onRendered({
                        isEmptyWidget: !me.state.isSelfEnrollableJourneyAvailabe
                    });
                }
            }
        });
        getJourneyDetailsOperation.submitRequest();

    },

    renderExploreBtn: function(){
        return <div className="explore-view-btn">
                <AppButton buttonCls={"v2"} clickHandler={this.loadExternalPage} buttonLabel= {S.getLocaleText("ListingViewSkillDetails.tabs.exploreTabText")}/>
            </div>
    },

    renderSelfEnrollableJourney: function(){
        if(this.state.canExploreJourney){
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"explore-journey-view"}>
                        <SkilltronUI.view.admin.ExternalPageView
                            ctrCls={"explore-journey-iframe"} 
                            user={this.props.user} ref={"exploreJourney"}
                            pageUrl={Skilltron.app.AppHelper.getStandardJourneyWebUrl("#/explore-journey")}
                            onMessageReceive={this.reactToMessage} />
                </SkilltronUI.util.LocalizedOverlay>
        }
        return ""
    },

    reactToMessage: function (data) {
        var exploreJourney = this.refs.exploreJourney;
        var moduleTerminologies  ={};
        data = data || {};
        switch(data.type){
            case "journey-data-request":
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
                    isOjtEnabled: this.props.user.getOjtConfig()?.isEnabled
                }
        
                var msg = {};
                msg.accessToken =  Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");
                msg.skillOrientedLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.themeColor = LogoLoader.getLogoConfig().themeColor;
                msg.logoIdentifier = LogoLoader.getLogoIdentifier();
                msg.isMultiTaggingEnabledLxpClient = this.props.user.isMultiTaggingEnabledLxpClient();
                msg.moduleConfigs = moduleConfigs;
                msg.user = {
                    userId:this.props.user.userId,
                    dbPointer:this.props.user.dbPointer,
                    userName:this.props.user.userName,
                    firstName:this.props.user.firstName,
                    lastName:this.props.user.lastName
                }
                msg.moduleTerminologies = moduleTerminologies;
                if (exploreJourney) {
                    exploreJourney.sendMessage({
                        type: "journey-data-response",
                        msg: JSON.parse(JSON.stringify(msg))
                    });
                }
                break;
            case "close-iframe":
                this.unLoadExternalPage();
                this.setState({
                    journeys: [],
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                }, function(){
                    this.getJourneyListing();
                })
                break;
        }
    },


    loadExternalPage: function(){
        this.setState({
            canExploreJourney: true
        })
    },

    unLoadExternalPage: function(){
        this.setState({
            canExploreJourney: false
        })
    },

    triggerSearch: function(searchText){
        this.setState({
            searchText: searchText
        })
    },

    scrollToJourney: function(){
        if(this.state.accordionState != 0 && this.props.journeyIdToPreview === 0){
            var me = this;
            var journeyToView = this.state.journeys.find(function(journey){
                return journey.journeyId === this.state.accordionState
            },this)
            if(!journeyToView){
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.journey.noAccesToJourney"),
                    okButtonClickHandler: me.onInvalidJourney
                });
            }
            else{
                if(journeyToView.enrollmentType === this.state.viewState){
                    this.refs[this.state.accordionState].scrollIntoView({behavior: 'smooth', block: 'nearest'})
                }
                else{
                    this.setState({
                        viewState: journeyToView.enrollmentType
                    }, function(){
                        Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/developmentPlan/{0}/{1}".format(this.state.viewState,this.state.accordionState), true)
                        this.refs[this.state.accordionState].scrollIntoView({behavior: 'smooth', block: 'nearest'})
                    })
                }
            }
        }
    },
    
    onInvalidJourney: function(){
        Skilltron.app.AppHelper.clearHistory(null, true);
        this.toggleAccordion(0)
    },

    getSkillItemsForJourney: function (journey, currentJourneyIndex, fnCallback = Utils.emptyFn) {
        var me = this;
        var trackingKey = Skilltron.app.AppHelper.getGuid();
        var apiMethod = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/nextSkills?trackingKey={1}".format(journey.journeyId,trackingKey))
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiMethod,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var skills = JSON.parse(responseText);
                journey.personalizedLearningItems.skills = skills;
                journey.personalizedLearningItems.trackingKey = trackingKey;
                var allJourneys = me.state.journeys;
                allJourneys[currentJourneyIndex] = journey
                me.setState({
                    journeys: allJourneys,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                },function(){
                    fnCallback()
                })
            }
        })
        getJourneyDetailsOperation.submitRequest();
    },

    getSortedOrderForJourneys: function(journeyList){

        var sortedJourneyList = journeyList.filter(function(journey){
            return journey.completedPercentage < 100
        }).sort(function (a, b) {
            return a.publishedOn > b.publishedOn ? -1 : 1;
        });

        var completedJourneySortedOrder = journeyList.filter(function(journey){
            return journey.completedPercentage === 100 && (journey.isAdaptiveJourney() || (this.props.isFullScreen && !this.props.showOnlyPendingJourney))
        },this).sort(function (a, b) {
            return a.completedOn > b.completedOn ? -1 : 1;
        });
        sortedJourneyList = sortedJourneyList.concat(completedJourneySortedOrder);
        return sortedJourneyList;
    },

    checkUserCompletionForEvaluation: function (evaluation) {
        var userCompletion = evaluation.userCompletion;
        var isCompleted = false;
        if(userCompletion) {
            var isSelfCompleted = userCompletion.selfCount > 0 ? userCompletion.selfCompletedCount > 0 ? true : false : true;
            var isManagerCompleted = userCompletion.managerCount > 0 ? userCompletion.managerCompletedCount > 0 ? true : false : true;
            isCompleted = isSelfCompleted && isManagerCompleted;
        }
        return isCompleted;
    },

    onUpdateEvaluationRunForJourney: function(journeyIdToChange, mandatoryIdToChange, evaluationData){

        var allJourneys = this.state.journeys.map(function(journey){
            if(journey.journeyId === journeyIdToChange){
                var evaluationToUpdateIndex = journey.personalizedLearningItems.evaluations.findIndex(evl => evl.mandatoryId === mandatoryIdToChange);
                journey.personalizedLearningItems.evaluations[evaluationToUpdateIndex] = evaluationData;
            }
            return journey;
        });

        this.setState({
            journeys: allJourneys
        })
    },

    getJourneyItems: function (journey) {

        var artifacts = journey.personalizedLearningItems.artifacts ? journey.personalizedLearningItems.artifacts : [];
        var modules = journey.personalizedLearningItems.modules ? journey.personalizedLearningItems.modules : [];
        var evaluations = journey.personalizedLearningItems.evaluations ? journey.personalizedLearningItems.evaluations : [];
        var ojts = journey.personalizedLearningItems.ojts ? journey.personalizedLearningItems.ojts : [];
        var art = artifacts.map(function (item) {
            item.completionPercentage = item.percentageCompletion;
            var artif = Skilltron.model.ArtifactModule.getArtifactModuleData(item);
            artif.enrolledOn = item.enrolledOn;
            artif.startedOn = item.startedOn;
            artif.learningHours = item.learningHoursCompleted;
            return artif;
        })
        var mods = modules.map(function (item) {
            item.moduleId = item.id;
            item.moduleName = item.name;
            item.moduleImageUrl = item.imageUrl;
            item.state = item.moduleState;
            item.isEnrolledAlready = item.enrolledOn ? true : false;
            var skillModule = new Skilltron.model.CorpJourneyModule(item);
            return skillModule;
        })

        var concludedLiveModules = mods.filter(mod => mod.isLiveModule() && !mod.isDraft());
        if(concludedLiveModules.length > 0){
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails(false, concludedLiveModules);
        }

        var ojts = ojts.map(function (item){
            item.id = item.ojtId;
            item.name = item.ojtName;
            item.description = item.ojtDescription;
            item.moduleType = Skilltron.model.skill.SkillModule.ModuleTypes.OJT;
            item.isComplete = item.isCompleted;
            item.moduleImageUrl = item.imageUrl;
            var ojt = new Skilltron.model.Ojt(item);
            return ojt;
        })

        var evals = evaluations.map(function (item) {
            var ev =  new Skilltron.model.EvaluationFeedback(item)
            ev.launchDay = item.launchDay;
            ev.userCompletion = item.userCompletion ? JSON.parse(item.userCompletion) : null;
            ev.mandatoryId = item.mandatoryId;
            ev.launchDay = item.launchDay;
            ev.isCompleted = this.checkUserCompletionForEvaluation(ev);
            ev.completedStatus = item.completedStatus;
            ev.evaluationStatus = item.evaluationStatus;
            ev.evaluationStartDate = item.evaluationStartDate
            return ev
        },this)

        journey.personalizedLearningItems.artifacts = art;
        journey.personalizedLearningItems.modules = mods;
        journey.personalizedLearningItems.evaluations = evals;
        journey.personalizedLearningItems.ojts = ojts;
        return journey;
    },

    showFetchingMessage: function () {
        var loadingMsg = S.getLocaleText("skillDetailedView.journey.loadingJourney")
        return <div className={"journey-fetching-msg"}>
            {this.getCenteredMessageDisplay("development-journey-container text-center",loadingMsg, true)}
            </div>
    },

    showEmptyData: function () {
        if(this.state.canExploreJourney){
            return <div className="journey-widget-container">
                        {this.renderSelfEnrollableJourney()}
                    </div>
        }
        if(this.state.isSelfEnrollableJourneyAvailabe && (!this.props.isFullScreen || this.props.showOnlyPendingJourney)){
            return this.renderExploreJourney();
        }
        return (
            <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
        );
    },

    renderJourneyDetail: function () {
        if(this.state.canExploreJourney){
            return this.renderSelfEnrollableJourney()
        }
        if(this.props.isFullScreen && this.props.showOnlyPendingJourney) {
            return this.renderPendingJourneyInFullScreenForDashboard();
        }
        else if (!this.props.isFullScreen) {
            if(this.props.isDashboardView) {
                return this.renderJourneysListingInDashbaord();
            }
            return this.renderNewListOfJourneys()
        } else {
            return this.renderListOfJourneys()
        }
    },

    renderExploreJourney: function(){
        return <div className="journey-explore-container">
                    <div className="explore-icon-container">
                        <img className="journey-completed-image" src='Images/journey_widget/PendingJourneysCompleted.gif' alt={S.getLocaleText("skillDetailedView.journey.pendingJourneysCompleted")} />
                    </div>
                    <div className="explore-msg-container">
                        <div className="explore-head">{S.getLocaleText("skillDetailedView.journey.startJourney")}</div>
                        <div className="explore-description">{S.getLocaleText("skillDetailedView.journey.exploreDescriptionText")}</div>
                        <AppButton clickHandler={this.loadExternalPage}
                            buttonCls="explore-btn"
                            buttonLabel={S.getLocaleText("skillDetailedView.journey.ExploreJourneyBtn")}/>
                    </div>
                </div>
    },

    renderPendingJourneyInFullScreenForDashboard: function () {
        return <PendingJourneyView 
                    user={this.props.user}
                    userContext={this.props.userContext}
                    journeys={this.state.journeys}
                    isSelfEnrollableJourneyAvailabe={this.state.isSelfEnrollableJourneyAvailabe}
                    onRendered={this.onRendered}
                    loadExternalPage={this.loadExternalPage}
                    getJourneyData={this.getJourneyData}
                    selectedJourneyId={this.props.accordionState}
                    isPendingViewInFullScreen={true}
                    renderExploreBtn={this.renderExploreBtn}
                    showOnlyPendingJourney={this.props.showOnlyPendingJourney}
                    onElementUpdate={this.updateElementLocally}
                    />
    },

    renderJourneysListingInDashbaord: function() {
        return <PendingJourneyView 
                    user={this.props.user}
                    userContext={this.props.userContext}
                    journeys={this.state.journeys}
                    getJourneyData={this.getJourneyData}
                    selectedJourneyId={this.props.accordionState}
                    isPendingViewInFullScreen={false}
                    isRenderInDashboard={true}
                    onRendered={this.onRendered}
                    showOnlyPendingJourney={true}
                    onUpdateEvaluationRunForJourney={this.onUpdateEvaluationRunForJourney}
                    checkUserCompletionForEvaluation={this.checkUserCompletionForEvaluation}
                    onElementUpdate={this.updateElementLocally}
                    />
    },

    renderNewListOfJourneys: function () {
        return <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneyItem
            user={this.props.user}
            userContext={this.props.userContext}
            isSelfEnrollableJourneyAvailabe={this.state.isSelfEnrollableJourneyAvailabe}
            journeys={this.state.journeys}
            onTriggerUpdate={this.getJourneyData}
            onRendered={this.onRendered}
            loadExternalPage={this.loadExternalPage}
            checkUserCompletionForEvaluation={this.checkUserCompletionForEvaluation}
            onUpdateEvaluationRunForJourney={this.onUpdateEvaluationRunForJourney}
            />
    },

    onUnEnrollJourney: function(){
        var unEnrollJourneyId = this.state.unEnrollJourneyId;
        this.setState({
            journeys: [],
            unEnrollJourneyId: 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var me = this;
        var requestData = {
            journeyId: unEnrollJourneyId,
            userIdsToRemove: [this.props.user.userId]
        }
        var unEnrollUserFromJourney =  new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/unAssignJourneyToUser"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(requestData),
            callback: function (data) {
                if(me.props.journeyIdToPreview === 0){
                    me.setState({
                        journeyFetchCompletedCount: 0,
                        accordionState: 0
                    },function(){
                        me.getJourneyListing();
                    })
                }
                else{
                    me.props.backToLanding();
                }
            }
        })
        unEnrollUserFromJourney.submitRequest();
    },

    onEnrollJourney: function(){
        var enrollJourneyId = this.state.enrollJourneyId;
        this.setState({
            journeys: [],
            enrollJourneyId: 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        var me = this;
        var requestData = {
            journeyId: enrollJourneyId,
            isUserTobeNotified: true,
            enrollmentType: Skilltron.model.Journey.EnrollmentType.SELF,
            logoIdentifier: LogoLoader.getLogoIdentifier(),
            dbPointer:this.props.user.dbPointer,
            userIds: [this.props.user.userId]
        }
        var enrollUserFromJourney =  new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/assignJourneyToUsers"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(requestData),
            callback: function (data) {
                me.getJourneyData(me.props.journeyIdToPreview);
            }
        })
        enrollUserFromJourney.submitRequest();
    },

    renderListOfJourneys: function () {
        var journeyList = this.state.journeys;
        if(this.state.searchText != ""){
            journeyList = journeyList.filter(function(journey){
                return journey.name.trim().toLowerCase().includes(this.state.searchText.trim().toLowerCase());
            },this)
        }
        var journeyListAsperTab = journeyList, mandatoryJourney = [], selfEnrollJourney = [], personalisedJourney = [];
        
        if(this.props.journeyIdToPreview === 0){
            
            journeyList.forEach(function(journey){
                if(journey.enrollmentType === Skilltron.model.Journey.EnrollmentType.SELF){
                    selfEnrollJourney.push(journey);
                }
                else if(this.props.user.isAdaptiveJourneyEnabled() && journey.isAdaptiveJourney()){
                    personalisedJourney.push(journey);
                }
                else{
                    mandatoryJourney.push(journey);
                }
            },this)

            var isSelfEnrollJourneyAvailable = this.state.journeys.find(function(journey){
                return journey.enrollmentType === Skilltron.model.Journey.EnrollmentType.SELF
            })
    
            switch (this.state.viewState){
                case Skilltron.model.Journey.EnrollmentType.PUSH:
                    journeyListAsperTab= mandatoryJourney;
                    break;
                case  Skilltron.model.Journey.EnrollmentType.SELF:
                    journeyListAsperTab = selfEnrollJourney;
                    break;
                case 3:
                    journeyListAsperTab = personalisedJourney;
                    break;
            }
        }

        var itemsToRender = "";
        if(this.state.isSelfEnrollableJourneyAvailabe && this.state.viewState === Skilltron.model.Journey.EnrollmentType.SELF && !isSelfEnrollJourneyAvailable){
            itemsToRender = this.renderExploreJourney();
        }
        else if(journeyListAsperTab.length === 0){
            itemsToRender = this.renderEmptyResultView();
        }
        else{
            itemsToRender = journeyListAsperTab.map(function (journey) {
                return <div className={"{0}".format(this.state.accordionState)} id={"{0}".format(this.state.accordionState)} ref={"{0}".format(journey.journeyId)}>
                            <SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentShowAllJourneyItem
                                key={journey.journeyId}
                                ref={"{0}".format(journey.journeyId)}
                                id={"{0}".format(this.state.accordionState)}
                                journeyId={journey.journeyId}
                                journeyData={journey}
                                onElementUpdate={this.updateElementLocally}
                                accordionState={this.state.accordionState}
                                toggleAccordion={this.toggleAccordion}
                                onTriggerUpdate={this.getJourneyData}
                                liveClassConfig={journey.liveClassConfig}
                                onUnEnrollJourney={this.showUnEnrollPopup}
                                isJourneyNotEnrolled={journey.enrollmentType === 0 && !journey.isAdaptiveJourney()}
                                onEnrollJourney={this.showEnrollmentPopup}
                                onUpdateEvaluationRunForJourney={this.onUpdateEvaluationRunForJourney}
                                user={this.props.user}
                                isDashboardView={this.props.user.isLearnerDashboardEnabled()}
                                />
                        </div>
            }, this);
        }
        return (
            <div className={`journeys-listing ${this.props.user.isLearnerDashboardEnabled() ? "for-dashbaord" : ""}`}>
                <Scrollbars className="journeys-items">
                    {this.renderUnEnrollConformationPopup()}
                    {this.renderEnrollConformationPopup()}
                    {this.renderJourneyInTabs(mandatoryJourney.length, selfEnrollJourney.length, personalisedJourney.length, (this.state.isSelfEnrollableJourneyAvailabe || isSelfEnrollJourneyAvailable))}
                    {itemsToRender}
                </Scrollbars>
            </div>
        )
    },

    showUnEnrollPopup: function(journeyId){
        this.setState({
            unEnrollJourneyId: journeyId
        })
    },

    renderUnEnrollConformationPopup: function(){
        if(this.state.unEnrollJourneyId != 0){
            var me = this;
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"journey-unenroll-confirmation-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"journey-un-enroll-popup"}
                                                                    yesButtonText={"skillDetailedView.journey.unEnrollConformation"}
                                                                    noButtonText={"common.cancelButton"}
                                                                    onCancel={function () {
                                                                        me.setState({
                                                                            unEnrollJourneyId: 0
                                                                        })
                                                                    }}
                                                                    onSubmit={this.onUnEnrollJourney}
                                                                    messageText={<div className="msg-content">
                                                                        <div className="msg-header">
                                                                            {S.getLocaleText("skillDetailedView.journey.unEnrollToJourneyMsg")}
                                                                        </div>
                                                                        <div className="msg-body">
                                                                            {S.getLocaleText("skillDetailedView.journey.unEnrollToJourneyContentMsg")}
                                                                        </div>
                                                                    </div>}/>
            </SkilltronUI.util.LocalizedOverlay>
            }
            return ""
    },

    showEnrollmentPopup: function(journeyId){
        this.setState({
            enrollJourneyId: journeyId
        })
    },

    renderEnrollConformationPopup: function(){
        if(this.state.enrollJourneyId != 0){
            var journeyToEnroll = this.state.journeys.find(function(journey){
                return journey.journeyId === this.state.enrollJourneyId
            },this);
            var me = this;
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"journey-unenroll-confirmation-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"journey-un-enroll-popup"}
                                                                    yesButtonText={"skillDetailedView.journey.enrollConformation"}
                                                                    noButtonText={"common.cancelButton"}
                                                                    onCancel={function () {
                                                                        me.setState({
                                                                            enrollJourneyId: 0
                                                                        })
                                                                    }}
                                                                    onSubmit={this.onEnrollJourney}
                                                                    messageText={<div className="msg-content">
                                                                        <div className="msg-header">
                                                                            {S.getLocaleText("skillDetailedView.journey.enrollToJourneyMsg")}
                                                                        </div>
                                                                        <div className="msg-body">
                                                                            {S.getLocaleText("skillDetailedView.journey.enrollToJourneyContentMsg").format(journeyToEnroll.name)}
                                                                        </div>
                                                                    </div>}/>
            </SkilltronUI.util.LocalizedOverlay>
            }
            return ""
    },

    renderEmptyResultView: function(){
        var isMandatoryJourneyAvaliable = this.state.journeys.some(function(journey){
            return journey.enrollmentType === Skilltron.model.Journey.EnrollmentType.PUSH && !journey.isAdaptiveJourney()
        });
        var isAdaptiveJourneyAvailable = this.state.journeys.some(function(journey){
            return journey.isAdaptiveJourney();
        })
        var emptyMsg = "";
        if(this.state.viewState === Skilltron.model.Journey.EnrollmentType.PUSH && !isMandatoryJourneyAvaliable){
            emptyMsg = S.getLocaleText("skillDetailedView.journey.mandatoryJourneyEmpty");
        }
        else if(this.state.viewState === 3 && !isAdaptiveJourneyAvailable){
            emptyMsg =  S.getLocaleText("skillDetailedView.journey.personalisedJourneyEmpty");
        }
        else{
            emptyMsg =  S.getLocaleText("skillDetailedView.journey.searchEmpty");
        }

        return <div className="empty-container text-center center-message">
                <SkilltronUI.util.SlickImage ctrCls="journey-noresults-image" imageUrl={"Images/NoResultsFound.svg"}/>
                <div className="journey-noresults-msg">{emptyMsg}</div>
            </div>
    },

    renderJourneyInTabs: function(mandatoryJourneyCount, selfEnrollJourneyCount, adaptiveJourneyCount, isSelfEnrollableJourneyAvailabe){
        var tabs = [];
        if(this.props.journeyIdToPreview != 0 || (!isSelfEnrollableJourneyAvailabe && !this.props.user.isAdaptiveJourneyEnabled())){
            return "";
        }
        if(this.props.user.isAdaptiveJourneyEnabled()){
            var subTabsForStandardJourney = isSelfEnrollableJourneyAvailabe ? [{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.mandatory"),
                data: 1,
                ctrCls: "mandatory-journeys-tab",
                active: this.state.viewState === Skilltron.model.Journey.EnrollmentType.PUSH
            },{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.selfEnrolled"),
                data: 2,
                ctrCls: "self-enrolled-journeys-tab",
                active: this.state.viewState === Skilltron.model.Journey.EnrollmentType.SELF
            }] :[];
    
            tabs = [{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.standardJourneyTab").format(mandatoryJourneyCount + selfEnrollJourneyCount),
                data: 1,
                ctrCls: "standard-journeys-tab",
                active: this.state.viewState === Skilltron.model.Journey.EnrollmentType.PUSH || this.state.viewState === Skilltron.model.Journey.EnrollmentType.SELF,
                subTabs: subTabsForStandardJourney
            },{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.personalisedJourneyTab").format(adaptiveJourneyCount),
                data: 3,
                ctrCls: "personalised-journeys-tab",
                active: this.state.viewState === 3
            }];
        }
        else{
            tabs = [{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.mandatoryTab").format(mandatoryJourneyCount),
                data: 1,
                ctrCls: "mandatory-journeys-tab",
                active: this.state.viewState === Skilltron.model.Journey.EnrollmentType.PUSH
            },{
                name: S.getLocaleText("skillDetailedView.journey.learnerJourneyTabs.selfEnrollTab").format(selfEnrollJourneyCount),
                data: 2,
                ctrCls: "self-enrolled-journeys-tab",
                active: this.state.viewState === Skilltron.model.Journey.EnrollmentType.SELF
            }];
        }

        return <TabbedComponent tabs={tabs} ctrCls={"journey-tabs-container v2"}
                    onTabSelection={this.changeViewState}/>
    },

    changeViewState: function(tabIndex, viewState){
        this.setState({
            viewState: viewState,
            accordionState: 0
        },function(){
            Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/developmentPlan/{0}/{1}".format(this.state.viewState,this.state.accordionState), true);
        })
    },

    toggleAccordion: function(accordionState) {
        if(this.props.journeyIdToPreview === 0){
            this.setState({
                accordionState: this.state.accordionState === accordionState ? 0 : accordionState
            }, function(){
                Skilltron.app.AppHelper.replaceUrl("/l/landingpage/fullscreen/developmentPlan/{0}/{1}".format(this.state.viewState,this.state.accordionState), true);
            });
        }
    },

    updateElementLocally: function () {
        this.forceUpdate();
    },

    getJourneyData: function (journeyId, fnCallback = Utils.emptyFn) {
        var currentJourneyIndex = this.state.journeys.findIndex(function (item) {
            return item.journeyId === journeyId
        });
        var allJourneys = this.state.journeys;

        if(this.props.journeyIdToPreview !== 0 && currentJourneyIndex === -1){
            allJourneys.push(new Skilltron.model.Journey({journeyId: this.props.journeyIdToPreview}))
            currentJourneyIndex = 0
        }

        if(currentJourneyIndex != -1){
            var currentJourney = allJourneys[currentJourneyIndex];

            var me = this;
            var apiMethod = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/learningItems".format(currentJourney.journeyId))
            var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
                serviceUrl: apiMethod,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                excludeCredentials: true,
                callback: function (responseText) {
                    var journeyLearningItems = JSON.parse(responseText);
                    var journeyMetadata = JSON.parse(journeyLearningItems.journeyMetadata);

                    if(journeyLearningItems.journeyId && journeyMetadata.isPublished){
                        currentJourney.completedPercentage = journeyLearningItems.completedPercentage > 100 ? 100 : journeyLearningItems.completedPercentage <= 0 ? 0 : journeyLearningItems.completedPercentage < 1 ? journeyLearningItems.completedPercentage.toFixed(1) : Math.round(journeyLearningItems.completedPercentage);
                        currentJourney.durationDays=journeyLearningItems.journeyDays;
                        currentJourney.publishedOn = journeyLearningItems.publishedOn;
                        currentJourney.completedOn = journeyLearningItems.completedOn;
                        currentJourney.userSurveyUrl = journeyLearningItems.userSurveyUrl;
                        currentJourney.journeyUserMetaData = journeyLearningItems.journeyUserMeta;
                        currentJourney.personalizedLearningItems = journeyLearningItems;
                        currentJourney.enrollmentType = journeyLearningItems.enrollmentType;
                        currentJourney.name = journeyLearningItems.journeyName;
                        currentJourney.description = journeyLearningItems.journeyDescription;
                        currentJourney.assignmentType = journeyMetadata.assignmentType;
                        currentJourney.assignmentFlow = journeyMetadata.assignmentFlow;
                        currentJourney.completedHours = journeyLearningItems.completedLearningHours;
                        currentJourney.targetLearningHours = journeyLearningItems.targetLearningHours;
                        currentJourney.journeyUserMeta = journeyLearningItems.journeyUserMeta;
                        currentJourney.journeyType = journeyLearningItems.journeyType;
                        currentJourney.isDataFetched = true;
                        currentJourney = me.getJourneyItems(currentJourney);
                        currentJourney.personalizedLearningItems.skills = [];                       
                        currentJourney.personalizedLearningItems.skills = [];
                        currentJourney.personalizedLearningItems.skills = [];
                        currentJourney.journeyStatus =  journeyLearningItems?.journeyStatus > 0 
                                                            ? journeyLearningItems.journeyStatus : currentJourney.journeyStatus;      
                        currentJourney.setEvaluationId(journeyLearningItems.evaluationId);
                        currentJourney.setEvaluationRunId(journeyLearningItems.evaluationRunId);
                        
                        var setJourneyData = function(){
                            allJourneys[currentJourneyIndex] = currentJourney;
                                    me.setState({
                                        journeys: allJourneys,
                                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                                    }, function () {
                                        fnCallback();
                                    })
                        }

                        if(currentJourney.isAdaptiveJourney()){
                            if(currentJourney.personalizedLearningItems.learningItems.length > 0){
                                var isInProgress = currentJourney.personalizedLearningItems.modules.concat(currentJourney.personalizedLearningItems.artifacts)
                                                    .some(item => !item.isComplete);
                                        
                                if (!isInProgress && currentJourney.completedPercentage < 100){
                                    me.getSkillItemsForJourney(currentJourney, currentJourneyIndex, fnCallback);
                                }
                                else{
                                    setJourneyData();
                                }
                            }
                            else{
                                me.getSkillItemsForJourney(currentJourney,currentJourneyIndex, fnCallback);
                            } 
                        }
                        else{
                            setJourneyData();
                        }
                    }
                    else{
                        me.navigateToHome()
                    }
                }
            })
            getJourneyDetailsOperation.submitRequest({
                errorHandler: function (errorCode) {
                    me.navigateToHome()
                }
            });
        }
    },

    navigateToHome: function() {
        var me = this
        Skilltron.app.AppHelper.showUserAlert({
            messageText: this.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.LEARNER)? S.getLocaleText("skillDetailedView.journey.accessabilityNoPermission") 
                :S.getLocaleText("skillDetailedView.journey.accessPermissionForNonLearners"),
            okButtonClickHandler: function () {
                var userContext = 0;
                if(me.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.LEARNER)){
                    userContext = Skilltron.app.AppHelper.UserContexts.LEARNER
                }
                else if(me.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER)){
                    userContext = Skilltron.app.AppHelper.UserContexts.SKILLMASTER
                }
                else if(me.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR)){
                    userContext = Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR
                }
                var promise = new Promise(function(resolve, reject){
                    var homeUrl = me.props.user.getStartPageForUser(userContext, false);
                    Skilltron.app.AppHelper.navigateToUrl(homeUrl);
                    resolve();
                })
                promise.then(function(){
                    if(userContext != Skilltron.app.AppHelper.UserContexts.LEARNER){
                        me.props.changeUserContext(userContext);
                    }  
                })
            }
        });
    },

    showData: function () {
        const ctrCls = this.props.isDashboardView ? " journey-in-dashbaord" : ""
        return <div
            className={"journey-widget-container {0} {1} {2}".format(
            !this.props.isFullScreen && this.state.journeys.length === 0 ? "all-journey-completed" : "",ctrCls,
            this.props.renderedFromJourneyLandingPage ? "learner-specific-journey-height" : ""
            )}>
            {this.renderJourneyDetail()}
        </div>
    },

    onRendered: function (otherItemsOnWidgetTopBar) {
        this.props.onRendered({
            showViewAll: this.state.allJourneysList.length > 0,
            isSelfEnrollableJourneyAvailabe: this.state.isSelfEnrollableJourneyAvailabe,
            additionalItemsToRender: otherItemsOnWidgetTopBar,
            loadExternalPage: this.loadExternalPage,
        });
    }


});
