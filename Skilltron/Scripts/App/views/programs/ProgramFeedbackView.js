Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramFeedbackView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        programId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        programName: React.PropTypes.string
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Feedback List 2 - FeedbackAnalytics
            feedbackLaunchesDetail: [],
            selectedLaunchDate: null
        };
    },

    componentDidMount: function () {
        this.getProgramFeedback();
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={"No Feedback available..."}/>);
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={"Fetching Feedback detail..."}/>);
    },

    showData: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = (<div className={"col-xs-12 feedbacks-launched"}>
                {this.renderFeedbackHeading()}
                {this.renderLaunchedFeedbackRow()}
                {this.checkAndDisplayModuleReopenConfirmation()}
            </div>);
        }
        else if (this.state.viewState === 2) {
            toRender = this.renderFeedbackAnaltyics();
        }
        return toRender;
    },


    renderFeedbackHeading: function () {
        return (<div className={"col-xs-12 feedback-heading-row"}>
            <div className={"col-xs-5 feedback-name"}>
                Feedback Name
            </div>
            <div className={"col-xs-5 launch-dates"}>
                Launched On
            </div>
            <div className={"col-xs-2"}>

            </div>
        </div>)
    },

    getProgramFeedback: function () {
        var me = this;
        var getProgramFeedBackOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getProgramSurveyTemplate/{0}".format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText);

                me.setState({
                    loadingState: (response) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    feedbackLaunchesDetail: response
                }, function () {
                    if (response && response.feedbackShared.length > 0) {
                        me.setState({
                            selectedLaunchDate: response.feedbackShared[0].launchedDate
                        });
                    }
                });
            }
        });
        getProgramFeedBackOperation.submitRequest();
    },

    renderLaunchedFeedbackRow: function () {
        var launchedDatesDisplay = "Not launched yet...", launchedDates = [],
            feedbackDetail = this.state.feedbackLaunchesDetail;
        if (feedbackDetail.feedbackShared.length > 0) {
            launchedDates = feedbackDetail.feedbackShared.map(function (shared) {
                return moment(shared.launchedDate).format("MMM D, Y");
            });
            var launchDateText = "";

            if (launchedDates.length > 3) {
                launchDateText = <div className={""}>
                    <b>{"{0}".format(launchedDates.splice(0, 3).join(", "))}</b> and <b className={"more-text"}
                                                                                        title={"{0}".format(launchedDates.join(", "))}>{"{0} more".format(launchedDates.length)}</b>
                </div>
            }
            else {
                launchDateText = <div className={""}>{launchedDates.join(" ,")}</div>;
            }

            launchedDatesDisplay = (<div className={"col-xs-12 launch-date-display"}>
                {launchDateText}
                <AppButton buttonCls="program-edit-button" buttonIconCls="icon-analytics"
                           clickHandler={this.showAnalytics}/>
            </div>);
        }

        return (<div className={"col-xs-12 feedback-detail-row"}>
            <div className={"col-xs-5 feedback-name"}>
                {feedbackDetail.feedbackName}
            </div>
            <div className={"col-xs-5 launch-dates"}>
                {launchedDatesDisplay}
            </div>
            <div className={"col-xs-2"}>
                <AppButton buttonLabel={"Launch now"} buttonCls={"launch-button action"}
                           clickHandler={this.showLaunchConfirmation}/>
            </div>
        </div>);
    },


    showLaunchConfirmation: function () {
        this.setState({
            showLaunchConfirmationPopup: true
        });
    },

    hideLaunchConfirmation: function () {
        this.setState({
            showLaunchConfirmationPopup: false
        });
    },


    checkAndDisplayModuleReopenConfirmation: function () {
        if (!this.state.showLaunchConfirmationPopup) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {"Are you sure to launch this survey now?"}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.launchNow}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideLaunchConfirmation}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    launchNow: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: "Launching feedback..."});
        var me = this, feedbackDetail = this.state.feedbackLaunchesDetail;
        var launchProgramFeedBackOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/launchFeedbackNow/{0}".format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (response !== null) {
                    feedbackDetail.feedbackShared.push(response);
                    me.setState({
                        feedbackLaunchesDetail: feedbackDetail,
                        showLaunchConfirmationPopup: false
                    });
                }
            }
        });
        launchProgramFeedBackOperation.submitRequest();
    },

    showAnalytics: function () {
        this.setState({
            viewState: 2
        });
    },

    hideAnalytics: function () {
        this.setState({
            viewState: 1
        });
    },

    renderFeedbackAnaltyics: function () {
        var feedbackDetail = this.state.feedbackLaunchesDetail;
        var launchDateSelector = (<div className={"col-xs-4 col-xs-offset-4 data-input-form batch-selector-container"}>
            <div className={"input-label-item col-xs-8 no-padding"}>
                {"{0} launched on ".format(feedbackDetail.feedbackName)}
            </div>
            {this.renderLaunchDateSelector()}
        </div>);
        var requestObject = {surveyId: feedbackDetail.surveyId, launchedDate: this.state.selectedLaunchDate};
        var requestUrl = "api/program/getProgramSurveyResponses/{0}".format(btoa(JSON.stringify(requestObject)));


        var workSheetName = "{0}-feedbackreport-{1}".format(this.props.programName, moment(this.state.selectedLaunchDate).format("MM-DD-YYYY HH:MM"));

        return (<div className={"survey-analytics-container class-room-view"}>
            {launchDateSelector}
            <SkilltronUI.view.survey.SurveyQuestionsAnalytics key={this.state.selectedLaunchDate}
                                                              includeBackButton={true}
                                                              user={this.props.user}
                                                              workSheetName={workSheetName}
                                                              includeBatch={true}
                                                              onBack={this.hideAnalytics}
                                                              requestUrl={requestUrl}
                                                              surveyId={feedbackDetail.surveyId}/>
        </div>);
    },

    renderLaunchDateSelector: function () {
        var feedbackDetail = this.state.feedbackLaunchesDetail;
        var launchedDates = feedbackDetail.feedbackShared.map(function (shared) {
            return {value: shared.launchedDate, label: moment(shared.launchedDate).format("MMM D, Y")};
        });

        return <SelectControl key={new Date().valueOf()}
                              value={this.state.selectedLaunchDate}
                              className={"col-xs-4 no-padding"}
                              ctrCls="col-xs-12 type-selector"
                              clearable={false}
                              searchable={false}
                              onChange={this.updateSelectedDate}
                              options={launchedDates}/>
    },

    updateSelectedDate: function (selectedOption) {
        this.setState({
            selectedLaunchDate: selectedOption.value
        });
    }
});