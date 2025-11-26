Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyQuestionItem = React.createClass({
    propTypes: {
        question: React.PropTypes.object,
        questionIndex: React.PropTypes.number,
        onSave: React.PropTypes.func,
        isReadOnly: React.PropTypes.bool,
        isSectionQuestion: React.PropTypes.bool,
        onQuestionUpdate: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            isReadOnly: false,
            isSectionQuestion: false,
            onQuestionUpdate: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            question: this.props.question,
            isEdit: false,
            displayOverlay: false
        }
    },

    componentDidMount: function () {

    },

    render: function () {
        if (this.state.question.isNew) {
            return this.renderEditableTemplate();
        }
        else {
            return this.renderReadOnlyTemplate();
        }
    },

    renderReadOnlyTemplate: function () {
        var deleteConfirmatioOverlay = "", groupQuestions;
        var indexText = <div className={"question-index"}>
            {this.props.questionIndex}
        </div>;
        var question = new Skilltron.model.SurveyQuestion(this.props.question);
        var typeText = question.getQuestionTypeText();
        var isGroupQuestion = (this.props.question.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP);
        var questionTxtCls = "col-xs-4 question-col " + this.props.question.type;
        if (isGroupQuestion) {
            groupQuestions = this.renderGroupQuestion();
            //indexText = "";
            typeText = "";
            questionTxtCls = "col-xs-4 question-col  no-padding " + this.props.question.type;
        }
        var editBtn = "", deleteBtn = "";
        if (!this.props.isReadOnly) {
            editBtn =
                <AppButton buttonIconCls="icon-edit" readonly={this.props.isReadOnly} clickHandler={this.onEdit}
                           buttonData={this.state.question}/>;
            deleteBtn =
                <AppButton buttonIconCls="icon-trash" readonly={this.props.isReadOnly}
                           buttonCls={"secondary-button deletion-icon"}
                           clickHandler={this.showDeleteConfirmation}
                           buttonData={this.state.question}/>
        }
        if (this.state.displayOverlay) {
            var deleteConfirmationText = S.getLocaleText("skillDetailedView.creation.questionsDeletionConfirmationMsg");
            if (isGroupQuestion) {
                deleteConfirmationText = S.getLocaleText("skillDetailedView.creation.updateText");
            }
            deleteConfirmatioOverlay =
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="delete-confirmation">
                        <div
                            className="confirmation-text">{deleteConfirmationText}</div>
                        <AppButton buttonIconCls="icon-okay" buttonLabel="common.yesButton"
                                   buttonCls="action" clickHandler={this.proceedWithDeletion}/>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.noButton"
                                   buttonCls="secondary-button" clickHandler={this.hideOverlay}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>;
        }
        var checkboxTemplate = this.props.question.type !== "group" ? <div className={"checkbox-item"}>
            <SkilltronUI.util.Checkbox cls="question-mandatory-checkbox"
                                       readonly={true}
                                       checked={this.props.question.validations.required}/>
            <div className={"checkbox-label"}>{S.getLocaleText("common.mandatory")}</div>
        </div> : "";
        return <div className={"col-xs-12 question-row display-row "}>
            <div className={"col-xs-12 no-padding survey-question-row " + this.props.question.type}>
                <div className={"question-half-col question-col " + this.props.question.type}>
                    {indexText}
                </div>
                <div className={questionTxtCls}>
                    {question.title}
                </div>
                <div className={"col-xs-3 question-col " + this.props.question.type}>
                    {typeText}
                </div>
                <div className={"col-xs-2 check-box question-col"}>
                    {checkboxTemplate}
                </div>
                <div className={"question-half-col edit-btn"}>
                    {editBtn}
                </div>
                <div className={"question-half-col del-btn"}>
                    {deleteBtn}
                </div>
                {deleteConfirmatioOverlay}
            </div>
            <div className={"group-question"}>
                {groupQuestions}
            </div>

        </div>;
    },

    renderGroupQuestion: function () {
        var questions = [];
        var fields = this.props.question.properties.fields;
        if (typeof fields !== "undefined" && fields.length > 0) {
            var lastQuestion = fields[fields.length - 1];
            if (!lastQuestion.isNew) {
                fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
            }
        } else {
            fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
        }

        fields.forEach(function (groupQuestion, index) {
            questions.push(<SkilltronUI.view.survey.SurveyQuestionItem key={groupQuestion.id}
                                                                       isReadOnly={this.props.isReadOnly}
                                                                       isSectionQuestion={true}
                                                                       questionIndex={index + 1}
                                                                       question={groupQuestion}
                                                                       onDelete={this.removeQuestionFromGroup}
                                                                       onQuestionUpdate={this.props.onQuestionUpdate}
                                                                       onSave={this.addQuestionToGroup}/>);
        }, this);
        return <div className={"survey-question-list group-questions"}>
            {questions}
        </div>
    },

    renderEditableTemplate: function () {
        var buttonLabel = (this.state.isEdit) ? S.getLocaleText("skillDetailedView.creation.updateText") : S.getLocaleText("common.add");
        var buttonIconCls = (this.state.isEdit) ? "" : "icon-add2";
        var checkboxTemplate = this.props.question.type !== "group" ? <div className={"checkbox-item"}>
            <SkilltronUI.util.Checkbox cls="question-mandatory-checkbox"
                                       onCheckboxChange={this.onMandatoryChange}
                                       checked={this.props.question.validations.required}/>
            <div className={"checkbox-label"}>{S.getLocaleText("common.mandatory")}</div>
        </div> : "";
        return <div className={"col-xs-12 question-row editable"}>
            <div className={"col-xs-12 no-padding survey-question-row " + this.props.question.type}>
                <div className={"question-half-col question-col"}>
                    <div className={"question-index "}>
                        {this.props.questionIndex}
                    </div>
                </div>
                <div className={"col-xs-4 question-col"}>
                    <SkilltronUI.util.ExpandingTextArea rows="1"
                                                        placeholder={S.getLocaleText("skillDetailedView.creation.surveyQuestionPlaceHolderText")}
                                                        ctrCls="col-xs-12" isRequired={true}
                                                        onChange={this.onQuestionChange}
                                                        value={this.state.question.title}/>
                </div>
                <div className={"col-xs-3 question-col"}>
                    {this.renderQuestionTypeSelector()}
                </div>
                <div className={"col-xs-2 question-col"}>
                    {checkboxTemplate}
                </div>
                <div className={"question-half-col"}>
                    <AppButton buttonIconCls={buttonIconCls} buttonLabel={buttonLabel}
                               disabled={!this.isValidQuestion()}
                               clickHandler={this.addQuestion}
                               buttonData={this.state.question}/>
                </div>
            </div>
        </div>;
    },

    addNewQuestionToGroup: function () {
        var question = this.state.question;
        var property = question.properties;
        property.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
        this.setState({
            question: question
        }, function () {
            this.props.onSave(this.state.question, true, false);
        });
    },

    addQuestionToGroup: function (questionToUpdate, isEdit) {
        var question = this.state.question;
        var property = question.properties;
        if (typeof property.fields !== "undefined") {
            var questionIndexToUpdate = property.fields.findIndex(function (question) {
                return question.id === questionToUpdate.id;
            }, this);
            questionToUpdate.isNew = false;
            if (questionIndexToUpdate !== -1) {
                property.fields[questionIndexToUpdate] = questionToUpdate;
            }
            else {
                property.fields.push(questionToUpdate);
            }
        } else {
            property.fields = [questionToUpdate];
        }
        if (!isEdit) {
            property.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
        }
        this.setState({
            question: question
        }, function () {
            this.props.onSave(this.state.question, this.state.isEdit, false);
        });
    },

    removeQuestionFromGroup: function (qusetionToDelete) {
        var question = this.state.question;
        var property = question.properties;
        var deletedQuestion = property.fields.findAndRemove(function (question) {
            return question.id === qusetionToDelete.id;
        });
        if (deletedQuestion) {
            this.setState({
                question: question
            }, function () {
                this.props.onSave(this.state.question, this.state.isEdit, false);
            });
        }
    },

    isValidQuestion: function () {
        return this.state.question.type !== "" && this.state.question.title.trim() !== "";
    },

    renderQuestionTypeSelector: function () {
        var dropDownOptions = [];
        var question = new Skilltron.model.SurveyQuestion(this.state.question);
        var questionDisplayText = question.getQuestionTypeText();

        if (!this.props.isSectionQuestion) {
            dropDownOptions = [{
                ref: "group_question",
                display: S.getLocaleText("skillDetailedView.creation.newSectionLabel"),
                value: "group",
                type: "group"
            }].concat(Skilltron.model.SurveyQuestion.QuestionTypeOptions);
        }
        else {
            dropDownOptions = Skilltron.model.SurveyQuestion.QuestionTypeOptions;
        }
        var index = dropDownOptions.findIndex(function (option) {
            return option.display === questionDisplayText;
        }, this);
        var renderDropdownValue = function (data) {
            var groupCls = "";
            if (data.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                groupCls = "group-option";
            }
            return <div className="user-context-item">
                <div className={"item-text " + groupCls}>{data.display}</div>
            </div>;
        };

        return <SkilltronUI.util.Dropdown key={new Date().valueOf()}
                                          defaultItemIndex={index}
                                          placeholder={S.getLocaleText("skillDetailedView.creation.selectQuestionType")}
                                          valueRenderFunction={renderDropdownValue}
                                          ctrCls="col-xs-12 type-selector"
                                          onSelect={this.updateQuestionType}
                                          items={dropDownOptions}/>;
    },

    updateQuestion: function (question) {
        this.setState({
            question: question
        },()=>{
            this.props.onQuestionUpdate()
        });
    },

    onQuestionChange: function (title) {
        var question = this.state.question;
        question.title = title;
        this.updateQuestion(question);
    },

    onMandatoryChange: function () {
        var question = this.state.question;
        question.validations.required = !question.validations.required;
        this.updateQuestion(question);
    },

    updateQuestionType: function (selectedObject) {
        var selectedOption = selectedObject;
        var question = this.state.question;
        question.type = selectedOption.type;

        var exisitngQType = Skilltron.model.SurveyQuestion.QuestionTypeOptions.find(function (type) {
            return type.ref === selectedOption.ref;
        });
        if (exisitngQType) {
            question.ref = selectedOption.ref + "_" + new Date().valueOf();
        } else {
            if (selectedOption.ref === "group_question") {
                question.ref = selectedOption.ref + "_" + new Date().valueOf();
            } else {
                question.ref = selectedOption.ref;
            }
        }
        var property = {description: ""};
        switch (selectedOption.type) {
            case Skilltron.model.SurveyQuestion.QuestionTypes.RATING:
                property.steps = selectedOption.steps;
                property.shape = "star";
                question.type = selectedOption.type;
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.LONG_DESCRIPTIVE:
            case Skilltron.model.SurveyQuestion.QuestionTypes.SHORT_DESCRIPTIVE:
                question.type = selectedOption.type;
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.YESNO:
                question.type = selectedOption.type;
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE:
                property.randomize = false;
                question.type = selectedOption.type;
                property.allow_multiple_selection = false;
                property.choices = selectedOption.choices;
                break;
            case Skilltron.model.SurveyQuestion.QuestionTypes.GROUP:
                property.show_button = false;
                property.button_text = "";
                property.fields = [];
                question.validations = {};
                question.type = selectedOption.type;
                break;
        }
        question.properties = property;
        this.updateQuestion(question);
    },

    addQuestion: function () {
        this.props.onSave(this.state.question, this.state.isEdit, true);
    },

    onEdit: function () {
        var question = this.state.question;
        question.isNew = true;
        this.setState({
            isEdit: true,
            question: question
        });
    },

    showDeleteConfirmation: function () {
        this.setState({
            displayOverlay: true
        });
    },

    proceedWithDeletion: function () {
        this.hideOverlay();
        this.props.onDelete(this.state.question);
    },

    hideOverlay: function () {
        this.setState({
            displayOverlay: false
        });
    }
});
