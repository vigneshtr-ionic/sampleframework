Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.BuzzAnalyticsForSkill = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    componentDidMount: function () {
        this.fetchDataForBuzzAnalytics();
    },

    showData: function () {
        var topBuzzByViews = [],
            topBuzzByEngagement = [];
        this.state.buzzAnalytics.topBuzzByViews.forEach(function (item, index) {   
            var buzzItem = (
                <div key={index} className="buzz-row-item  col-xs-12">
                    <div className="col-xs-9">
                        <div className="buzz-text-content" dangerouslySetInnerHTML={{ __html: item.textContent.sanitizeForXSS() }} />
                    </div>
                    <div className="col-xs-3">
                        {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.viewsCount").format(item.viewsCount)}
                    </div>
                </div>);
            topBuzzByViews.push(buzzItem);
        });

        this.state.buzzAnalytics.topBuzzByEngagement.forEach(function (item, index) {
            var buzzItem = (
                <div key={index} className="buzz-row-item col-xs-12">
                    <div className="col-xs-9">
                        <div className="buzz-text-content" dangerouslySetInnerHTML={{ __html: item.textContent.sanitizeForXSS() }} />
                    </div>
                    <div className="col-xs-3">
                        {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.totalResponses").format(item.totalResponse)}
                        <div className="response-insight">
                            {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.textAudioVideoResponse").format(item.textResponse, item.audioResponse, item.videoResponse)}
                        </div>
                    </div>
                </div>);
            topBuzzByEngagement.push(buzzItem);
        });
        return (
            <div className={"analytics-widget-container buzz-analytics analytics-type " + this.props.ctrCls}>
                <div className="panel-title">{S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.title")}</div>
                <div
                    className="sub-title">{S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.keyAnalyticsSubTitle")}</div>
                <div className="sub-panel-body">
                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.totalBuzz}
                                                        clsName="icon-buzz"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayThread")}/>
                    </div>
                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.buzzWithAttachement}
                                                        clsName="icon-attachment"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayWithAttachments")}/>
                    </div>
                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.averageViews}
                                                        clsName="icon-view"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayViewsPerThread")}/>
                    </div>

                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.averageTextResponses}
                                                        clsName="icon-text-reply"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayTextResponsePerThread")}/>
                    </div>
                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.averageAudioResponses}
                                                        clsName="icon-reply"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayAudioResponsePerThread")}/>
                    </div>
                    <div className="col-xs-4 count-tile">
                        <SkilltronUI.util.ScalarDisplay displayValue={this.state.buzzAnalytics.averageVideoResponses}
                                                        clsName="icon-video-reply"
                                                        caption={S.getLocaleText("buzzView.listing.scalarDisplayVideoResponsePerThread")}/>
                    </div>
                </div>
                <div>
                    <div className="sub-title">
                        {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.threeThreadsByViews")}
                    </div>
                    <div className="sub-panel-body">
                        {topBuzzByViews.length == 0 ? (
                            <div>{S.getLocaleText("widgets.common.noDataFound")}</div>) : topBuzzByViews}
                    </div>
                </div>
                <div>
                    <div className="sub-title">
                        {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.threeThreadsByEngagement")}
                    </div>
                    <div className="sub-panel-body">
                        {topBuzzByEngagement.length == 0 ? (
                            <div>{S.getLocaleText("widgets.common.noDataFound")}</div>) : topBuzzByEngagement}
                    </div>
                </div>
            </div>
        );
    },

    showEmptyData: function () {
        return (<div className={"analytics-widget-container " + this.props.ctrCls}>
            <div
                className="panel-title">{S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.learnerActivityRatesTitle")}</div>
            <div className="center-message text-center">
                {S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.emptyMessage")}
            </div>
        </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.analytics.buzzAnalytics.fetchInProgress"),
            containerCls = "analytics-widget-container fetching-message analytics-type " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    fetchDataForBuzzAnalytics: function () {
        var me = this;
        var getBuzzAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getBuzzAnalyticsDetails/{0}".format(me.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var buzzAnalytics = JSON.parse(data);
                me.setState({
                    buzzAnalytics: buzzAnalytics,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getBuzzAnalytics.submitRequest();
    }

});
