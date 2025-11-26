Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.DashboardView = React.createClass({
    propTypes: {
        viewMode: React.PropTypes.number,
        user: React.PropTypes.object
    },

    /* ViewMode:
     * 1 - Default Dashboard View
     * 2 - UsageStatisticsView -> Usage Summary
     * 3 - UsageStatisticsView -> Usage Detailed Summary
     * */

    getDefaultProps: function () {
        return {
            viewMode: Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT,
            user: {}
        };
    },

    getInitialState: function () {
        return {
            reportPeriodObject: {
                startTime: moment().subtract(7, "d").startOf('day'),
                endTime: moment().endOf('day')
            },
            updateKey: new Date().valueOf(),
            loadedDataObject: {},
            componentInViewObject: {}
        };
    },

    getComponentsForLazyLoad: function () {
        return [
            "usercountsmetric",
            "useractivitytrend",
            "skillrankingdetails",
        ]
    },

    render: function () {
        var toRender;
        var componentsForLazyLoad = this.getComponentsForLazyLoad();
        var userCountsMetricRef = componentsForLazyLoad[0],
            userActivityTrendRef = componentsForLazyLoad[1],
            skillRankingDetailsRef = componentsForLazyLoad[2];
        switch (this.props.viewMode) {
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT:
                toRender=(
                        <div className="reportdashboard">
                            <div className="first-row">
                                <SkilltronUI.view.admin.UsageStatisticsView viewMode={1} reportPeriodObject={this.state.reportPeriodObject} user={this.props.user}/>
                            </div>
                            <div className="second-row" ref={userCountsMetricRef}>
                                {this.state.componentInViewObject[userCountsMetricRef] === true && <SkilltronUI.view.admin.UserCountsMetric ctrCls="col-xs-12"
                                                                                                         key={this.state.updateKey}
                                                                                                         user={this.props.user}
                                                                                                         onDataLoadComplete={this.dataLoaded.bind(null, userCountsMetricRef)}
                                                                                                         reportPeriodObject={this.state.reportPeriodObject}/>}
                            </div>
                            <div className="third-row" ref={userActivityTrendRef}>
                                {this.state.componentInViewObject[userActivityTrendRef] === true && <SkilltronUI.view.admin.UserActivityTrend reportPeriodObject={this.state.reportPeriodObject}
                                                                                                                                   onDataLoadComplete={this.dataLoaded.bind(null, userActivityTrendRef)}
                                                                                                                                   user={this.props.user}
                                                                                                                                   key={this.state.updateKey}
                                                                                                                                   ctrCls="col-xs-12"/>}
                            </div>
                            <div className="fourth-row" ref={skillRankingDetailsRef}>
                                {this.state.componentInViewObject[skillRankingDetailsRef] === true && <SkilltronUI.view.admin.SkillRankingDetails reportPeriodObject={this.state.reportPeriodObject}
                                                                                                           key={this.state.updateKey}
                                                                                                           user={this.props.user}
                                                                                                           onDataLoadComplete={this.dataLoaded.bind(null, skillRankingDetailsRef)}
                                                                                                           ctrCls="skill-rankings col-xs-12"/>}
                            </div>
                        </div>
                );                
                break;
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY:
                toRender = (
                    <div className="reportdashboard">
                        <div className="first-row full-height">
                            <SkilltronUI.view.admin.UsageStatisticsView reportPeriodObject={this.state.reportPeriodObject} viewMode={2} user={this.props.user}/>
                        </div>
                    </div>
                );
                break;
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY_DETAILED:
                toRender = (
                    <div className="reportdashboard">
                        <div className="first-row full-height">
                            <SkilltronUI.view.admin.UsageStatisticsView user={this.props.user}
                                                                        reportPeriodObject={this.state.reportPeriodObject}
                                                                        viewMode={3}/>
                        </div>
                    </div>
                );
                break;
            case Skilltron.model.AppViewTypes.AdminDashboardViewTypes.ACTIVE_USER_SUMMARY_BY_ROLE:
                toRender=(
                    <div className="reportdashboard">
                        <div className="first-row full-height">
                            <SkilltronUI.view.admin.ActiveUserSummaryByRoleView selectedReportPeriod={this.state.reportPeriodObject} user={this.props.user} />
                        </div>
                    </div>
                );
                break;
        }
        return (
            <div className="admin-dashboard-container">
                        <div className="period-selector-container">
                            <SkilltronUI.view.admin.ReportPeriodSelector onSearchClick={this.onFilterChange}/>
                        </div>
                        <div className="dashboard-analytics-container">
                            <Scrollbars onScroll={this.onDashboardScroll}>
                                {toRender}
                            </Scrollbars>
                        </div>                        
                    </div>
        )    
    },

    dataLoaded: function (data) {
        var loadedDataObject = this.state.loadedDataObject;
        loadedDataObject[data] = true;
        this.setState({
            loadedDataObject: loadedDataObject
        });
    },

    isComponentInView: function(refName){
        var loadedDataObject = this.state.loadedDataObject;
        var currentRef = this.refs[refName];
        if (currentRef) {
            var rect = currentRef.getBoundingClientRect();
            var top = Math.floor(rect.top);
            return (top <= (window.innerHeight || document.documentElement.clientHeight)) || (loadedDataObject[refName] === true);
        }
        return false;
    },

    onDashboardScroll: function () {
        var componentsForLazyLoad = this.getComponentsForLazyLoad() || [];
        var componentInViewObject = Object.create(this.state.componentInViewObject);
        componentsForLazyLoad.forEach(function (component) {
            componentInViewObject[component] = this.isComponentInView(component);
        }, this);
        var areComponentViewObjectNotEqual = JSON.stringify(this.state.componentInViewObject) !== JSON.stringify(componentInViewObject); // Avoid setting state when objects are equal
        if (areComponentViewObjectNotEqual) {
            this.setState({
                componentInViewObject: componentInViewObject
            })
        }
    },

    onFilterChange: function (reportPeriodObject) {
        this.setState({
            reportPeriodObject: reportPeriodObject,
            updateKey: new Date().valueOf()
        });
    }
});