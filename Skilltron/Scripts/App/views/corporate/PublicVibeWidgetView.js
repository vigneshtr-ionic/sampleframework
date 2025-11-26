Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.PublicVibeWidgetView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],
    notificationCountTimer: null,
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetTitle: Utils.emptyFn,
        onRendered: Utils.emptyFn
    },

    getDefaultProps: function () {
        return {
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            itemCountPerRow: 0,
            newsBuckets: [],
            availableWidth: 0,
            newsfeedCount: 0,
            sinceTimestamp: moment()
        };
    },

    componentDidMount: function () {
        var me = this;
        this.logInitialTime(this.props.user, this.props.logInfo);
        this.notificationCountTimer = new Heuristix.PeriodicActionTimer({
            periodicAction: this.fetchNotificationCountAndUpdate,
            scope: this,
            actionInterval: 300
        });
        this.notificationCountTimer.start();
        Skilltron.app.AppHelper.bind("appflow:setPageVisibilityChange", this.setVisibilityChange, false);
        this.getPublicVibeFeeds();
        this.props.onRendered();
        var moduleListingEl = ReactDOM.findDOMNode(this.refs.moduleListing);
        if (moduleListingEl) {
            var availableWidth = moduleListingEl.getBoundingClientRect().width, itemWidth = 270; // hard-coded
            var itemCount = Math.floor(availableWidth / itemWidth);
            this.setState({
                itemCountPerRow: itemCount,
                availableWidth: availableWidth
            });
        }
    },

    getPublicVibeFeeds: function () {
        var me = this;
        var getPublicVibeFeeds = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getPublicVibeFeeds"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.logLoadedTime()
                var newsFeeds = JSON.parse(responseText),
                    newsBuckets = newsFeeds.feeds;
                if(newsBuckets.length>0) {
                    me.setState({
                        newsBuckets: newsBuckets,
                        sinceTimestamp: moment(),
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
                else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });
        getPublicVibeFeeds.submitRequest();
    },

    componentWillUnmount: function () {
        if (this.notificationCountTimer) {
            this.notificationCountTimer.kill();
        }
        Skilltron.app.AppHelper.unbind("appflow:setPageVisibilityChange", this.setVisibilityChange, false);
    },

    fetchNotificationCountAndUpdate: function () {
        var me = this;
        var param = {sinceTimestamp : this.state.sinceTimestamp}
        //getting notification count
        var getNotifications = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getPublicVibeNewArticlesCount"),
            parameterString: JSON.stringify(param),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                var newsfeedCount = JSON.parse(data);
                if (newsfeedCount !== me.state.newsfeedCount) {
                    me.setState({
                        newsfeedCount: newsfeedCount
                    });
                }
            }
        });
        getNotifications.submitRequest();
    },

    showData: function () {
        return this.renderNewsBuckets();
    },

    showEmptyData: function() {
        return (
            <SkilltronUI.util.EmptyDataView displayMsg={"Sorry! No feeds available."}
                                            displayAddBtn={false}
                                            iconCls="icon-modules"/>
        );
    },

    showFetchingMessage: function () {
        return this.renderNewsBuckets();
    },

    renderNewsBuckets: function () {
        var toRender = [],
            newsBucketMockData = Skilltron.model.news.NewsBucket.getLoadingStateMockData(),
            newsBucketData = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ? this.state.newsBuckets : newsBucketMockData,
            itemsToShow = Math.min(this.state.itemCountPerRow * this.state.rowNumber, newsBucketData.length);
            itemsToShow = this.state.rowNumber === 1 ?  itemsToShow+1 : itemsToShow;
        newsBucketData.forEach(function (newsBucketObject, i) {
            if (i >= itemsToShow) {
                return;
            }
            if(newsBucketObject.articles.length>0) {
                var newsBucket = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ? new Skilltron.model.news.NewsBucket(newsBucketObject) : newsBucketObject;
                toRender.push(
                    <SkilltronUI.view.corporate.news.NewsBucketItem key={newsBucket.bucketNum}
                                                                    user={this.props.user}
                                                                    bucketData={newsBucket}
                                                                    onMainNewsItemClick={this.onMainNewsItemClick}/>
                );
            }
        },this);
        var newsFeedCountHolder;
        if (this.state.newsfeedCount > 0) {
            newsFeedCountHolder = (<div className={"feed-count"} onClick={this.reRenderFeeds}>
                <img
                    src={"https://is1-ssl.mzstatic.com/image/thumb/Purple128/v4/87/a8/ae/87a8ae9d-6d36-d2fb-b4fd-f6701be79cd8/source/512x512bb.jpg"} title={"Click here to get the latest news on Public Vibe"}/>
                <span>{this.state.newsfeedCount}</span>
            </div>);
        }
        return (
            <div className={"my-explore-listing-scrollbar"} ref={"publicVibe"}>
                <div className={"full-height my-explore-listing"}>
                    <div className={"full-height recommended-module-container position-relative my-recommendations-landing-page"}>
                        <div className={"modules-container recommendations"}>
                            <div className={"full-height recommended-modules"}>
                                <div className={"full-height module-category recommended-modules-row {0}".format(this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loading-view" : "")}>
                                    {this.showLoadPrevButton("learning-navigation-btn show-prev-button visible","module-listing-scrolling-element")}
                                    <Scrollbars id="module-listing-scrolling-element" className="module-listing-scrolling-element"  ref="scrollbars" autoHide>
                                        <div className={"module-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")} ref="moduleListing">
                                            {toRender}
                                        </div>
                                    </Scrollbars>
                                    {this.showLoadMoreButton("learning-navigation-btn show-more-button",this.state.newsBuckets,"module-listing-scrolling-element")}
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
                {newsFeedCountHolder}
            </div>);
    },

    onMainNewsItemClick: function(url) {
        window.open(url, '_blank');
    },

    reRenderFeeds: function () {
        var me = this;
        me.setState({
            newsfeedCount: 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        $("#{0}".format("body-without-nav")).children(":first").animate({
            scrollTop: this.refs.publicVibe.offsetTop
        }, 500);

        me.getPublicVibeFeeds();
    },

    setVisibilityChange: function (data) {
        if (data.isPageInactive) {
            this.notificationCountTimer.kill();
        }
        else {
            this.notificationCountTimer.start();
        }

    }
});
