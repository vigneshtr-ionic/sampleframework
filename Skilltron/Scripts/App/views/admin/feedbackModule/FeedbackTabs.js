Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.FeedbackTabs = React.createClass({
    propTypes:{
      userContext: React.PropTypes.number,
      user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 1 // 1 - day-wise-summary, 2 - Course, 3 - Teacher
        };
    },

    render: function () {
        var toRender;
        if (this.state.viewState === 1) {
            toRender = <SkilltronUI.view.admin.FeedbackSummary userContext={this.props.userContext} user={this.props.user}/>;
        } else if (this.state.viewState === 2){
            toRender = <SkilltronUI.view.admin.FeedbackCourse userContext={this.props.userContext} user={this.props.user}/>;
        } else if (this.state.viewState === 3){
            toRender = <SkilltronUI.view.admin.FeedbackTeacher userContext={this.props.userContext} user={this.props.user}/>;
        }

        if(this.props.user.isK12Segment()){
          var skillHead = S.getLocaleText("analyticsView.courseAnalytics.tabHeading");
          var skillmasterhead = S.getLocaleText("analyticsView.teacherAnalytics.tabHeading");
        }else{
          var skillHead = S.getLocaleText("analyticsView.courseAnalytics.tabCorpHeading");
          var skillmasterhead = S.getLocaleText("analyticsView.teacherAnalytics.tabCorpHeading");
        }



        var tabs = [
          {
              name: S.getLocaleText("analyticsView.summary.tabHeading"),
              data: 1,
              iconCls : "icon-analytics",
              ctrCls : "Feedback",
              active: this.state.viewState === 1
          },
          {
              name: skillHead,
              data: 2,
              iconCls : "icon-modules",
              ctrCls : "Feedback",
              active: this.state.viewState === 2
          },
          {
              name: skillmasterhead,
              data: 3,
              iconCls : "icon-skill-master",
              ctrCls : "Feedback",
              active: this.state.viewState === 3
          }
        ];

        return (
            <div className="student-analytics-ctr white-bg">
                <TabbedComponent ctrCls="analytics-change-ctr center-tab-switch" tabs={tabs}
                                 onTabSelection={this.changeViewState}/>
                {toRender}
            </div>
        );
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
        });
    }

});
