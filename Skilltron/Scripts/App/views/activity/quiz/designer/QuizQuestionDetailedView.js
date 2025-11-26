Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizQuestionDetailedView = React.createClass({

    propTypes: {
        currentQuestionNumber: React.PropTypes.number,
        questions: React.PropTypes.array,
        questionToRender: React.PropTypes.object,
        isLearner: React.PropTypes.bool,
        onDelete: React.PropTypes.func,
        firstSectionName: React.PropTypes.string,
        lastSectionName: React.PropTypes.string,
        moduleStatus: React.PropTypes.number,
        inValidateQuiz: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onDelete: Utils.emptyFn,
            moduleStatus: null,
            inValidateQuiz:Utils.emptyFn
        }
    },

    getInitialState: function () {
        var questionToRender = this.props.questionToRender,
            optionCount = questionToRender.getOptionCount();
        this.editorConfig = {
            height: "auto",
            zIndex: 10,
            toolbarSticky: false,
            toolbarBottom: true,
            quickInsertTags: [],
            toolbarButtons: ['paragraphFormat', '|', 'formatOL', 'formatUL', 'bold', 'italic', 'underline', 'insertImage'],
            charCounterCount: false,
            imageEditButtons: ['imageRemove'],
            imageInsertButtons: ['imageUpload'],
            imageDefaultDisplay: 'inline',
            imageMaxWidth: "100%",
            imageDefaultWidth: "auto",
            events: {
                'froalaEditor.initialized': function (e, editor) {
                    editor.toolbar.hide();
                },
                'froalaEditor.focus': function (e, editor) {
                    editor.toolbar.show();
                },
                'froalaEditor.blur': function (e, editor) {
                    editor.toolbar.hide();
                },
                'froalaEditor.image.error': function (e, editor) {
                    var popup = editor.popups.get('image.insert');
                    var layer = popup.find('.fr-image-progress-bar-layer');
                    layer.find('h3').text(S.getLocaleText("quizView.participantView.unSupportedImageMsg")); // message changed from "Something went wrong"
                }
            },
            paragraphFormatSelection: true,
            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
            imageUploadMethod: "POST",
            imageMaxSize: 5 * 1024 * 1024,
            imageUploadURL: "",
            imageUploadParam: 'postedFile',
            requestHeaders: {
                "Access-Token": ""
            }
        };
        return {
            allowOptionAddition: optionCount < 6,
            allowOptionRemoval: optionCount > 2
        };
    },

    componentWillUnmount: function () {
        this.setQuizQuestionExplanation();
    },

    render: function () {
        // Developer Note: the keys assigned to the components below are Critical for state management

        var questionToRender = this.props.questionToRender;
        var optionsHtml = [], uniqueKey;
        var toNotAllowSave = this.props.questions.find(function(question) {
            return !question.isQuestionValid
        });
        for (var o = 1; o <= questionToRender.getOptionCount(); o++) {
            uniqueKey = "{0}-{1}".format(this.props.currentQuestionNumber, questionToRender.getOptionId(o));
            optionsHtml.push(
                <SkilltronUI.view.quiz.OptionItem sno={o}
                                                  key={uniqueKey}
                                                  tabIndex={o + 1}
                                                  isImageAddable={this.props.editable}
                                                  isCheckBoxChangeRequired={false}
                                                  checkboxVisible={this.props.editable || questionToRender.isOptionPartOfCorrectAnswer(o)}
                                                  canCheck={this.props.editable}
                                                  checked={questionToRender.isOptionPartOfCorrectAnswer(o)}
                                                  canModify={!this.props.isLearner}
                                                  text={questionToRender.getOptionText(o)}
                                                  focused={Heuristix.support.os.desktop && questionToRender.isOptionNew(o)}
                                                  allowOptionRemoval={questionToRender.getOptionCount() > 2 && this.props.editable}
                                                  handleOptionRemoval={this.removeOptionFromQuestion}
                                                  handleTextChange={this.updateOptionText}
                                                  inValidateQuiz={this.props.inValidateQuiz}
                                                  handleOptionChecked={this.setOptionAsCorrectAnswer}/>);
        }

        uniqueKey = "{0}-{1}".format(this.props.currentQuestionNumber, questionToRender.getQuestionId());

        var sectionListing = this.props.questions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });

        var currentSection = sectionListing.find(function (sectionItem) {
            return (sectionItem.key.replace(/['"]+/g, '') === this.props.currentSectionName);
        }, this);

        var currentSectionTotalQuestion = 0;
        if (currentSection) {
            currentSectionTotalQuestion = currentSection.values.length;
        }

        var cannotGotoPrevious = (this.props.firstSectionName === this.props.currentSectionName) && (this.props.currentQuestionNumber === 1);
        var cannotGotoNext = (this.props.lastSectionName === this.props.currentSectionName) && (this.props.currentQuestionNumber === currentSectionTotalQuestion);

        return (
            <div className={(this.props.ctrCls || "") + " question-detail-ctr"}>
                <div className="question-detail-inner-ctr">
                    <SkilltronUI.view.quiz.QuestionValidityMessage message={questionToRender.validate().join(" ")}/>
                    <div className="question-detail-wrapper">
                        <AppButton buttonIconCls="icon-next-resp"
                                   isNewIcon={true}
                                   buttonCls={"nav-button prev-button"}
                                   clickHandler={this.props.gotoPreviousQuestion} disabled={cannotGotoPrevious}/>
                        <div
                            className="col-xs-12 col-sm-offset-2 col-sm-8 col-lg-offset-2 col-lg-7 question-detail clearfix">
                            <SkilltronUI.view.quiz.QuestionItem sno={this.props.currentQuestionNumber}
                                                                key={uniqueKey}
                                                                tabIndex={1}
                                                                isImageAddable={this.props.editable}
                                                                readonly={false}
                                                                text={questionToRender.getQuestionText()}
                                                                handleTextChange={this.updateQuestionText}/>
                            {optionsHtml}
                            <div className={"row text-center" + (!this.props.editable ? " hide" : "")}>
                                <AppButton buttonLabel="quizView.participantView.addChoiceButtonLabel"
                                           clickHandler={this.addNextOption}
                                           buttonIconCls="icon-add"
                                           disabled={questionToRender.getOptionCount() >= 6}/>
                            </div>
                        </div>
                        <AppButton buttonIconCls="icon-next-resp"
                                   buttonCls={"nav-button next-button"}
                                   isNewIcon={true}
                                   clickHandler={this.props.gotoNextQuestion} disabled={cannotGotoNext}/>
                    </div>
                    <SkilltronUI.view.quiz.DifficultyLevelSelector level={questionToRender.getDifficultyLevel()}
                                                                   key={"{0}-dl".format(uniqueKey)}
                                                                   readonly={!this.props.editable}
                                                                   handleDifficulyLevelChange={this.updateDifficultyLevel}/>
                    {this.renderQuestionExplaination()}
                </div>
                <SkilltronUI.view.quiz.QuizQuestionActionButtons readonly={!this.props.editable}
                                                                 showDeleteBtn={this.props.user.isMultiContentLanguageEnabled() && this.showDeleteBtn()}
                                                                 onDelete={this.deleteQuiz}
                                                                 isNavigationButtonRequired={false}
                                                                 gotoPreviousQuestion={this.props.gotoPreviousQuestion}
                                                                 gotoNextQuestion={this.props.gotoNextQuestion}
                                                                 onSave={this.onSave}
                                                                 onDone={this.props.onDone}
                                                                 toDisableSave={!!toNotAllowSave}
                                                                 currentQuestionNumber={this.props.currentQuestionNumber}
                                                                 totalCount={currentSectionTotalQuestion}
                />
            </div>);
    },
    showDeleteBtn: function ()
    {
       return (this.props.moduleStatus===Skilltron.model.skill.SkillModule.States.DRAFT || this.props.moduleStatus===Skilltron.model.skill.SkillModule.States.REOPENED)
    },
    deleteQuiz: function () {
        this.props.onDelete();
    },

    onSave: function () {
        this.setQuizQuestionExplanation();
        this.props.onSave();
    },

    // Data Change handlers
    updateDifficultyLevel: function (newLevel) {
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'setDifficultyLevel', [newLevel]);
    },

    updateQuestionText: function (newText) {
        if(newText?.length == 0){
            this.props.inValidateQuiz();
        }
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'setQuestionText', [newText]);
    },

    updateOptionText: function (optionNumber, newText) {
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'setOptionText', [optionNumber, newText]);
    },

    setOptionAsCorrectAnswer: function (optionNumber) {
        var correctAnswerList = this.props.questionToRender.getCorrectAnswers();
        if (this.props.user.isQuizMultiSelectEnabled()) {
            var index = correctAnswerList.indexOf(optionNumber);
            if (index === -1) {
                if (correctAnswerList.indexOf(0) !== -1) {
                    correctAnswerList[correctAnswerList.indexOf(0)] = optionNumber;
                } else {
                    correctAnswerList.push(optionNumber);
                }
            } else {
                correctAnswerList.splice(index, 1);
            }
        } else {
            correctAnswerList[0] = optionNumber;
        }
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'setCorrectAnswers', [correctAnswerList]);
    },

    addNextOption: function () {
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'addOption', [""]);
        this.checkAndEnableOptionButtons();
    },

    removeOptionFromQuestion: function (optionNumber) {
        this.props.onQuestionUpdate(this.props.currentQuestionNumber, 'removeOption', [optionNumber]);
        this.checkAndEnableOptionButtons();
    },

    checkAndEnableOptionButtons: function () {
        var checkAndInvertStateVariable = function (stateVariable, valueToCheck) {
            if (this.state[stateVariable] === valueToCheck) {
                var newState = {};
                newState[stateVariable] = !valueToCheck;
                this.setState(newState);
            }
        };

        // Check option count to determine if user can be allowed to add more options or not
        var questionToRender = this.props.questions[this.props.currentQuestionNumber - 1],
            optionCount = questionToRender.getOptionCount();

        if (optionCount === 2) {
            checkAndInvertStateVariable.call(this, "allowOptionRemoval", true);
        } else if (optionCount > 2 && optionCount < 6) {
            checkAndInvertStateVariable.call(this, "allowOptionAddition", false);
            checkAndInvertStateVariable.call(this, "allowOptionRemoval", false);
        } else if (optionCount === 6) {
            checkAndInvertStateVariable.call(this, "allowOptionAddition", true);
        }
    },

    renderQuestionExplaination: function () {
        var questionToRender = this.props.questionToRender;
        var textToRender = questionToRender.getQuestionExplanation(questionToRender.getQuestionExplanationObject());
        this.editorConfig.placeholderText = S.getLocaleText("quizView.participantView.explanationPlaceHolder");
        this.editorConfig.imageUploadURL = Skilltron.app.AppHelper.getServerUrl("api/documentParser/uploadFroalaFile");
        this.editorConfig.requestHeaders["Access-Token"] = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
        this.editorConfig.toolbarButtons = this.props.editable ? ['paragraphFormat', '|', 'formatOL', 'formatUL', 'bold', 'italic', 'underline', 'insertImage']
            : ['paragraphFormat', '|', 'formatOL', 'formatUL', 'bold', 'italic', 'underline'];
        this.editorConfig.imageEditButtons = this.props.editable ? ['imageRemove'] : [];
        this.editorConfig.imageInsertButtons = this.props.editable ? ['imageUpload'] : [];
        this.editorConfig.paragraphFormatDefaultSelection = S.getLocaleText("quizView.participantView.paragraphFormatSmall");
        this.editorConfig.paragraphFormat = {
            N: S.getLocaleText("quizView.participantView.paragraphFormatSmall"),
            H5: S.getLocaleText("quizView.participantView.paragraphFormatNormal"),
            H2: S.getLocaleText("quizView.participantView.paragraphFormatLarge"),
            H1: S.getLocaleText("quizView.participantView.paragraphFormatHuge")
        };
        var isRichText = String.isRichText(textToRender);
        if (isRichText) {
            textToRender = Skilltron.model.quiz.QuizQuestion.curateAssetsInRichText(textToRender);
            textToRender = Skilltron.model.quiz.QuizQuestion.checkIfCustomTag(textToRender);
        }
        return (
            <div className="explanation-container col-xs-12 col-sm-offset-2 col-sm-8 col-lg-offset-2 col-lg-7">
                <div className="title">{S.getLocaleText("quizView.participantView.addExplanationLabel")}</div>
                <FroalaEditor
                    tag='textarea'
                    config={this.editorConfig}
                    ref="questionExplanationEditor"
                    model={textToRender}/>
            </div>
        );
    },

    setQuizQuestionExplanation: function () {
        var explanationObject = this.refs["questionExplanationEditor"];
        this.props.questionToRender.setQuestionExplanation(explanationObject.$editor[0].innerHTML);
    }
});
