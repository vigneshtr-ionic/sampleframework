Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyQuestionAnalyticsItem = React.createClass({

    propTypes: {
        questionItem: React.PropTypes.object,
        serial: React.PropTypes.number,
        chartType: React.PropTypes.string,
        differentiateColors: React.PropTypes.bool,
        isAggregatedResponseAvailable: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            chartType: "bar",
            differentiateColors: true,
            isAggregatedResponseAvailable: false
        }
    },

    getInitialState: function () {
        return {};
    },

    componentDidMount: function () {

    },

    render: function () {
        var toRender = "";
        switch (this.props.questionItem.type) {
            case Skilltron.model.SurveyQuestion.QuestionTypes.RATING:
                toRender = this.renderStartRatingAnalytics();
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE:
                toRender = this.renderMultipleOptionQuestionAnalytics();
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.YESNO:
                toRender = this.renderYesNoOptionQuestionAnalytics();
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.LONG_DESCRIPTIVE:
            case Skilltron.model.SurveyQuestion.QuestionTypes.SHORT_DESCRIPTIVE:
                toRender = this.renderDescriptiveQuestionAnswers();
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.GROUP:
                toRender = this.renderGroupedQuestionAnalytics();
        }
        return <div className="analytics">
            {toRender}
        </div>
    },

    renderGroupedQuestionAnalytics: function () {
        var toRender = "";
        var analyticsDisplay = [];
        if (this.props.questionItem.properties.fields) {
            this.props.questionItem.properties.fields.forEach(function (question, index) {
                analyticsDisplay.push(<div className="question-container group" key={question.id}>
                    <SkilltronUI.view.survey.SurveyQuestionAnalyticsItem serial={index + 1}
                                                                         differentiateColors={this.props.differentiateColors}
                                                                         chartType={this.props.chartType}
                                                                         isAggregatedResponseAvailable={this.props.isAggregatedResponseAvailable}
                                                                         questionItem={question}/></div>);
            }, this);
        }
        var title = this.props.questionItem.title.replace("Provide your valuable Feedback on", ""); // Need to remove for Mahindra IDAP
        return <div className="rating-analytics-container">
            <div className="question-text">
                {title}
            </div>
            <div className={"analytics-display"}>
                {analyticsDisplay}
            </div>
        </div>;
    },

    renderStartRatingAnalytics: function () {
        var totalRating = 0, individualRating = [], avgRating = 0;
        var grouped = this.includeMissingKeys();
        if (this.props.isAggregatedResponseAvailable) {
            avgRating = this.props.questionItem.properties.avgValue.toFixed(1);
        }
        else {
            this.props.questionItem.answers.forEach(function (answer) {
                totalRating += answer.number;
            }, this);
            avgRating = parseFloat(totalRating / (this.props.questionItem.properties.steps * this.props.questionItem.answers.length) * this.props.questionItem.properties.steps).toFixed(1);
        }
        return <div className="rating-analytics-container">
            <div className="question-serial">{this.props.serial}</div>
            <div className="question-text">
                {this.props.questionItem.title}
            </div>
            <div className="avg-rating">
                {S.getLocaleText("skillDetailedView.creation.avgSurveyRatingLabel").format(isNaN(avgRating) ? 0 : avgRating)}
                <SkilltronUI.util.RatingStars
                    totalStarCount={this.props.questionItem.properties.steps}
                    ratingStarCount={(avgRating).toString()}
                    appIconSize={40}
                    showRateCountText={false}
                />
            </div>
            <SkilltronUI.view.survey.SurveyAnalyticsChart groupedData={grouped}
                                                          isAggregatedResponseAvailable={this.props.isAggregatedResponseAvailable}
                                                          differentiateColors={this.props.differentiateColors}
                                                          chartType={this.props.chartType}
                                                          questionType={"rating"}/>
        </div>;
    },

    includeMissingKeys: function () {
        var grouped = [], oderedGroup = [];
        if (this.props.isAggregatedResponseAvailable) {
            oderedGroup = this.props.questionItem.answers;
            oderedGroup.forEach(function (answer) {
                answer.key = JSON.stringify(answer.label);
                answer.values = answer.aggregateValue;
                if (this.props.questionItem.type === Skilltron.model.SurveyQuestion.QuestionTypes.SHORT_DESCRIPTIVE) {
                    answer.values = JSON.parse(answer.allResponseTexts);
                }
            }, this);
        }
        else {
            if (this.props.questionItem.type === "rating") {
                var defaultRatingNumbers = this.props.questionItem.properties.steps;
                grouped = this.props.questionItem.answers.groupBy(function (answer) {
                    return answer.number;
                });
                for (var i = 1; i <= defaultRatingNumbers; i++) {
                    var choiceRating = grouped.find(function (answer) {
                        return i === JSON.parse(answer.key);
                    });
                    if (typeof choiceRating === "undefined") {
                        oderedGroup.push({
                            key: JSON.stringify(i),
                            values: []
                        });
                    }
                    else {
                        oderedGroup.push(choiceRating);
                    }
                }
            }
            else if (this.props.questionItem.type === Skilltron.model.SurveyQuestion.QuestionTypes.YESNO) {
                grouped = this.props.questionItem.answers.groupBy(function (answer) {
                    return answer.boolean;
                });
                var yesNoOptions = ["true", "false"];
                yesNoOptions.forEach(function (choice) {
                    var option = grouped.find(function (answer) {
                        return choice === answer.key;
                    });
                    if (typeof option === "undefined") {
                        oderedGroup.push({
                            key: choice,
                            values: []
                        });
                    }
                    else {
                        oderedGroup.push(option);
                    }
                }, this);
            }
            else {
                grouped = this.props.questionItem.answers.groupBy(function (answer) {
                    return answer.choice.label;
                });
                this.props.questionItem.properties.choices.forEach(function (choice, i) {
                    var choiceAnswers = grouped.find(function (answer) {
                        return choice.label === JSON.parse(answer.key);
                    });
                    if (typeof choiceAnswers === "undefined") {
                        oderedGroup.push({
                            key: JSON.stringify(choice.label),
                            values: []
                        });
                    }
                    else {
                        oderedGroup.push(choiceAnswers);
                    }
                }, this);
            }
        }
        return oderedGroup;
    },

    renderMultipleOptionQuestionAnalytics: function () {
        var type = "agree_multiple_choice";
        if (this.props.questionItem.properties.choices.length === 3 || (this.props.questionItem.properties.choices[0].label && this.props.questionItem.properties.choices[0].label.toLowerCase() === "excellent")) {
            type = "quality_multiple_choice";
        }
        else if (this.props.questionItem.properties.choices.length > 4) {
            type = "satisfied_multiple_choice";
        }
        var groupedData = this.includeMissingKeys();

        return <div className="rating-analytics-container">
            <div className="question-serial">{this.props.serial}</div>
            <div className="question-text">
                {this.props.questionItem.title}
            </div>
            <SkilltronUI.view.survey.SurveyAnalyticsChart groupedData={groupedData}
                                                          isAggregatedResponseAvailable={this.props.isAggregatedResponseAvailable}
                                                          chartType={this.props.chartType}
                                                          questionType={type}/>
        </div>;
    },

    renderYesNoOptionQuestionAnalytics: function () {
        var groupedData = this.includeMissingKeys();
        return <div className="rating-analytics-container">
            <div className="question-serial">{this.props.serial}</div>
            <div className="question-text">
                {this.props.questionItem.title}
            </div>
            <SkilltronUI.view.survey.SurveyAnalyticsChart groupedData={groupedData}
                                                          isAggregatedResponseAvailable={this.props.isAggregatedResponseAvailable}
                                                          chartType={this.props.chartType}
                                                          questionType={"yes_no"}/>
        </div>;
    },

    renderDescriptiveQuestionAnswers: function () {
        var answers = [];
        this.props.questionItem.answers.forEach(function (answer, index) {
            var descriptiveAnswer = this.props.isAggregatedResponseAvailable ? answer : answer.text;
            answers.push(<div className="answer-text" key={descriptiveAnswer + index}>
                <div className="answer-count">
                    {index + 1}
                </div>
                <div className="answer-content">
                    {descriptiveAnswer}
                </div>
            </div>);
        }, this);
        return <div className="descriptive-text-analytics">
            <div className="question-serial">{this.props.serial}</div>
            <div className="question-text">
                {this.props.questionItem.title}
            </div>
            <div className="answers">
                {answers}
            </div>
        </div>
    }
});
