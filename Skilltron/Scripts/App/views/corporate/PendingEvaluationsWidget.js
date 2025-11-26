import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import ApprovalWorkflowLearnerWidget from "./approvalWorkflow/ApprovalWorkflowLearnerWidget";
import OjtWidgetList from "./microExperience/OjtWidgetList";
import OJT_TYPE from "../../model/microExperience/OjtType";
import { ApprovalWorkflowWidgetType } from "../../model/enum/ApprovalWorkflowEnum";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const PendingEvaluationsWidget = React.createClass({
    mixins: [SkilltronUI.mixin.WidgetScrollMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        isAutoOpen: React.PropTypes.bool,
        evaluationId: React.PropTypes.number,
        pendingEvaluations: React.PropTypes.array,
        isPendingAssessmentAvailable: React.PropTypes.bool,
        ojtTakeItem: React.PropTypes.object,
        ojtConductItem: React.PropTypes.object,
        pendingRequestForApprover: React.PropTypes.object,
        pendingRequestForLearner: React.PropTypes.object,
        isActionCentreDataFetched: React.PropTypes.bool,
        onPopupCloseCallback: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            evaluationId: 0,
            isFullScreen: false,
            isAutoOpen: false,
            pendingEvaluations: [],
            isPendingAssessmentAvailable: false,
            showAssessmentMicroApp: false,
            ojtTakeItem: null,
            ojtConductItem: null,
            pendingRequestForApprover: false,
            pendingRequestForLearner: false,
            onPopupCloseCallback: Utils.emptyFn
        };
    },

    getInitialState: function getInitialState() {
        var selectedEvaluationFeedback = null;
        if (this.props.evaluationId > 0) {
            selectedEvaluationFeedback = this.props.pendingEvaluations[0]
        }
        return {
            selectedEvaluationFeedback: selectedEvaluationFeedback,
            isOpenedEvalCategoryHasSingleItem: true,
            isPendingAssessmentAvailable: false,
            isAssessmentMicroAppLoaded: false,
            isExternalComponentLoaded: false,
            unloadMicroApp: Utils.emptyFn,
        };
    },

    componentDidMount: function () {
        var me = this;
        setTimeout(function () {
            var onRender = {
                showViewAll: false
            };
            me.props.onRendered(onRender);
        }, 1000);

    },


    render: function () {
        var pendingEvaluations = this.props.pendingEvaluations.filter(function (evaluation) {
            return evaluation.isStandaloneFeedback() || evaluation.is360DegreeFeedback() || evaluation.isModuleFeedback() || evaluation.isJourneyFeedback();
        });
        var groupedEvaluations = pendingEvaluations.groupBy(function (feedback) {
            return feedback.evaluationType;
        });

        var feedbackItems = [], standaloneSurveyItems = [], moduleSurveyItems = [], journeySurveyItem = [];
        groupedEvaluations.forEach(function (evaluationGroup) {
            if (parseInt(evaluationGroup.key) === Skilltron.model.EvaluationFeedback.EvaluationTypes.FEEDBACK_360) {
                feedbackItems = evaluationGroup.values;
            } else if (parseInt(evaluationGroup.key) === Skilltron.model.EvaluationFeedback.EvaluationTypes.STANDALONE_SURVEYS) {
                standaloneSurveyItems = evaluationGroup.values;
            } else if (parseInt(evaluationGroup.key) === Skilltron.model.EvaluationFeedback.EvaluationTypes.MODULE_FEEDBACK) {
                moduleSurveyItems = evaluationGroup.values;
            }
            else if (parseInt(evaluationGroup.key) === Skilltron.model.EvaluationFeedback.EvaluationTypes.JOURNEY_SURVEY){
                journeySurveyItem =  evaluationGroup.values;
            }
        });

        var feedbacksToRender = [], dimensions = [];

        if (standaloneSurveyItems.length > 0) {
            feedbacksToRender.push(standaloneSurveyItems);
        }

        if (moduleSurveyItems.length > 0) {
            feedbacksToRender.push(moduleSurveyItems);
        }

        if (journeySurveyItem.length > 0){
            feedbacksToRender.push(journeySurveyItem);
        }

        if (feedbackItems.length > 0) {
            var groupedFeedbacks = feedbackItems.groupBy(function (feedback) {
                return feedback.evaluationCategory;
            });
            groupedFeedbacks = groupedFeedbacks.sort(function (e1, e2) {
                return parseInt(e1.key) > parseInt(e2.key);
            });

            groupedFeedbacks.forEach(function (feedbacks) {
                dimensions.push(feedbacks.values[0].evaluationCategory);
                feedbacksToRender.push(feedbacks.values);
            });
        }

        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());

        return (
            <SkilltronUI.util.HorizontalScroller isLoading={false}>
                <div className={"pending-evaluations-ctr"}>
                    {!this.props.isAutoOpen && feedbacksToRender.map(function (item, index) {

                        var currentEvaluationCategoryDetails = item[0];
                        if (currentEvaluationCategoryDetails.is360DegreeFeedback()) {
                            currentEvaluationCategoryDetails.dimensions = dimensions;       // to render specific tabs
                        }
                        var uniqueId = currentEvaluationCategoryDetails.uniqueId;
                        return (
                            <div className={"feedback-item " + (currentEvaluationCategoryDetails.cls || "")}
                                 onClick={this.openFeedback.bind(this, currentEvaluationCategoryDetails, item.length === 1)}
                                 key={index}
                                 data-dz-unique-id={uniqueId}>
                                <div className="feedback-icon">
                                    <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                                 imageUrl={"Images/illustrations/evaluation-icon-background.svg"}
                                                                 uniqueId={`background-${uniqueId}`}/>
                                    <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon"
                                                                 imageUrl={currentEvaluationCategoryDetails.icon}
                                                                 uniqueId={`icon-${uniqueId}`}/>
                                </div>
                                <div className={"category-text"} data-dz-unique-id={`${uniqueId}-label`}>{currentEvaluationCategoryDetails.label}</div>
                                <div className="surveys-content-text" data-dz-unique-id={`${uniqueId}-label-tooltip`}>{currentEvaluationCategoryDetails.label}</div>
                                    <AppButton
                                        buttonLabel={currentEvaluationCategoryDetails.is360DegreeFeedback() ? S.getLocaleText("corpLandPageView.myEvaluationFeedback.provideFeedbackLbl") : S.getLocaleText("corpLandPageView.myEvaluationFeedback.takeSurveyLbl")}
                                        buttonCls={"provide-feedback-button"} uniqueId={uniqueId+index}/>
                                    <div className="surveys-button" data-dz-unique-id={`${uniqueId}-${index}-feedback-tooltip`}>{currentEvaluationCategoryDetails.is360DegreeFeedback() ? S.getLocaleText("corpLandPageView.myEvaluationFeedback.provideFeedbackLbl") : S.getLocaleText("corpLandPageView.myEvaluationFeedback.takeSurveyLbl")}</div>
                                <div className="pending-feedback-count">
                                    <div data-dz-unique-id={`${uniqueId+index}-pending`}
                                        className="count-text">{S.getLocaleText("corpLandPageView.myEvaluationFeedback.pending").format(item.length)}
                                        </div>
                                </div>
                                <div data-dz-unique-id={`${uniqueId}-pending-tooltip`} className="surveys-status">
                                        {S.getLocaleText("corpLandPageView.myEvaluationFeedback.pending").format(item.length)}
                                            </div>
                            </div>
                        );
                    }, this)}
                    {this.getPendingAssessmentFeedback()}
                    {this.renderAssessmentMicroAppLoadingView()}

                    {!this.props.isDashboardView && this.renderOjtList()}
                    {this.props.isDashboardView && this.renderOJTListForDashboard(OJT_TYPE.TAKE)}
                    {this.props.isDashboardView && this.renderOJTListForDashboard(OJT_TYPE.CONDUCT)}

                    {!this.props.isDashboardView && this.renderApprovalWorkflowList()}
                    {this.props.isDashboardView && this.renderApprovalWorkflowListForDashboard(ApprovalWorkflowWidgetType.APPROVER)}
                    {this.props.isDashboardView && this.renderApprovalWorkflowListForDashboard(ApprovalWorkflowWidgetType.LEARNER)}

                    {this.state.selectedEvaluationFeedback || this.props.isAutoOpen ?
                        <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"feedbackApp"}
                                                                 onMessageReceive={this.reactToMessage}
                                                                 pageUrl={peopleEvalConfig.evaluationsWebUrl}
                                                                 ctrCls="feedback-external-page"
                                                                 uniqueId="feedback-external-page-1750054257076" />

                        : ""
                    }
                    {/* {this.props.isDashboardView && this.renderLoadingState()} */}
                    {this.renderEmptyWidget(feedbacksToRender)}
                </div>
            </SkilltronUI.util.HorizontalScroller>);
    },

    renderLoadingState: function (){
        if(!this.props.isActionCentreDataFetched){
            return (
                <SkilltronUI.util.EmptyDataView iconCls="icon-lessons"
                                                displayMsg={S.getLocaleText("assignmentView.learner.fetchingMessage")}/>);
        }
    },

    renderEmptyWidget: function (feedbacksToRender) {
        let {ojtTakeItem, ojtConductItem, isPendingAssessmentAvailable, pendingRequestForApprover, pendingRequestForLearner, isActionCentreDataFetched, isDashboardView} = this.props;
        let isApprovalWorkflowEnabled = this.props.user.getApprovalWorkflowConfig().isEnabled;
        if(feedbacksToRender.length == 0 && !ojtTakeItem && !ojtConductItem && !isPendingAssessmentAvailable
             && (!isApprovalWorkflowEnabled || (pendingRequestForApprover === false && pendingRequestForLearner === false)) && (!isDashboardView || isActionCentreDataFetched)){
            return <SkilltronUI.util.EmptyDataView
            displayMsg={S.getLocaleText("learnerLanding.emptyWidget.actionCenter")}
            ctrCls={"empty-learner-widget-view"}
            displayAddBtn={false}
            iconCls="empty-learner-widget"
            isNewIcon={true}/>
        }
    },

    openFeedback: function (selectedEvaluationFeedback, isOpenedEvalCategoryHasSingleItem) {
        this.setState({
            selectedEvaluationFeedback: selectedEvaluationFeedback,
            isOpenedEvalCategoryHasSingleItem: isOpenedEvalCategoryHasSingleItem
        });
    },

    getPendingAssessmentFeedback: function () {
        if (!this.props.isPendingAssessmentAvailable || this.props.isAutoOpen)
            return '';
        else {
            var uniqueId = "pending-assessment-feedback-1743652843318";
            return (
                <div className={"feedback-item pending-assessment-feedback"}
                     onClick={() => this.showAssessmentMicroApp()}
                     data-dz-unique-id={uniqueId}>
                    <div className="feedback-icon">
                        <SkilltronUI.util.SlickImage
                            ctrCls="feedback-item-icon-background assessment-feedback-background"
                            imageUrl={"Images/illustrations/assessment-feedback.png"}
                            uniqueId={`background-${uniqueId}`}/>
                        <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon assessment-feedback-icon"
                                                     imageUrl={"Images/illustrations/feedback-vector.svg"}
                                                     uniqueId={`icon-${uniqueId}`}/>
                    </div>
                    <div className={"category-text"} data-dz-unique-id={`${uniqueId}-label`}>
                        {S.getLocaleText('common.assessment')}
                    </div>
                    <div className="surveys-content-text" data-dz-unique-id={`${uniqueId}-label-tooltip`}>{S.getLocaleText('common.assessment')}</div>
                    <AppButton
                        buttonLabel={"common.evaluate"}
                        buttonCls={"provide-feedback-button"} uniqueId={1743652843318}/>
                        <div className="surveys-button" data-dz-unique-id={`${uniqueId}-feedback-tooltip`}>{S.getLocaleText("common.evaluate")}</div>
                    <div className="pending-feedback-count">
                        <div data-dz-unique-id={`${uniqueId}-pending`}
                            className="count-text">{S.getLocaleText("common.pending")}</div>
                    </div>
                    <div data-dz-unique-id={`${uniqueId}-pending-tooltip`} className="surveys-status">
                    {S.getLocaleText("common.pending")}
                                            </div>
                </div>
            );
        }
    },

    renderAssessmentMicroApp: function () {
        var me = this;
        Skilltron.app.AppImportHelper
            .importApp("assessment-web-app")
            .then((microApp) => {
                //micro app default method is CreateApp which accepts
                //node and props as parameters
                let propsToSend = Skilltron.app.MicroAppHelper.getRequestConfig(me.props);
                propsToSend.themeColor = LogoLoader.getLogoConfig().themeColor;
                propsToSend.pageToLoad = me.PAGES.HOME_ASSESSMENT;
                propsToSend.onClose = function () {
                    me.setState({
                        showAssessmentMicroApp: false
                    }, function () {
                        me.state.unloadMicroApp();
                    })

                }
                propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent; 
                let unloadMicroApp = microApp.default(me.refs.assessmentMicroAppOverlay, propsToSend);
                me.setState({
                    isExternalComponentLoaded: true,
                    unloadMicroApp: unloadMicroApp
                })
            })
            .catch((err) => {
                throw 'Error while rendering micro app';
            });
    },

    showAssessmentMicroApp: function () {
        this.setState({
            showAssessmentMicroApp: true
        }, () => {
            this.renderAssessmentMicroApp();
        })
    },

    renderApprovalWorkflowList: function() {
        var { pendingRequestForApprover, pendingRequestForLearner, user, userContext } = this.props;
        if(pendingRequestForApprover || pendingRequestForLearner){
            return <ApprovalWorkflowLearnerWidget 
                            user={user}
                            userContext={userContext}
                            pendingRequestForApprover={pendingRequestForApprover}
                            pendingRequestForLearner={pendingRequestForLearner}
                        />
        }
        return "";
    },

    renderApprovalWorkflowListForDashboard: function (widgetType) {
        var { pendingRequestForApprover, pendingRequestForLearner, user, userContext, isDashboardView } = this.props;
        if(isDashboardView && (pendingRequestForApprover || pendingRequestForLearner)){
            return <ApprovalWorkflowLearnerWidget 
                            user={user}
                            userContext={userContext}
                            pendingRequestForApprover={pendingRequestForApprover}
                            pendingRequestForLearner={pendingRequestForLearner}
                            isDashboardView={isDashboardView}
                            widgetType={widgetType}
                        />
        }
        return "";
    },

    renderOjtList: function () {
        let {ojtTakeItem, ojtConductItem, user, userContext} = this.props;
        if (ojtTakeItem || ojtConductItem) {
            return <OjtWidgetList
                ojtTakeItem={ojtTakeItem}
                ojtConductItem={ojtConductItem}
                user={user}
                userContext={userContext}/>
        }
    },

    renderOJTListForDashboard: function (ojtTypeToRender) {
        let {ojtTakeItem, ojtConductItem, user, userContext, isDashboardView} = this.props;
        if (isDashboardView && (ojtTakeItem || ojtConductItem)) {
            return <OjtWidgetList
                ojtTakeItem={ojtTakeItem}
                ojtConductItem={ojtConductItem}
                user={user}
                userContext={userContext}
                isDashboardView={isDashboardView}
                ojtTypeToRender={ojtTypeToRender}
            />
        }
    },

    renderAssessmentMicroAppLoadingView: function () {
        const {showAssessmentMicroApp, isExternalComponentLoaded} = this.state;
        if (showAssessmentMicroApp) {
            return (
                <div ref={"assessmentMicroAppOverlay"} className={"full-screen micro-app-view"}>
                    {!isExternalComponentLoaded &&
                        <div className={"loading-container"}>
                            <div className={"spinner"}/>
                            <span>{S.getLocaleText("common.loading")}</span>
                        </div>
                    }
                </div>
            )
        }
        return '';
    },


    reactToMessage: function (data) {
        data = data || {};
        var requestType = data.type || data.source;
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        var allowedContentLanguages = Skilltron.app.AppHelper.getAllowedContentLanguages(this.props.user.getAllowedContentLanguages());
        switch (requestType) {
            case "evaluation-data-request":
                var pendingEvaluation = this.state.selectedEvaluationFeedback,
                    isOpenedEvalCategoryHasSingleItem = this.state.isOpenedEvalCategoryHasSingleItem;
                var msg = Utils.extend({});
                msg.accessToken = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.isFrontlineUsecase = peopleEvalConfig.isFrontlineUsecaseEnabled();
                msg.themeColor = themeColor;
                msg.isLxpClient = this.props.user.isLxpClient();
                msg.dbPointer = this.props.user.dbPointer;
                if ((pendingEvaluation && pendingEvaluation.is360DegreeFeedback())) {
                    msg.evaluationId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationId : 0;
                    msg.evaluationName = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationName : "";
                    msg.userName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    msg.evaluationRunId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationRunId : 0;
                    msg.dimensions = isOpenedEvalCategoryHasSingleItem ? [] : pendingEvaluation.dimensions;
                    msg.categoryId = pendingEvaluation.evaluationCategory;
                    msg.evaluatorUserId = this.props.user.userId;
                    msg.evaluatorUserImage = this.props.user.userImage,
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    this.refs.feedbackApp.sendMessage({
                        type: "evaluation-data-response",
                        evaluationData: msg
                    });
                } else if (pendingEvaluation && pendingEvaluation.isStandaloneFeedback()) { // If opening from Feedback widget
                    msg.userId = this.props.user.userId;
                    msg.userName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    msg.evaluationId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationId : 0;
                    msg.evaluationRunId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationRunId : 0;
                    msg.isForListing = !isOpenedEvalCategoryHasSingleItem;
                    msg.standaloneSurveyEnabled = peopleEvalConfig.isPeopleEvaluationEnabled();
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    msg.skilltronApi = Skilltron.app.AppHelper.getServerUrl("");
                    msg.fileUploadServiceUrl = Skilltron.app.AppHelper.getFileUploadApiUrl("");
                    msg.videoUploadServiceUrl = Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("");
                    msg.availableLanguages = JSON.stringify(allowedContentLanguages);
                    this.refs.feedbackApp.sendMessage({
                        type: "survey-learner-response",
                        surveyLearnerData: msg
                    });
                } else if (pendingEvaluation && (pendingEvaluation.isModuleFeedback() ||  pendingEvaluation.isJourneyFeedback() )) {
                    msg.userId = this.props.user.userId;
                    msg.userName = this.props.user.getFullName();
                    msg.evaluationId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationId : 0;
                    msg.evaluationRunId = isOpenedEvalCategoryHasSingleItem ? pendingEvaluation.evaluationRunId : 0;
                    msg.isForListing = !isOpenedEvalCategoryHasSingleItem;
                    msg.standaloneSurveyEnabled = peopleEvalConfig.isPeopleEvaluationEnabled();
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    msg.skilltronApi = Skilltron.app.AppHelper.getServerUrl("");
                    msg.fileUploadServiceUrl = Skilltron.app.AppHelper.getFileUploadApiUrl("");
                    msg.videoUploadServiceUrl = Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("");
                    msg.availableLanguages = JSON.stringify(allowedContentLanguages);
                    msg.evaluationType =  pendingEvaluation.isModuleFeedback() 
                                        ? Skilltron.model.EvaluationFeedback.EvaluationTypes.MODULE_FEEDBACK 
                                        : Skilltron.model.EvaluationFeedback.EvaluationTypes.JOURNEY_SURVEY ;
                    this.refs.feedbackApp.sendMessage({
                        type: "module-survey-learner-response",
                        moduleSurveyLearnerData: msg
                    });
                } else if (this.props.isAutoOpen) {
                    msg.userId = this.props.user.userId;
                    msg.userName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    msg.standaloneSurveyEnabled = peopleEvalConfig.isPeopleEvaluationEnabled();
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    msg.fileUploadServiceUrl = Skilltron.app.AppHelper.getFileUploadApiUrl("");
                    msg.skilltronApi = Skilltron.app.AppHelper.getServerUrl("");
                    msg.videoUploadServiceUrl = Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("");
                    msg.availableLanguages = JSON.stringify(allowedContentLanguages);
                    this.refs.feedbackApp.sendMessage({
                        type: "survey-learner-response",
                        surveyLearnerData: msg
                    });
                }
                break;
            case "evaluation-audience-completed":
            case "standalone-survey-completed":
                var submittedEvaluation = this.state.isOpenedEvalCategoryHasSingleItem ? this.state.selectedEvaluationFeedback : data.evaluationData;
                if (this.props.isAutoOpen && data.evaluationData) {
                    submittedEvaluation = this.props.pendingEvaluations.find(function (evaluation) {
                        return evaluation.evaluationRunId === data.evaluationData.evaluationRunId
                    })
                }
                this.setState(function (prevState) {
                    return {
                        selectedEvaluationFeedback: prevState.isOpenedEvalCategoryHasSingleItem ? null : prevState.selectedEvaluationFeedback
                    }
                }, function () {
                    if (this.props.isAutoOpen) {
                        Skilltron.app.StaticDataHelper.getMyPendingEvaluations(true).then(function (pendingEvaluations) {
                            var standAloneSurveyItems = pendingEvaluations.filter(function (evaluation) {
                                return evaluation.evaluationType !== Skilltron.model.EvaluationFeedback.EvaluationTypes.FEEDBACK_360;
                            })
                            if (standAloneSurveyItems.length === 0) {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }
                        });
                    }
                    Skilltron.app.AppHelper.fire("corporateflow:evaluationFeedbackSubmitted", submittedEvaluation);
                });
                break;
            case "close-iframe":
                var isStandaloneFeedback = this.state.selectedEvaluationFeedback && this.state.selectedEvaluationFeedback.isStandaloneFeedback();
                var isPendingSurveyAvailable = this.props.pendingEvaluations.length > 0; // When user closes Pending survey in landing page, No need to show it next time..
                this.setState({
                    selectedEvaluationFeedback: null,
                    isOpenedEvalCategoryHasSingleItem: true
                }, function () {
                    if (this.props.isAutoOpen) {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }
                    if (this.props.evaluationId > 0) {
                        Skilltron.app.AppHelper.fire("corporateflow:goToHome")
                    }
                    if (isStandaloneFeedback || isPendingSurveyAvailable) {
                        Skilltron.app.StaticDataHelper.setDataInCache("isEvaluationSurveyShown", true);
                    }

                });
                this.props.onPopupCloseCallback();
                Skilltron.app.AppHelper.fire("corporateflow:lxpSkillAssessmentCompletion");
                break;
            case "session-expired":
                Skilltron.app.AppHelper.fire("corporateflow:goToHome");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.sessionTimeOut"),
                    okButtonClickHandler: function () {
                        Skilltron.app.AppHelper.checkAndForceLogoutUser();
                    }
                });
                break;

        }
    },

    PAGES: {
        HOME_ASSESSMENT: 'home_assessment'
    }

});
SkilltronUI.view.corporate.PendingEvaluationsWidget = withUniqueId(PendingEvaluationsWidget, "pending-evaluation-widget")