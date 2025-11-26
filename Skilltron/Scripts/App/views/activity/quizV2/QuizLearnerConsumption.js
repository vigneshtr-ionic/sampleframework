import React, { PropTypes } from "react";
import QuizUIMfeWeb from './QuizUIMfeWeb';
const QuizLearnerConsumption = React.createClass ({
    mixins: [SkilltronUI.mixin.InActiveActivityTrackerMixin],
    learnerQuizRef: null,

    propTypes: {
        user: PropTypes.object.isRequired,
        userContext: PropTypes.number.isRequired,
        activityId: PropTypes.number,
        moduleId: PropTypes.number,
        isHostedModule: PropTypes.bool,
        onDone: PropTypes.func
    },

    getDefaultProps: function() {
        return {
            isHostedModule: false
        }
    },

    getInitialState: function() {
        return {
            quizData: {},
            canShowButton: false,
            buttonText: "",
            isFetching: true
        }
    },

    componentDidMount() {
        this.getQuizV2Data();
        this.setupActivityTimeTracker();
        Skilltron.app.AppHelper.bind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    componentWillUnmount() {
        if (this.state.inactivityTimer) {
          clearTimeout(this.state.inactivityTimer)
        }
        this.cleanupActivityTimeTracker();
        Skilltron.app.AppHelper.unbind("appflow:analyticsReadyToSave", this.updateCurrentUsageAnalytics, this);
    },

    getQuizV2Data: function() {
        var { activityId, isHostedModule, moduleId } = this.props;
        var me = this;
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivityById/{0}/{1}/{2}?moduleId={3}&isHostedModule={4}"
                .format(activityId, false, true, moduleId, isHostedModule)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            callback: function (data) {
                var quizData = JSON.parse(data);

                if (quizData.analyticsId) {
                    Skilltron.app.AppHelper.fire("corporateflow:activityDetailFetched", true);
                    Skilltron.app.AppHelper.fire("appflow:analyticsIdReceived", quizData.analyticsId);
                }

                me.setState({
                    isFetching: false,
                    quizData: quizData
                })
            }
        }).submitRequest();
    },

    onCompleteQuiz: function (isConsumedAndComplete) {
        var quizData = this.state.quizData;
        quizData.isConsumedAndComplete = isConsumedAndComplete
        this.setState({
            quizData: quizData
        })
    },

    updateCurrentUsageAnalytics: function(onUpdate = Utils.emptyFn) {
        var { isCompleted = false, isConsumedAndComplete = false } = this.state.quizData;
        onUpdate({
            markComplete: !isCompleted && isConsumedAndComplete,
            actualTimeSpent: this.handleTimeTrackingOnSubmit() // need to check on this
        });
    },

    goToActivityListing :function () {
        this.props.onDone();
    },

    renderFetchingMessage :function () {
        return <div className="text-center center-message">
            <div className="loading-spinner" />
            <br />
            {S.getLocaleText("quizView.fetchInProgress")}
        </div>
    },

    renderQuizUIMfeWeb :function () {
        var { user, userContex, moduleInfo,isHostedModule } = this.props;
        var { quizData } = this.state
        var quizId = JSON.parse(quizData.metaInformation).quizId ?? "";

        return <QuizUIMfeWeb user={user}
            userContext={userContex}
            expectedComponent={Skilltron.model.FederatedMicroFrontendName.QuizComponents.LEARNER_VIEW}
            quizId={quizId}
            ctrCls="full-width"
            setLearnerQuizRef={this.setLearnerQuizRef}
            additionalProps={{
                userPreferedLanguage: Skilltron.app.AppHelper.retrieveUserLanguage() || "en",
                onCompleteQuiz: this.onCompleteQuiz,
                goToActivityListing: this.goToActivityListing,
                setCanShowAdditionalButton: this.setCanShowAdditionalButton,
                moduleInfo: moduleInfo,
                isHostedModule,
            }}
        />
    },

    setCanShowAdditionalButton: function(canShowButton, buttonText) {
        this.setState({
            canShowButton: canShowButton,
            buttonText: buttonText
        })
    },

    setLearnerQuizRef: function (ref){
        this.learnerQuizRef = ref;
    },

    onButtonClick :function() {
        if(this.learnerQuizRef?.additionalButtonAction) {
            this.learnerQuizRef.additionalButtonAction();
        }
    },

    renderAdditionalButton: function () {
        if(this.state.canShowButton)
            return <AppButton buttonLabel={this.state.buttonText} 
                        buttonCls={"quiz-submit-button"}
                        clickHandler={this.onButtonClick} 
                        />
    },

    render() {
        if (this.state.isFetching) {
            return this.renderFetchingMessage();
        }
        return <div className="new-quiz-conatiner">
            {this.renderAdditionalButton()}
            {this.renderQuizUIMfeWeb()}
        </div>
    }
})

export default QuizLearnerConsumption;
