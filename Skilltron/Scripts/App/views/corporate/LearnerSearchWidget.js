Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.LearnerSearchWidget = React.createClass({
    mixins: [SkilltronUI.mixin.WidgetScrollMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isFullScreen: false
        };
    },

    getInitialState: function() {
        return {
            searchText: "",
            isSearchPerformed: false,
            isWidgetInView: false
        }
    },

    componentDidMount: function () {
        var me = this;
        setTimeout(function () {
            var onRender = {
                showViewAll: false
            };
            me.props.onRendered(onRender);
        }, 1000);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.checkIsWidgetOnViewPort, this);
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.checkIsWidgetOnViewPort);
    },

    checkIsWidgetOnViewPort: function (componentId) {
        if (componentId === "learnerSearch") {
            var learnerSearchWidget = this.refs.learnerSearchWidget.getBoundingClientRect();
            var viewportWidth = window.innerWidth || document.documentElement.clientWidth;
            var viewportHeight = window.innerHeight || document.documentElement.clientHeight;
            var isInViewport = learnerSearchWidget.top >= 0 &&
                learnerSearchWidget.left >= 0 &&
                learnerSearchWidget.bottom <= viewportHeight &&
                learnerSearchWidget.right <= viewportWidth;
            if (isInViewport) {
                this.setState({
                    isWidgetInView: true
                })
            }
        }
    },

    displaySearchResults: function (searchResult, selectedDefaultFilters) {
        this.setState({
            isSearchPerformed: true
        }, function () {
            var searchText = searchResult.searchText || "*";
            var encodedSearchText = encodeURIComponent(searchText);
            var metaData = {
                "selectedDefaultFilters": selectedDefaultFilters,
                "toRenderAsLearnerSearchWidget": true,
                "searchKey": new Date().valueOf()
            };
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
            var path = "/l/search/0/{0}/{1}".format(encodedSearchText, meta);
            Skilltron.app.AppHelper.navigateToUrl(path);
        });
    },

    clearSearchResults: function () {
        this.setState({
            isSearchPerformed: false
        }, function () {
            var moduleSearchResultsInfo = Skilltron.app.AppHelper.getModuleSearchResultsInfo();
            if (moduleSearchResultsInfo && moduleSearchResultsInfo.currentPath) {
                var currentPath = moduleSearchResultsInfo.currentPath;
                Skilltron.app.AppHelper.setModuleSearchResultsInfo(null);
                Skilltron.app.AppHelper.navigateToUrl(currentPath);
            }
        });
    },

    render: function () {
        return (<div ref="learnerSearchWidget" className={"learner-search-widget widget-zindex {0}".format(this.state.isWidgetInView ? "widget-in-view" : "")}>
            <SkilltronUI.view.exploration.ModuleSearchControl ctrCls={"module-search-form hidden-xs"}
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}
                                                              onSearchComplete={this.displaySearchResults}
                                                              onSearchClear={this.clearSearchResults}
                                                              toRenderAsLearnerSearchWidget={true}
                                                              searchText={this.state.searchText}
                                                              selectedDefaultFilters={[]}
                                                              key={"learner-search-widget"}
            />
        </div>);
    }

});
