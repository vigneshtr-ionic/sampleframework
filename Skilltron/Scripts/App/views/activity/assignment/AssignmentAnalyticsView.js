Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentAnalyticsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object.isRequired,
        assignmentId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        activityTitle: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            activityTitle: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: 1 // 1 - By Users & 2 - By Questions
        };
    },

    render: function () {
        var tabs = [
            {
                ctrCls: "text-uppercase",
                name: S.getLocaleText("assignmentView.analytics.byUsers"),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "text-uppercase",
                name: S.getLocaleText("assignmentView.analytics.byQuestion"),
                active: (this.state.viewState === 2),
                data: 2
            }
        ];

        var tabContent =  "";

        if(this.state.viewState === 1) {
            tabContent = <SkilltronUI.view.assignment.AssignmentAnalyticsByUserView user={this.props.user}
                                                                                    key={1}
                                                                                    activityTitle={this.props.activityTitle}
                                                                                    assignmentData={this.props.assignmentData}
                                                                                    assignmentId={this.props.assignmentId}/>
        } else if(this.state.viewState === 2) {
            tabContent = <SkilltronUI.view.assignment.AssignmentQuestionAnalytics user={this.props.user}
                                                                                    key={1}
                                                                                    assignmentData={this.props.assignmentData}
                                                                                    assignmentId={this.props.assignmentId}/>
        }

        return <div className="assignment-activity-container-v2 assignment-analytics-view-v2 full-height">
                    <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls={"new-tabs-container"}/>
                    <div className={"assignment-analytics-content"}>
                        {tabContent}
                    </div>
                </div>
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({viewState: viewState});
    },

});
