import { Component } from "react";
import LearnerLandingLeftMenu from "../../../views/corporate/learnerLandingPageLeftPane/LearnerLandingLeftMenu";
import LearnerLandingPageHelper from "../../../helpers/Learner/LearnerLandingPageHelper";
import { getPendingRequestForUser } from "../../../views/corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper";
import OjtHelper from "../../../helpers/OjtHelper";
const withLearnerLandingPage = (WrapperComponent) => {
    return class extends Component {
        constructor(props) {
            super(props);
            this.state = {
                currentWidget: "",
                isLeftPaneExpanded: true,
                isScrollingOnItemSelect: false,
                pendingEvaluations: [],
                widgetsToRemove: [],
                ojtTakeItem: null,
                ojtConductItem: null,
                pendingRequestForApprover: null,
                pendingRequestForLearner: null,
                isActionCentreDataFetched : false,
                isPendingAssessmentAvailable: false,
                myContestsList: [],
                viewCoachingDetails: false,
                isExternalComponentLoaded: false,
                unloadMicroApp: Utils.emptyFn,
                popupCounter: 0,
                isSurveyPopupClosed: false
            }
        }

        componentDidMount() {
            Skilltron.app.AppHelper.bind("corporateflow:evaluationFeedbackSubmitted", this.refreshPendingEvaluations);
            Skilltron.app.AppHelper.bind("corporateflow:learnerWidgetToRemove", this.notifyWidgetRemoval);

            if (!this.props.fullScreenComponent){
                Skilltron.app.AppHelper.bind("notification:showCoachingPopup", this.getMyCoachingDetails);
                if (this.props.user.canShowCoachingModule()) {
                    this.getMyCoachingDetails();
                }
                else {
                    this.setState({
                        popupCounter: this.state.popupCounter + 1
                    })
                }

                this.getPendingAssessmentEvaluation();
                if (this.props.user.getContestsConfig().enabled === true) {
                    this.getLearnerContestsList();
                }
                else {
                    this.setState({
                        popupCounter: this.state.popupCounter + 1
                    })
                }
                this.setState({
                    currentWidget: Skilltron.app.AppHelper.getLatestViewedWidget()
                }, ()=> {
                    Skilltron.app.AppHelper.fire("corporateflow:scrollToWidget", Skilltron.app.AppHelper.getLatestViewedWidget());
                })
            }
                
        }

        componentWillUnmount() {
            Skilltron.app.AppHelper.unbind("corporateflow:evaluationFeedbackSubmitted", this.refreshPendingEvaluations);
            Skilltron.app.AppHelper.unbind("corporateflow:learnerWidgetToRemove", this.notifyWidgetRemoval);
            Skilltron.app.AppHelper.unbind("notification:showCoachingPopup", this.getMyCoachingDetails);
        }

        getLearnerContestsList = () => {
            var me = this;
            var urlWithParams = Skilltron.app.AppHelper.getContestMicroServiceAPIUrl("learner/{0}/contests".format(this.props.user.userId))
            var getLearnerContestsLis = new Heuristix.AjaxCaller({
                serviceUrl: urlWithParams,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
                callback: function (data) {
                    var myContestDetails = JSON.parse(data);
                    var contestViewedList = me.getViewedUserContestList()
                    var myContestsList = myContestDetails.map(function (contest) {
                        var isContestViewed = contestViewedList.includes(me.getContestUniqueId(contest.contestId))
                        return {
                            "contestId": contest.contestId,
                            "isContestViewed": isContestViewed
                        }
                    })
                    me.setState({
                        myContestsList: myContestsList,
                        popupCounter: me.state.popupCounter + 1
                    })
                }
            });
            getLearnerContestsLis.submitRequest();
        }


        getMyCoachingDetails = (showCoachingPopup = false) => {
            var me = this;
            let kpiConfig = this.props.user.getKPIConfig();
            let isCoachingDetailsShown = Skilltron.app.StaticDataHelper.getDataFromCache("isCoachingDetailsShown");
            if (!isCoachingDetailsShown || showCoachingPopup || kpiConfig?.noOfTimesLearnerSkipCoaching == 0) {
                var urlWithParams = "{0}?coacheeId={1}".format(Skilltron.app.AppHelper.getCoachingMicroServiceAPIUrl("api/coaching/getAll"), this.props.user.userId)
                var getMyCoachingDetails = new Heuristix.AjaxCaller({
                    serviceUrl: urlWithParams,
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    headers: [{
                        name: "Access-Token",
                        value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                    }],
                    callback: function (data) {
                        var myCoachingDetails = JSON.parse(data);
                        me.setState({
                            popupCounter: me.state.popupCounter + 1
                        })
                        me.displayCoachingDetailsCard(myCoachingDetails);
                    }
                });
                getMyCoachingDetails.submitRequest();
            }
        }

        displayCoachingDetailsCard = (myCoachings) => {
    
            var isCoachingAvailable = myCoachings.some(function (coaching) {
                return !coaching.isCompleted || !coaching.hasViewed;
            })
    
            if (isCoachingAvailable) {
                this.setState({
                    viewCoachingDetails: true,
                }, function () {
                    this.viewMyCoachingDetails();
                })
            }
        }

        viewMyCoachingDetails = () => {
            var me = this;
            Skilltron.app.AppImportHelper
                .importApp("coaching-web-app")
                .then(function (lib) {
                    var kpiConfig = me.props.user.getKPIConfig();
                    var propsToSend = Skilltron.app.MicroAppHelper.getRequestConfig(me.props);
                    propsToSend.pageToLoad = SkilltronUI.view.corporate.MyReporteesWidget.PAGES.COACHING_DETAILS;
                    propsToSend.reportConfiguration = {
                        coachUserId: me.props.user.userId,
                        canShowCoachingOnlyWhenKpiExists: true,
                        kpiScoreLbl: S.getLocaleText("coachingPeopleView.kpiScoreLbl")
                    }
                    propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent; 
                    propsToSend.kpiConfiguration = {
                        ...kpiConfig
                    }
                    propsToSend.onRedirectToModule = function (moduleId, coachingId) {
                        Skilltron.app.AppHelper.setLatestViewedCoaching(coachingId);
                        me.state.unloadMicroApp();
                        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleId))
                    }
                    var latestCoachingId = Skilltron.app.AppHelper.getLatestViewedCoaching();
                    if (latestCoachingId) {
                        propsToSend.selectedCoachingId = latestCoachingId;
                        Skilltron.app.AppHelper.removeLatestViewedCoaching();
                    }
    
                    propsToSend.onClose = function () {
                        Skilltron.app.StaticDataHelper.setDataInCache("isCoachingDetailsShown", true);
                        me.setState({
                            viewCoachingDetails: false,
                            isExternalComponentLoaded: false
                        }, function () {
                            this.state.unloadMicroApp();
                        })
    
                    }
    
                    me.setState({
                        isExternalComponentLoaded: true
                    }, () => {
                        //micro app default method is CreateApp which accepts
                        //node and props as parameters
                        const unloadMicroApp = lib.default(me.refs.withLearnerLandingPage.refs.wrappedInstance.refs.acceptCoachView, propsToSend);
                        me.setState({
                            unloadMicroApp: unloadMicroApp
                        })
                    })
                })
                .catch(function (err) {
                    console.error(err);
                    throw 'Error while rendering micro app';
                });
        }
        
        closeCoachingDetail = () => {
            this.setState({
                viewCoachingDetails: false
            }, function () {
                this.state.unloadMicroApp();
            })
        }

        renderAcceptCoach = () => {
            var toRender = "";
            if (this.state.viewCoachingDetails) {
    
                toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"coaching-details-list-overlay"}>
                    <div className="coaching-accept-popup" data-dz-unique-id={"landing-coach-accept-popup-1743606603873"}>
                        {/* <AppButton buttonIconCls={"corp-close-icon"}
                                    clickHandler={this.closeCoachingDetail}
                                    buttonLabel=""
                                    buttonCls="btn-close"
                                    buttonIconCtrCls="close-btn-icon"
                                    isNewIcon={true}/> */}
                        <div ref={"acceptCoachView"} className={"micro-app-view-popup"}>
                            {
                                !this.state.isExternalComponentLoaded
                                    ? (
                                        <div className={"loading-container"}>
                                            <div className={"loading-spinner"}/>
                                            <span>{S.getLocaleText("common.loading")}</span>
                                        </div>
                                    )
                                    : (null)
                            }
    
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            }
    
            return toRender;
        }

        getPendingAssessmentEvaluation = () => {
            var me = this;
            var getPendingAssessmentEvaluation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl("api/assignment/feedbacks/pending/checkexistence"),
                headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    me.setState({
                        isPendingAssessmentAvailable: result
                    })
                }
            });
            getPendingAssessmentEvaluation.submitRequest();
        }

        getMyPendingEvaluations = () => {
            var me = this;
            Skilltron.app.StaticDataHelper.getMyPendingEvaluations().then(function (pendingEvaluations) {
                var standAloneSurveyItems = pendingEvaluations.filter(function (evaluation) {
                    return !evaluation.is360DegreeFeedback();
                });
                if (standAloneSurveyItems.length > 0 && !me.props.evaluationId && me.props.user.isOnHomePage(me.props.userContext)) {
                     me.displayEvaluationPendingFeedback(standAloneSurveyItems);
                } else if (me.props.evaluationId > 0) {
                    var evaluationToShow = pendingEvaluations.filter(function (evaluation) {
                        return evaluation.evaluationId === this.props.evaluationId && evaluation.evaluationRunId === this.props.evaluationRunId &&
                            evaluation.evaluationCategory === this.props.evaluationCategory;
                    }, me);
                    me.displayEvaluationPendingFeedback(evaluationToShow);
                }
                else {
                    me.setState({
                        isSurveyPopupClosed: true
                    })
                }
                me.setState({
                    popupCounter: me.state.popupCounter + 1,
                    pendingEvaluations: pendingEvaluations
                },me.setState({isActionCentreDataFetched : true}));
            })
            .catch(function (error) {
                console.warn("Failed to get Evaluations!!", error);
            });
        }

        notifyWidgetRemoval = (widgetComponentId) =>{
            if (!this.state.widgetsToRemove.contains(widgetComponentId)) {
                this.setState({
                    widgetsToRemove: this.state.widgetsToRemove.concat(widgetComponentId)
                });
            }
        }

        onCloseSurveyPopup = () => {
            this.setState({
                isSurveyPopupClosed: true
            })
        }

        displayEvaluationPendingFeedback = (standAloneSurveyItems) => {
            var isEvaluationSurveyShown = Skilltron.app.StaticDataHelper.getDataFromCache("isEvaluationSurveyShown");
            if (isEvaluationSurveyShown !== true) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls={"multiple-evaluation-survey-overlay"}>
                            <SkilltronUI.view.corporate.PendingEvaluationsWidget user={this.props.user}
                                                                                 isAutoOpen={true}
                                                                                 evaluationId={this.props.evaluationId}
                                                                                 pendingEvaluations={standAloneSurveyItems}
                                                                                 onPopupCloseCallback={this.onCloseSurveyPopup}
                                                                                 userContext={this.props.userContext}/>
                        </SkilltronUI.util.LocalizedOverlay>
                    )
                });
            }
        }

        refreshPendingEvaluations = (submittedEvaluation)  => {
            var pendingEvaluations = this.state.pendingEvaluations;
            var removedEvaluation = pendingEvaluations.findAndRemove(function (e) {
                return e.evaluationCategory === submittedEvaluation.evaluationCategory &&
                    e.evaluationRunId === submittedEvaluation.evaluationRunId &&
                    e.evaluationId === submittedEvaluation.evaluationId;
            });
    
            if (removedEvaluation) {
                this.setState({
                    pendingEvaluations: pendingEvaluations
                });
            }
        }


        onMenuItemSelected = (widget) => {
            this.setState({
                currentWidget: widget,
                isScrollingOnItemSelect: true
            })
        }

        isScrollingOnItemSelectCompleted = () => {
            this.setState({
                isScrollingOnItemSelect: false
            })
        }
    
        getcurrentWidget = ()  =>{
            var {currentWidget} = this.state;
            var allWidget = this.getWidgetsToDisplayBasedOnEntitlements();
    
            var latestWidget = allWidget.find(widget => document.getElementById(widget)?.getBoundingClientRect().top > 0);
            if(!this.state.isScrollingOnItemSelect && latestWidget) {
                Heuristix.appEvents.fire("corporateflow:learnerWidgetInView", latestWidget);
                if(currentWidget != latestWidget) {
                    this.setState({
                        currentWidget: latestWidget
                    },  () => {
                        Skilltron.app.AppHelper.setLatestViewedWidget(latestWidget)
                    })
                }
    
            }
            else if(this.state.isScrollingOnItemSelect && latestWidget && currentWidget == latestWidget) {
                this.isScrollingOnItemSelectCompleted();
            }
        }

        onExpandStateChange = () => {
            this.setState({
                isLeftPaneExpanded: !this.state.isLeftPaneExpanded
            })
        }

        getApplicableWidgetsFromData = () => {
            var isWidgetApplicable = {};
            var widgetKeys = Object.keys(Skilltron.model.CorporateWidgetIdentifiers);
            widgetKeys.forEach(function (widgetKey) {
                isWidgetApplicable[widgetKey] = true;
            });
    
            if (!this.props.user.toDisplayExploreTab()) {
                isWidgetApplicable["learningRecommendations"] = false;
            }
            if (!this.props.user.toDisplayJourneyTab()) {
                isWidgetApplicable["developmentPlan"] = false;
            }
            if (!this.props.user.isLearningTeamsEnabled()) {
                isWidgetApplicable["learningTeamsView"] = false;
            }
            if (!this.props.user.toDisplayExploreTab()) {
                isWidgetApplicable["trendingView"] = false;
            }
            if (!this.props.user.isBuzzEnabled()) {
                isWidgetApplicable["buzzView"] = false;
            }
            if (!this.props.user.isArtifactSearchEnabled()) {
                isWidgetApplicable["continueLearningView"] = false;
            }
            if (!this.props.user.isNLPSearchEnabled()) {
                isWidgetApplicable["learnerSearch"] = false;
            }
            var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
            //The below evaluation id is checked for the purpose of avoid the component rendering twice. AS we have rendered in didmount already so no need to render here.
            var pendingStandAloneEvaluations = this.state.pendingEvaluations.filter(function (evaluation) {
                return evaluation.isStandaloneFeedback() || evaluation.is360DegreeFeedback() || evaluation.isModuleFeedback() || evaluation.isJourneyFeedback();
            });
            var isPendingApprovalRequestEmpty = !(this.state.pendingRequestForApprover || this.state.pendingRequestForLearner)
            if (!this.props.user.isNewLearnerLandingPageEnabled() && (!peopleEvalConfig.isPeopleEvaluationEnabled() || pendingStandAloneEvaluations.length === 0 || this.props.evaluationId > 0) && !this.state.isPendingAssessmentAvailable && this.state.ojtTakeItem === null && this.state.ojtConductItem === null && isPendingApprovalRequestEmpty) {
                isWidgetApplicable["pendingEvaluations"] = false;
            }
            return isWidgetApplicable;
        }

        getFilteredWidgetsBasedOnUdfAssociation = (displayableWidgets) => {
            const widgetVisibility = this.props.user.getWidgetVisibilityBasedOnUdfAssociation();
            const filteredWidgetsBasedOnUdfAssociation = Object.keys(widgetVisibility).length > 0 ? displayableWidgets?.filter(widgetId => !!widgetVisibility[widgetId]?.canShow) : displayableWidgets;
    
            return filteredWidgetsBasedOnUdfAssociation || displayableWidgets;
        }

        getWidgetsToDisplayBasedOnEntitlements = (isWithoutRemovedWidgets = false) => {
            var widgetsToDisplay = [];
            var isWidgetApplicable = this.getApplicableWidgetsFromData();        
            var orderedWidgets = this.props.user.getLearnerLandingPageConfiguration().widgetsOrdering;
            if (isWidgetApplicable["pendingEvaluations"] === true) { // If pendingEvaluations is needed show it right below What's New if not already ordered
                if (!orderedWidgets.contains("pendingEvaluations")) {
                    orderedWidgets.splice(0, 0, "pendingEvaluations");
                }
            }
            if(this.props.user.isLxpEssentialsClient() && isWidgetApplicable['personalizedSkillsView'] === true){ 
                if(this.props.user.isChatStyleLxpOnboarding()){// If new chat based onboarding is enabled then show the new icon
                    Skilltron.model.CorporateWidgetIdentifiers['personalizedSkillsView'].iconCls = 'personalizedSkillV2';
                }
            }
            orderedWidgets.forEach(function (orderedWidgetId) {
                if (isWidgetApplicable[orderedWidgetId] === true && (!this.state.widgetsToRemove.contains(orderedWidgetId) || isWithoutRemovedWidgets)) {
                    widgetsToDisplay.push(orderedWidgetId);
                }
            }, this);
            const filteredWidgets = this.getFilteredWidgetsBasedOnUdfAssociation(widgetsToDisplay);
            return filteredWidgets.filter(item => !this.state.widgetsToRemove.includes(item) && LearnerLandingPageHelper.getWidgetConfigSafely(this.props.user, item));
        }

        renderLeftMenu = () => {
            var widgetsToDisplay = this.getWidgetsToDisplayBasedOnEntitlements();
            
            return <LearnerLandingLeftMenu 
                    widgetsToDisplay={widgetsToDisplay} 
                    user={this.props.user} 
                    currentWidget={this.state.currentWidget} 
                    isLeftPaneExpanded={this.state.isLeftPaneExpanded}
                    isScrollingOnItemSelect={this.state.isScrollingOnItemSelect}
                    onMenuItemSelected={this.onMenuItemSelected}
                    onExpandStateChange={this.onExpandStateChange}
            />
        }

        isNewContestToView = () => {
            return this.state.myContestsList.find(function (contest) {
                return contest.isContestViewed === false
            });
        }

        renderContestsPopup = () => {
            var toRender = "";
            var newContestToView = this.isNewContestToView();
            var contestsConfiguration = this.props.user.getContestsConfig();
    
            if (newContestToView) {
                toRender = <SkilltronUI.util.LocalizedOverlay key={newContestToView.contestId}
                                                              ctrCls={"full-app-overlay contest-notification-popup-overlay"}>
                    <div className="contest-popup" data-dz-unique-id={"landing-contest-popup-1743606603874"}>
                        <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdmin"}
                                                                 pageUrl={"{0}#/contest-alert/{1}".format(contestsConfiguration.contestsWebUrl, newContestToView.contestId)}
                                                                 onMessageReceive={this.reactToContestsMsg}/>
                        <AppButton buttonIconCls="corp-close-icon" isNewIcon={true} buttonIconCtrCls="close-btn-icon"
                                   buttonCls="close-btn" clickHandler={this.closeContest}
                                   buttonData={newContestToView.contestId}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            }
    
            return toRender;
        }

        closeContest = (e, contestId) =>  {
            var myContestsList = this.state.myContestsList;
            var viewedcontest = myContestsList.findIndex(function (contest) {
                return contest.contestId === contestId
            })
            myContestsList.splice(viewedcontest, 1, {"contestId": contestId, "isContestViewed": true})
    
            this.setState({
                myContestsList: myContestsList
            })
    
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.VIEWED_CONTESTS_LIST,
                JSON.stringify(this.getViewedUserContestList() ? this.getViewedUserContestList().concat(this.getContestUniqueId(contestId)) : this.getContestUniqueId(contestId)));
        }

        getViewedUserContestList = () => {
            var viewedUserContestList = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.VIEWED_CONTESTS_LIST);
            return viewedUserContestList ? JSON.parse(viewedUserContestList) : [];
        }

        getContestUniqueId = (contestId) => {
            return "contest_{0}_u{1}_c{2}".format(this.props.user.dbPointer.toLowerCase(), this.props.user.userId, contestId)
        }

        reactToContestsMsg = (data) => {            
            data = data || {};
            const themeColor = LogoLoader.getLogoConfig()?.themeColor;
            switch (data.type) {
                case "Contest-Listing-Request":
                    this.refs.withLearnerLandingPage.refs.wrappedInstance.refs.contestAdmin.sendMessage({
                        type: "Contest-admin-access-token",
                        contestAdminData: {
                            accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                            languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                            skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                            contestApi: Skilltron.app.AppHelper.getContestMicroServiceAPIUrl(""),
                            terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                            themeColor,
                            user: {
                                userId: this.props.user.userId,
                                userName: this.props.user.userName,
                                dbPointer: this.props.user.dbPointer
                            }
                        }
                    });
                    break;
            }
        }

        canTriggerFeedbackForDashboard = () => {
            return (this.state.popupCounter === 3 && !this.isNewContestToView() && !this.state.viewCoachingDetails && this.state.isSurveyPopupClosed)
        }


        render() {
            return <WrapperComponent 
                    ref={"withLearnerLandingPage"}
                    {...this.props}
                    isLeftPaneExpanded={this.state.isLeftPaneExpanded}
                    renderLeftMenu={this.renderLeftMenu}
                    getWidgetsToDisplayBasedOnEntitlements={this.getWidgetsToDisplayBasedOnEntitlements}
                    pendingEvaluations={this.state.pendingEvaluations}
                    getMyPendingEvaluations={this.getMyPendingEvaluations}
                    makeActionCentreRequestCall={this.makeActionCentreRequestCall}
                    ojtTakeItem={this.state.ojtTakeItem}
                    ojtConductItem={this.state.ojtConductItem}
                    pendingRequestForApprover={this.state.pendingRequestForApprover}
                    pendingRequestForLearner={this.state.pendingRequestForLearner}
                    isActionCentreDataFetched={this.state.isActionCentreDataFetched}
                    isPendingAssessmentAvailable={this.state.isPendingAssessmentAvailable}
                    getcurrentWidget={this.getcurrentWidget}
                    renderContestsPopup={this.renderContestsPopup}
                    renderAcceptCoach={this.renderAcceptCoach}
                    onMenuItemSelected={this.onMenuItemSelected}
                    canTriggerFeedbackForDashboard={this.canTriggerFeedbackForDashboard()}
                    />
        }

        getOjtCount = () => {
            let me = this;
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl("/count"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callback: function (data) {
                    let result = JSON.parse(data);
                    const ojtTakeItem = OjtHelper.getOjtTakeItem(result);
                    const ojtConductItem = OjtHelper.getOjtConductItem(result);
                    me.setState({
                        ojtTakeItem,
                        ojtConductItem
                    },()=>{me.setState({isActionCentreDataFetched : true})})
                }
            }).submitRequest();
        }

        getLearnerPendingApprovalRequest = () => {
            var payload = {
                offset: 0,
                limit: 1,
                isLearner: true
            }
            getPendingRequestForUser(payload)
            .then(pendingWorkflowDetails => {
                this.setState({
                    pendingRequestForLearner: pendingWorkflowDetails?.data?.length > 0
                },()=>{this.setState({isActionCentreDataFetched : true})})
            })
        }
    
        getApproverPendingApprovalRequest = () => {
            var payload = {
                offset: 0,
                limit: 1,
                isApprover: true
            }
            getPendingRequestForUser(payload)
            .then(pendingWorkflowDetails => {
                this.setState({
                    pendingRequestForApprover: pendingWorkflowDetails?.data?.length > 0
                },()=>{this.setState({isActionCentreDataFetched : true})})
            })
        }

        makeActionCentreRequestCall = () => {
            let me = this;
            
            let ojtConfig = me.props.user.getOjtConfig()
            ojtConfig.isEnabled && me.getOjtCount();

            let isApprovalWorkflowEnabled = me.props.user.getApprovalWorkflowConfig().isEnabled;
            isApprovalWorkflowEnabled && me.getLearnerPendingApprovalRequest();
            isApprovalWorkflowEnabled && me.getApproverPendingApprovalRequest();

            me.getMyPendingEvaluations();
        }
    }
}

export default withLearnerLandingPage;