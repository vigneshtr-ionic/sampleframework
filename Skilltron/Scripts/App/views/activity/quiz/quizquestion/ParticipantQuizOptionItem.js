Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.ParticipantQuizOptionItem = React.createClass({
    render: function () {
        var correctAnswerCls = "question-item-unit ", iconCls = "";
        if (this.props.correctMarker === true) {
            correctAnswerCls += " correct-icon";
            iconCls = "icon-correct-filled";
        } else if (this.props.correctMarker === false) {
            correctAnswerCls += " incorrect-icon";
            iconCls = "icon-filled-wrong";
        } else if (this.props.correctMarker === undefined) {
            correctAnswerCls += " invisible";
        }
        var questionOptionDisplay;
        if (String.isRichText(this.props.text)) {
            var renderableRichText = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(this.props.text);
            questionOptionDisplay =
                <div className="readonly-question-text" dangerouslySetInnerHTML={{__html: renderableRichText.sanitizeForXSS()}}/>;
        }else {
            questionOptionDisplay =
                <div className="readonly-question-text">{this.props.text}</div>
        }
        return (
            <div className="row item-row">
                <AppIcon ctrCls={correctAnswerCls} iconCls={iconCls} />
                <div className="question-item-unit serial-number text-center">{String.fromCharCode(64 + this.props.sno)}</div>
                <div className="question-item-unit option-item-text">
                    {questionOptionDisplay}
                </div>

            </div>);
    }
});
