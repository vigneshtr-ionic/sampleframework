Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.BatchLevelInclassActivityLaunchIndicator = React.createClass({

    propTypes: {
        launchIdentifierObject: React.PropTypes.object,
        onLaunch: React.PropTypes.func,
        isAnalyticsViewEnabled: React.PropTypes.bool,
        analyticsViewState: React.PropTypes.number,
        totalCount: React.PropTypes.number,
        identifier: React.PropTypes.string.isRequired,
        topicItemAnalyticsData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onLaunch: Utils.emptyFn,
            isAnalyticsViewEnabled: false,
            analyticsViewState: 1,
            totalCount: 1,
            completionCount: 0
        };
    },

    render: function () {
        var toRender = "";

        if (!this.props.isAnalyticsViewEnabled) {
            toRender = this.renderDeliverButton();
        } else {
            toRender = this.renderAnalyticsButton();
        }

        return toRender;
    },


    renderAnalyticsButton: function () {
        var toRender = [];
        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (this.props.topicItemAnalyticsData.isCompleted) {
                if (this.props.analyticsViewState === 1) {
                    // toRender = (
                    //     <SkilltronUI.view.ActivityCompletionProgressBar
                    //         completionCount={this.props.topicItemAnalyticsData.completionCount}
                    //         totalCount={this.props.totalCount}
                    //         identifier={this.props.identifier}/>
                    // );

                    toRender = (
                        <div className="progress-bar-container green-background">
                            {S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.completionStatus").format(this.props.topicItemAnalyticsData.completionCount)}
                        </div>
                    );
                } else {
                    var completionDateReadable = moment(this.props.topicItemAnalyticsData.launchedOn).format("MM/DD/YYYY");
                    var completionMessage = S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.completedOn").format(completionDateReadable);
                    toRender = (
                        <div className="progress-bar-container green-background">
                            {/*<AppIcon ctrCls="progress-icon" iconCls="icon-correct"/>*/}
                            {completionMessage}
                        </div>);
                }
            } else {
                if (this.props.analyticsViewState === 1) {
                    // toRender = (
                    //     <SkilltronUI.view.ActivityCompletionProgressBar
                    //         completionCount={this.props.topicItemAnalyticsData.completionCount}
                    //         totalCount={this.props.totalCount}
                    //         identifier={this.props.identifier}/>
                    // );

                    toRender = (
                        <div className="progress-bar-container green-background">
                            {S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.completionStatus").format(this.props.topicItemAnalyticsData.completionCount)}
                        </div>
                    );
                } else {
                    toRender = (
                        <div className="progress-bar-container orange-background">
                            {S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.inProgressText")}
                        </div>);
                }
            }

        } else {
            toRender = (
                <div className="progress-bar-container red-background">
                    {/*<AppIcon ctrCls="progress-icon" iconCls="icon-wrong"/>*/}
                    {S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.notLaunchedText")}
                </div>);
        }
        return toRender;
    },

    renderDeliverButton: function () {
        var toRender = [], buttonLabel = this.props.topicItemAnalyticsData.isLaunched ? S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.resumeCap") : S.getLocaleText("common.start"),
            isMobileView = Heuristix.support.isMobilePhone(), shareText;

        if (!this.props.topicItemAnalyticsData.isLaunched) {
            var tooltipValue = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.launchInClassActivityTooltip");
            if (isMobileView) {
                var buttonLabelForMobile = (this.props.topicItemAnalyticsData.isLaunched) ? S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.resumeUpper") : S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.startUpper");
                shareText = S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.shareOrResumeText").format(buttonLabelForMobile, this.props.launchIdentifierObject.batchName);
                toRender = <AppButton buttonLabel={shareText} clickHandler={this.onLaunch} />;
            } else {
                toRender = (
                    <div className="progress-bar-container" data-toggle="tooltip" data-placement="auto-right"
                         title={tooltipValue}>
                        <AppButton buttonCls="launch-button"
                                   buttonIconCls="icon-launched"
                                   buttonLabel={buttonLabel}
                                   buttonData={this.props.launchIdentifierObject}
                                   clickHandler={this.props.onLaunch}/>
                    </div>);
            }
        } else {
            if (this.props.topicItemAnalyticsData.isCompleted) {
                var completionDateReadable = moment(this.props.topicItemAnalyticsData.completionDate).format("MM/DD/YYYY");
                var completionMessage = S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.completedOn").format(completionDateReadable);
                if (isMobileView) {
                    completionMessage = completionMessage + " for " + this.props.launchIdentifierObject.batchName;
                    toRender = <div className="summary-text">{completionMessage}</div>;
                } else {
                    toRender = (
                        <div className="progress-bar-container">
                            <div className="progress-text">
                                <div>
                                    <AppIcon ctrCls="progress-icon" iconCls="icon-correct"/>
                                    {completionMessage}
                                </div>
                                <AppButton buttonCls="launch-button"
                                           buttonIconCls="icon-view2"
                                           buttonLabel={"common.view"}
                                           buttonData={this.props.launchIdentifierObject}
                                           clickHandler={this.props.onLaunch}/>
                            </div>
                        </div>);
                }
            } else {
                var tooltipValue = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.resumeInClassActivityTooltip");
                if (isMobileView) {
                    shareText = S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.shareOrResumeText").format(buttonLabel, this.props.launchIdentifierObject.batchName);
                    toRender = <AppButton buttonLabel={shareText} clickHandler={this.onLaunch}/>;
                } else {
                    toRender = (
                        <div className="progress-bar-container" data-toggle="tooltip" data-placement="auto-right"
                             title={tooltipValue}>
                            <div className="progress-text">
                                {S.getLocaleText("lessonPlanningView.batchLevelInClassLaunch.inProgressText")}
                                <AppButton buttonCls="launch-button"
                                           buttonIconCls="icon-embed"
                                           buttonLabel={buttonLabel}
                                           buttonData={this.props.launchIdentifierObject}
                                           clickHandler={this.props.onLaunch}/>
                            </div>
                        </div>);
                }

            }
        }
        return toRender;
    },

    onLaunch: function (e) {
        this.props.onLaunch(e, this.props.launchIdentifierObject);
    }

});
