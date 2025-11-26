Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentUserAnalyticsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object,
        assignmentId: React.PropTypes.number,
        currentUserAnalytics: React.PropTypes.array.isRequired,
        user: React.PropTypes.object.isRequired,
        onClose: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            assignmentData:{},
            assignmentId:0,
            onClose: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            currentTrainerData: this.props.currentUserAnalytics[0],
            currentQuestionIndex: 0,
            currentUserAnalytics: JSON.parse(JSON.stringify(this.props.currentUserAnalytics)),
            additionalTrainerDetails: this.getAdditionalTrainers(),
            currentTrainer : this.getAdditionalTrainers()[0]
        }
    },

    render: function () {
        var currentUserName = this.state.currentTrainerData.values[0].user_fullName;
        var gradedByUserName = this.state.currentTrainerData.values[0].graded_by;
        var overallScore = this.getTrainerUserScore();
        var currentQuestion = this.state.currentTrainerData.groupedValues[this.state.currentQuestionIndex];
        var currentQuestionDesc = currentQuestion.values[0].question;
        var currentQuestionAnswer = currentQuestion.values[0].answer;
        var cuurentQuestionUserScore = currentQuestion.values[0].question_user_score;
        var currentQuestionComment = currentQuestion.values[0].comment;
        var currentQuestionAttachmentCOunt = currentQuestion.values[0].attachment_count;
        var responseattachmentCount = currentQuestion.values[0].learner_response_attachment

        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"rubric-template-item"}>
                    <div className="item-text">{dropdownItem.userName}</div>
                </div>);
        };

        var displayRenderer = function (dropdownItem) {
            return (
                <div className={"rubric-template-item"}>
                    <div className="item-text display-text">{dropdownItem.userName}</div>
                </div>);
        };

        if(currentQuestion.values.length > 1 || currentQuestion.values[0].rubric_id) {

            return  <div className={"assignment-user-analytics-container"}>
                <div className={"close-btn"}>
                    <AppButton clickHandler={this.props.onClose}
                               buttonIconCls="icon-close-delete"
                               buttonCls="fullscreen-close-btn"/>
                </div>
                <div className={"assignment-user-analytics-header"}>
                    {this.state.additionalTrainerDetails.length === 0  ? <div className={"grade-for-msg"}>
                        {S.getLocaleText("assignmentView.analytics.ratingBy").format(currentUserName,gradedByUserName)}
                    </div> :
                        <div className={"grade-for-msg select-box"}>
                            <div className={"grade-for-msg"}> {S.getLocaleText("assignmentView.analytics.userRatingBy").format(currentUserName)}</div>
                    <SelectControl name="form-field-name" className={"grade-select"}
                                   ref={"dropdownbox"} value={this.state.currentTrainer} optionRenderer={optionRenderer}
                                   valueRenderer={displayRenderer} searchable={false}
                                   clearable={false} options={this.state.additionalTrainerDetails}
                                   onChange={this.selectCurrentTrainer}/> </div>}

                    <div className={"overall-score"}>
                        {S.getLocaleText("assignmentView.analytics.overallScore").format(overallScore)}
                    </div>
                </div>
                <div className={"assignment-user-analytics-content"}>
                    <div className={"assignment-question"}>
                        <div className={"question-no"}>
                            {S.getLocaleText("assignmentView.analytics.questionNo").format(this.state.currentQuestionIndex + 1)}
                        </div>
                        <div className={"user-question-score"}>
                            {S.getLocaleText("assignmentView.analytics.questionScore").format(cuurentQuestionUserScore)}
                        </div>
                    </div>
                    <div className={"question-details"}>
                        <div className={"user-question-detail-section"}>
                            <div className={"question-container"}>
                                <Scrollbars  ref={"question-scroll"}>
                                    {currentQuestionDesc}
                                </Scrollbars>
                                {currentQuestionAttachmentCOunt > 0 ? <div className={"attachment-count-ctr"}>
                                    <AppIcon ctrCls="attchment-icon" iconCls="icon-attachment-new" />
                                    <div className={"count"}>{currentQuestionAttachmentCOunt}</div>
                                    <div className={"hover-content"}>
                                        {S.getLocaleText("assignmentView.analytics.referConfigure")}
                                    </div>
                                </div> : "" }
                            </div>
                            <div className={"answer-container"}>
                                <div className={"answer-container-header"}>
                                    {S.getLocaleText("assignmentView.analytics.userAnswer").format(currentUserName)}
                                </div>
                                <div className={"answer-content"}>
                                    <Scrollbars  ref={"answer-scroll"}>
                                    {currentQuestionAnswer}
                                    </Scrollbars>
                                    {responseattachmentCount > 0 ? <div className={"attachment-count-ctr"}>
                                        <AppIcon ctrCls="attchment-icon" iconCls="icon-attachment-new" />
                                        <div className={"count"}>{responseattachmentCount}</div>
                                        <div className={"hover-content"}>
                                            {S.getLocaleText("assignmentView.analytics.referReviewSubmissions")}
                                        </div>
                                    </div> : "" }
                                </div>
                            </div>
                        </div>
                        <div className={"trainer-grading-ctr"}>
                            <div className={"trainer-comment"}>
                                <div className={"trainer-comment-header"}>
                                    {S.getLocaleText("assignmentView.analytics.trainerComment")}
                                </div>
                                <div className={"trainer-comment-content"}>
                                    <Scrollbars  ref={"comment-scroll"}>
                                     {currentQuestionComment}
                                    </Scrollbars>
                                </div>
                            </div>
                            <div className={"rubric-view"}>
                                {this.getRubricView()}
                            </div>
                        </div>
                    </div>
                </div>
                <div className={"button-ctr"}>
                    <AppButton buttonLabel="common.previousButton" buttonIconCls="icon-icon-previous" isResponsive={true}
                               clickHandler={this.gotoPreviousQuestion} disabled={this.state.currentQuestionIndex === 0}/>
                    <AppButton buttonLabel="common.nextButton" buttonIconCls="icon-next" isResponsive={true}
                               clickHandler={this.gotoNextQuestion} disabled={this.state.currentQuestionIndex === this.state.currentTrainerData.groupedValues.length - 1}/>
                </div>
            </div>
        }  else {
            return  <div className={"assignment-user-analytics-container"}>
                        <div className={"close-btn"}>
                            <AppButton clickHandler={this.props.onClose}
                                       buttonIconCls="icon-close-delete"
                                       buttonCls="fullscreen-close-btn"/>
                        </div>
                        <div className={"assignment-user-analytics-header"}>
                            {this.state.additionalTrainerDetails.length === 0  ? <div className={"grade-for-msg"}>
                                    {S.getLocaleText("assignmentView.analytics.ratingBy").format(currentUserName,gradedByUserName)}
                                </div> :
                                <div className={"grade-for-msg select-box"}>
                                    <div className={"grade-for-msg"}> {S.getLocaleText("assignmentView.analytics.userRatingBy").format(currentUserName)}</div>
                                    <SelectControl name="form-field-name" className={"grade-select"}
                                                   ref={"dropdownbox"} value={this.state.currentTrainer} optionRenderer={optionRenderer}
                                                   valueRenderer={displayRenderer} searchable={false}
                                                   clearable={false} options={this.state.additionalTrainerDetails}
                                                   onChange={this.selectCurrentTrainer}/> </div>}

                            <div className={"overall-score"}>
                                {S.getLocaleText("assignmentView.analytics.overallScore").format(overallScore)}
                            </div>
                        </div>
                        <div className={"assignment-user-analytics-content non-rubrics-view"}>
                            <div className={"question-content"}>
                                <div  className={"question-detail"}>
                                    {S.getLocaleText("assignmentView.analytics.questionNo").format(this.state.currentQuestionIndex + 1)}
                                </div>
                                <div className={"question-text"}>
                                        {currentQuestionDesc}
                                    {currentQuestionAttachmentCOunt > 0 ? <div className={"attachment-count-ctr"}>
                                        <AppIcon ctrCls="attchment-icon" iconCls="icon-attachment-new" />
                                        <div className={"count"}>{currentQuestionAttachmentCOunt}</div>
                                        <div className={"hover-content"}>
                                            {S.getLocaleText("assignmentView.analytics.referConfigure")}
                                        </div>
                                    </div> : "" }
                                </div>
                            </div>
                            <div  className={"learner-content"}>
                                <div className={"learner-answer"}>
                                    <div className={"learner-answer-header"}>
                                        {S.getLocaleText("assignmentView.analytics.userAnswer").format(currentUserName)}
                                    </div>
                                    <div className={"learner-answer-content"}>
                                        <Scrollbars  ref={"answer-scroll"}>
                                        {currentQuestionAnswer}
                                        </Scrollbars>
                                        {responseattachmentCount > 0 ? <div className={"attachment-count-ctr"}>
                                            <AppIcon ctrCls="attchment-icon" iconCls="icon-attachment-new" />
                                            <div className={"count"}>{responseattachmentCount}</div>
                                            <div className={"hover-content"}>
                                                {S.getLocaleText("assignmentView.analytics.referReviewSubmissions")}
                                            </div>
                                        </div> : "" }
                                    </div>
                                </div>
                                <div className={"trainer-grades"}>
                                    <div  className={"trainer-comment"}>
                                        <div className={"trainer-header"}>
                                            {S.getLocaleText("assignmentView.analytics.trainerComment")}
                                        </div>
                                        <div className={"traier-comment-content"}>
                                            <Scrollbars  ref={"comment-scroll"}>
                                                {currentQuestionComment}
                                            </Scrollbars>
                                        </div>
                                    </div>
                                    <div className={"user-score"}>
                                        <div className={"user-score-header"}>
                                            {S.getLocaleText("assignmentView.analytics.score")}
                                        </div>
                                        <div className={"user-score-content"}>
                                            <SkilltronUI.util.ScoreMeter key={currentQuestion.key+' '+this.state.currentTrainerData.values[0].graded_by_id}
                                                                         value={currentQuestion.values[0].question_user_score}
                                                                         showStartAndEnd={true}
                                                                         endText={currentQuestion.values[0].question_total_score}
                                                                         max={currentQuestion.values[0].question_total_score}/>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div className={"button-ctr"}>
                            <AppButton buttonLabel="common.previousButton" buttonIconCls="icon-icon-previous" isResponsive={true}
                                       clickHandler={this.gotoPreviousQuestion} disabled={this.state.currentQuestionIndex === 0}/>
                            <AppButton buttonLabel="common.nextButton" buttonIconCls="icon-next" isResponsive={true}
                                       clickHandler={this.gotoNextQuestion} disabled={this.state.currentQuestionIndex === this.state.currentTrainerData.groupedValues.length - 1}/>
                        </div>
                    </div>
        }

    },

    gotoNextQuestion: function () {
        var currentQuestionIndex = this.state.currentQuestionIndex;
        this.setState({
            currentQuestionIndex: currentQuestionIndex + 1
        })
    },

    gotoPreviousQuestion: function () {
        var currentQuestionIndex = this.state.currentQuestionIndex;
        this.setState({
            currentQuestionIndex: currentQuestionIndex - 1
        })
    },

    getRubricView: function () {
        var currentQuestion = this.state.currentTrainerData.groupedValues[this.state.currentQuestionIndex];
        if(currentQuestion.values.length > 1 || currentQuestion.values[0].rubric_id) {
            var rubricElements = currentQuestion.values.map(function (item) {
                return <div className={"rubric-item"}>
                    <div className={"rubric-def box-style"}>{item.rubric_element}</div>
                    <div className={"rubric-score box-style"}><SkilltronUI.util.ScoreMeter key={item.rubric_id+' '+this.state.currentTrainerData.values[0].graded_by_id}
                                                                                           value={item.rubric_user_score}
                                                                                           showStartAndEnd={true}
                                                                                           endText={item.rubric_target_score}
                                                                                           max={item.rubric_target_score}/>
                    </div>
                    <div className={"rubric-weightage box-style"}>{item.rubric_weightage}</div>
                </div>
            },this)
            return <Scrollbars  className={"rubric-element-scroll-bar"}>
                        <div className={"rubric-elements"}>
                            <div className={"rubric-header rubric-item"}>
                                <div className={"rubric-def "}>{S.getLocaleText("assignmentView.analytics.rubricDefinition")}</div>
                                <div className={"rubric-score "}>{S.getLocaleText("assignmentView.analytics.score")}</div>
                                <div className={"rubric-weightage "}>{S.getLocaleText("assignmentView.analytics.weightage")}</div>
                            </div>
                            {rubricElements}
                        </div>
            </Scrollbars>
        }
        return "";
    },

    getAdditionalTrainers: function () {
        var additionalTrainers = []
        if(this.props.currentUserAnalytics.length>1) {
            this.props.currentUserAnalytics.forEach(function (item) {
                additionalTrainers.push({
                    id : item.key,
                    userName : item.values[0].graded_by
                })
            });
        }
        return additionalTrainers;
    },

    selectCurrentTrainer: function (data) {
        var currentTrainerData = this.state.currentUserAnalytics.find(function (item) {
            return item.key === data.id
        })

        this.setState({
            currentTrainer: data,
            currentTrainerData: currentTrainerData
        })
    },

    getTrainerUserScore: function () {
        var score = 0;
        this.state.currentTrainerData.groupedValues.forEach(function (item) {
            score = score + Number(item.values[0].question_user_score)
        });
        return score.toFixed(2);
    }

});
