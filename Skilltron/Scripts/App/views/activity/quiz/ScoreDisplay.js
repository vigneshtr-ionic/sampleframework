Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.ScoreDisplay = React.createClass({
    render: function () {
        return (
            <div className={"score-display-region " + (this.props.cls || "")}>
                <span className="score-display">{this.props.score}</span>
                <span>{"/{0}".format(this.props.totalScore)}</span>
            </div>);
    }
});