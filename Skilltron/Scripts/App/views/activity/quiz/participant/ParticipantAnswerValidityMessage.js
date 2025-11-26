Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.ParticipantAnswerValidityMessage = React.createClass({

    propTypes: {
        message: React.PropTypes.string.isRequired,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        }
    },

    render: function () {
        if (!this.props.message) {
            return null;
        }

        return (
            <div className={"question-validity-message {0}".format(this.props.ctrCls)}>
                <span className="message-text">{this.props.message}</span>
            </div>
        );
    }
});