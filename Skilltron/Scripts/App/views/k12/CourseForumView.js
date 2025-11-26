Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CourseForumView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        courseData: React.PropTypes.object.isRequired,
        program: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {};
    },

    getInitialState: function () {
        return {
            buzzAnalytics: null
        };
    },

    componentDidMount: function () {
        if (!Heuristix.support.isMobilePhone()) {
            var me = this;
            var getbuzzAnalyticsDetailsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getBuzzAnalyticsDetails/{0}".format(this.props.courseData.courseId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var buzzAnalytics = JSON.parse(data);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        buzzAnalytics: buzzAnalytics
                    });
                }
            });
            getbuzzAnalyticsDetailsOperation.submitRequest();
        }
        else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },

    showEmptyData: Utils.emptyFn,

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls="course-buzz buzz-empty-view"
                                            iconCls="icon-buzz-bubbles"
                                            displayMsg={S.getLocaleText("buzzView.listing.fetchingInProgress")}/>);
    },

    showData: function () {
        var buzzAnalyticsPanel = "";
        if (!Heuristix.support.isMobilePhone()) {
            buzzAnalyticsPanel = (<div className="course-buzz-analytics col-md-4 col-sm-4">
                {/*<SkilltronUI.view.CourseMetaDataView courseData={this.props.courseData}/>*/}
                <div className="lesson-heading-text">
                    <AppIcon iconCls="icon-buzz-bubbles" ctrCls="lesson-icon"/>
                    <div className="summary-text text-uppercase">{S.getLocaleText("buzzView.listing.forumTitle")}</div>
                </div>

                <div className="buzz-analytics-tile-container">
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayThread")}
                        clsName="icon-feedback"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.totalBuzz}/>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayWithAttachments")}
                        clsName="icon-attachment"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.buzzWithAttachement}/>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayViewsPerThread")}
                        clsName="icon-view2"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.averageViews}/>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayTextResponsePerThread")}
                        clsName="icon-text-reply"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.averageTextResponses}/>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayAudioResponsePerThread")}
                        clsName="icon-say"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.averageAudioResponses}/>
                    <SkilltronUI.util.ScalarDisplay
                        caption={S.getLocaleText("buzzView.listing.scalarDisplayVideoResponsePerThread")}
                        clsName="icon-play-video"
                        ctrCls="buzz-analytics-tile"
                        isLinear={false}
                        displayValue={this.state.buzzAnalytics.averageVideoResponses}/>
                </div>
            </div>);
        }
        return (
            <div className="course-forum">
                {buzzAnalyticsPanel}
                <SkilltronUI.view.buzz.BuzzView
                    ctrCls="course-buzz col-md-8 col-sm-8"
                    contextId={this.props.courseData.courseId}
                    programId={this.props.program.programId}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    buzzPosts={[]}/>
            </div>);
    }

});
