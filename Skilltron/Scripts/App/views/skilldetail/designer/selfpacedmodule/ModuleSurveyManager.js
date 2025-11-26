Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleSurveyManager = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        contextData: React.PropTypes.object,
        onPublishBtnClick: React.PropTypes.func,
        user: React.PropTypes.object,
        isBatchesAvailable: React.PropTypes.bool,
        canEdit: React.PropTypes.bool,
        onSave: React.PropTypes.func,
        onSurveyUpdate: React.PropTypes.func,
        isModule: React.PropTypes.bool,
        showAnalytics: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onPublishBtnClick: Utils.emptyFn,
            onSave: Utils.emptyFn,
            canEdit: true,
            onSurveyUpdate: Utils.emptyFn,
            isModule: true,
            showAnalytics: true
        };
    },

    getInitialState: function () {
        //var defaultTemplateId = (this.props.user.getDefaultSurveyTemplateId()) ? this.props.user.getDefaultSurveyTemplateId() : "";
        return {
            survey: null,
            isSavingSurvey: false,
            selectedBatchId: 0,
            moduleBatches: [],
            selectedTemplateId: "",
            availableTemplates: [],
            isAllSectionValid: true,
            evaluationId: "",
        }
    },

    componentDidMount: function () {
        if (this.props.isBatchesAvailable) {
            this.getModuleBatches();
        }
        if (!this.props.contextData.surveyId) {
            this.getSurveyTemplates();
        }
        this.getEvauationId();
    },

    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.templateNotSelected");
        return (<div
            className={"col-xs-12 col-md-8 col-md-offset-2 data-input-form classroom-creation classroom-survey-container"}>
            <div className={"col-xs-12 no-padding template-selector-container"}>
                {this.renderTemplatesOptions()}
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

    renderTemplatesOptions: function () {
        var toRender = "";
        if (!this.props.contextData.surveyId && this.state.availableTemplates.length > 0) {
            var templateOptions = this.state.availableTemplates.map(function (template) {
                return {value: template.surveyId, label: template.feedbackName};
            });
            toRender = (<div className={"col-xs-6 col-xs-offset-3 template-selector"}>
                <div className={"input-label-item"}>
                    {S.getLocaleText("skillDetailedView.creation.surveyTemplateLabel")}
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

    showData: function () {
        if (this.isAnyOneBatchIsCompleted() && (this.props.contextData.surveyId && this.props.contextData.surveyId !== "") && this.props.showAnalytics) {
            var batchSelector = "", containerCls = (this.state.moduleBatches.length > 1) ? "with-batch" : "";
            if (this.state.moduleBatches.length > 1) {
                batchSelector = (<div className={"col-xs-4 col-xs-offset-4 data-input-form batch-selector-container"}>
                    <div className={"input-label-item"}>
                        {S.getLocaleText("common.batch")}
                    </div>
                    {this.renderBatchSelector()}
                </div>);
            }
            var requestUrl = "api/module/getSurveyResponses/{0}/{1}/{2}?isModule={3}".format(this.props.contextData.surveyId, this.props.isModule ? this.props.contextData.moduleId : this.props.contextData.journeyId, this.state.selectedBatchId, this.props.isModule);
            return (<div className={"survey-analytics-container " + containerCls}>
                {batchSelector}
                <SkilltronUI.view.survey.SurveyQuestionsAnalytics key={this.state.selectedBatchId}
                                                                  requestUrl={requestUrl}
                                                                  contextType={this.props.isModule ? Skilltron.model.Survey.EvaluationContextTypes.MODULE : Skilltron.model.Survey.EvaluationContextTypes.JOURNEY}
                                                                  moduleId={this.props.isModule ? this.props.contextData.moduleId : this.props.contextData.journeyId}
                                                                  canEdit={this.props.canEdit}
                                                                  user={this.props.user}
                                                                  surveyId={this.props.contextData.surveyId}
                                                                  evaluationId ={this.state.evaluationId}/>
            </div>);
        } else {
            if (this.isAnyOneBatchIsCompleted() && this.props.contextData.surveyId === "") {
                return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                                       iconCls="icon-module2"
                                                       displayMsg={S.getLocaleText("skillDetailedView.creation.emptySurveyMessage")}
                                                       displayAddBtn={false}/>
            }
            var saveBtnLabel = (this.state.isSavingSurvey) ? S.getLocaleText("skillDetailedView.creation.savingLabel") : S.getLocaleText("common.saveButton");
            var saveBtn = "", publishBtn = "", previewBtn = "",
                isDraft = ((this.props.isModule && this.props.contextData.isDraft()) || (!this.props.isModule && this.props.contextData.canEditJourney())),
                buttonContainerCls = "creation-btns highlighted";
            var disableCls = (this.props.canEdit) ? "" : "disable-edit";
            if (this.isSaveNeeded() && this.props.canEdit) {
                saveBtn = <AppButton buttonLabel={saveBtnLabel}
                                     buttonCls="classroom-main-btn"
                                     disabled={!this.isSurveyFormValid() || this.state.isSavingSurvey || !this.state.isAllSectionValid}
                                     buttonIconCls="icon-save" clickHandler={this.createSurvey}/>;
            } else if (isDraft && this.props.canEdit) {
                publishBtn =
                    <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.publishmodule")}
                               buttonCls="classroom-main-btn"
                               buttonIconCls="icon-publish"
                               clickHandler={this.onPublishModule}/>;
            }
            if (this.state.survey && !this.state.survey.isNew) {
                previewBtn = <AppButton buttonLabel={S.getLocaleText("common.preview")}
                                        buttonCls="classroom-main-btn preview-btn cta-button"
                                        disabled={this.state.survey.isNew}
                                        buttonIconCls="icon-preview" clickHandler={this.previewSurvey}/>
            }

            var formBtns = (this.props.canEdit) ?
                <div className={"text-center buttons-ctr " + buttonContainerCls}
                     disabled={this.state.isSavingSurvey}>
                    {saveBtn}
                    {/*{publishBtn}*/}
                    {previewBtn}
                </div> : "";

            containerCls = "col-xs-12 col-md-8 col-md-offset-2";
            if (!this.props.isModule) {
                containerCls = "col-xs-12 ";
            }

            return <div
                className={"data-input-form classroom-creation classroom-survey-container " + containerCls}>
                <div className={"col-xs-12 no-padding template-selector-container " + disableCls}>
                    {this.renderTemplatesOptions()}
                </div>
                <div className="col-xs-12 no-padding form-heading">
                    <AppIcon
                        iconCls={"icon-survey"}/>
                    {S.getLocaleText("skillDetailedView.creation.surveyCreationLabel").format(this.props.contextData.name)}
                </div>
                {this.renderSurveyQuestionList()}
                {formBtns}
            </div>;
        }
    },

    previewSurvey: function () {
        var iframeAttributes = {};
        iframeAttributes.src = this.state.survey.display;

        return Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls="live-class-alert-overlay contact-us-section survey-preview-overlay">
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

    onPublishModule: function () {
        this.props.onPublishBtnClick(1);
    },

    isAnyOneBatchIsCompleted: function () {
        if (this.props.isBatchesAvailable) {
            var completedBatches = this.state.moduleBatches.filter(function (batch) {
                return batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED;
            }, this);
            return completedBatches.length > 0;
        } else {
            return (((this.props.isModule && !this.props.contextData.isDraft()) || (!this.props.isModule && !this.props.contextData.canEditJourney())) && this.props.contextData.surveyId);
        }
    },

    isSaveNeeded: function () {
        return JSON.stringify(this.state.survey) !== JSON.stringify(this.state.surveyMirror);
    },

    onSurveyTitleChange: function (title) {
        var survey = this.state.survey;
        survey.title = title;
        this.setState({
            survey: survey
        });
    },

    isSurveyFormValid: function () {
        return (this.state.survey.title !== "" && this.state.survey.fields.length > 0 && !(this.state.survey.fields.length === 1 && !this.isValidNewQuestion(this.state.survey.fields[0])));
    },

    onQuestionUpdate: function(){
        var isupdatedSurveyValid = this.checkWhetherSectionsValid();
        if(this.state.isAllSectionValid !== isupdatedSurveyValid){
            this.setState({
                isAllSectionValid: isupdatedSurveyValid
            })
        }
    },

    checkWhetherSectionsValid: function() {
        var groupedSurvey = this.state.survey?.fields.filter(filed => filed?.type === "group");
        if(groupedSurvey?.length > 0){
            var isValid = groupedSurvey.every(survey => {
                var fileds = survey?.properties?.fields;
                return survey.title !== "" && fileds?.length > 0 && !(fileds?.length === 1 && !this.isValidNewQuestion(fileds[0]))
            })
            return isValid;
        }
        return true;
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


        var surveyUrl = "api/module/createSurvey/{0}?isModule={1}".format(this.props.isModule ? this.props.contextData.moduleId : this.props.contextData.journeyId, this.props.isModule);
        if (!this.state.survey.isNew) {
            surveyUrl = "api/module/updateSurvey/{0}".format(this.state.survey.id);
        }

        var survey = JSON.parse(JSON.stringify(this.state.survey));
        survey = this.filterObject(survey, "id");
        survey = this.filterObject(survey, "isNew");
        survey = this.filterObject(survey, "audienceCompleted")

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
                me.props.contextData.setSurveyId(response.id);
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
    getEvauationId: function () {
        var me=this;
        var entityId = this.props.contextData.moduleId || this.props.contextData.journeyId
        var entityType = this.props.contextData.moduleId? Skilltron.model.Survey.EvaluationContextTypes.MODULE : Skilltron.model.Survey.EvaluationContextTypes.JOURNEY;
        var evalutation =  new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationIdOfEntity?entityId={0}&evaluationType={1}").format( entityId,entityType ),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var evaluationDetail = JSON.parse(data);
                    me.setState({evaluationId: evaluationDetail?.evaluationId || ""}, function () {
                        me.getSurveyDetail();
                    });
                }
            })
            evalutation.submitRequest();
    },

    getSurveyDetail: function () {
        var me = this;
        if (this.props.contextData.surveyId && this.props.contextData.surveyId !== "") {
            if (!this.isAnyOneBatchIsCompleted()) {
                var updateMetaInfoOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.props.contextData.surveyId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        data = JSON.parse(JSON.parse(data));
                        if (typeof data.fields === "undefined") {
                            data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                        } else if (me.canEdit()) {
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
                        });
                    }
                });
                updateMetaInfoOperation.submitRequest();
            } else {
                me.setState({loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE});
                /*var getSurveyResponsesOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSurveyResponses/{0}/{1}").format(this.props.contextData.surveyId, this.state.selectedBatchId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        data = JSON.parse(data);
                    }
                });
                getSurveyResponsesOperation.submitRequest();*/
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
                        } else if (me.props.contextData?.state === Skilltron.model.skill.SkillModule.States.DRAFT || (me.props.contextData?.journeyId > 0 && (!me.props.contextData.isPublished || me.props.contextData.surveyId === ""))) {
                            data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                        }
                        data.isNew = true;
                        data.display = data._links.display;
                        var survey = new Skilltron.model.Survey(data);
                        var surveyMirror = Object.assign({}, survey);
                        /*surveyMirror.fields = surveyMirror.fields.map(function (field) {
                            return Object.assign({}, field);
                        });*/
                        survey.fields = survey.fields.map(function (field) {
                            field = new Skilltron.model.SurveyQuestion(field);
                            return field;
                        });

                        me.setState({
                            survey: survey,
                            /*surveyMirror: surveyMirror,*/
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }
                });
                getTemplateOperation.submitRequest();
            } else {
                var survey = new Skilltron.model.Survey({
                    isNew: true,
                    title: S.getLocaleText("skillDetailedView.creation.newSurveyTitle").format(this.props.contextData.name.replace(/(\r\n|\n|\r)/gm, ""))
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
                /*this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });*/
            }
        }
    },

    canEdit: function () {
        return (this.props.isModule && (this.props.contextData.state === Skilltron.model.skill.SkillModule.States.DRAFT
            || this.props.contextData.isReopened)) || (!this.props.isModule && this.props.canEdit);
    },

    renderSurveyQuestionList: function () {
        var surveyList = [], isModuleCompleted = this.isAnyOneBatchIsCompleted();
        var surveyQuestions = (this.state.survey !== null && typeof this.state.survey.fields !== "undefined") ? this.state.survey.fields : [];
        var disableCls = (this.props.canEdit) ? "" : " disable-edit ";
        surveyQuestions.forEach(function (surveyQuestion, index) {
            if (!(surveyQuestion.isNew && isModuleCompleted)) {
                surveyList.push(<SkilltronUI.view.survey.SurveyQuestionItem key={surveyQuestion.id}
                                                                            isReadOnly={!this.canEdit()}
                                                                            questionIndex={index + 1}
                                                                            question={surveyQuestion}
                                                                            onDelete={this.removeQuestionFromSurvey}
                                                                            onQuestionUpdate={this.onQuestionUpdate}
                                                                            onSave={this.addQuestionToSurvey}/>);
            }
        }, this);

        var withBatchOrTemplateCls = (!this.props.contextData.surveyId && this.state.availableTemplates.length > 0) ? " with-batch " : "";

        return <div className={"survey-question-list " + disableCls + withBatchOrTemplateCls}>
            {surveyList}
        </div>;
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
        },()=>{
            this.onQuestionUpdate();
        });
    },

    removeQuestionFromSurvey: function (qusetionToDelete) {
        var survey = this.state.survey;
        var deletedQuestion = survey.fields.findAndRemove(function (question) {
            return question.id === qusetionToDelete.id;
        });
        if(survey.fields.length === 1 && !this.isValidNewQuestion(survey.fields[0])){
            Skilltron.app.AppHelper.showToast({
                toastText: S.getLocaleText("skillDetailedView.creation.emptySurvey")
            });
        }
        if (deletedQuestion) {
            this.setState({
                survey: survey
            });
        }
    },
    getSurveyTemplates: function () {
        var me = this;
        // By default Self paced
        var surveyContextType = Skilltron.model.Survey.SurveyContextTypes.SELFPACED_MODULE;
        if (this.props.isModule && this.props.contextData.isLiveModule()) {
            surveyContextType = Skilltron.model.Survey.SurveyContextTypes.LIVE_MODULE;
        }
        if (!this.props.isModule) {
            surveyContextType = Skilltron.model.Survey.SurveyContextTypes.JOURNEY;
        }
        var getTemplatesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSurveyTemplates/{0}".format(surveyContextType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var templates = JSON.parse(data);
                me.setState({
                    availableTemplates: templates,
                    selectedTemplateId: (templates.length > 0) ? templates[0].surveyId : ""
                }, function () {
                    me.getSurveyDetail();
                });
            }
        });
        getTemplatesOperation.submitRequest();
    }
});
