Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizQuestionListing = React.createClass({
    mixins: [SortableMixin],

    sortableOptions: {
        handle: ".move-icon",
        disabled: true,
        model: "questions",
        ghostClass: 'reorder-ghost', // TODO: Not correctly done as of now
        ref: "question-listing",
        forceFallback: Heuristix.BrowserDetect.isFirefox()
        // group:{name:"quiz-question"}
    },

    propTypes: {
        onQuestionAdded: React.PropTypes.func,
        questionStartIndex: React.PropTypes.number,
        currentQuestionNumber: React.PropTypes.number,
        isCurrentSectionActive: React.PropTypes.bool,
    },


    // Sortable onEnd handler
    handleEnd: function (e) {
        var initialPosition = e.oldIndex + this.props.questionStartIndex + 1,
            newPosition = e.newIndex + this.props.questionStartIndex + 1;

        console.log("Scroll ended: " + initialPosition + " to " + newPosition);
        if (initialPosition === newPosition) {
            return;
        } else if (initialPosition < newPosition) {
            this.props.onQuestionMoveDown(initialPosition, newPosition);
        } else {
            this.props.onQuestionMoveUp(initialPosition, newPosition);
        }
    },

    handleAdd: function (e) {
        var droppedQuestionId = e.item.getAttribute("data-question-id");
        console.log("handle add ",droppedQuestionId);

        // droppedQuestion.sectionName = this.props.
        this.props.onQuestionAdded(droppedQuestionId);
    },

    handleUpdate:function (e) {
        console.log("handleUpdate");
    },

    componentWillReceiveProps: function (nextProps) {
        if(this.props.viewMode !== 2 && nextProps.viewMode === 2){
            this._sortableInstance.option("disabled", false); // Enable sortable
        }else if(this.props.viewMode !== 1 && nextProps.viewMode === 1){
            this._sortableInstance.option("disabled", true); // Enable sortable
        }
    },

    selectQuestion: function (e) {
        var questionNumber = e.currentTarget.getAttribute("data-question-number");
        this.props.onQuestionSelection(parseInt(questionNumber));
    },

    // enterEditMode: function () {
    //     this._sortableInstance.option("disabled", false); // Enable sortable
    //     this.setState({
    //         viewMode: 2
    //     });
    // },

    // enterDeletionMode:function () {
    //     this.setState({
    //         viewMode: 3
    //     });
    // },

    // exitDeletionMode: function () {
    //     this.setState({
    //         viewMode: 1
    //     });
    // },

    // exitEditMode: function () {
    //     this._sortableInstance.option("disabled", true); // Enable sortable
    //     this.setState({
    //         viewMode: 1
    //     });
    // },

    // toggleQuizSettingsDisplay: function () {
    //     this.setState({
    //         displaySettings: !this.state.displaySettings
    //     });
    // },

    deleteQuestion: function (e, questionNumber) {
        e.stopPropagation();
        this.props.onDeleteQuestion(questionNumber);
    },

    render: function () {
        var questionsHtml = [];
        this.props.questions.forEach(function (question, i) {
            var isValid = question.isValid(true),
                isCurrentQuestion = this.props.isCurrentSectionActive && this.props.currentQuestionNumber === (i + 1),
                inEditMode = this.props.viewMode === 2;

            var itemTextExtraCls = "squeeze ";
            if (inEditMode) {
                itemTextExtraCls = "squeeze-most";
            } else if (!isValid) {
                itemTextExtraCls = "squeeze-more";
            }

            var questionTextDisplay;
            if (String.isRichText(question.getQuestionText())) {
                var renderableRichText = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(question.getQuestionText());
                questionTextDisplay = <span className={"item-text " + itemTextExtraCls}
                                            dangerouslySetInnerHTML={{__html: renderableRichText.sanitizeForXSS()}} />;
            } else {
                questionTextDisplay = (
                    <span className={"item-text " + itemTextExtraCls}>
                        {question.getQuestionText() || S.getLocaleText("quizView.questionView.questionListing.questionText").format(i + 1)}
                    </span>);
            }
            questionsHtml.push(
                <li className={"question-item clearfix " + (isCurrentQuestion ? "current-question" : "")} key={i + 1}
                    onClick={this.selectQuestion} data-question-number={i + 1} data-question-id={question.questionId}>
                    <span className="item-serial-number">{i + 1}.</span>
                    {questionTextDisplay}
                    {this.props.viewMode !== 1 ?
                        <span className="edit-buttons-ctr">
                            {(this.props.viewMode === 2) && <AppButton buttonCls="move-icon" buttonIconCls="icon-drag"/>}
                            {(this.props.viewMode === 3) && <AppButton buttonCls="secondary-button deletion-icon" buttonIconCls="icon-trash"
                                       clickHandler={this.deleteQuestion} buttonData={this.props.questionStartIndex + i + 1}/>}
                        </span>
                        :
                        <AppIcon ctrCls={isValid ? "hide" : "validity-indicator"} iconCls="icon-alert"/>
                    }
                    <AppIcon ctrCls={!isCurrentQuestion ? "hide" : ""} iconCls="icon-join"/>
                </li>);
        }, this);

        var newQuestionButton = this.props.editable ? (
            <div className="button-container text-center hide">
                <AppButton buttonLabel="quizView.questionView.questionListing.multipleChoiceQButtonLabel" buttonCls="action" buttonIconCls="icon-add"
                           disabled={this.props.viewMode === 2} clickHandler={this.props.onAddNewQuestion}/>
            </div>)
            : "";

        var listingStyle = "question-items-list";
        if (this.props.editable) {
            listingStyle += " editable";
        }
        // if (this.state.displaySettings) {
        //     listingStyle += " settings-displayed";
        // }

        return (
            <div className={(this.props.ctrCls || "") + " quiz-questions-listing-ctr"}>
                <div className="list-heading">
                    {/*<span className="list-heading-text">{S.getLocaleText("quizView.questionView.questionListing.quizQuestionHeading")}</span>*/}
                    {/*this.checkAndRenderSettingsHandle()*/}

                    {/* removing timebeing to add section
                    {this.checkAndRenderEditHandle()}
                    {this.checkAndRenderEditCompleteHandle()}
                    {this.checkAndRenderAddHandle()}
                    */}
                </div>
                {/* !this.state.displaySettings ? "" :
                    <SkilltronUI.view.quiz.QuizSettingsDisplay quizSettings={this.props.quizSettings}
                                                               totalQuestionCount={this.props.questions.length}
                                                               readonly={!this.props.editable}
                                                               onQuizSettingsChange={this.props.onQuizSettingsChange}/> */}
                <ul className={listingStyle} ref="question-listing">
                    {questionsHtml}
                </ul>
                {newQuestionButton}
            </div>);
    },

    // checkAndRenderSettingsHandle: function () {
    //     return <AppButton buttonIconCls="icon-settings" clickHandler={this.toggleQuizSettingsDisplay}/>;
    // },

    checkAndRenderAddHandle: function () {
        return this.props.editable ?
            <AppButton buttonCls="action" buttonIconCls="icon-add"
                       disabled={this.props.viewMode === 2} clickHandler={this.props.onAddNewQuestion}/> : "";
    },

    // checkAndRenderEditHandle: function () {
    //     return this.props.editable && this.props.viewMode === 1 ?
    //         <AppButton buttonIconCls="icon-edit" clickHandler={this.enterEditMode}/> : "";
    // },

    // checkAndRenderEditCompleteHandle: function () {
    //     return this.props.editable && this.props.viewMode === 2 ?
    //         <AppButton buttonIconCls="icon-correct" clickHandler={this.exitEditMode}/> : "";
    // }
});
