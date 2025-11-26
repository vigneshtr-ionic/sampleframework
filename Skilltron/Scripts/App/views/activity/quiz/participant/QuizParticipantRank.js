Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizParticipantRank = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        participantRank: React.PropTypes.number.isRequired,
        totalParticipants: React.PropTypes.number.isRequired
    },
    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },
    render:function () {
        return(<div className={"text-center rank-ctr " + this.props.ctrCls}>
            <div className="rank-info">
                <div className="rank-info-peel-shadow"></div>
                <div className="rank-info-peel"></div>

                <div className="rank-wrapper text-center">
                    <div className="rank">{this.props.participantRank}</div>
                    <div className="divider"></div>
                    <div className="participants text-center">{this.props.totalParticipants}</div>
                </div>

            </div>
        </div>);
    }
});