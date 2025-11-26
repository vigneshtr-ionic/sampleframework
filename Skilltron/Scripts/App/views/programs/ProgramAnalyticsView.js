Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramAnalyticsView = React.createClass({
    propTypes: {
        programId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            tabView: 1, // 1 - Feedback analytics 2 - Live class Analytics
            canViewFeedbackAnalytics: true,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            programName: ""
        };
    },

    componentDidMount: function () {
        this.checkAnalyticsPermission();
    },

    checkAnalyticsPermission: function () {
        var me = this;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var getAnalyticsPermissionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/checkCourseLevelPermission/{0}/{1}"
                .format(this.props.programId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                me.props.user.setSubjectLevelPermissions(response.roleInfo.permissions);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    canViewFeedbackAnalytics: response.isCourseLevelUser,
                    programName: response.programName
                });
            }
        });
        getAnalyticsPermissionOperation.submitRequest();
    },

    render: function () {

        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                                   iconCls={"icon-skill-loading"}
                                                   displayMsg={"Checking Analytics..."}/>
        }

        var tabs = [];
        tabs.push({
            ctrCls: "",
            iconCls: "icon-analytics",
            name: "Live Session Analytics",
            active: (this.state.tabView === 1),
            data: 1
        });
        if (this.state.canViewFeedbackAnalytics) {
            tabs.push({
                ctrCls: "",
                iconCls: "icon-listen",
                name: "{0}-Level Surveys".format(S.getLocaleText("common.program")),
                disabled: (!this.state.canViewFeedbackAnalytics),
                active: (this.state.tabView === 2),
                data: 2
            });
            tabs.push(({
                ctrCls: "",
                iconCls: "icon-listen",
                name: "{0}-Level Surveys".format(S.getLocaleText("common.batch")),
                disabled: (!this.state.canViewFeedbackAnalytics),
                active: (this.state.tabView === 3),
                data: 3
            }));
        }
        tabs.push({
            ctrCls:"",
            iconCls:"icon-listen",
            name:"{0} Progress".format(S.getLocaleText("common.student")),
            active:(this.state.tabView===4),
            data:4
        });

        var ctrlCls = (this.state.tabView === 1) ? " student-analytics-ctr white-bg" : "";

        return (
            <div className="row v-span-viewport-below-top-bar">
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.goBackToProgramsList}/>
                <div className={"program-analytics-view " + ctrlCls}>
                    <div className={"program-level-heading text-center"}>
                        {S.getLocaleText("programsView.analyticsView.heading").format(this.state.programName)}
                    </div>
                    <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls="program-analytics-tabs"/>
                    {this.getTabContent()}
                </div>
            </div>);
    },

    onTabSelection: function (tabNumber, tabData) {
        this.setState({
            tabView: tabData
        });
    },

    goBackToProgramsList: function () {
        Skilltron.app.AppHelper.navigateToUrl(this.props.user.getStartPageForUser(this.props.userContext, false), false);
    },

    getTabContent: function () {
        var toReturn = "";
        switch (this.state.tabView) {
            case 1:
                toReturn = (<div className={" student-analytics-ctr "}>
                    <SkilltronUI.view.admin.FeedbackCourse programIds={[this.props.programId]}
                                                           userContext={this.props.userContext}
                                                           user={this.props.user}/>
                </div>);
                break;
            case 2:
                toReturn = <SkilltronUI.view.programs.ProgramFeedbackView userContext={this.props.userContext}
                                                                          user={this.props.user}
                                                                          programName={this.state.programName}
                                                                          programId={this.props.programId}/>;
                break;
            case 3:
                toReturn = (<div className={" student-analytics-ctr  "}>
                    <SkilltronUI.view.programs.BatchLevelFeedbackView userContext={this.props.userContext}
                                                                      user={this.props.user}
                                                                      programName={this.state.programName}
                                                                      programId={this.props.programId}/>
                </div>);
                break;
            case 4:
            toReturn=(<div className={"student-analytics-ctr"}>
            <SkilltronUI.view.programs.ProgressReportView
                userContext={this.props.userContext}
                user={this.props.user}
                programName={this.props.programName}
                programId={this.props.programId}
            />

            </div> )


        }
        return toReturn;
    }
});
