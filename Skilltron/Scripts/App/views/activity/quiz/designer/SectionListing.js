Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.SectionListing = React.createClass({

    propTypes: {
        onAddNewQuestion: React.PropTypes.func,
        onQuestionSelection: React.PropTypes.func,
        onDeleteQuestion: React.PropTypes.func,
        onDeleteSection: React.PropTypes.func,
        onResetSectionName: React.PropTypes.func,
        onQuestionMoveDown: React.PropTypes.func,
        onQuestionMoveUp: React.PropTypes.func,
        onResetSectionNameForQuestion: React.PropTypes.func,
        onAddNewSection: React.PropTypes.func,
        editable: React.PropTypes.bool,
        exportable: React.PropTypes.bool,
        onExport: React.PropTypes.func,
        currentQuestionNumber:React.PropTypes.number,
        currentSectionName:React.PropTypes.string,
        editableSectionName: React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            onAddNewQuestion: Utils.emptyFn,
            onQuestionSelection: Utils.emptyFn,
            onDeleteQuestion: Utils.emptyFn,
            onDeleteSection: Utils.emptyFn,
            onResetSectionName: Utils.emptyFn,
            onQuestionMoveDown: Utils.emptyFn,
            onQuestionMoveUp: Utils.emptyFn,
            onResetSectionNameForQuestion: Utils.emptyFn,
            onAddNewSection: Utils.emptyFn,
            editable: false,
            exportable: false,
            onExport: Utils.emptyFn,
            editableSectionName: false,
        };
    },

    getInitialState: function () {
        return {
            // displaySettings: false,
            viewMode: 1 // 1 - Normal mode, 2 - Editing Mode
        }
    },

    render: function () {
        var sectionListing = this.props.questions.groupBy(function (questionItem) {
            return questionItem.sectionName;
        });
        var questionIndex = 0;
        var sectionItemCollection = sectionListing.map(function (sectionItem, i) {
            if (i !== 0) {
                questionIndex = questionIndex + sectionListing[i - 1].values.length;
            }
            return (
                <SkilltronUI.view.quiz.QuizSection
                    key={i}
                    questionStartIndex={questionIndex}
                    onAddNewQuestion={this.props.onAddNewQuestion}
                    onQuestionSelection={this.props.onQuestionSelection}
                    currentQuestionNumber={this.props.currentQuestionNumber}
                    isCurrentSectionActive={JSON.parse(sectionItem.key) === this.props.currentSectionName}
                    onDeleteQuestion={this.props.onDeleteQuestion}
                    onDeleteSection={this.props.onDeleteSection}
                    sectionName={JSON.parse(sectionItem.key)}
                    sectionQuestions={sectionItem.values}
                    onResetSectionName={this.props.onResetSectionName}
                    onQuestionMoveDown={this.props.onQuestionMoveDown}
                    onQuestionMoveUp={this.props.onQuestionMoveUp}
                    editable={this.props.editable}
                    onResetSectionNameForQuestion={this.props.onResetSectionNameForQuestion}
                    editableSectionName={this.props.editableSectionName}
                />
            );
        }, this);
        return (
            <ul className="section-listing col-md-4 col-lg-3 hidden-xs hidden-sm" ref="sectionListing">
                <div className={"action-ctr"}>
                    {this.renderAddSectionButton()}
                    {this.renderExportButton()}
                </div>
                {sectionItemCollection}
            </ul>
        );
    },


    displayEditSectionOptions: function () {
        var optionsItems = [
            {
                value: "editSection",
                display: S.getLocaleText("quizView.questionView.editSectionLabel"),
                iconCls: "icon-edit"
            },
            {
                value: "deleteSection",
                display: S.getLocaleText("quizView.questionView.deleteSectionLabel"),
                iconCls: "icon-trash"
            },
            {
                value: "reorderSection",
                display: S.getLocaleText("quizView.questionView.reorderSectionLabel"),
                iconCls: "icon-drag"
            }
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

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <SkilltronUI.util.Dropdown
                key={new Date().valueOf()}
                ctrCls="lesson-planning-options-dropdown"
                valueRenderFunction={optionRenderer}
                displayTriggerRenderer={displayRenderer}
                onSelect={Utils.emptyFn}
                items={optionsItems}/>
        );
    },
    renderAddSectionButton: function () {
        if (!this.props.editable) {
            return "";
        }
        return (
            <div className={"col-md-6 no-padding"}>
                <AppButton buttonLabel={S.getLocaleText("quizView.questionView.addSectionLabel")} buttonIconCls="icon-add2" clickHandler={this.addNewSection}/>
            </div>
        );
    },

    renderExportButton: function () {
        if (!this.props.exportable) {
            return "";
        }
        var cls = this.props.editable ? "col-md-6" : "col-md-12";
        return (
            <div className={cls}>
                <AppButton buttonIconCls="icon-download"
                           buttonLabel={this.state.isDownloading ? "common.exporting" : "common.export"}
                           buttonCls="pull-right" clickHandler={this.onExport}/>
            </div>
        );
    },

    addNewSection: function () {
        this.props.onAddNewSection();
    },

    scrollToNewlyAddedSection: function () {
        var sectionListEl = ReactDOM.findDOMNode(this.refs.sectionListing);
        sectionListEl.scrollTop = sectionListEl.scrollHeight;
    },

    onExport: function () {
        var me = this;
        this.setState({
            isDownloading: true
        });
        var onDownloadComplete = function () {
            me.setState({
                isDownloading: false
            });
        };
        this.props.onExport(onDownloadComplete);
    }

});
