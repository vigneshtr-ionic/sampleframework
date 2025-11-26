Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyQuestionsAnalytics = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        surveyId: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        includeBackButton: React.PropTypes.bool,
        onBack: React.PropTypes.func,
        requestUrl: React.PropTypes.string,
        entityId: React.PropTypes.number, // For now it represents batchID
        workSheetName: React.PropTypes.string,
        includeBatch: React.PropTypes.bool,
        chartType: React.PropTypes.string,
        summary: React.PropTypes.object,
        batches: React.PropTypes.array,
        onResponseRetrieved: React.PropTypes.func,
        differentiateColors: React.PropTypes.bool,
        canEdit: React.PropTypes.bool,
        moduleId: React.PropTypes.number,
        contextType: React.PropTypes.number,
        evaluationId: React.PropTypes.number,
        isUnSyncedSurvey: React.PropTypes.bool,
        moduleData: React.PropTypes.object
    },


    getDefaultProps: function () {
        return {
            requestUrl: "",
            ctrCls:"",
            surveyId: "",
            entityId: 0,
            onBack: Utils.emptyFn,
            summary: {},
            includeBackButton: false,
            workSheetName: "",
            chartType: "bar",
            includeBatch: false,
            batches: [],
            onResponseRetrieved: Utils.emptyFn,
            differentiateColors: true,
            canEdit: false,
            contextType: Skilltron.model.Survey.EvaluationContextTypes.MODULE,
            evaluationId: 0,
            isUnSyncedSurvey: true,
            moduleData:{}
        };
    },

    getInitialState: function () {
        return {
            answers: [],
            questions: [],
            isDownloading: false,
            surveyFormUpdateKey: new Date().valueOf().toString(),
            isAggregatedResponseAvailable: false,
            filteredDetails: {},
            isResponsesAvailable: false,
            evaluationId : 0
        }
    },
    componentDidMount: function () {
            this.syncTypeFormData();
    },
    componentWillReceiveProps: function () {
        if (this.props.user.isK12Segment()) {
            this.getQuestions();
        }
    },
    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"col-xs-12 class-room-view " + this.props.ctrCls}
                                               iconCls="icon-module2"
                                               displayMsg={S.getLocaleText("skillDetailedView.creation.emptySurveyResponseMessage")}
                                               btnIconCls={"icon-back"}
                                               btnLabel={S.getLocaleText("common.goBack")}
                                               onAdd={this.props.onBack}
                                               displayAddBtn={this.props.includeBackButton}/>;
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.fetchingSurveyResponseMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls={"col-xs-12 class-room-view " + this.props.ctrCls}
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showData: function () {
        var analyticsDisplay = [];
        this.state.questions.forEach(function (question, index) {
            /* if (question.answers.length > 0 || (question.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP)) {*/
            analyticsDisplay.push(<div className="question-container" key={question.id}>
                <SkilltronUI.view.survey.SurveyQuestionAnalyticsItem serial={index + 1}
                                                                     differentiateColors={this.props.differentiateColors}
                                                                     chartType={this.props.chartType}
                                                                     isAggregatedResponseAvailable={this.state.isAggregatedResponseAvailable}
                                                                     questionItem={question}/></div>);
            // }
        }, this);
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var responsesCount = this.state.questions?.length>0 ? this.state.questions[0].audienceCompleted : 0;
        const isResponsesAvailable = this.state.isResponsesAvailable ?? true
        return <div
            className={"col-xs-12 col-md-10 col-md-offset-1 data-input-form classroom-creation analytics-container " + this.props.ctrCls}>

            <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"evaluationsAnalytics"}
                                                         key={this.state.surveyFormUpdateKey}
                                                         onMessageReceive={this.reactToEvaluationsMsgs}
                                                         pageUrl={peopleEvalConfig.evaluationsWebUrl}

                                                         />
            <div className={"button-ctr analytics-export-btn"}>
                {(isResponsesAvailable && this.props.canEdit) ? <AppButton buttonCls={"export-btn hidden-md hidden-xs"}
                                                                         buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                                                         disabled={this.state.isDownloading}
                                                                         buttonIconCls="icon-importnexport"
                                                                         clickHandler={this.exportResultToExcel}/> : ""}
                {this.props.includeBackButton && <AppButton buttonCls={"export-btn"}
                                                            buttonIconCls={"icon-back"}
                                                            buttonLabel={"common.goBack"}
                                                            clickHandler={this.props.onBack}/>}
            </div>
        </div>
    },

    reactToEvaluationsMsgs : function (data) {
        data = data || {};
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        var isClassRoom = this.props.moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        if(data.type === "evaluation-data-request"){
            this.refs.evaluationsAnalytics.sendMessage({
                type: "survey-analytics-response",
                surveyAnalyticsData: {
                    contextData: JSON.parse(JSON.stringify(this.props.moduleData)),
                    evaluationId: this.props.evaluationId || this.state.evaluationId,
                    surveyAnalyticsConfig: { 
                        autoGenerateRunDescription: !isClassRoom,
                        showRunForIndividual: isClassRoom  
                    },
                    evaluationType: Skilltron.model.Survey.EvaluationContextTypes.MODULE,
                    terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                    languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                    accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                    skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                    evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                    analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                    isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                    themeColor: themeColor
                }
            });
        }
        else if(data.type === "filter-survey-request"){
            this.setState({
                filteredDetails: data.filteredDetails
            })
        }
        else if(data.type == "survey-response-available"){
         this.setState({isResponsesAvailable: data.isResponsesAvailable});
        }
    },

    exportResultToExcel: function () {
        var request = Utils.extend({}), params = Utils.extend({});
        var summary = {};
        var exportTitle= S.getLocaleText("common.Analytics.moduleName");
        var {filteredDetails} = this.state;
        summary[exportTitle] = this.props.moduleData.name;
        params.entityId = this.props.moduleId;
        params.contextType = this.props.contextType;
        params.runEntityId = filteredDetails?.runEntityId || 0;
        params.userId = filteredDetails?.userId || 0;
        params.timeZoneOffsetInMins = -(new Date().getTimezoneOffset());
        request.urlWithParams = "{0}?{1}".format(Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/downloadEvaluationResponsesByUserForEntity"), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, []));
        request.bodyParams = {
            "workSheetName": (this.props.workSheetName) ? this.props.workSheetName : "FeedbackAnalytics".format(moment(new Date()).format("MM-DD-YYYY HH:MM")),
            "fileName": "{0}-{1}.xlsx".format("feedback-analytics", Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
            "summary": summary
        };
        this.getExcelExport(request);
    },

    checkAndAddBatchInformationToColumns: function (newRow, batchId) {
        var userBatch = this.props.batches.find(function (batch) {
            return batch.batchId === batchId;
        });
        var instructors = "";
        if (userBatch) {
            if (userBatch.batchInstructors.length > 0) {
                var instructorNames = userBatch.batchInstructors.map(function (instructor) {
                    return instructor.instructorName;
                });
                instructors = instructorNames.join(", ");
                newRow["instructors"] = instructors;
            }
            newRow["batchName"] = "{0}".format(userBatch.batchName);
            newRow["batchStartDate"] = moment(userBatch.batchStartDate).format("MMM D, Y hh:mm A");
            newRow["batchEndDate"] = moment(userBatch.batchEndDate).format("MMM D, Y hh:mm A");

        }
        return newRow;
    },

    getQuestionText: function (questionId) {
        var questionText = "";
        this.state.questions.forEach(function (question) {
            if (question.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                var questionEntry = question.properties.fields.find(function (field) {
                    return field.id === questionId;
                });
                if (questionEntry) {
                    questionText = questionEntry.title;
                }
            } else if (question.id === questionId) {
                questionText = question.title;
            }
        });
        return questionText;
    },

    getSurveyResponses: function () {
        var me = this;
        var getSurveyResponsesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(this.props.requestUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                var questions = me.state.questions, answerData = [];
                var uniqueSubmissions = [];
                data.items.forEach(function (item) {
                    var existingSubmission = uniqueSubmissions.find(function (submission) {
                        return submission.webhookParams.userId === item.webhookParams.userId;
                    });
                    if (me.props.entityId === 0 || !existingSubmission) {
                        uniqueSubmissions.push(item);
                    }
                });
                if (uniqueSubmissions.length > 0) {
                    uniqueSubmissions.map(function (item) {
                        if (typeof item.hidden.token !== "undefined") {
                            if (item.answers !== null) {
                                answerData.push(item.answers);
                                questions.forEach(function (question) {
                                    var answers = [];
                                    if (question.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP
                                        && typeof question.properties.fields !== "undefined") {
                                        question.properties.fields.forEach(function (field) {
                                            var fieldAnswers = [];
                                            if (typeof field.answers !== "undefined") {
                                                fieldAnswers = field.answers;
                                            }
                                            item.answers.forEach(function (answer) {
                                                if (field.id === answer.field.id) {
                                                    fieldAnswers.push(answer);
                                                }
                                            });
                                            field.answers = fieldAnswers;
                                        });
                                        question.audienceCompleted = item.audienceCompleted;
                                    }
                                    if (typeof question.answers !== "undefined") {
                                        answers = question.answers;
                                    }

                                    item.answers.forEach(function (answer) {
                                        if (item.webhookParams !== null) {
                                            answer.userId = item.webhookParams.userId;
                                            answer.userName = item.webhookParams.userName;
                                            answer.userFullName = item.webhookParams.userFullName;
                                            answer.batchName = (item.webhookParams.batchName) ? item.webhookParams.batchName : "";
                                            answer.webhookParams = item.webhookParams;
                                        }
                                        if (question.id === answer.field.id) {
                                            var existingAnswer = answers.find(function (answerRecord) {
                                                return answer.userName === answerRecord.userName;
                                            });
                                            if (me.props.entityId === 0 || !existingAnswer) {
                                                answers.push(answer);
                                            }
                                        }
                                    });
                                    question.answers = answers;
                                });
                            }
                        }
                    });
                } else {
                    questions.forEach(function (question) {
                        if (question.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP
                            && typeof question.properties.fields !== "undefined") {
                            question.properties.fields.forEach(function (field) {
                                field.answers = [];
                            });
                        } else {
                            question.answers = [];
                        }
                    });
                }
                me.setState({
                    questions: questions,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    me.props.onResponseRetrieved(data.items);
                });
            }
        });
        getSurveyResponsesOperation.submitRequest();
    },

    getQuestions: function () {
        var me = this;
        if (this.props.surveyId !== "") {
            var updateMetaInfoOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.props.surveyId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    data = JSON.parse(JSON.parse(data));
                    var fields = [];
                    if (typeof data.fields !== "undefined") {
                        fields = data.fields.map(function (field) {
                            return new Skilltron.model.SurveyQuestion(field);
                        });
                        me.setState({
                            questions: fields,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                        }, function () {
                            me.getSurveyResponses()
                        });
                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        });
                    }
                }
            });
            updateMetaInfoOperation.submitRequest();
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
        }
    },

    syncTypeFormData: function () {
        var me = this;
        me.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    getGroupedDataFields: function (aggregatedDataFields) {
        var groupedData = aggregatedDataFields.groupBy(function (field) {
            return field.groupName;
        });
        var groupedDataResult = [];
        groupedData.forEach(function (data) {
            let {audienceCompleted} = _.maxBy(data.values,(surveyQuestion) => surveyQuestion.audienceCompleted)
            if (JSON.parse(data.key)) {
                groupedDataResult.push({
                    title: JSON.parse(data.key),
                    type: "group",
                    countValue: data.values[0].countValue,
                    properties: {fields: data.values},
                    audienceCompleted
                })
            }
            else {
                if (data.values.length > 0) {
                    data.values.reverse().forEach(function (subData) { // We have to show ungrouped data's top, So before that we are reversing the array objects
                        groupedDataResult.unshift(subData)
                    });
                }
            }
        });
        return groupedDataResult;
    },

    getAggregateValues: function (field) {
        var aggregateField = {};
        aggregateField.title = field.question;
        aggregateField.id = field.externalQuestionId;
        aggregateField.answers = field.countValueOfChoices;
        aggregateField.countValue = field.countValue;
        aggregateField.groupName = field.groupName;
        aggregateField.audienceCompleted = field.audienceCompleted;
        switch (field.questionType) {
            case 1:
                aggregateField.type = Skilltron.model.SurveyQuestion.QuestionTypes.RATING;
                aggregateField.properties = {
                    steps: field.countValueOfChoices.length,
                    shape: "star",
                    avgValue: field.avgValue
                };
                break;
            case 2:
                aggregateField.type = Skilltron.model.SurveyQuestion.QuestionTypes.YESNO;
                break;
            case 3:
                aggregateField.type = Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE;
                aggregateField.properties = {choices: field.countValueOfChoices};
                break;
            case 4:
                aggregateField.type = Skilltron.model.SurveyQuestion.QuestionTypes.SHORT_DESCRIPTIVE;
                aggregateField.answers = field.allResponseTexts;
                break;
        }
        return aggregateField;
    }
});
