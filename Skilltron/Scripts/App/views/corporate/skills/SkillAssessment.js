Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.SkillAssessment = React.createClass({
    displayName: "SkillAssessment",

    propTypes: {
        skill: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        isLoading: React.PropTypes.bool,
        updateSkill: React.PropTypes.func,
        isFullScreenView: React.PropTypes.bool,
        onCheckingExternalPageLoad: React.PropTypes.func,
        onGettingAssessmentScore: React.PropTypes.func,
        onAssessmentCompleted: React.PropTypes.func,
        setAssessmentPopupOpenStatus: React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            isLoading: true,
            updateSkill: Utils.emptyFn,
            isFullScreenView: false,
            onCheckingExternalPageLoad: Utils.emptyFn,
            systemGeneratedJourneys: [],
            onGettingAssessmentScore: Utils.emptyFn,
            onAssessmentCompleted: Utils.emptyFn,
            setAssessmentPopupOpenStatus: Utils.emptyFn,
        };
    },

    getInitialState: function () {
        return {
            skill: this.props.skill,
            toShowAssessmentView: false,
            isAssessmentLoading: false,
            assessmentPopupCloseChecker: 0,
        };
    },

    componentWillUnmount: function () {
        clearInterval(this.state.assessmentPopupCloseChecker);
    },

    render: function () {
        var isLoading = this.props.isLoading,
            skill = this.props.skill,
            me = this;
        var renderAssessment = "",
            renderAssessmentLoader = "";
        if (
            !isLoading &&
            this.state.toShowAssessmentView &&
            this.state.skill.assessmentType !== AssessmentTypes.MERCER_METTL
        ) {
            renderAssessment = (
                <div className="Personalized-Skills-Listing-View-ctr">
                    <SkilltronUI.view.admin.ExternalPageView
                        user={this.props.user}
                        ctrCls="micro-experience-external-page-iframe"
                        onMessageReceive={this.reactToMessage}
                        pageUrl={this.getMicroAppUrlToLoad()}
                        ref={"feedbackApp"}
                    />
                </div>
            );
        }

        if (!isLoading && this.state.isAssessmentLoading) {
            renderAssessmentLoader = (
                <div
                    className="loading-assessment-view"
                    onClick={function (e) {
                        e.stopPropagation();
                    }}
                >
                    <div className="loading-spinner" />
                    {S.getLocaleText("common.loading")}
                </div>
            );
        }

        return (
            <div>
                {renderAssessment}
                {renderAssessmentLoader}
            </div>
        );
    },

    updateSkill: function (skill, callback) {
        this.setState({ skill }, callback);
    },

    openAssessmentAfterUpdate: function (assessmentConfig) {
        this.updateSkill(
            {
                ...assessmentConfig,
                assessmentType:
                    SkilltronUI.view.corporate.skills.SkillAssessment
                        .AssessmentTypes[assessmentConfig.assessmentType],
            },
            this.openAssessment
        );
    },

    openAssessment: function () {
        var isAssessmentDataAvailable = !!this.state.skill.assessmentId,
            me = this;
        this.setState(
            {
                isAssessmentLoading: !isAssessmentDataAvailable,
                toShowAssessmentView: isAssessmentDataAvailable,
            },
            function () {
                if (me.state.toShowAssessmentView) {
                    me.checkIfNeedToLoadExternalUrlAndLoad();
                }
            }
        );

        if (
            !isAssessmentDataAvailable &&
            this.state.skill.assessmentType !== AssessmentTypes.MERCER_METTL
        ) {
            var redirectUrl = undefined,
                callbackUrl = undefined,
                skill = this.state.skill;
            if (
                this.state.skill.assessmentType ===
                    AssessmentTypes.HACKEREARTH ||
                this.state.skill.assessmentType === AssessmentTypes.IMOCHA
            ) {
                redirectUrl = "{0}{1}#!/l/{2}/assessment".format(
                    window.location.origin,
                    window.location.pathname,
                    skill.skillId
                );
                redirectUrl = redirectUrl + "/{0}"; //assessmentId will be added from backend
                redirectUrl =
                    redirectUrl +
                    "/{0}/{1}".format(
                        this.state.skill.assessmentType,
                        this.props.isFullScreenView
                            ? 2
                            : this.props.isSkillAssessmentPage
                            ? 3
                            : 1
                    );
            }
            var assessmentDataReq = {
                assessmentType: this.state.skill.assessmentType,
                assessmentData: {
                    redirectUrl: redirectUrl,
                },
            };
            var createAssessment = new Heuristix.AjaxCaller({
                serviceUrl:
                    Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                        "api/skills/{0}/user/{1}/assessments".format(
                            this.state.skill.skillId,
                            this.props.user.userId
                        )
                    ),
                headers: [
                    {
                        name: "Access-Token",
                        value: Skilltron.app.StaticDataHelper.getDataFromCache(
                            "accessToken"
                        ),
                    },
                ],
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(assessmentDataReq),
                callback: function (data) {
                    var assessmentData = JSON.parse(data),
                        skill = me.state.skill;
                    skill.assessmentId = assessmentData.assessmentId;
                    skill.assessmentType = assessmentData.assessmentType;
                    skill.assessmentConfig = assessmentData.assessmentConfig;
                    skill.assessmentStatus = assessmentData.status;
                    skill.assessmentResult = assessmentData.assessmentResult;
                    skill.assessmentEntityId =
                        assessmentData.assessmentEntityId;

                    me.setState(
                        {
                            toShowAssessmentView: true,
                            isAssessmentLoading: false,
                            skill: skill,
                        },
                        function () {
                            me.props.updateSkill(skill, false);
                            me.checkIfNeedToLoadExternalUrlAndLoad();
                        }
                    );
                },
            });
            createAssessment.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var errorMsg = S.getLocaleText(
                        "connectivityHelper.somethingWentWrong"
                    );
                    var result = JSON.parse(responseText);
                    if (result.error === "SUBSCRIPTION_EXPIRED") {
                        errorMsg = S.getLocaleText(
                            "mySkillsView.messages.assessmentNotAvailable"
                        );
                    }
                    me.setState({
                        toShowAssessmentView: false,
                        isAssessmentLoading: false,
                    });
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: errorMsg,
                    });
                },
            });
        }

        if (
            this.state.skill.assessmentType === AssessmentTypes.MERCER_METTL &&
            !isAssessmentDataAvailable
        ) {
            const assessmentPopupUrl = Skilltron.app.AppHelper.getNavigationUrl(
                `/l/${this.state.skill.skillId}/assessmenttype/${AssessmentTypes.MERCER_METTL}`
            );
            const assessmentPopupWindow = window.open(
                assessmentPopupUrl,
                "_blank"
            );
            window.addEventListener(
                "message",
                (event) => {
                    if (
                        event.data &&
                        event.data.type === "assessment-created"
                    ) {
                        var assessmentData = event.data.assessmentData,
                            skill = {
                                ...me.state.skill,
                                assessmentId: assessmentData.assessmentId,
                                assessmentType: assessmentData.assessmentType,
                                assessmentConfig:
                                    assessmentData.assessmentConfig,
                                assessmentStatus: assessmentData.status,
                                assessmentResult:
                                    assessmentData.assessmentResult,
                                assessmentEntityId:
                                    assessmentData.assessmentEntityId,
                            };

                        me.setState(
                            {
                                skill,
                                isAssessmentLoading: false,
                            },
                            function () {
                                me.props.updateSkill(skill, false);
                            }
                        );
                    }
                },
                false
            );
            this.handleMercerMettlAssessmentLaunch(assessmentPopupWindow);
        }
    },

    handleMercerMettlAssessmentLaunch: function (assessmentPopupWindow) {
        const me = this;
        const assessmentPopupCloseChecker = setInterval(() => {
            if (assessmentPopupWindow?.closed) {
                clearInterval(assessmentPopupCloseChecker);
                this.setAssessmentPopupOpenStatus(false);
                me.state.skill?.assessmentId &&
                    me.completeAssessment({
                        assessmentId: me.state.skill.assessmentId,
                    });
            }
        }, 3000);
        this.props.setAssessmentPopupOpenStatus(true);
        me.setState({
            assessmentPopupCloseChecker,
        });
    },

    componentWillUnmount: function () {
        clearInterval(this.state.assessmentPopupCloseChecker);
    },

    completeAssessment: function (assessmentData) {
        this.setState({
            toShowAssessmentView: false,
            isAssessmentLoading: true,
        });
        var me = this;

        var completeAssessment = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                "api/skills/{0}/user/{1}/assessments/{2}/complete".format(
                    this.state.skill.skillId,
                    this.props.user.userId,
                    assessmentData.assessmentId
                )
            ),
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache(
                        "accessToken"
                    ),
                },
            ],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(assessmentData),
            callback: function (data) {
                var assessmentData = JSON.parse(data),
                    skill = me.state.skill;
                skill.assessmentId = assessmentData.assessmentId;
                skill.assessmentType = assessmentData.assessmentType;
                skill.assessmentConfig = assessmentData.assessmentConfig;
                skill.assessmentStatus = assessmentData.status;
                skill.assessmentResult = assessmentData.assessmentResult;
                skill.assessmentEntityId = assessmentData.assessmentEntityId;
                skill.competencyLevel =
                    JSON.parse(assessmentData.assessmentResult)
                        ?.competencyLevel || 0;

                me.setState(
                    {
                        skill: skill,
                        isAssessmentLoading: false,
                        loadingState:
                            SkilltronUI.mixin.DataFetchAndDisplayMixin
                                .DataLoadingStates.FETCHING,
                    },
                    function () {
                        this.props.onAssessmentCompleted();

                        if (skill.assessmentStatus != 1) {
                            me.props.updateSkill(skill, false);
                            return;
                        }
                        if (
                            this.props.user.isLxpProClient() &&
                            this.props.user.isAutoCreatePersonalizedJourneyEnabled()
                        ) {
                            me.checkForSystemGeneratedJourneys(skill);
                        } else {
                            me.props.updateSkill(skill, false);
                            this.props.user.isLxpProClient() &&
                                me.getSkillScore();
                        }
                    }
                );
                Skilltron.app.AppHelper.fire("corporateflow:lxpSkillAssessmentCompletion");
            },
        });
        completeAssessment.submitRequest();
    },

    checkForSystemGeneratedJourneys: function (skill) {
        var me = this;
        var checkForSystemGeneratedJourneys = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                "api/system/journeys"
            ),
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache(
                        "accessToken"
                    ),
                },
            ],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var systemGeneratedJourneyData = JSON.parse(data);
                var journeyUpdatesExists =
                    systemGeneratedJourneyData?.length === 1
                        ? systemGeneratedJourneyData[0]?.skillDetails
                              ?.length === 1
                            ? false
                            : true
                        : true;
                var systemGeneratedJourneys = {
                    checkedForSystemJourneys: true,
                    journeyData: systemGeneratedJourneyData,
                };
                me.props.updateSkill(
                    skill,
                    false,
                    systemGeneratedJourneys,
                    journeyUpdatesExists
                );
                me.getSkillScore();
            },
        });
        checkForSystemGeneratedJourneys.submitRequest();
    },

    getSkillScore: function () {
        var me = this;
        var getSkillScore = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                "api/skillScores/{0}?includeLearningMetrics=false".format(
                    this.state.skill.skillId
                )
            ),
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache(
                        "accessToken"
                    ),
                },
            ],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillScores = JSON.parse(data),
                    skill = me.state.skill;
                skill.currentSkillScore = skillScores.skillScore;
                skill.previousSkillScore = skillScores.previousSkillScore;
                me.props.updateSkill(skill, false);

                me.props.onGettingAssessmentScore(skillScores);
            },
        });
        getSkillScore.submitRequest();
    },

    getMicroAppUrlToLoad: function () {
        var microAppUrl = "";
        var assessmentType = this.state.skill.assessmentType;
        switch (assessmentType) {
            case AssessmentTypes.EVALUATION:
            case AssessmentTypes.GROWTH_SIMPLE_SKILL_ASSESSMENT:
                var peopleEvalConfig =
                    new Skilltron.model.PeopleEvaluationConfiguration(
                        this.props.user.getPeopleEvaluationConfig()
                    );
                microAppUrl = peopleEvalConfig.evaluationsWebUrl;
                break;
            case AssessmentTypes.ADAPTIVE_ASSESSMENT:
                var assesseeId = this.props.user.userId,
                    dbPointer = this.props.user.dbPointer,
                    disprzSkillId = this.state.skill.disprzSkillId;
                var urlPath =
                    "#/questions?assesseeId={0}_{1}&languageCode=en&skills={2}".format(
                        dbPointer,
                        assesseeId,
                        disprzSkillId
                    );
                microAppUrl =
                    Skilltron.app.AppHelper.getAdaptiveAssessmentsWebUrl(
                        urlPath
                    );
                break;
        }
        return microAppUrl;
    },

    reactToMessage: function (data) {
        data = data || {};
        var requestType = data.type || data.source;
        var peopleEvalConfig =
            new Skilltron.model.PeopleEvaluationConfiguration(
                this.props.user.getPeopleEvaluationConfig()
            );
        var evaluationData = JSON.parse(
            this.state.skill.assessmentConfig || "{}"
        );
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        switch (requestType) {
            case "evaluation-data-request":
                var msg = {
                    accessToken:
                        Skilltron.app.StaticDataHelper.getDataFromCache(
                            "accessToken"
                        ),
                    languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                    terminologyInfoString: JSON.stringify(
                        Skilltron.app.TerminologyHelper.getAllTerminology()
                    ),
                    isFrontlineUsecase:
                        peopleEvalConfig.isFrontlineUsecaseEnabled(),
                    isLxpGrowthClient: this.props.user.isLxpGrowthClient(),
                    evaluationId: evaluationData?.evaluationId,
                    evaluationName: "",
                    userName: "{0} {1}".format(
                        this.props.user.firstName,
                        this.props.user.lastName
                    ),
                    evaluationRunId: evaluationData?.evaluationRunId,
                    dimensions: [],
                    categoryId: 1,
                    evaluatorUserId: this.props.user.userId,
                    evaluatorUserImage: this.props.user.userImage,
                    skill: JSON.stringify({
                        skillName: this.props.skill.name,
                        skillId: this.props.skill.skillId,
                    }),
                    evaluationMicroServiceAPIUrl:
                        Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(
                            ""
                        ),
                    isLxpClient: this.props.user.isLxpClient(),
                    themeColor: themeColor,
                };
                this.refs.feedbackApp.sendMessage({
                    type: "evaluation-data-response",
                    evaluationData: msg,
                });
                break;
            case "evaluation-audience-completed":
                var assessmentData = {
                    assessmentId: this.state.skill.assessmentId,
                    assessmentResult:
                        this.state.skill.assessmentType ===
                        AssessmentTypes.GROWTH_SIMPLE_SKILL_ASSESSMENT
                            ? {
                                  competencyLevel:
                                      data.evaluationData
                                          .currentCompetencyLevel,
                              }
                            : {},
                };
                var me = this,
                    skill = this.state.skill;
                skill.assessmentStatus = 1;
                this.setState({ skill: skill });
                this.props.onAssessmentCompleted(this.state.skill?.skillId);
                setTimeout(function () {
                    me.completeAssessment(assessmentData);
                }, 3000);
                break;
            case "close-iframe":
                this.setState({ toShowAssessmentView: false });
                break;
            case "reportview-data-request":
                var msg = {
                    accessToken:
                        Skilltron.app.StaticDataHelper.getDataFromCache(
                            "accessToken"
                        ),
                    languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                    terminologyInfoString: JSON.stringify(
                        Skilltron.app.TerminologyHelper.getAllTerminology()
                    ),
                    userId: this.props.user.userId,
                    dbPointer: this.props.user.dbPointer,
                    skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                    themeColor: themeColor,
                };
                this.refs.feedbackApp.sendMessage({
                    type: "reportview-data-response",
                    msg: msg,
                });
                break;
            case "adaptive-assessment-data-response":
                var disprzSkillId = this.state.skill.disprzSkillId;
                var skillScoreObject = data.data.assessmentScores.find(
                    function (skill) {
                        return JSON.parse(skill.disprzSkillId) === disprzSkillId;
                    }
                );
                var skillScore = skillScoreObject
                    ? skillScoreObject.skillScore
                    : 0;
                var assessmentData = {
                    assessmentId: this.state.skill.assessmentId,
                    assessmentResult: data.isErrorOccurred
                        ? { score: 0 }
                        : { score: skillScore },
                };
                this.completeAssessment(assessmentData);
                break;
        }
    },

    checkIfNeedToLoadExternalUrlAndLoad: function () {
        if (
            this.state.skill.assessmentType === AssessmentTypes.HACKEREARTH ||
            this.state.skill.assessmentType === AssessmentTypes.IMOCHA
        ) {
            var urlToLoad = JSON.parse(
                this.state.skill.assessmentConfig
            ).testUrl;
            this.props.onCheckingExternalPageLoad();
            window.location.href = urlToLoad;
        }
        if (this.state.skill.assessmentType === AssessmentTypes.MERCER_METTL) {
            var urlToLoad = JSON.parse(
                this.state.skill.assessmentConfig
            )?.testUrl;
            const win = window.open(urlToLoad);
            this.handleMercerMettlAssessmentLaunch(win);
        }
    },
});

const AssessmentTypes = {
    CODERBYTE: 1,
    QUIZ: 2,
    EVALUATION: 3,
    ADAPTIVE_ASSESSMENT: 4,
    HACKEREARTH: 5,
    MERCER_METTL: 6,
    IMOCHA: 7,
    GROWTH_SIMPLE_SKILL_ASSESSMENT: 8,
};

SkilltronUI.view.corporate.skills.SkillAssessment.AssessmentTypes =
    AssessmentTypes;
