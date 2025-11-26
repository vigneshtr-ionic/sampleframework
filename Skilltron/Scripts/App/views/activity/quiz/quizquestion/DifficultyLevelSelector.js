Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.DifficultyLevelSelector = React.createClass({
    getInitialState: function () {
        return {
            level: this.props.level
        }
    },

    setLevel: function (selectedLevel) {
        if (this.props.readonly) {
            return;
        }
        if (this.state.level !== selectedLevel.value) {
            this.setState({
                level: selectedLevel.value
            });
            this.props.handleDifficulyLevelChange(selectedLevel.value);
        }
    },

    render: function () {
        return (
            <div className="difficulty-level-selector col-xs-12 col-sm-offset-2 col-sm-8 col-lg-offset-2 col-lg-7">
                <div
                    className="difficulty-level-heading">{S.getLocaleText("quizView.difficultyLevels.difficultyLevelHeading")}</div>
                <SkilltronUI.util.RadioGroup options={this.getDifficultyLevelOptions()}
                                             onChange={this.setLevel} ctrCls={"difficulty-level"}
                                             value={this.state.level}/>
            </div>);
    },

    getDifficultyLevelOptions: function () {
        var levels = Skilltron.model.quiz.QuizQuestion.DifficultyLevels;
        return [
            {
                value: levels.EASY,
                label: S.getLocaleText("quizView.difficultyLevels.easyCap")
            },
            {
                value: levels.MEDIUM,
                label: S.getLocaleText("quizView.difficultyLevels.mediumCap")
            },
            {
                value: levels.DIFFICULT,
                label: S.getLocaleText("quizView.difficultyLevels.difficultCap")
            }
        ];
    }
});
