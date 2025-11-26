    Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.BatchLevelWhiteboardActivityLaunchIndicator = React.createClass({

    propTypes: {
        launchIdentifierObject: React.PropTypes.object,
        onLaunch: React.PropTypes.func,
        topicItemAnalyticsData: React.PropTypes.object,
        isAnalyticsViewEnabled: React.PropTypes.bool,
        analyticsViewState: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onLaunch: Utils.emptyFn,
            isAnalyticsViewEnabled: false,
            analyticsViewState: 1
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
        var isPrepared = (this.props.topicItemAnalyticsData.itemMetaData.preparedDates && this.props.topicItemAnalyticsData.itemMetaData.preparedDates.length > 0);
        var ctrCls = " red-background";
        var prepareClassMessage = S.getLocaleText("lessonPlanningView.batchLevelWhiteboardLaunch.notPrepared");
        if(isPrepared){
            ctrCls = "orange-background";
            if(this.props.topicItemAnalyticsData.itemMetaData.preparedDates.length > 1){
                var preparedDatesLastIndex = this.props.topicItemAnalyticsData.itemMetaData.preparedDates.length - 1;
                prepareClassMessage = "Prepared {0} + {1} times".format(moment(this.props.topicItemAnalyticsData.itemMetaData.preparedDates[preparedDatesLastIndex]).format("MM/DD/YYYY"),preparedDatesLastIndex);
            }else{
                prepareClassMessage = S.getLocaleText("lessonPlanningView.batchLevelWhiteboardLaunch.prepared").format(moment(this.props.topicItemAnalyticsData.itemMetaData.preparedDates[preparedDatesLastIndex]).format("MM/DD/YYYY"));
            }
        }
        if (this.props.topicItemAnalyticsData.isLaunched) {
            var deliveryMessage = S.getLocaleText("lessonPlanningView.batchLevelWhiteboardLaunch.delivered").format(moment(this.props.topicItemAnalyticsData.launchedOn).format("MM/DD/YYYY"));
            if(isPrepared){
                ctrCls ="green-background";
            }else{
                ctrCls="orange-background";
            }
            toRender = (
                <div className={"progress-bar-container {0}".format(ctrCls)}>
                    <div className="analytics-data">
                        <div>{prepareClassMessage}</div>
                        <div>{deliveryMessage}</div>
                    </div>
                </div>
            );
        } else {
            toRender = (
                <div className={"progress-bar-container {0}".format(ctrCls)}>
                    <div className="analytics-data">
                        <div>{prepareClassMessage}</div>
                        <div>Not Delivered</div>
                    </div>
                </div>);
        }
        return toRender;
    },


    renderDeliverButtons: function () {
        var toRender = [], isMobileView = Heuristix.support.isMobilePhone(), shareText;

        if (this.props.topicItemAnalyticsData.isLaunched) {
            if (isMobileView) {
                shareText = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.whiteboardLaunchIndicator.continueBatch").format(this.props.launchIdentifierObject.batchName);
                toRender = <div className="summary-text">{shareText}</div>;
            } else {
                var continueWhiteboardIdentifier = Utils.extend({},this.props.launchIdentifierObject);
                continueWhiteboardIdentifier.isStartMode = true;
                var viewWhiteBoardIdenntifier = Utils.extend({},this.props.launchIdentifierObject);
                viewWhiteBoardIdenntifier.isStartMode = false;
                toRender = (
                            <div className="progress-bar-container whiteboard-container">
                                <AppButton buttonCls="launch-button" buttonIconCls="icon-editmodules"
                                          buttonLabel={"common.prepare"}
                                          buttonData={viewWhiteBoardIdenntifier}
                                          clickHandler={this.props.onLaunch}/>
                                <AppButton buttonCls="launch-button" buttonLabel={"common.continue"}
                                                 buttonIconCls="icon-embed"
                                                 buttonData={continueWhiteboardIdentifier}
                                                 clickHandler={this.props.onLaunch}/>
                            </div>);
            }
        } else {
            if (isMobileView) {
                shareText = S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.whiteboardLaunchIndicator.startBatch").format("START", this.props.launchIdentifierObject.batchName);
                toRender = <AppButton buttonLabel={shareText} clickHandler={this.onLaunch}/>;
            } else {
                var toolTipTitleValue =
                        S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.startClassTooltip") ;

                var prepareWhiteboardIdentifier =  Utils.extend({},this.props.launchIdentifierObject);
                prepareWhiteboardIdentifier.isStartMode = false;
                var startWhiteboardIdentifier = Utils.extend({},this.props.launchIdentifierObject);
                startWhiteboardIdentifier.isStartMode = true;
                toRender = (
                    <div className="progress-bar-container whiteboard-container"
                         data-toggle="tooltip" data-placement="auto-right" title={toolTipTitleValue}>
                            <AppButton buttonCls="launch-button" buttonIconCls="icon-launched"
                                       buttonLabel="common.prepare"
                                       buttonData={prepareWhiteboardIdentifier}
                                       clickHandler={this.props.onLaunch}/>
                       <AppButton buttonCls="launch-button" buttonIconCls="icon-launched"
                                  buttonLabel={"common.start"}
                                  buttonData={startWhiteboardIdentifier}
                                  clickHandler={this.props.onLaunch}/>
                    </div>);
            }
        }
        return toRender;
    },



    onLaunch: function (e) {
        this.props.onLaunch(e, this.props.launchIdentifierObject);
    }

});
