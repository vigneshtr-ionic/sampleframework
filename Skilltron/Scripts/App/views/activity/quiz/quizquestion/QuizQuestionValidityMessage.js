Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuestionValidityMessage = React.createClass({
    render: function () {
        if (!this.props.message) {
            return null;
        }

        return (
            <div className="question-validity-message">
                <AppIcon iconCls="icon-alert" />
                <span className="message-text">{this.props.message}</span>
            </div>
        );
    }
});
