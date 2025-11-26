Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizActivityBatchParticipantCountView = React.createClass({
    propTypes: {
        totalParticipant: React.PropTypes.number,
        completedParticipant: React.PropTypes.number
    },

    render: function () {
        return (
            <div className={"quiz-attendees-knob {0}".format(this.props.ctrCls)}>
                <div className="panel-title text-center">Overall Participation</div>
                <div className="quiz-attendees-knob-widget">
                    <SkilltronUI.view.admin.KnobWidget totalCount={this.props.totalParticipant}
                                                       activeCount={this.props.completedParticipant}
                                                       activeText={S.getLocaleText("quizView.quizAnalytics.attemptedText")}
                                                       id="quizAttendedCount"
                                                       radialColor="#0fb6ff"/>
                </div>
            </div>);
    }
});