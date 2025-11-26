Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.survey");

SkilltronUI.view.survey.SurveyAuthoringManager = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        contextData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        onSave: React.PropTypes.func,
        onSurveyUpdate: React.PropTypes.func,
        user: React.PropTypes.object,
        surveyType: React.PropTypes.number,
        onClose: React.PropTypes.func,
        evaluationId: React.PropTypes.number,
        isSurveyAvailableWithQuestion: React.PropTypes.bool,
        showPreview: React.PropTypes.bool,
        isDraft: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onSave: Utils.emptyFn,
            canEdit: true,
            onSurveyUpdate: Utils.emptyFn,
            onClose: Utils.emptyFn,
            evaluationId: 0,
            isSurveyAvailableWithQuestion: false,
            showPreview: false,
            isDraft: false
        };
    },

    getInitialState: function () {
        return {
            availableTemplates: [],
            selectedTemplateId: 0,
            surveyFormUpdateKey: new Date().valueOf(),
            templatesRenderUpdateKey: new Date().valueOf()
        }
    },

    componentDidMount: function () {
        if (this.props.evaluationId > 0) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        } else {
            this.fetchTemplatesForEntity();
        }
    },

    showEmptyData: function () {
        return (<div
            className={"col-xs-12 col-md-8 col-md-offset-2 data-input-form classroom-creation classroom-survey-container"}>
            <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                            iconCls="icon-module2"
                                            displayMsg={S.getLocaleText("common.noItemsDisplay")}
                                            displayAddBtn={false}/>
        </div>)
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.modulesurveyFetching");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container "
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showData: function () {
        var iFrameCls = this.canRenderTemplateSelector() ? " with-template-selector" : "";
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        return <div className={"data-input-form classroom-creation classroom-survey-container survey-authoring-container"} key={this.state.templatesRenderUpdateKey}>
            {this.renderSurveyTemplateSelector()}
            <div className={"evaluation-authoring-iframe-container {0}".format(iFrameCls)}>
                <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"evaluationsAdmin"}
                                                         key={this.state.surveyFormUpdateKey}
                                                         onMessageReceive={this.reactToEvaluationsMsgs}
                                                         pageUrl={peopleEvalConfig.evaluationsWebUrl}/>
            </div>
        </div>;
    },

    reactToEvaluationsMsgs: function (data) {
        data = data || {};
        var entityId = this.props.surveyType === Skilltron.model.Survey.EvaluationContextTypes.MODULE ? this.props.contextData.moduleId : this.props.contextData.journeyId;
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        var allowedContentLanguages = Skilltron.app.AppHelper.getAllowedContentLanguages(this.props.user.getAllowedContentLanguages());
        var isPreviewMode = false;
        var surveyContextType = this.getSurveyContextType();
        if(surveyContextType == Skilltron.model.Survey.SurveyContextTypes.JOURNEY)
        {
            isPreviewMode = this.props.isSurveyAvailableWithQuestion || this.props.showPreview;
        }
        else{
            isPreviewMode = !this.props.isDraft && !this.props.contextData.isDraft() || (this.props.contextData?.audienceCompleted && this.props.isSurveyAvailableWithQuestion) || this.props.showPreview;
        }


        switch (data.type) {
            case "evaluation-data-request":
                if (this.state.selectedTemplateId === 0) {
                    if (isPreviewMode) {
                        this.refs.evaluationsAdmin.sendMessage({
                            type: "module-survey-preview",
                            modulePreviewData: {
                                evaluationName: this.props.contextData.name,
                                description: this.props.contextData.description,
                                entityId: entityId,
                                evaluationId: this.props.evaluationId,
                                evaluationType: this.props.surveyType,
                                languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                                availableLanguages: JSON.stringify(allowedContentLanguages),
                                terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                                skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                                evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                                analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                                isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                                themeColor: themeColor
                            }
                        });
                    } else {
                        this.refs.evaluationsAdmin.sendMessage({
                            type: "module-survey-response",
                            moduleSurveyData: {
                                evaluationName: this.props.contextData.name,
                                description: this.props.contextData.description,
                                entityId: entityId,
                                evaluationId: this.props.evaluationId,
                                evaluationType: this.props.surveyType,
                                languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                                availableLanguages: JSON.stringify(allowedContentLanguages),
                                terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                                skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                                evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                                analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                                isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                                themeColor: themeColor
                            }
                        });
                    }
                }
                else {
                    this.refs.evaluationsAdmin.sendMessage({
                        type: "clone-survey-questions",
                        cloneSurveyQuestionData: {
                            evaluationName: this.props.contextData.name,
                            description: this.props.contextData.description,
                            entityId: entityId,
                            templateId: this.state.selectedTemplateId,
                            evaluationType: this.props.surveyType,
                            languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                            availableLanguages: JSON.stringify(allowedContentLanguages),
                            terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                            accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                            skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                            evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                            analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                            isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                            themeColor: themeColor
                        }
                    });
                }
                break;
            case "module-survey-question-saved":
                this.props.onSave(data);
                this.setState({
                    selectedTemplateId: 0
                });
                break;
            case "close-iframe":
                this.props.onClose();
                break;
            case "session-expired":
                this.props.onClose();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.sessionTimeOut"),
                    okButtonClickHandler: function () {
                        Skilltron.app.AppHelper.checkAndForceLogoutUser();
                    }
                });
                break;
        }
    },

    canRenderTemplateSelector: function () {
        return (this.props.contextData.evaluationId === 0 && this.state.availableTemplates.length > 0);
    },

    renderSurveyTemplateSelector: function () {
        var toRender = "";
        if (this.canRenderTemplateSelector()) {
            var templateOptions = this.state.availableTemplates.map(function (template) {
                return {value: template.evaluationId, label: template.feedbackName};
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
            surveyFormUpdateKey: new Date().valueOf(),
            selectedTemplateId: selectedTemplate.value
        });
    },

    getSurveyContextType: function() {
        var surveyContextType = Skilltron.model.Survey.SurveyContextTypes.SELFPACED_MODULE;
        if (this.props.surveyType !== Skilltron.model.Survey.EvaluationContextTypes.MODULE) {
            surveyContextType = Skilltron.model.Survey.SurveyContextTypes.JOURNEY;
        }
        else if (this.props.contextData.isClassRoomModule()) {
            surveyContextType = Skilltron.model.Survey.SurveyContextTypes.CLASSROOM_MODULE;
        }
        else if (this.props.contextData.isLiveModule()) {
            surveyContextType = Skilltron.model.Survey.SurveyContextTypes.LIVE_MODULE;
        }
        return surveyContextType;
    },

    fetchTemplatesForEntity: function () {
        var me = this;
        // By default Self paced
        var surveyContextType = me.getSurveyContextType();

        var getTemplatesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSurveyTemplates/{0}".format(surveyContextType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var templates = JSON.parse(data);
                me.setState({
                    availableTemplates: templates,
                    selectedTemplateId: (templates.length > 0) ? templates[0].evaluationId : 0,
                    surveyFormUpdateKey: new Date().valueOf(),
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getTemplatesOperation.submitRequest();
    },

    passTemplateToEvaluation: function () {
        var entityId = this.props.surveyType === Skilltron.model.Survey.EvaluationContextTypes.MODULE ? this.props.contextData.moduleId : this.props.contextData.journeyId;
        var allowedContentLanguages = Skilltron.app.AppHelper.getAllowedContentLanguages(this.props.user.getAllowedContentLanguages());
        this.refs.evaluationsAdmin.sendMessage({
            type: "clone-survey-questions",
            cloneSurveyQuestionData: {
                evaluationName: this.props.contextData.name,
                description: this.props.contextData.description,
                entityId: entityId,
                templateId: this.state.selectedTemplateId,
                evaluationType: this.props.surveyType,
                availableLanguages: JSON.stringify(allowedContentLanguages),
                languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("")
            }
        });
    }
});