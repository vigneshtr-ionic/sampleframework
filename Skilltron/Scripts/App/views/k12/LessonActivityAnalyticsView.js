Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LessonActivityAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        analyticsData:React.PropTypes.object,
        batchName:React.PropTypes.string,
        activityTitle:React.PropTypes.string,
        activityId:React.PropTypes.number,
        activityType:React.PropTypes.number,
        goToBackState:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            analyticsData: {},
            activityTitle:"",
            goToBackState: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            quizAnalyticsSummary: {
                pariticpantUserScore: {}
            }
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.fetchingMessage"),
            containerCls = " fetching-message quiz-score-report {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    componentDidMount: function () {
        if (this.props.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
            var me = this;
            var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizAnalyticsById/{0}".format(this.props.activityId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var quizAnalyticData = JSON.parse(data);
                        var quizAnalyticsSummary = new Skilltron.model.quiz.QuizAnalyticsSummary(quizAnalyticData, me.props.analyticsData.allParticipant);
                    me.setState({
                        quizAnalyticsSummary: quizAnalyticsSummary,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
            });
            getQuizAnalyticsDetails.submitRequest();
        } else{
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },

    showEmptyData: Utils.emptyFn,

    showData:function () {
        var analyticsInfo = this.props.analyticsData,  dueDateDisplay= "";
        var dueDate = moment(analyticsInfo.dueDate).format("MM/DD/YYYY"),
            launchDate = moment(analyticsInfo.launchDate).format("MM/DD/YYYY");

        var completedUsers = analyticsInfo.allParticipant.filter(function (student) {
            return student.hasCompleted === true;
        });
        var inProgressUsers = analyticsInfo.allParticipant.filter(function (student) {
            return student.hasCompleted !== true && student.detailedAnalytics && student.detailedAnalytics.length > 0;
        });
        var nonRemainingUsers = completedUsers.concat(inProgressUsers);
        var remainingUsers = analyticsInfo.allParticipant.filter(function (user) {
            return !nonRemainingUsers.contains(user);
        });
        var completedDisplayText = "{0} of {1}".format(completedUsers.length, analyticsInfo.allParticipant.length);
        var inProgressDisplayText = "{0} of {1}".format(inProgressUsers.length, analyticsInfo.allParticipant.length);
        var notStartedDisplayText = "{0} of {1}".format(remainingUsers.length, analyticsInfo.allParticipant.length);
          if(analyticsInfo.dueDate){
              dueDateDisplay =  (<div className="topic-detail-item col-xs-4">
                  <div className="topic-detail-label">
                      {S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.dueDateTitle")}
                  </div>
                  <div className="topic-detail-value">
                      {dueDate}
                  </div>
              </div>)
          }

        var tabContent = "";
        var title = S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.title").format(this.props.activityTitle);
        if (this.props.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ){
            tabContent =  <SkilltronUI.view.quiz.QuizActivityBatchAnalyticsView ctrCls="col-xs-12" totalParticipant={analyticsInfo.allParticipant.length}  completedParticipant = {completedUsers.length}
                                                                                quizScoreSummaryObject={this.state.quizAnalyticsSummary}/>
        } else{
            var activityInfo =  (analyticsInfo.activityInfo)?JSON.parse(analyticsInfo.activityInfo):{};
            tabContent = <SkilltronUI.view.LessonActivityCompletionAnalyticsView completedUsers={completedUsers}
                                                                                 inProgressUsers={inProgressUsers}
                                                                                 activityId ={this.props.activityId}
                                                                                 activityVolume = {analyticsInfo.activityVolume}
                                                                                 remainingUsers={remainingUsers}
                                                                                 activityInfo={activityInfo}
                                                                                 activityType={this.props.activityType} />;
        }

        return (
            <div className="widget-grid-ctr lesson-activity-analytics">
                <div className="topic-view-header analytics-header">
                    <div>{title}</div>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls="analytics-close"
                               clickHandler={this.props.goToBackState}/>
                </div>
                <div className="topic-details">
                    <div className="topic-detail-row">
                        <div className="topic-detail-item col-xs-4">
                            <div className="topic-detail-label">
                                {S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.completedTitle")}
                            </div>
                            <div className="topic-detail-value">
                                {completedDisplayText}
                            </div>
                        </div>
                        <div className="topic-detail-item col-xs-4">
                            <div className="topic-detail-label">
                                {S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.inProgressTitle")}
                            </div>
                            <div className="topic-detail-value">
                                {inProgressDisplayText}
                            </div>
                        </div>
                        <div className="topic-detail-item col-xs-4" >
                            <div className="topic-detail-label">
                                {S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.notStartedTitle")}
                            </div>
                            <div className="topic-detail-value">
                                {notStartedDisplayText}
                            </div>
                        </div>
                    </div>
                    <div className="topic-detail-row">
                        <div className="topic-detail-item  col-xs-4">
                            <div className="topic-detail-label">
                                {S.getLocaleText("common.batch")}
                            </div>
                            <div className="topic-detail-value">
                                {this.props.batchName}
                            </div>
                        </div>
                        <div className="topic-detail-item col-xs-4">
                            <div className="topic-detail-label">
                                {S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.sharedTitle")}
                            </div>
                            <div className="topic-detail-value">
                                {launchDate}
                            </div>
                        </div>
                        {dueDateDisplay}
                    </div>
                </div>
                {tabContent}
            </div>
        );
    }

});
