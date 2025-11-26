import StandardJourneyElementCard from "./StandardJourneyElementCard";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.JourneyEvaluationCard = React.createClass({
    propTypes: {
        currentEvaluation : React.PropTypes.object.isRequired,
        user: React.PropTypes.object,
        inStyle: React.PropTypes.object,
        userContext: React.PropTypes.number,
        isLocked: React.PropTypes.bool,
        onClickEvaluation: React.PropTypes.func,
        journeyData: React.PropTypes.object,
        onEnrollEvaluation: React.PropTypes.func,
        onUpdateEvaluationRunForJourney: React.PropTypes.func,
        isDashboardView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isLocked: false,
            onClickEvaluation: Utils.emptyFn,
            inStyle: {},
            onEnrollEvaluation: Utils.emptyFn,
            onUpdateEvaluationRunForJourney: Utils.emptyFn,
            isDashboardView: false
        }
    },

    getInitialState: function () {
        return {
            selectedEvaluationFeedback:null,
            currentEvaluation: this.props.currentEvaluation
        }
    },

    componentWillReceiveProps: function(nextProps){
        const currentEvaluationObj = this.state.currentEvaluation;
        const isEvalutionUpdated = JSON.stringify(nextProps.currentEvaluation) !== JSON.stringify(currentEvaluationObj)

        if(isEvalutionUpdated){
            this.setState({
                currentEvaluation: nextProps.currentEvaluation
            })
        }
    },

    render: function () {
        var isEval =  this.state.currentEvaluation.evaluationType === Skilltron.model.EvaluationFeedback.EvaluationTypes.FEEDBACK_360;
        var isEnrolled = this.state.currentEvaluation.evaluationRunId !== 0 && (!this.props.isLocked || (this.state.currentEvaluation.userCompletion != null && this.state.currentEvaluation.userCompletion.selfCount !=null))
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());

        var isExpired = !this.state.currentEvaluation.isCompleted && !this.props.isLocked && this.checkIsSurveyExpired();
        var me = this;
        var renderButton = function () {
            var toReturn =  isEval 
                                ? isEnrolled 
                                    ? <div className="evaluation-detail">
                                        {me.renderEvaluationProgress(me.state.currentEvaluation)}
                                        </div> 
                                    :  <div className="evaluation-detail">
                                        <AppButton buttonLabel={"common.start"} buttonCls="action" buttonIconCls="icon-okay" disabled={me.props.isLocked}
                                            clickHandler={Utils.emptyFn}/>
                                        </div>
                                : me.state.currentEvaluation.isCompleted
                                    ? <div className="evaluation-detail completed">
                                        {S.getLocaleText("skillDetailedView.journey.completed")}
                                        </div> 
                                    : <div className="evaluation-detail">
                                        <AppButton buttonLabel={"corpLandPageView.myEvaluationFeedback.takeSurveyLbl"} buttonCls="action" buttonIconCls="icon-okay" disabled={me.props.isLocked}
                                                clickHandler={Utils.emptyFn}/>
                                        </div>
            return toReturn;
        }

        var icon = isEval ? "evaluation-icon" : "survey-icon";

        if(this.props.isDashboardView) {
            return this.renderElementCardForEvaluation(isExpired, isEnrolled, isEval);
        }

        return  <div className={"journey-evaluation-card large-evaluation-card {1} {2}".format(!isEval ? "survey-item" : "",this.state.currentEvaluation.isCompleted? "evaluation-completed" : "")} style={this.props.inStyle} 
                    onClick={isExpired ? Utils.emptyFn :this.checkAndOpenEvaluation.bind(null, isEnrolled)}>
            <div className={"evaluation-header {0}".format(isEval ? "eval" : "survey")}>
                <div className="evaluation-type">
                    <div className="evaluation-icon">
                        <AppIcon ctrCls={"evaluation-type-icon"} iconCls={icon} isNewIcon={true} />
                    </div>
                    <div className="evaluation-name">
                        {this.state.currentEvaluation.evaluationName}
                    </div>
                </div>
            </div>
            {!isExpired && renderButton()}
            {this.props.isLocked && !isExpired ? <div className="evaluation-locked-ctr">
                <div className="module-locked">
                    <AppIcon iconCls="icon-locked-journey" ctrCls="clock-icon"/>
                            <div className="module-locked-text">{S.getLocaleText("skillDetailedView.journey.lockedLabel")}</div>
                </div>
            </div> : ""}
            {this.state.selectedEvaluationFeedback ?
                <div className="evaluation-details" >
                    <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"feedbackApp"}
                                                             onMessageReceive={this.reactToMessage}
                                                             pageUrl={peopleEvalConfig.evaluationsWebUrl}/> </div>
                : ""

            }
            {isExpired && this.renderExpiryOverlay()}
        </div>
    },

    getElementForEvaluation: function (isEval) {
        return {
            name: this.state.currentEvaluation.evaluationName,
            moduleType: isEval ? "feedback" : "survey",
            estimatedTime: 0, 
            moduleImageUrl: `Images/journeySurvey/${isEval? "FeedbackIllustration" : "standaloneSurvey"}.png`, 
            completionPercentage: this.state.currentEvaluation.isCompleted ? 100 : -1,
            mandatoryId: this.state.currentEvaluation.mandatoryId
        }
    },

    renderElementCardForEvaluation: function (isExpired, isEnrolled, isEval) {
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        return (<div className="journey-evaluation-card-fordashboard">
            <StandardJourneyElementCard 
                    element={this.getElementForEvaluation(isEval)}
                    user={this.props.user}
                    inStyle={this.props.inStyle}
                    isLocked={this.props.isLocked && !isExpired}
                    isExpired={isExpired}
                    onClickModule={() => this.checkAndOpenEvaluation(isEnrolled)}
                    />
            {this.state.selectedEvaluationFeedback &&
                <div className="evaluation-details" >
                    <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"feedbackApp"}
                                                             onMessageReceive={this.reactToMessage}
                                                             pageUrl={peopleEvalConfig.evaluationsWebUrl}/> </div>
            }
        </div>)
    },

    renderExpiryOverlay: function(){
        return <div className="evaluation-expiry-overlay">
            <span className="Expiry-label">
                {S.getLocaleText("skillDetailedView.journey.expiredLabel")}
            </span>
            <div className="expiry-info">
                <AppIcon iconCls="info-new-icon" ctrCls={"expiry-info-icon"}/>
                <span>{S.getLocaleText("skillDetailedView.journey.expiryInfoMsg")}</span>
            </div>

        </div>
    },

    checkIsSurveyExpired: function (){
        var evaluationDueDate = this.state.currentEvaluation.evaluationDueDate;
        var isSurveyExpired = this.state.currentEvaluation.evaluationType === Skilltron.model.EvaluationFeedback.EvaluationTypes.STANDALONE_SURVEYS 
                                    &&  evaluationDueDate && (moment().diff(evaluationDueDate, 'minutes')) > 0;
        return isSurveyExpired;
    },

    checkAndOpenEvaluation: function(isEnrolled){
        if(!isEnrolled && !this.props.isLocked){
            if(this.props.journeyData && this.props.journeyData.isRigidJourney()){
                this.props.onEnrollEvaluation()
            } else {
                this.enrollToEvaluation();
            }
        }
        else if(isEnrolled && !this.props.isLocked && !this.state.currentEvaluation.isCompleted && this.state.currentEvaluation.userCompletion!==null && !this.isSelfFeedbackCompleted()){
            this.openEvaluation();
        }
    },

    openEvaluation: function () {
        var evaluationDueDate = this.state.currentEvaluation.evaluationDueDate;
        var isEvaluationLocked = evaluationDueDate && (moment().diff(evaluationDueDate, 'minutes')) > 0;
        
        if(isEvaluationLocked){
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"add-team-alert"}
                        displayNoButton={false}
                        yesButtonText={S.getLocaleText("common.okayButton")}
                        onSubmit={function () {
                            Skilltron.app.AppHelper.hideUserAlert();
                        }}
                        messageText={S.getLocaleText("skillDetailedView.activitiesView.feedbackLockMessage").format(moment(evaluationDueDate).format("MMM Do, YYYY [at] hh:mm A"))}/>
                </SkilltronUI.util.LocalizedOverlay>)
            });
        }
        else{
            this.setState({
                selectedEvaluationFeedback: this.state.currentEvaluation
            })
        }
    },

    enrollToEvaluation: function(){
        var param = {
            journeyId: this.props.journeyData.journeyId,
            evaluationId: this.state.currentEvaluation.evaluationId,
            evaluationType: this.state.currentEvaluation.evaluationType,
            journeyUserMeta: this.props.journeyData.journeyUserMeta,
            isAssigned: false,
            evaluationRunId: this.state.currentEvaluation.evaluationRunId,
            mandatoryId: this.state.currentEvaluation.mandatoryId,
            launchDay: this.state.currentEvaluation.launchDay
        }
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.journey.evaluationAssignmentLoading")
        });

        var me = this;
        var enrollToEvaluationOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/pushEvaluationsToLearners"),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(param),
            callback: function (responseText) {
                var evaluationData = JSON.parse(responseText);
                let updatedEvaluationData = me.state.currentEvaluation;
                var userCompletion = evaluationData.userCompletion ? JSON.parse(evaluationData.userCompletion) : null;
                updatedEvaluationData.evaluationRunId = evaluationData.evaluationRunId;
                updatedEvaluationData.userCompletion = userCompletion;
                updatedEvaluationData.isReAssigned = evaluationData?.isReAssigned || false;
                me.setState({
                    currentEvaluation: updatedEvaluationData
                },function(){
                    if(userCompletion?.selfCount > 0 && userCompletion?.selfCompletedCount === 0){
                        me.openEvaluation();
                    } else if(!userCompletion && evaluationData.evaluationRunId !== undefined) {
                        me.openEvaluation();
                    }
                })
                me.props.onUpdateEvaluationRunForJourney(me.props.journeyData.journeyId, me.state.currentEvaluation.mandatoryId, updatedEvaluationData);
                Skilltron.app.AppHelper.hideLoadingMask();
                if(updatedEvaluationData.isReAssigned){
                    me.props.onTriggerUpdate();
                }
            },
            errorCallback: function(error) {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: "Failed to enroll in the feedback survey. Please try again.",
                    okButtonClickHandler: function() {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }
                });
            }
        });
        enrollToEvaluationOperation.submitRequest();
    },

    isSelfFeedbackCompleted: function(){
        var userCompletion = this.state.currentEvaluation.userCompletion;
        return userCompletion.selfCount === userCompletion.selfCompletedCount;
    },

    renderEvaluationProgress: function (evaluation) {
        var userFeedbackArray = [];
        if(evaluation.userCompletion) {
            if (evaluation.userCompletion.selfCount > 0) {
                userFeedbackArray.push(Skilltron.model.EvaluationFeedback.EvaluationCategories.SELF);
            }
            if (evaluation.userCompletion.peerCount > 0) {
                userFeedbackArray.push(Skilltron.model.EvaluationFeedback.EvaluationCategories.PEER);
            }
            if (evaluation.userCompletion.reporteeCount > 0) {
                userFeedbackArray.push(Skilltron.model.EvaluationFeedback.EvaluationCategories.REPORTEE);
            }
            if (evaluation.userCompletion.managerCount > 0) {
                userFeedbackArray.push(Skilltron.model.EvaluationFeedback.EvaluationCategories.MANAGER);
            }
        }
        var path = [];
        var circlePoints =[];
        var labels = [];
        var startPoint = 10;
        var nextPoint = 60;

        userFeedbackArray.forEach(function (item,i) {
            if(i !== userFeedbackArray.length - 1) {
                var curvePath = "M{0} 20 {1} 20".format(startPoint, nextPoint);
                path.push(<path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2"
                                strokeDasharray="2"></path>);
            }
            var instyle1 = {
                transform: "translate({0},{1})".format((startPoint) + "px", 12 + "px")
            }
            var instyle2 = {
                position:"absolute",
                left: (startPoint) + "px",
                top: 30 + "px",
                color:"black"
            }
            var feedbackStatus = this.getUserCompletionStatus(item,evaluation.userCompletion);
            circlePoints.push(
                <g style={instyle1} key={i} >
                    <g style={{
                        transform: "scale(0.8,0.8)"
                    }} >
                        <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z" transform="translate(0.2 0)" fill={feedbackStatus.isCompleted? "#00b37d" :feedbackStatus.isProgress  ? "#ee7815" : "#999"}/>
                        {feedbackStatus.isCompleted?<path d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z" transform="translate(0.2 0)" fill="#fff"></path>:""}
                    </g>

                </g>
            )

            labels.push(
                <div className="labels" style={instyle2}>
                    {feedbackStatus.label}
                </div>
            )
            startPoint = nextPoint;
            nextPoint = startPoint + 60;
        },this);

        var content =  <svg key={1} width={"220"} height={"40"} className="chart">
        <g>
            {path}
            {circlePoints}
        </g>
    </svg>;
var boxes = (
    <div className="evalLabel">
      <div className="box">
        <span className="dot dot-gray"></span>
        <span>
          {S.getLocaleText("skillDetailedView.journey.pendingFeedback")}
        </span>
      </div>
      <div className="box">
        <span className="dot dot-orange"></span>
        <span>
          {S.getLocaleText("skillDetailedView.journey.inProgressFeedback")}
        </span>
      </div>
    </div>
  );
        return  <div className="evaluation-content" style={{position:"relative"}}>
            {content}
            {labels}
            {boxes}
        </div>
    },

    getUserCompletionStatus: function (id,userCompletion) {
        var toReturn = {};
        switch (id) {
            case Skilltron.model.EvaluationFeedback.EvaluationCategories.SELF:
                toReturn.isCompleted = userCompletion ? userCompletion.selfCount == userCompletion.selfCompletedCount: false;
                toReturn.isProgress = userCompletion ? userCompletion.selfCompletedCount > 0 : false;
                toReturn.label = S.getLocaleText("skillDetailedView.journey.self");
                break;
            case Skilltron.model.EvaluationFeedback.EvaluationCategories.PEER:
                toReturn.isCompleted = userCompletion ? userCompletion.peerCount == userCompletion.peerCompletedCount: false;
                toReturn.isProgress = userCompletion ? userCompletion.peerCount > 0: false;
                toReturn.label = S.getLocaleText("skillDetailedView.journey.peer");
                break;
            case Skilltron.model.EvaluationFeedback.EvaluationCategories.REPORTEE:
                toReturn.isCompleted = userCompletion ? userCompletion.reporteeCount == userCompletion.reporteeCompletedCount: false;
                toReturn.isProgress = userCompletion ? userCompletion.reporteeCount > 0: false;
                toReturn.label = S.getLocaleText("skillDetailedView.journey.reportee");
                break;
            case Skilltron.model.EvaluationFeedback.EvaluationCategories.MANAGER:
                toReturn.isCompleted = userCompletion ? userCompletion.managerCount == userCompletion.managerCompletedCount: false;
                toReturn.isProgress = userCompletion ? userCompletion.managerCount > 0: false;
                toReturn.label = S.getLocaleText("skillDetailedView.journey.manager");
                break;
        }
        return toReturn;
    },

    reactToMessage: function (data) {
        data = data || {};
        var requestType = data.type || data.source;
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        var pendingEvaluation = this.state.selectedEvaluationFeedback;
        switch (requestType) {
            case "evaluation-data-request":
                var msg = Utils.extend({});
                msg.accessToken = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
                msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
                msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
                msg.themeColor = themeColor;
                if ((pendingEvaluation && pendingEvaluation.is360DegreeFeedback())) {
                    msg.evaluationId =  pendingEvaluation.evaluationId;
                    msg.evaluationName =  pendingEvaluation.evaluationName;
                    msg.userName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    msg.evaluationRunId = pendingEvaluation.evaluationRunId;
                    msg.dimensions = pendingEvaluation.dimensions;
                    msg.categoryId = pendingEvaluation.evaluationCategory;
                    msg.evaluatorUserId = this.props.user.userId;
                    msg.evaluatorUserImage = this.props.user.userImage,
                    msg.isLxpClient = this.props.user.isLxpClient(),
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    this.refs.feedbackApp.sendMessage({
                        type: "evaluation-data-response",
                        evaluationData: msg
                    });
                }
                else if (pendingEvaluation && pendingEvaluation.isStandaloneFeedback()) { // If opening from Feedback widget
                    msg.userId = this.props.user.userId;
                    msg.userName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    msg.evaluationId = pendingEvaluation.evaluationId;
                    msg.evaluationRunId = pendingEvaluation.evaluationRunId;
                    msg.isForListing = false;
                    msg.standaloneSurveyEnabled = peopleEvalConfig.isPeopleEvaluationEnabled();
                    msg.evaluationMicroServiceAPIUrl = Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("");
                    msg.skilltronApi = Skilltron.app.AppHelper.getServerUrl("");
                    msg.fileUploadServiceUrl = Skilltron.app.AppHelper.getFileUploadApiUrl("");
                    msg.videoUploadServiceUrl = Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("");
                    this.refs.feedbackApp.sendMessage({
                        type: "survey-learner-response",
                        surveyLearnerData: msg
                    });
                }
                break;
            case "evaluation-audience-completed":
            case "standalone-survey-completed":
            case "close-iframe":
                this.setState({
                    selectedEvaluationFeedback: null
                }, ()=>{
                    this.props.onTriggerUpdate();
                });
                break;

        }
    },

});
