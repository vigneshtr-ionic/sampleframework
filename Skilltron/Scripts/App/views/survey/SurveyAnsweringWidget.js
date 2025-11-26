Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyAnsweringWidget = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        evaluationId: React.PropTypes.number,
        evaluationRunId: React.PropTypes.number,
        onClose: React.PropTypes.func,
        onSubmit: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onClose: Utils.emptyFn,
            onSubmit: Utils.emptyFn
        };
    },

    render: function () {
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        return <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"evaluationsSubmission"}
                                                        onMessageReceive={this.reactToEvaluationsMsgs}
                                                        pageUrl={peopleEvalConfig.evaluationsWebUrl}/>;
    },

    reactToEvaluationsMsgs: function (data) {
        data = data || {};
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        var allowedContentLanguages = Skilltron.app.AppHelper.getAllowedContentLanguages(this.props.user.getAllowedContentLanguages());
        switch (data.type) {
            case "evaluation-data-request":
                this.refs.evaluationsSubmission.sendMessage({
                    type: "survey-learner-response",
                    surveyLearnerData: {
                        userId: this.props.user.userId,
                        evaluationId: this.props.evaluationId,
                        evaluationRunId: this.props.evaluationRunId,
                        isContentSurvey: true,
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                        fileUploadServiceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        videoUploadServiceUrl: Skilltron.app.AppHelper.getVideoUploadServiceApiUrl(""),
                        isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                        themeColor: themeColor,
                        availableLanguages : JSON.stringify(allowedContentLanguages)
                    }
                });
                break;
            case "evaluation-audience-completed":
            case "standalone-survey-completed":
                this.props.onSubmit();
                break;
            case "close-iframe":
                this.props.onClose();
                break;
            case "session-expired":
                this.props.onClose();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.sessionTimeOut"),
                    okButtonClickHandler: function () {
                        Skilltron.app.AppHelper.checkAndForceLogoutUser();
                    }
                });
                break;
        }
    }
});