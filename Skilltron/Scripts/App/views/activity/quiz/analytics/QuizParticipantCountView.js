Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantCountView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],


    getInitialState: function () {
        return {
            totalParticipant: 0,
            completedParticipant: 0
        }
    },

    componentDidMount: function () {
        Skilltron.app.LiveSessionsHelper.bind("corpFlow:liveClassActivitySubmitted", this.fetchParticipantCountDetails);
        this.fetchParticipantCountDetails();
    },
    componentWillUnmount:function(){
        Skilltron.app.LiveSessionsHelper.unbind("corpFlow:liveClassActivitySubmitted", this.fetchParticipantCountDetails);
    },
    showData: function () {
        var totalParticipants = Skilltron.app.AppHelper.learnerInsideLiveClass() ? Skilltron.app.LiveSessionsHelper.getOnlineParticipants().length : this.state.totalParticipant;
        return (
            <div className={"quiz-attendees-knob {0}".format(this.props.ctrCls)}>
                <div className="panel-title text-center">{S.getLocaleText("quizView.participantView.overallParticipantsTitle")}</div>
                <div className="quiz-attendees-knob-widget">
                    <SkilltronUI.view.admin.KnobWidget totalCount={totalParticipants}
                                                       activeCount={this.state.completedParticipant}
                                                       activeText={S.getLocaleText("quizView.quizAnalytics.attemptedText")}
                                                       id="quizAttendedCount"
                                                       radialColor="#0fb6ff"/>
                </div>
            </div>);
    },

    showEmptyData: Utils.emptyFn,

    showFetchingMessage: function () {
        var message = S.getLocaleText("quizView.participantView.countView.fetchInProgress"),
            containerCls = " fetching-message quiz-attendees-knob {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    fetchParticipantCountDetails: function () {
        if(Skilltron.app.AppHelper.learnerInsideLiveClass() && !this.props.quizId){ // this is done for live class use case when the skillmaster navigated to the user-attributes detail screen and launching the quiz.
            return;
        }
        var me = this;
        var getParticipantCount = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizParticipantCountDetailsById/{0}".format(this.props.quizId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var countDetails = JSON.parse(data);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    totalParticipant: countDetails.totalParticipantCount,
                    completedParticipant: countDetails.completedParticipantCount
                },function () {
                    me.props.onChangeTotalParticipantCount(countDetails.totalParticipantCount)
                });
            }
        });
        getParticipantCount.submitRequest();
    }
});