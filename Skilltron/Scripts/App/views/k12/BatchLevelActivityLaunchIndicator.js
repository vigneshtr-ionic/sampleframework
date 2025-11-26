Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.BatchLevelActivityLaunchIndicator = React.createClass({

    propTypes: {
        launchIdentifierObject: React.PropTypes.object,
        onLaunch: React.PropTypes.func,
        topicItemAnalyticsData: React.PropTypes.object,
        totalCount: React.PropTypes.number,
        identifier: React.PropTypes.string.isRequired,
        isAnalyticsViewEnabled: React.PropTypes.bool,
        analyticsViewState: React.PropTypes.number,
        onProgressbarClick:React.PropTypes.func,
        onDueDateReset: React.PropTypes.func,
        onUnLaunchActivity: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onLaunch: Utils.emptyFn,
            isAnalyticsViewEnabled: false,
            analyticsViewState: 1,
            totalCount: 1,
            onProgressbarClick:Utils.emptyFn,
            onDueDateReset: Utils.emptyFn,
            launchIdentifierObject: {},
            topicItemAnalyticsData: {},
            onUnLaunchActivity: Utils.emptyFn
        };
    },

    render: function () {
        var toRender = "";
        if (!this.props.isAnalyticsViewEnabled) {
            toRender = this.renderDeliverButtons();
        } else {
            toRender = this.renderAnalyticsButton();
        }

        return toRender;
    },

    renderAnalyticsButton: function () {
        var toRender = [];
        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (this.props.analyticsViewState == 1) {
                        /*<SkilltronUI.view.ActivityCompletionProgressBar
                            completionCount={this.props.topicItemAnalyticsData.completionCount}
                            totalCount={this.props.totalCount}
                            identifier={this.props.identifier}/>
                        */
                    toRender = (
                        <div className="progress-bar-container green-background">
                            {S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.completionStatus").format(this.props.topicItemAnalyticsData.completionCount)}
                        </div>
                    );
            } else {
                var completionDateReadable = moment(this.props.topicItemAnalyticsData.launchedOn).format("MM/DD/YYYY");
                var completionMessage = S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.sharedMessage").format(completionDateReadable);

                var dueDateMessage = S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.dueDateMessage").format(moment(this.props.topicItemAnalyticsData.dueDate).format("MM/DD/YYYY"));
                toRender = (
                    <div className="progress-bar-container green-background">
                    {/*<AppIcon ctrCls="progress-icon" iconCls="icon-correct"/>*/}

                        <div className="analytics-data">
                            <div>{completionMessage}</div>
                            <div>{dueDateMessage}</div>
                            {"{0} Completed".format(this.props.topicItemAnalyticsData.completionCount)}
                            {
                                /*
                                <SkilltronUI.view.ActivityCompletionProgressBar
                                    completionCount={this.props.topicItemAnalyticsData.completionCount}
                                    totalCount={this.props.totalCount}
                                    identifier={this.props.identifier}/>
                                */
                            }

                        </div>
                    </div>);
            }
        } else {
            toRender = (
                <div className="progress-bar-container red-background">
                    {/*<AppIcon ctrCls="progress-icon" iconCls="icon-wrong"/>*/}
                    {S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.notSharedMessage")}
                </div>);
        }
        return toRender;
    },


    renderDeliverButtons: function () {
        var toRender = [], isMobileView = Heuristix.support.isMobilePhone(), shareText;

        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (isMobileView) {
                toRender = (
                    <div className="summary-text">
                        {S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.completedWithText").format(this.props.launchIdentifierObject.batchName)}
                    </div>);
            } else {
                var dueDate = this.props.topicItemAnalyticsData.getDueDate();
                var dueDateLabel = "";
                if(dueDate){
                    dueDateLabel = S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.dueButtonLabel")
                        .format(moment(this.props.topicItemAnalyticsData.getDueDate()).format("Do MMM YYYY"));
                }else{
                    dueDateLabel = "No Due Date";
                }
                toRender = (
                    <div className="progress-bar-container due-date-container">
                        <div className="activity-info-wrapper">
                            <SkilltronUI.view.ActivityCompletionProgressBar
                                ctrCls="delivery"
                                onClickHandler = {this.onProgressbarClick}
                                completionCount={this.props.topicItemAnalyticsData.completionCount}
                                totalCount={this.props.totalCount}
                                identifier={this.props.identifier}/>
                            <div className="due-date-change-display" onClick={this.resetDueDate}>
                                {dueDateLabel}
                            </div>
                        </div>
                        {this.displayMoreOptions()}
                    </div>);
            }
        } else {
            if (isMobileView) {
                shareText = S.getLocaleText("lessonPlanningView.batchLevelActivityLaunch.shareWithText").format(this.props.launchIdentifierObject.batchName);
                toRender = <AppButton buttonLabel={shareText} clickHandler={this.onLaunch}/>;
            } else {
                var toolTipTitleValue =
                        S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.publishHomeActivityTooltip");

                toRender = (
                    <div className="progress-bar-container"
                         data-toggle="tooltip" data-placement="auto-right" title={toolTipTitleValue}>
                        <AppButton buttonCls="launch-button" buttonIconCls="icon-share2"
                                   buttonLabel={"common.share"}
                                   buttonData={this.props.launchIdentifierObject}
                                   clickHandler={this.props.onLaunch}/>
                    </div>);

            }
        }
        return toRender;
    },

    onProgressbarClick: function(e){
        this.props.onProgressbarClick(this.props.launchIdentifierObject);
    },


    onLaunch: function (e) {
        this.props.onLaunch(e, this.props.launchIdentifierObject);
    },

    resetDueDate: function (e) {
        this.props.onDueDateReset(e, this.props.launchIdentifierObject, this.props.topicItemAnalyticsData.getDueDate(),this.props.topicItemAnalyticsData.getAvailableFromDate());
    },

    displayMoreOptions: function(){
        var optionsItems = [
            {value: "unLaunchActivity", display: "Unlaunch Activity", iconCls: "icon-view2"}
        ];
        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.display}</div>
                </div>);
        };

       var displayRenderer = function () {
           return (
               <div className="user-context-item">
                   <AppIcon iconCls="icon-more"/>
               </div>
           );
       };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };
        return (
            <div onClick={catchClickEvent} className="dropdown-container">
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="lesson-planning-options-dropdown batch-level-launch-indicator"
                                           valueRenderFunction={optionRenderer}
                                           displayTriggerRenderer={displayRenderer}
                                           onSelect={this.triggerMoreOption}
                                           items={optionsItems}/>
            </div>);
    },
    triggerMoreOption:function (selectedOption) {
        if(selectedOption.value === "unLaunchActivity"){
            this.props.onUnLaunchActivity(this.props.launchIdentifierObject.batchId,this.props.launchIdentifierObject.topicItem.planItemId,this.props.launchIdentifierObject.topicItem.topicItemObject.activityId);
        }
    }



});
