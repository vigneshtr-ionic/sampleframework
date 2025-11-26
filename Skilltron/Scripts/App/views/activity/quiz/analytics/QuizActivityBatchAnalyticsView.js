Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizActivityBatchAnalyticsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        quizScoreSummaryObject: React.PropTypes.any,
        totalParticipant: React.PropTypes.number,
        completedParticipant: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls:""
        };
    },

    getInitialState:function () {
         return {
             viewState: 1// 1. graph view 2. detailed view.
         };
    },

    render: function () {
        var ctrCls = this.props.ctrCls || "v-span-viewport-below-top-bar";
        var scoreDetailDisplay  = [];
        if(this.state.viewState === 1){
            scoreDetailDisplay.push( <SkilltronUI.view.quiz.QuizActivityBatchParticipantCountView key="score-display-0" ctrCls="col-xs-12 col-sm-3"
                                                                                                   totalParticipant={this.props.totalParticipant} completedParticipant={this.props.completedParticipant}/>)
            scoreDetailDisplay.push(<SkilltronUI.view.quiz.QuizActivityBatchScoreDistributionView key="score-display-1" ctrCls="col-xs-12 col-sm-9"
                                                                                                   quizScoreSummaryObject={this.props.quizScoreSummaryObject}/>);
            scoreDetailDisplay.push( <div key="score-display-2" className="analytics-more-button-container text-center">
                <AppButton buttonLabel={"common.showMore"} buttonCls="analytics-more-button"
                           clickHandler={this.showDetails}/>
            </div>);
        }
        else{
            scoreDetailDisplay.push(<SkilltronUI.view.quiz.QuizActivityBatchScoreGridView key="score-display-0" onClose={this.hideDetails}  ctrCls="col-xs-12 col-sm-12"
                                                                                                   quizScoreSummaryObject={this.props.quizScoreSummaryObject}/>);
        }

        return (
            <div className={"row quiz-analytics include-embed-buttons " + ctrCls}>
                <div className="lesson-activity-tab-content">
                    {scoreDetailDisplay}

                </div>
            </div>);
    },
    showDetails:function () {
        this.setState({
            viewState:2
        });
    },
    hideDetails:function () {
        this.setState({
            viewState:1
        });
    }

});