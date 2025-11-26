Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");


SkilltronUI.util.PendingSurveys = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        pendingSurveys: React.PropTypes.array,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onClose: React.PropTypes.func

    },
    getInitialState: function () {
        this.totalCount = this.props.pendingSurveys.length;
        return {
            pendingSurveys: this.props.pendingSurveys
        };
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            onClose: Utils.emptyFn,
            pendingSurveys: []
        };
    },
    componentWillReceiveProps: function (nextProps) {
        if (nextProps.pendingSurveys) {
            this.totalCount = nextProps.pendingSurveys.length;
            this.setState({
                pendingSurveys: nextProps.pendingSurveys
            })
        }
    },
    componentDidMount: function () {
        //window.addEventListener("message", this.receiveSurveySubmission, false);
    },
    componentWillUnmount: function () {
        // window.removeEventListener("message", this.receiveSurveySubmission, false);
    },
    render: function () {
        var me = this;
        var currentSurveyToDisplay = this.state.pendingSurveys[0];
        var hideClass = this.state.hidePanel ? "hide " : "";
        if (!currentSurveyToDisplay)
            return (null);
        var feedbackTitle;
        if (this.props.user.isK12Segment()) {
            feedbackTitle = this.getFeedbackTitle(currentSurveyToDisplay);
        } else {
            feedbackTitle = this.getFeedbackTitleForCoorp(currentSurveyToDisplay);
        }

        var closeButton = "";
        if (!this.props.user.isK12Segment() && !this.props.user.isModuleSurveyMandatory()) {
            closeButton = (<AppButton buttonCls="close-alert-button" buttonIconCls="icon-close-delete"
                                      clickHandler={this.props.onClose}/>);
        }

        return (
            <SkilltronUI.util.LocalizedOverlay
                ctrCls={"survey-panel contact-us-section {0}".format(hideClass) + this.props.ctrCls}>
                <div className="user-alert full-height" ref={"pendingSurveyPanel"}>
                    <div className={"program-name"}>
                        <div
                            className={"survey-count"}>{S.getLocaleText("pendingSurvey.surveyCountInfo").format(this.totalCount - this.state.pendingSurveys.length + 1, this.totalCount)} </div>
                        {feedbackTitle}
                        {closeButton}
                    </div>
                    <div className="user-alert full-height">
                        <TypeformEmbed
                            key={this.state.pendingSurveys.length}
                            popup={false}
                            autoOpen={true}
                            url={currentSurveyToDisplay.previewUrl}
                            hideHeaders
                            hideFooter
                            ref={"typeformEmbed"}
                            style={{top: 100}}
                            onSubmit={function () {
                                me.receiveSurveySubmission();
                            }}
                        />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        )
    },
    getFeedbackTitle: function (currentSurveyToDisplay) {
        var feedbackTitle = "";
        switch (currentSurveyToDisplay.contextType) {
            case SkilltronUI.util.PendingSurveys.FeedbackContextTypes.PROGRAM:
                feedbackTitle = S.getLocaleText("pendingSurvey.titlewithteacherName").format(currentSurveyToDisplay.teacherName, currentSurveyToDisplay.feedbackName, moment(currentSurveyToDisplay.launchedDate).format("MMM D, Y"));
                break;
            case  SkilltronUI.util.PendingSurveys.FeedbackContextTypes.LESSON:
                feedbackTitle = S.getLocaleText("pendingSurvey.titlewithoutteacherName").format(currentSurveyToDisplay.feedbackName, currentSurveyToDisplay.teacherName, moment(currentSurveyToDisplay.launchedDate).format("MMM D, Y"));
                break;
        }
        return feedbackTitle;
    },

    getFeedbackTitleForCoorp: function (currentSurveyToDisplay) {
        var feedbackTitle = "";
        switch (currentSurveyToDisplay.contextType) {
            case Skilltron.model.Survey.EvaluationContextTypes.MODULE:
            case Skilltron.model.Survey.EvaluationContextTypes.JOURNEY:
                feedbackTitle = <div className={"feedback-title"}>
                    <div className={"feedback-label"}>{S.getLocaleText("pendingSurvey.feedbackSurveyLabel")}</div>
                    {currentSurveyToDisplay.feedbackName}</div>;
                break;
        }
        return feedbackTitle;
    },

    receiveSurveySubmission: function () {
        var currentSurveyToDisplay = this.state.pendingSurveys[0];
        var pendingSurveys = this.state.pendingSurveys;
        if (Skilltron.app.AppHelper.learnerInsideLiveClass()) {
            Skilltron.app.LiveSessionsHelper.fire("liveclass:surveySubmitted", pendingSurveys[0]);
        } else {
            Skilltron.app.AppHelper.fire("corporateflow:surveySubmitted", pendingSurveys[0]);
        }
        if(this.refs.typeformEmbed){
            var surveyArray = sessionStorage.getItem('submittedSurveys');
            var newSurveyArray = surveyArray ? JSON.parse(surveyArray) : [];
            newSurveyArray?.push(currentSurveyToDisplay?.surveyId)
            sessionStorage.setItem('submittedSurveys',JSON.stringify(newSurveyArray));
        } 
        pendingSurveys.shift();
        this.setState({
            pendingSurveys: pendingSurveys
        });
    },

    onClose: function (e) {
        var pendingSurveys = [];
        this.setState({
            pendingSurveys: pendingSurveys
        })
    }
});

SkilltronUI.util.PendingSurveys.FeedbackContextTypes = {
    LESSON: 1,
    CLASSROOM_MODULE: 2,
    SELFPACED_MODULE: 3,
    PROGRAM: 4
}
