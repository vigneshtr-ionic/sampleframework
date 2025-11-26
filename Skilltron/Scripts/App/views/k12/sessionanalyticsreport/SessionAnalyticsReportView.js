Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.SessionAnalyticsReportView = React.createClass({
    propTypes:{
        user: React.PropTypes.object.isRequired,
        sessionParameters: React.PropTypes.object.isRequired,
        onClose: React.PropTypes.func.isRequired,
        userContext : React.PropTypes.number,
        isExternalProvider: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isExternalProvider: false
        }
    },

    getInitialState: function () {
        return {
            viewState: 1 // 1 - Attendance, 2- Feedback
        };
    },

    render: function () {
        var toRender;
        var batchName = this.props.sessionParameters.batchName;
        var liveClassName = this.props.sessionParameters.className;
        if (this.state.viewState === 1) {

              if(this.props.user.isK12Segment()){
                toRender = ( <SkilltronUI.view.AttendanceReport  planItemId={this.props.sessionParameters.planItemId}
                                                 batchId={this.props.sessionParameters.batchId}
                                                 user={this.props.user}/> );
              }else{
                toRender = (<SkilltronUI.view.AttendanceReport
                                moduleId={this.props.sessionParameters.moduleId}
                                isExternalProvider={this.props.isExternalProvider}
                                user={this.props.user}/>);
              }
        } else {
              if(this.props.user.isK12Segment()){
                toRender = (<SkilltronUI.view.FeedbackReport planItemId={this.props.sessionParameters.planItemId}
                                                 batchId={this.props.sessionParameters.batchId}
                                                 user={this.props.user}/>);
              }else{
                toRender = (<SkilltronUI.view.FeedbackReport moduleId={this.props.sessionParameters.moduleId}
                                                 user={this.props.user}/>);
              }
        }

        var tabs = [
            {
                name: S.getLocaleText("analyticsView.titles.attendance"),
                data: 1,
                iconCls : "icon-attendance",
                ctrCls : "Attendance",
                active: this.state.viewState === 1
            }
        ];
        if (Skilltron.model.User.isAdministrator(this.props.userContext) || (!this.props.user.isK12Segment() || this.props.user.canViewTeacherAnalytics())) {
            tabs.push({
                name: S.getLocaleText("analyticsView.titles.feedback"),
                data: 2,
                iconCls : "icon-feedback",
                ctrCls : "Feedback",
                active: this.state.viewState === 2
            });
        }
        var analyticsTitle = this.props.user.isK12Segment() ?
            S.getLocaleText("analyticsView.sessionAnalytics.title").format(liveClassName, batchName) :
            S.getLocaleText("skillDetailedView.listing.liveModuleOperations.analyticsViewHeading")
                .format(this.props.sessionParameters.name);

        return (
            <div className="student-analytics-ctr text-center">
                <div className="batch-analytics-title-ctr batch-analytics-heading-ctr">
                    <AppIcon iconCls="icon-analytics"/>
                    <div className="session-analytics-title">{analyticsTitle}</div>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls="batch-analytics-close-icon" clickHandler={this.props.onClose}/>
                </div>
                <TabbedComponent ctrCls="analytics-change-ctr center-tab-switch" tabs={tabs} onTabSelection={this.changeViewState}/>
                {toRender}
            </div>
        );
    },

    changeToAttendance: function () {
        this.setState({viewState: 1});
    },

    changeToFeedback: function () {
        this.setState({viewState: 2});
    },

    changeViewState: function (viewState) {
        if (viewState === 2) {
            this.changeToFeedback();
        } else {
            this.changeToAttendance();
        }
    }

});
