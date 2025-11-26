Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizQuestionActionButtons = React.createClass({
    propTypes: {
        readonly: React.PropTypes.bool,
        mode: React.PropTypes.string,
        onSave: React.PropTypes.func,
        onDone: React.PropTypes.func,
        // onShowAnalytics: React.PropTypes.func,
        onReport: React.PropTypes.func,
        onSubmit: React.PropTypes.func,
        gotoPreviousQuestion: React.PropTypes.func,
        gotoNextQuestion: React.PropTypes.func,
        isSubmitRequired: React.PropTypes.bool,
        showViewReportButton: React.PropTypes.bool,
        showSubmitAnswerButton: React.PropTypes.bool,
        onSubmitAnswer: React.PropTypes.func,
        isNextEnabled: React.PropTypes.bool,
        isPreviousEnabled: React.PropTypes.bool,
        isSubmitAnswerDisabled: React.PropTypes.bool,
        isNavigationButtonRequired: React.PropTypes.bool,
        showDeleteBtn: React.PropTypes.bool,
        onDelete: React.PropTypes.func,
        allowOnlyForwardNavigation: React.PropTypes.bool,
        toDisableSave: React.PropTypes.bool,
        isSubmitAndNextButtonDisabled: React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            readonly: false,
            mode: "",
            onSave: Utils.emptyFn,
            // onShowAnalytics: Utils.emptyFn,
            onReport: Utils.emptyFn,
            onSubmit: Utils.emptyFn,
            gotoPreviousQuestion: Utils.emptyFn,
            gotoNextQuestion: Utils.emptyFn,
            isSubmitRequired: true,
            showViewReportButton: false,
            showSubmitAnswerButton: false,
            onSubmitAnswer: Utils.emptyFn,
            isNextEnabled: true,
            isPreviousEnabled: true,
            isSubmitAnswerDisabled: false,
            isNavigationButtonRequired: true,
            showDeleteBtn: false,
            onDelete: Utils.emptyFn,
            allowOnlyForwardNavigation: false,
            toDisableSave: false,
            isSubmitAndNextButtonDisabled: false,
        };
    },

    render: function () {
        var saveButton = <AppButton buttonLabel="common.saveButton"
                                    buttonCls="action"
                                    buttonIconCls="icon-save"
                                    disabled={this.props.toDisableSave}
                                    clickHandler={this.props.onSave}/>;

        var submitButton = this.props.isSubmitRequired ?
            <AppButton buttonLabel="quizView.learner.submitButton" buttonCls="action quiz-submit-button"
                       buttonIconCls="icon-publish" clickHandler={this.props.onSubmit}/> : "";
        var submitOrReportButton = (this.props.readonly || this.props.showViewReportButton) ?
            <AppButton buttonLabel="quizView.learner.reportButton" buttonCls="action"
                       buttonIconCls="icon-assessment" clickHandler={this.props.onReport}/> : submitButton;

        var submitAnswerButton = (this.props.showSubmitAnswerButton) ?
            <AppButton buttonLabel="quizView.learner.submitAnswerButton" buttonCls="action quiz-submit-button"
                       disabled={this.props.isSubmitAnswerDisabled}
                       buttonIconCls="icon-publish" clickHandler={this.props.onSubmitAnswer}/> : "";

        var submitAndNextButton = (this.props.allowOnlyForwardNavigation) ?
            <AppButton buttonLabel={this.props.currentQuestionNumber === this.props.totalCount ? "quizView.learner.submitButton" : "quizView.learner.submitAndNextBtn"} buttonCls="action quiz-submit-button"
                        buttonIconCls="icon-publish" disabled={this.props.isSubmitAndNextButtonDisabled} clickHandler={this.props.onSubmitAndNext}/> : "";

        var cannotGotoPrevious = (this.props.currentQuestionNumber === 1 || !this.props.isPreviousEnabled),
            cannotGotoNext = (this.props.currentQuestionNumber === this.props.totalCount || !this.props.isNextEnabled);

        var doneButton = <AppButton buttonLabel="common.doneButton" buttonIconCls="icon-okay"
                                    clickHandler={this.props.onDone}/>;


        var deleteBtn = this.props.showDeleteBtn ? <AppButton buttonLabel="common.delete" buttonIconCls="icon-okay"
                                                              buttonCls={" secondary-button"}
                                                              clickHandler={this.props.onDelete}/> : "";



        return (
            <div className="action-buttons-container text-center">
                {/*mandatoryManipulator*/}
                {/*revealedManipulator*/}
                {deleteBtn}
                {this.props.isNavigationButtonRequired ?
                    <AppButton buttonLabel="common.previousButton" buttonIconCls="icon-previous" isResponsive={true}
                               clickHandler={this.props.gotoPreviousQuestion} disabled={cannotGotoPrevious}/> : ""}
                {this.props.isNavigationButtonRequired ?
                    <AppButton buttonLabel="common.nextButton" buttonIconCls="icon-next" isResponsive={true}
                               clickHandler={this.props.gotoNextQuestion} disabled={cannotGotoNext}/> : ""}
                {this.props.mode === "participant" ? submitOrReportButton : saveButton}
                {this.props.mode === "participant" ? submitAnswerButton : ""}
                {this.props.mode === "participant" ? submitAndNextButton : ""}

            </div>);
    }
});
