Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizSection = React.createClass({
    propTypes: {
        sectionName: React.PropTypes.string,
        sectionQuestions: React.PropTypes.array,
        onResetSectionName: React.PropTypes.func,
        onDeleteSection: React.PropTypes.func,
        onQuestionMoveDown: React.PropTypes.func,
        onQuestionMoveUp: React.PropTypes.func,
        onResetSectionNameForQuestion: React.PropTypes.func,
        questionStartIndex: React.PropTypes.number,
        currentQuestionNumber:React.PropTypes.number,
        isCurrentSectionActive:React.PropTypes.bool,
        editableSectionName:React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            sectionName: "",
            sectionQuestions: [],
            onResetSectionName: Utils.emptyFn,
            onDeleteSection: Utils.emptyFn,
            onQuestionMoveDown:Utils.emptyFn,
            onQuestionMoveUp:Utils.emptyFn,
            onResetSectionNameForQuestion: Utils.emptyFn,
            questionStartIndex: 0,
            editableSectionName: false
        };
    },


    getInitialState: function () {
        return {
            editSectionNameOperation: false,
            sectionNameChange: "",
            viewMode: 1 // 1 - Normal mode, 2 - Editing Mode, 3 - delete mode
        }
    },

    render: function () {
        var iAmDoneButtons = "";
        if(this.state.viewMode !== 1){
            var doneMessage = (this.state.viewMode === 2)?"I'm Done Reordering" : "I'm Done Deleting";
            iAmDoneButtons = (
                <div className="done-reordering lesson-reordering">
                    <AppButton buttonCls="summary-text text-uppercase action"
                               buttonIconCls="icon-correct" buttonLabel={doneMessage}
                               clickHandler={this.exitReorderDeleteMode}/>
                </div>
            );
        }

        return(
            <li className="section-item">
                {this.displaySectionHeader()}
                {iAmDoneButtons}
                <SkilltronUI.view.quiz.QuizQuestionListing
                    ctrCls="hidden-xs hidden-sm col-md-12 col-lg-12"
                    ref="questionListing"
                    editable={this.props.editable}
                    viewMode={this.state.viewMode}
                    questionStartIndex={this.props.questionStartIndex}
                    questions={this.props.sectionQuestions}
                    currentQuestionNumber={this.props.currentQuestionNumber}
                    isCurrentSectionActive={this.props.isCurrentSectionActive}
                    onDeleteQuestion={this.props.onDeleteQuestion}
                    onQuestionMoveDown={this.props.onQuestionMoveDown}
                    onQuestionSelection={this.selectQuestionFromCurrentSection}
                    onQuestionMoveUp={this.props.onQuestionMoveUp}
                    onQuestionAdded={this.changeSectionName}
                    onAddNewQuestion={this.addQuestionInCurrentSection}/>
            </li>

        );
    },

    exitReorderDeleteMode:function () {
        this.setState({viewMode:1})
    },

    enterEditMode: function () {
        this.setState({
            viewMode: 2
        });
    },
    enterDeletionMode:function () {
        this.setState({
            viewMode: 3
        });
    },
    exitDeletionMode: function () {
        this.setState({
            viewMode: 1
        });
    },

    selectQuestionFromCurrentSection: function (questionNumber) {
        this.props.onQuestionSelection(questionNumber,this.props.sectionName);
    },

    changeSectionName:function(questionId){
        this.props.onResetSectionNameForQuestion(questionId,this.props.sectionName);
    },

    addQuestionInCurrentSection:function () {
        this.props.onAddNewQuestion(this.props.sectionName);
    },

    // enableDeletion:function () {
    //     // this.refs["questionListing"].enterDeletionMode();
    // },

    onDeleteQuestion:function (questionNumber) {
        this.props.onDeleteQuestion(questionNumber,this.props.sectionName)
    },

    displayEditSectionOptions: function () {
        var optionsItems = [
            {
                value: "editSection",
                display: "Edit Section",
                iconCls: "icon-edit"
            },
            ...(this.props.editable ?[
                    {
                        value: "deleteSection",
                        display: "Delete Section",
                        iconCls: "icon-trash"
                    },
                    {
                        value: "reorderSection",
                        display: "Reorder",
                        iconCls: "icon-drag"
                    }
                ]
                : []
            ),
            
        ];

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.display}</div>
                </div>);
        };

        var displayRenderer = function () {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls="icon-more"/>
                </div>
            );
        };

        return (
                <SkilltronUI.util.Dropdown
                    key={new Date().valueOf()}
                    ctrCls="section-options-dropdown"
                    valueRenderFunction={optionRenderer}
                    displayTriggerRenderer={displayRenderer}
                    onSelect={this.triggerOptionSelection}
                    items={optionsItems}/>
        );
    },

    triggerOptionSelection:function (selectedOption) {
        switch (selectedOption.value) {
            case "editSection":
                this.setState({editSectionNameOperation: true});
                break;
            case "deleteSection":
                this.props.onDeleteSection(this.props.sectionName);
                // react internal function similar to this.setState({viewState : this.state.viewState});
                // used for forcefully updating component
                this.forceUpdate();
                break;
            case "reorderSection":
                this.enterEditMode();
                break;
            default:

        }
    },

    displaySectionHeader:function () {
        let toReturn = "",deleteQuestion = "",addQuestion= "";
        let moreOptions = this.props.editableSectionName ? this.displayEditSectionOptions() : "";
        if(this.props.editable){
            deleteQuestion = (<AppButton buttonCls="secondary-button deletion-icon" buttonIconCls="icon-trash"
                clickHandler={this.enterDeletionMode}/>);
            addQuestion = (<AppButton buttonCls="quiz-add-question-button" buttonIconCls="icon-add"
                clickHandler={this.addQuestionInCurrentSection}/>);
            moreOptions = this.displayEditSectionOptions();
        }
        if(!this.state.editSectionNameOperation){
            toReturn = (
                <div className="section-header">
                    <div className="section-name">
                        {this.props.sectionName}
                    </div>
                    {deleteQuestion}
                    {addQuestion}
                    {moreOptions}
                </div>
            );
        }else{
            toReturn = (
                <div className="section-header">
                    <SkilltronUI.util.ExpandingTextArea
                        onChange={this.sectionNameChange}
                        ctrCls="section-name"
                        maxCharacter={200}
                        value={this.props.sectionName}
                        focused={true}/>
                    <div>
                        <AppButton buttonIconCls="icon-correct" clickHandler={this.saveSectionTitle}/>
                        <AppButton buttonIconCls="icon-wrong" clickHandler={this.removeEditMode}/>
                    </div>

                </div>
            );
        }
        return toReturn;
    },

    sectionNameChange:function (value) {
        this.setState({sectionNameChange : value});
    },

    saveSectionTitle:function () {
        if(this.props.sectionName !== this.state.sectionNameChange && this.state.sectionNameChange !== ""){
            this.props.onResetSectionName(this.props.sectionName,this.state.sectionNameChange);
        }
        this.removeEditMode();
    },

    removeEditMode:function () {
        this.setState({editSectionNameOperation:false});
    },
});
