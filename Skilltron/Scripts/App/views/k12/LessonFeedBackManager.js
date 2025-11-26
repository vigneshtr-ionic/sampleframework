Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");
SkilltronUI.view.LessonFeedBackManager = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        lesson: React.PropTypes.object,
        feedbackTitle: React.PropTypes.string,
        feedBack: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        onSave: React.PropTypes.func,
        courseId:React.PropTypes.number,
        user:React.PropTypes.object.isRequired
    },
    getDefaultProps: function () {
        return{
            courseId:0,
            onSave:Utils.emptyFn,
            onCancel:Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            survey: this.props.feedBack,
            isSavingSurvey: false,
            surveyMirror: null,
            feedbackFromTemplate:false,
            selectedFeedbackId:0
        }
    },

    componentDidMount: function () {
        if (!this.props.isLearner) {
            this.getFeedbackDetail();
        }
    },

    showEmptyData: function () {

    },

    showFetchingMessage: function () {
        return (<SkilltronUI.util.EmptyDataView ctrCls={"col-md-8 col-sm-8 topic-listing "}
                                                displayMsg={"Fetching feedback detail..."}
                                                iconCls="icon-listen"/>);
    },

    showData: function () {
        if (this.props.isLearner) {
            return this.renderSurveyAnswering();
        }
        else {
            return this.renderSurveyForm();
        }
    },

    renderSurveyAnswering: function () {
        return <div className="col-xs-12 col-md-8 activity-right-pane live-class-alert-overlay survey-section">
            <AppButton buttonCls="close-alert-button secondary-button"
                       buttonIconCls="icon-close-delete"
                       clickHandler={this.closeSurveyForm}/>
            <div className="user-alert full-height">
                <iframe src={this.props.feedBack.previewUrl} className="survey-iframe"/>
            </div>
        </div>;
    },

    renderSurveyForm: function () {
        var previewBtn = "", feedbackForm = "", dropDownList ="", dropDownItems = [];
        var saveBtn = <AppButton buttonLabel={"Save"}
                                 buttonCls="classroom-main-btn"
                                 disabled={!this.isSurveyFormValid() || this.state.isSavingSurvey}
                                 buttonIconCls="icon-save" clickHandler={this.state.feedbackFromTemplate ?this.createSurveyFromTemplate : this.createSurvey}/>;
        if (this.props.feedBack !== null && !this.props.feedBack.isNew) {
            previewBtn = <AppButton buttonLabel={"Preview"}
                                    buttonCls="classroom-main-btn" disabled={this.state.survey.isNew}
                                    buttonIconCls="icon-preview" clickHandler={this.previewSurvey}/>
        }
        if(this.state.feedbackFromTemplate){
            this.state.feedbackCollection.forEach(function (item) {
                dropDownItems.push({
                    value:item.feedbackId,
                    label:item.feedbackName
                });
            })
            dropDownItems.push({
                value:0,
                label:"Create Own Feedback"
            })
            dropDownList = (<SelectControl className="buzz-permission-dropdown"
                                          value={this.state.selectedFeedbackId}
                                          options={dropDownItems} onChange={this.updateSelectedFeedback}/>)

            feedbackForm = (<div className={"col-xs-12 noleft-padding feedback-name input-item template"}>
                <div className="input-label-item">
                    {"Choose feedback from template :"}
                </div>
                {dropDownList}
            </div>)
        }
        else{
            feedbackForm = (<div className={"form-wrapper"}>
                <div className="form-heading">
                    <AppIcon iconCls={"icon-survey"}/>{this.props.feedbackTitle}
                </div>
                <div className={"col-xs-12 noleft-padding feedback-name input-item "}>
                <div className="input-label-item no-padding ">
                {"Name of the Feedback:"}
        </div>
        <input type="text"
            className="no-padding feedback-name-input"
            onChange={this.onTitleChange}
            value={this.state.survey.title}/>
            <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field"/>
            </div>
                {this.renderFeedbackQuestionList()}</div>);
        }
        return (<div
            className={"col-md-8 col-sm-8 topic-listing  data-input-form feedback-container"}>
            {feedbackForm}
            <div className={"text-center buttons-ctr "}>
                <AppButton buttonLabel={"Cancel"}
                           buttonCls="secondary-button classroom-main-btn"
                           disabled={this.state.isSavingSurvey}
                           buttonIconCls="icon-close-delete" clickHandler={this.props.onCancel}/>
                {saveBtn}
                {previewBtn}
            </div>
        </div>);
    },

    previewSurvey: function () {
        var iframeAttributes = {};
        iframeAttributes.src = this.props.feedBack.previewUrl;
        return Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    <div className="user-alert full-height">
                        <iframe {...iframeAttributes} className="contact-us-iframe"/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    createSurveyFromTemplate:function(){
        var me =this;
        var selectedFeedback = null;
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Creating Feedback"
        });
        this.state.feedbackCollection.forEach(function (item) {
            if(item.feedbackId == this.state.selectedFeedbackId){
                selectedFeedback = item;
            }
        }, this);
        var getTypeFormRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(selectedFeedback.surveyId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(JSON.parse(data));
                if (typeof data.fields === "undefined") {
                    data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                }
                else {
                    data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                }
                data.isNew = true;
                data.display = data._links.display;
                var survey = new Skilltron.model.Survey(data);
                var surveyMirror = Object.assign({}, survey);
                survey.fields = survey.fields.map(function (field) {
                    field = new Skilltron.model.SurveyQuestion(field);
                    if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE) {
                        var choicesOptions = Skilltron.model.SurveyQuestion.QuestionTypeOptions.filter(function (typeOption) {
                            return typeOption.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE;
                        });
                        var choicesOfQuestion = choicesOptions.find(function (option) {
                            return option.choices.length === field.properties.choices.length;
                        });
                        field.properties.choices = choicesOfQuestion.choices;
                    }
                    return field;
                });
                me.setState({
                    survey:survey,
                    surveyMirror:surveyMirror
                }, function () {
                     me.createSurvey();
                })
            }
        });
        getTypeFormRequest.submitRequest();

    },

      createSurvey: function () {
        var me = this;
        this.setState({
            isSavingSurvey: true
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
        }
        else {
            lastQuestion.isNew = false;
        }

        this.checkAndRemoveInvalidGroupQuestions();


        var surveyUrl = "api/lessonplanning/createFeedback";
        if (!this.state.survey.isNew) {
            surveyUrl = "api/lessonplanning/updateSurvey";
        }
        var survey = this.state.survey;
        var surveyId = (survey.isNew) ? survey.surveyId : this.props.feedBack.surveyId;
        var feedBackRequest = {
            feedbackSurveyRequest: survey,
            lessonFeedback: {
                contextId: this.props.lesson.lessonId,
                surveyId: surveyId,
               // feedbackName: Skilltron.app.TerminologyHelper.curateTerms("Batch Survey for " + this.props.user.getFullName() + " " + this.state.survey.title)
                feedbackName: this.state.survey.title
            }
        };
        if(this.props.feedBack && this.props.feedBack.feedbackId){
            feedBackRequest.lessonFeedback.feedbackId =this.props.feedBack.feedbackId;
        }
        var createNewSurveyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(surveyUrl),
            parameterString: JSON.stringify(feedBackRequest),
            callback: function (response) {
                response = JSON.parse(response);
                if (response.lessonFeedback.previewUrl !== "") {
                    survey.display = me.state.survey.display;
                }
                survey.setSurveyId(response.lessonFeedback.surveyId);
                me.props.onSave(response);
                survey.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                var surveyMirror = Object.assign({}, survey);
                surveyMirror.fields = surveyMirror.fields.map(function (field) {
                    return Object.assign({}, field);
                });
                me.setState({
                    surveyMirror: surveyMirror,
                    isSavingSurvey: false,
                    feedbackFromTemplate:false
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        createNewSurveyOperation.submitRequest();
    },
    updateSelectedFeedback:function(selectedItem){
        if(selectedItem.value ==0){
            var survey = new Skilltron.model.Survey({
                isNew: true,
                title: this.props.title
            });
            survey.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
            var surveyMirror = Object.assign({}, survey);
            surveyMirror.fields = [].concat(surveyMirror.fields);
            this.setState({
                feedbackFromTemplate:false,
                survey: survey,
                surveyMirror: surveyMirror,
                selectedFeedbackId:0
            });
        }
        else{
            this.setState({
                selectedFeedbackId:selectedItem.value
            })
        }

    },
    checkAndRemoveInvalidGroupQuestions: function (surveyQuestions) {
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
                    }
                    else {
                        lastQuestion.isNew = false;
                        if (typeof lastQuestion.properties === "undefined") {
                            lastQuestion.properties = {description: ""};
                        }
                    }
                    groupFields.forEach(function (gField) {
                        if (gField.properties.choices) {
                            gField.properties.choices.forEach(function (choice) {
                                delete choice.id;
                                delete choice.ref;
                            });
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

    renderFeedbackQuestionList: function () {
        var surveyList = [], isModuleCompleted = false;
        var surveyQuestions = (this.state.survey !== null && typeof this.state.survey.fields !== "undefined") ? this.state.survey.fields : [];
        surveyQuestions.forEach(function (surveyQuestion, index) {
            surveyList.push(<SkilltronUI.view.survey.SurveyQuestionItem key={surveyQuestion.id}
                                                                        isReadOnly={isModuleCompleted}
                                                                        questionIndex={index + 1}
                                                                        question={surveyQuestion}
                                                                        onDelete={this.removeQuestionFromSurvey}
                                                                        onSave={this.addQuestionToSurvey}/>);
        }, this);
        return <div className={"survey-question-list"}>
            {surveyList}
        </div>;
    },

    onTitleChange: function (e) {
        var value = e.currentTarget.value;
        var survey = this.state.survey;
        survey.title = value;
        this.setState({
            survey: survey
        });
    },

    isSurveyFormValid: function () {
        return (this.state.survey.title !== "" && this.state.survey.fields.length > 0)  || this.state.selectedFeedbackId != 0;
    },

    isValidNewQuestion: function (question) {
        return question.isNew && question.title !== "" && question.type !== "";
    },

    addQuestionToSurvey: function (questionToUpdate, isEdit, addNewQuestion) {
        var survey = this.state.survey;
        var questionIndexToUpdate = survey.fields.findIndex(function (question) {
            return question.id === questionToUpdate.id;
        }, this);
        questionToUpdate.isNew = false;
        if (questionIndexToUpdate !== -1) {
            survey.fields[questionIndexToUpdate] = questionToUpdate;
        }
        else {
            survey.fields.push(questionToUpdate);
        }
        if (!isEdit && addNewQuestion) {
            survey.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
        }
        this.setState({
            survey: survey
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
            });
        }
    },

    getFeedbackDetail: function () {
        var me = this;
        if (this.props.feedBack !== null) {
            var updateMetaInfoOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.props.feedBack.surveyId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    data = JSON.parse(JSON.parse(data));
                    if (typeof data.fields === "undefined") {
                        data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                    }
                    else {
                        data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                    }
                    data.isNew = false;
                    data.display = data._links.display;
                    var survey = new Skilltron.model.Survey(data);
                    var surveyMirror = Object.assign({}, survey);
                    surveyMirror.fields = [].concat(surveyMirror.fields);
                    me.setState({
                        survey: survey,
                        surveyMirror: surveyMirror,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
            });
            updateMetaInfoOperation.submitRequest();
        }
        else {
            var me = this;
            var getFeedbackCollectionRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/getProgramLevelFeedbacks/{0}").format(this.props.courseId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var response = JSON.parse(data)
                    if(response.length > 0){
                        var survey = new Skilltron.model.Survey({
                            isNew: true,
                            title: me.props.title
                        });
                        me.setState({
                            feedbackFromTemplate:true,
                            feedbackCollection:response,
                            survey: survey,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        })
                    }
                    else{
                        var survey = new Skilltron.model.Survey({
                            isNew: true,
                            title: me.props.title
                        });
                        survey.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                        var surveyMirror = Object.assign({}, survey);
                        surveyMirror.fields = [].concat(surveyMirror.fields);
                        me.setState({
                            feedbackFromTemplate:false,
                            survey: survey,
                            surveyMirror: surveyMirror,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }
                }
            });
            getFeedbackCollectionRequest.submitRequest();

        }
    }
});