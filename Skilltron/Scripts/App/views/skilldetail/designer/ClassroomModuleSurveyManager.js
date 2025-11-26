Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ClassRoomModuleSurveyManager = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        moduleData: React.PropTypes.object,
        onSurveyCreation: React.PropTypes.func,
        onPublishModule: React.PropTypes.func,
        onNavigationClick: React.PropTypes.func,
        user: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        hasValidBatches: React.PropTypes.bool,
        areActivitiesValid: React.PropTypes.bool,
        hasValidSessions: React.PropTypes.bool,
        onSurveyUpdate: React.PropTypes.func,
        onSave: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            canEdit: true,
            hasValidBatches: false,
            hasValidSessions: false,
            areActivitiesValid: false,
            onSurveyUpdate: Utils.emptyFn,
            onSave: Utils.emptyFn
        }
    },

    getInitialState: function () {
        var defaultTemplateId = (this.props.user.getDefaultSurveyTemplateId()) ? this.props.user.getDefaultSurveyTemplateId() : "";
        return {
            survey: null,
            surveyMirror: null,
            isSavingSurvey: false,
            moduleBatches: [],
            selectedBatchId: 0,
            selectedTemplateId: defaultTemplateId,
        }
    },

    componentDidMount: function () {
        this.getModuleBatches();
        this.getSurveyDetail();
    },

    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.templateNotSelected");
        return (<div
            className={"col-xs-12 col-md-8 col-md-offset-2 data-input-form classroom-creation classroom-survey-container"}>
            <div className={"col-xs-12 no-padding template-selector-container"}>
                {/*{this.renderTemplatesOptions()}*/}
            </div>
            <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                            iconCls="icon-module2"
                                            displayMsg={infoFetchMessage}
                                            displayAddBtn={false}/>
        </div>);
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.modulesurveyFetching");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showData: function () {
        if (this.isAnyOneBatchIsCompleted() && this.props.moduleData.surveyId !== "") {
            var batchSelector = "", containerCls = (this.state.moduleBatches.length > 1) ? "with-batch" : "";
            if (this.state.moduleBatches.length > 1) {
                batchSelector = (<div className={"col-xs-4 col-xs-offset-4 data-input-form batch-selector-container"}>
                    <div className={"input-label-item"}>
                        {S.getLocaleText("common.batch")}
                    </div>
                    {this.renderBatchSelector()}
                </div>);
            }
            var requestUrl = "api/module/getSurveyResponses/{0}/{1}/{2}?isModule=true".format(this.props.moduleData.surveyId, this.props.moduleData.moduleId, this.state.selectedBatchId);


            var summary = {};
            summary[S.getLocaleText("skillDetailedView.creation.classRoomModuleName")] = this.props.moduleData.name;
            summary[S.getLocaleText("skillDetailedView.creation.classRoomModuleDescription")] = this.props.moduleData.description;
            if (this.state.selectedBatchId !== 0) {
                var selectedBatch = this.state.moduleBatches.find(function (batch) {
                    return batch.batchId === this.state.selectedBatchId;
                }, this);

                var instructors = "";
                if (selectedBatch.batchInstructors.length > 0) {
                    var instructorNames = selectedBatch.batchInstructors.map(function (instructor) {
                        return instructor.instructorName;
                    });
                    instructors = instructorNames.join(", ");
                }

                summary[S.getLocaleText("skillDetailedView.creation.batchDetails")] = "{0} - {1}".format(selectedBatch.batchName, selectedBatch.venue);
                summary[S.getLocaleText("skillDetailedView.creation.batchDates")] = S.getLocaleText("skillDetailedView.creation.batchStartToEndLabel").format(moment(selectedBatch.batchStartDate).format("MMM D, Y hh:mm A"), moment(selectedBatch.batchEndDate).format("MMM D, Y hh:mm A"));
                summary[S.getLocaleText("skillDetailedView.creation.batchInstructors")] = instructors;
            }
            return (<div className={"survey-analytics-container " + containerCls}>
                {batchSelector}
                <SkilltronUI.view.survey.SurveyQuestionsAnalytics key={this.state.selectedBatchId}
                                                                  requestUrl={requestUrl}
                                                                  user={this.props.user}
                                                                  contextType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                                                                  summary={summary}
                                                                  canEdit={this.props.canEdit}
                                                                  moduleId={this.props.moduleData.moduleId}
                                                                  includeBatch={(this.state.selectedBatchId === 0)}
                                                                  entityId={this.state.selectedBatchId}
                                                                  batches={this.state.moduleBatches}
                                                                  surveyId={this.props.moduleData.surveyId}/>
            </div>);
        } else {
            var saveBtnLabel = (this.state.isSavingSurvey) ? S.getLocaleText("skillDetailedView.creation.savingLabel") : S.getLocaleText("skillDetailedView.creation.saveToLaunchLabel");
            var saveBtn = "", formBtns = "", publishBtn = "", previewBtn = "",
                isModulePublished = this.props.moduleData.isClassRoomModulePublished(),
                buttonContainerCls = "creation-btns highlighted";
            var publishBtnToolTip = (!this.props.hasValidBatches) ?
                S.getLocaleText("skillDetailedView.creation.batchValidationToolTip") :
                (!this.props.areActivitiesValid) ? S.getLocaleText("skillDetailedView.creation.activityValidationToolTip") : "";
            if (this.isSaveNeeded() && this.props.canEdit) {
                saveBtn = <AppButton buttonLabel={saveBtnLabel}
                                     buttonCls="classroom-main-btn"
                                     disabled={!this.isSurveyFormValid() || this.state.isSavingSurvey}
                                     buttonIconCls="icon-save" clickHandler={this.createSurvey}/>;
            } else if (!isModulePublished && this.props.canEdit) {
                publishBtn =
                    <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.publishmodule")}
                               buttonCls="classroom-main-btn"
                               disabled={!this.props.hasValidBatches || !this.props.areActivitiesValid || !this.props.hasValidSessions}
                               tooltipText={publishBtnToolTip}
                               buttonIconCls="icon-publish"
                               clickHandler={this.props.onPublishModule}/>;
            }
            if (this.state.survey && !this.state.survey.isNew) {
                previewBtn = <AppButton buttonLabel={S.getLocaleText("common.preview")}
                                        buttonCls="classroom-main-btn" disabled={this.state.survey.isNew}
                                        buttonIconCls="icon-preview" clickHandler={this.previewSurvey}/>
            }

            formBtns = (this.props.canEdit) ?
                <div className={"text-center buttons-ctr " + buttonContainerCls}
                     disabled={this.state.isSavingSurvey}>
                    {saveBtn}
                    {previewBtn}
                </div> : "";


            return <div
                className={"col-xs-12 col-md-8 col-md-offset-2 data-input-form classroom-creation classroom-survey-container"}>
                <div className="col-xs-12 no-padding form-heading survey-form-heading">
                    <AppIcon
                        iconCls={"icon-survey"}/>
                    {S.getLocaleText("skillDetailedView.creation.surveyCreationLabel").format(this.props.moduleData.name)}
                </div>
                {this.renderSurveyQuestionList()}
            </div>;
        }
    },

    renderTemplatesOptions: function () {
        var toRender = "";
        if (this.props.moduleData.surveyId === "") {
            var templateOptions = [
                {
                    value: "hKbUhY",
                    label: S.getLocaleText("skillDetailedView.creation.ratingSurveyLabel")
                },
                {
                    value: "c9ODXX",
                    label: S.getLocaleText("skillDetailedView.creation.satisfactionSurveyLabel")
                }];
            toRender = (<div className={"col-xs-6 col-xs-offset-3 template-selector"}>
                <div className={"input-label-item"}>
                    Select survey template
                </div>
                <SelectControl key={new Date().valueOf()}
                               value={this.state.selectedTemplateId}
                               ctrCls="col-xs-12 type-selector"
                               clearable={false}
                               searchable={false}
                               onChange={this.updateSelectedTemplate}
                               options={templateOptions}/>
            </div>);
        }
        return toRender;
    },

    updateSelectedTemplate: function (selectedTemplate) {
        this.setState({
            selectedTemplateId: selectedTemplate.value
        }, function () {
            this.getSurveyDetail();
        });
    },
    componentDidUpdate: function () {
        var previewFrame = document.getElementById("surveypreview");
        if (previewFrame) {
            previewFrame.contentDocument.write("<div style='display:flex;width:100%;height:100%;align-items: center;justify-content: center;font-size: 20px;font-weight: bold;font-family: monospace;'>{0}</div>".format("Loading..."));
            previewFrame.src = this.state.survey.display;
        }
    },

    previewSurvey: function () {
        var iframeAttributes = {};
        iframeAttributes.src = this.state.survey.display;

        return Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    <div className="user-alert full-height">
                        <iframe {...iframeAttributes} id="surveypreview" className="contact-us-iframe"/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    onSurveyTitleChange: function (title) {
        var survey = this.state.survey;
        survey.title = title;
        this.setState({
            survey: survey
        });
    },

    isSurveyFormValid: function () {
        return (this.state.survey.title !== "" && this.state.survey.fields.length > 0);
    },

    isSaveNeeded: function () {
        return (this.isAnyValidQuestionAvailable() && (JSON.stringify(this.state.survey) !== JSON.stringify(this.state.surveyMirror)));
    },

    isAnyValidQuestionAvailable: function () {
        var validQuestionCount = 0;
        if (this.state.survey !== null) {
            this.state.survey.fields.forEach(function (field) {
                var isValid = field.type !== "" && field.title.trim() !== "";
                if (isValid) {
                    validQuestionCount++;
                }
            });
        }
        return validQuestionCount > 0;
    },

    createSurvey: function () {
        var me = this;
        this.setState({
            isSavingSurvey: true
        }, function () {
            this.props.onSurveyUpdate();
        });
        var surveyQuestions = this.state.survey.fields;

        var lastQuestion = surveyQuestions[surveyQuestions.length - 1];

        if (!this.isValidNewQuestion(lastQuestion)) {
            var deleteQuestion = surveyQuestions.findAndRemove(function (question) {
                return question.id === lastQuestion.id;
            });
            if (deleteQuestion) {
                this.state.survey.fields = surveyQuestions;
            }
        } else {
            lastQuestion.isNew = false;
        }

        this.checkAndRemoveInvalidGroupQuestions();


        var surveyUrl = "api/module/createSurvey/{0}?isModule=true".format(this.props.moduleData.moduleId);
        if (!this.state.survey.isNew) {
            surveyUrl = "api/module/updateSurvey/{0}".format(this.state.survey.id);
        }

        var survey = JSON.parse(JSON.stringify(this.state.survey));
        survey = this.filterObject(survey, "id");
        survey = this.filterObject(survey, "isNew");
        survey = this.filterObject(survey, "audienceCompleted");

        if (survey.logic && survey.logic.length === 0) {
            delete survey.logic;
        }

        var createNewSurveyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(surveyUrl),
            parameterString: JSON.stringify(survey),
            callback: function (response) {
                response = JSON.parse(response);
                var surveyToUpdate = me.state.survey;
                if (response.previewUrl !== "") {
                    survey.display = me.state.survey.display;
                }
                surveyToUpdate.setSurveyId(response);
                me.props.moduleData.setSurveyId(response.id);
                me.props.onSave(response.id);
                surveyToUpdate.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                var surveyMirror = Object.assign({}, surveyToUpdate);
                surveyMirror.fields = surveyMirror.fields.map(function (field) {
                    if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                        field.properties.fields = field.properties.fields.map(function (record) {
                            return Object.assign({}, record);
                        });
                    }
                    return Object.assign({}, field);
                });
                me.setState({
                    surveyMirror: surveyMirror,
                    isSavingSurvey: false
                }, function () {
                    me.props.onSurveyUpdate();
                });
            }
        });
        createNewSurveyOperation.submitRequest();
    },

    checkAndRemoveInvalidGroupQuestions: function () {
        var survey = this.state.survey;
        var fields = survey.fields;
        fields.forEach(function (field) {
            if (typeof field.properties === "undefined") {
                field.properties = {description: ""};
            }
            if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                var groupFields = field.properties.fields;
                if (groupFields && groupFields.length > 0) {
                    var lastQuestion = groupFields[groupFields.length - 1];
                    if (!this.isValidNewQuestion(lastQuestion)) {
                        var deleteQuestion = groupFields.findAndRemove(function (question) {
                            return question.id === lastQuestion.id;
                        });
                        if (deleteQuestion) {
                            field.properties.fields = groupFields;
                        }
                    } else {
                        lastQuestion.isNew = false;
                        if (typeof lastQuestion.properties === "undefined") {
                            lastQuestion.properties = {description: ""};
                        }
                    }
                    groupFields.forEach(function (gField) {
                        if (gField.properties) {
                            if (gField.properties.choices) {
                                gField.properties.choices.forEach(function (choice) {
                                    delete choice.id;
                                });
                            }
                        } else {
                            gField.properties = {description: ""};
                        }
                    });
                    field.properties.fields = groupFields;
                }
            }
        }, this);

        this.setState({
            survey: survey
        });
    },

    filterObject: function (obj, propToDelete) {
        for (var property in obj) {
            if (obj.hasOwnProperty(property)) {
                if (typeof obj[property] == "object") {
                    this.filterObject(obj[property], propToDelete);
                } else {
                    if (property === propToDelete) {
                        delete obj[property];
                    }
                }
            }
        }
        return obj;
    },

    isValidNewQuestion: function (question) {
        return question.isNew && question.title !== "" && question.type !== "";
    },

    isAnyOneBatchIsCompleted: function () {
        var completedBatches = this.state.moduleBatches.filter(function (batch) {
            return batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
        }, this);
        return completedBatches.length > 0;
    },

    getSurveyDetail: function () {
        var me = this;
        if (typeof this.props.moduleData.surveyId !== "undefined" && this.props.moduleData.surveyId !== null && this.props.moduleData.surveyId !== "") {
            if (!this.isAnyOneBatchIsCompleted()) {
                var updateMetaInfoOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.props.moduleData.surveyId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        data = JSON.parse(JSON.parse(data));
                        if (typeof data.fields === "undefined") {
                            data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                        } else {
                            data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                        }
                        data.isNew = false;
                        data.display = data._links.display;
                        var survey = new Skilltron.model.Survey(data);
                        var surveyMirror = Object.assign({}, survey);
                        surveyMirror.fields = surveyMirror.fields.map(function (field) {
                            return Object.assign({}, field);
                        });
                        me.setState({
                            survey: survey,
                            surveyMirror: surveyMirror,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        }, function () {
                            me.props.onSurveyUpdate();
                        });
                    }
                });
                updateMetaInfoOperation.submitRequest();
            } else {
                var getSurveyResponsesOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSurveyResponses/{0}/{1}/0?isModule=true").format(this.props.moduleData.surveyId, this.props.moduleData.moduleId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        data = JSON.parse(data);
                    }
                });
                getSurveyResponsesOperation.submitRequest();
            }
        } else {
            if (this.state.selectedTemplateId !== "") {
                var getTemplateOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.state.selectedTemplateId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        data = JSON.parse(JSON.parse(data));
                        if (typeof data.fields === "undefined") {
                            data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                        } else {
                            data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                        }
                        data.isNew = true;
                        data.display = data._links.display;
                        var survey = new Skilltron.model.Survey(data);
                        var surveyMirror = Object.assign({}, survey);
                        /*surveyMirror.fields = surveyMirror.fields.map(function (field) {
                            return Object.assign({}, field);
                        });*/
                        me.setState({
                            survey: survey,
                            /*surveyMirror: surveyMirror,*/
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        }, function () {
                            me.props.onSurveyUpdate();
                        });
                    }
                });
                getTemplateOperation.submitRequest();
            } else {
                var survey = new Skilltron.model.Survey({
                    isNew: true,
                    title: S.getLocaleText("skillDetailedView.creation.newSurveyTitle").format(this.props.moduleData.name.replace(/(\r\n|\n|\r)/gm, ""))
                });
                survey.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                var surveyMirror = Object.assign({}, survey);
                surveyMirror.fields = surveyMirror.fields.map(function (field) {
                    return Object.assign({}, field);
                });
                this.setState({
                    survey: survey,
                    surveyMirror: surveyMirror,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        }
    },

    renderSurveyQuestionList: function () {
        var surveyList = [];
        var disableCls = (this.props.canEdit) ? "" : " disable-edit ";
        var withBatchCls = (this.state.moduleBatches.length > 1) ? " with-batch" : "";
        var surveyQuestions = (this.state.survey !== null && typeof this.state.survey.fields !== "undefined") ? this.state.survey.fields : [];
        surveyQuestions.forEach(function (surveyQuestion, index) {
            surveyList.push(<SkilltronUI.view.survey.SurveyQuestionItem key={surveyQuestion.id}
                                                                        isReadOnly={false}
                                                                        questionIndex={index + 1}
                                                                        question={surveyQuestion}
                                                                        onDelete={this.removeQuestionFromSurvey}
                                                                        onSave={this.addQuestionToSurvey}/>);
        }, this);
        return <div className={"survey-question-list " + disableCls + withBatchCls}>
            {surveyList}
        </div>;
    },

    renderBatchSelector: function () {
        var batchSelector = "", moduleBatches = this.state.moduleBatches.filter(function (batch) {
            return !batch.isNominationBatch
        });
        if (moduleBatches.length > 1 && this.isAnyOneBatchIsCompleted()) {
            var defaultOption = [{value: 0, label: S.getLocaleText("common.all")}];
            var batchOptions = moduleBatches.map(function (batch) {
                return {value: batch.batchId, label: batch.batchName};
            });
            batchOptions = defaultOption.concat(batchOptions);
            batchSelector = <SelectControl key={new Date().valueOf()}
                                           value={this.state.selectedBatchId}
                                           ctrCls="col-xs-12 type-selector"
                                           clearable={false}
                                           searchable={false}
                                           onChange={this.updateSelectedBatch}
                                           options={batchOptions}/>;
        }
        return batchSelector;
    },

    addQuestionToSurvey: function (questionToUpdate, isEdit, addNewQuestion) {
        var survey = this.state.survey;
        var questionIndexToUpdate = survey.fields.findIndex(function (question) {
            return question.id === questionToUpdate.id;
        }, this);
        questionToUpdate.isNew = false;
        if (questionIndexToUpdate !== -1) {
            survey.fields[questionIndexToUpdate] = questionToUpdate;
        } else {
            survey.fields.push(questionToUpdate);
        }
        if (!isEdit && addNewQuestion) {
            survey.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
        }
        this.setState({
            survey: survey
        }, function () {
            this.props.onSurveyUpdate();
        });
    },

    removeQuestionFromSurvey: function (qusetionToDelete) {
        var survey = this.state.survey;
        var deletedQuestion = survey.fields.findAndRemove(function (question) {
            return question.id === qusetionToDelete.id;
        });
        if (deletedQuestion) {
            this.setState({
                survey: survey
            }, function () {
                this.props.onSurveyUpdate();
            });
        }
    },

    updateSelectedBatch: function (selectedBatch) {
        this.setState({
            selectedBatchId: selectedBatch.value
        });
    },

    getModuleBatches: function () {
        var me = this;
        var getBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatches/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var batches = JSON.parse(response), moduleBatches = [];
                if (batches.length > 0) {
                    batches.forEach(function (batch) {
                        var batchRecord = new Skilltron.model.skill.ModuleBatch(batch);
                        batchRecord.batchInstructors = batch.batchInstructors;
                        if (!batchRecord.isNominationBatch) {
                            moduleBatches.push(batchRecord);
                        }
                    });
                }
                me.setState({
                    moduleBatches: moduleBatches
                }, function () {
                    this.setState({
                        selectedBatchId: (moduleBatches.length === 1) ? moduleBatches[0].batchId : 0,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                });
            }
        });
        getBatchesOperation.submitRequest();
    }
});
