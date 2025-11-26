Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.ScoreBreakupDisplay = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        summaryObject: React.PropTypes.any
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        var tableRowsData = [], summaryObject = this.props.summaryObject;
        var difficultyLevelLabels = [
            S.getLocaleText("quizView.difficultyLevels.easy"),
            S.getLocaleText("quizView.difficultyLevels.medium"),
            S.getLocaleText("quizView.difficultyLevels.difficult")
        ];

        difficultyLevelLabels.forEach(function (difficultyLevelLabel, i) {
            tableRowsData.push({
                difficultyLevel: difficultyLevelLabel,
                rightCount: "{0}/{1}".format(summaryObject.getDifficultyLevelRightCount(i),
                    summaryObject.getDifficultyLevelTotalCount(i)),
                wrongCount:"{0}/{1}".format(summaryObject.getDifficultyLevelWrongCount(i),
                    summaryObject.getDifficultyLevelTotalCount(i)),
                unanswered:"{0}/{1}".format(summaryObject.getDifficultyLevelUnAnsweredQuestions(i),
                    summaryObject.getDifficultyLevelTotalCount(i)),
                score: summaryObject.getDifficultyLevelScore(i)
            });
        });

        return (
            <div className={"score-breakup-display-region " + this.props.ctrCls}>
                <div className="heading-text text-uppercase text-center">{S.getLocaleText("quizView.learner.scorereport.scoreDisplay.heading")}</div>
                <SkilltronUI.util.GridWidget ctrCls="score-breakup-table" columns={this.getScoreBreakUpTableColumns()}
                    defaultEmptyValue="0" rowsData={tableRowsData} />
            </div>);
    },

    getScoreBreakUpTableColumns: function () {
        return [
            {
                key: "difficultyLevel",
                name: S.getLocaleText("quizView.learner.scorereport.scoreDisplay.difficultyLevelColumnHeading"),
                cls: "col-xs-3 break-long-text ",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "rightCount",
                name: S.getLocaleText("quizView.learner.scorereport.scoreDisplay.rightCountColumnHeading"),
                cls: "col-xs-2 text-center break-long-text ",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "wrongCount",
                name: S.getLocaleText("quizView.learner.scorereport.scoreDisplay.wrongCountColumnHeading"),
                cls: "col-xs-2 text-center break-long-text ",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "unanswered",
                name: S.getLocaleText("quizView.learner.scorereport.scoreDisplay.unansweredColumnHeading"),
                cls: "col-xs-2 text-center break-long-text ",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "score",
                name: S.getLocaleText("quizView.learner.scorereport.scoreDisplay.scoreColumnHeading"),
                cls: "col-xs-3 text-center break-long-text ",
                sortable: !Heuristix.support.isMobilePhone(),
                type: Skilltron.model.ColumnType.NUMBER
            }
        ];
    }
});
