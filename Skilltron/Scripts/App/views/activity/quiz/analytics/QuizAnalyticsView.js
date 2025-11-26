Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizAnalyticsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onBack: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        quizQuestions: React.PropTypes.array,
        quizSettings: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onBack: Utils.emptyFn,
            quizQuestions:[]
        };
    },
    getInitialState: function () {
        return {
            viewState: 1, // 1- Summary , 2 -By Users, 3 - By User Attributes 4 - By Questions
            totalParticipantCount:0
        };
    },
    render: function () {
        var ctrCls = this.props.ctrCls || "v-span-viewport-below-top-bar";
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                ctrCls = ctrCls + " include-embed-buttons";
                toRender = (<div className="quiz-widget-container">
                    <div className="analytics-graphs-ctr">
                      <SkilltronUI.view.quiz.QuizParticipantCountView ctrCls="col-xs-12 col-sm-3 col-md-2"
                                                                      quizId={this.props.quizId}
                                                                      onChangeTotalParticipantCount={this.onChangeTotalParticipantCount}/>
                      <SkilltronUI.view.quiz.QuizScoreDistributionView user={this.props.user}
                                                                       ctrCls="col-xs-12 col-sm-9 col-md-10"
                                                                       onMoreClick={this.showUsersTab}
                                                                       quizId={this.props.quizId}
                                                                       totalParticipantCount={this.state.totalParticipantCount}/>
                    </div>
                    <SkilltronUI.view.quiz.QuizSectionWiseAccuracy quizId={this.props.quizId}/>
                </div>);
                break;
            case 2:
                toRender = <SkilltronUI.view.quiz.CorpQuizAnalyticsByUserView user={this.props.user}
                                                                          quizSettings={this.props.quizSettings}
                                                                          quizQuestions={this.props.quizQuestions}
                                                                          onBack = {this.props.onBack}
                                                                          ctrCls="col-xs-12"
                                                                          quizId={this.props.quizId}/>
                break;
            case 3:
                toRender = <SkilltronUI.view.quiz.QuizByUserAttributesView user={this.props.user}
                                                                           ctrCls="col-xs-12"
                                                                           quizSettings={this.props.quizSettings}
                                                                           onBack = {this.props.onBack}
                                                                           quizQuestions={this.props.quizQuestions}
                                                                           quizId={this.props.quizId}/>
                break;
            case 4:
                ctrCls = ctrCls + " include-embed-buttons";
                toRender = <SkilltronUI.view.quiz.QuizAnalyticsByQuestions user={this.props.user}
                                                                           ctrCls="col-xs-12"
                                                                           quizId={this.props.quizId}/>
                break;
        }
        return (
            <div className={"col-xs-12 col-md-12 full-height no-padding"}>
                {this.renderTabs()}
                <div className={"row quiz-analytics " + ctrCls}>
                    {toRender}
                </div>
            </div>);
    },
    renderTabs: function () {
        var tabs = [
            {
                ctrCls: "",
                name: S.getLocaleText("quizView.quizAnalytics.tabs.summary"),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "review-submissions-tab",
                name: S.getLocaleText("quizView.quizAnalytics.tabs.byUsers"),
                active: (this.state.viewState === 2),
                data: 2
            },
            {
                ctrCls: "review-submissions-tab",
                name: S.getLocaleText("quizView.quizAnalytics.tabs.byUserAttributes"),
                active: (this.state.viewState === 3),
                data: 3
            },
            {
                ctrCls: "review-submissions-tab",
                name: S.getLocaleText("quizView.quizAnalytics.tabs.byQuestions"),
                active: (this.state.viewState === 4),
                data: 4
            }
        ];
        return (
            <TabbedComponent
                ctrCls="landing-page-tab-switcher new-tabs-container quiz-tabs"
                tabs={tabs} onTabSelection={this.changeTab}/>)
    },
    showUsersTab: function () {
        this.setState({
            viewState: 2
        })
    },
    changeTab: function (tabIndex, viewMode) {
        this.setState({
            viewState: viewMode
        });
    },
    onChangeTotalParticipantCount: function (totalParticipantCount) {
        this.setState({
            totalParticipantCount:totalParticipantCount
        })
    }

});
