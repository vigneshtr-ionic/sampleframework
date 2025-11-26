Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.CorpQuizAnalyticsByUserView = React.createClass({
    participantScoreChart: null,

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        isUDFFilterToBeApplied: React.PropTypes.bool,
        metadataId: React.PropTypes.number,
        fieldName: React.PropTypes.string,
        fieldId: React.PropTypes.string,
        onBack: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            isUDFFilterToBeApplied: false,
            metadataId: null,
            fieldName: null,
            fieldId: null,
            onBack: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1. graph view 2. detailed view.
            totalQuestionCount: 0,
            isDownloading: false,
            isDownloadingForUser: false,
            userData: {},
            quizAnalyticsSummary: [],
            offset: 0,
            rowCount: 20,
            totalCount: 0,
            key: new Date().valueOf(),
            currentPaginationIndex: 1,
            participantQuestionDetails: [],
            participantAttempts:[],
            isDownloadingDetailedReport: false,
            searchText: "",
            isSearchInputAvailable: false,
            isExternalComponentLoaded: false,
            unloadMicroApp: Utils.emptyFn,
            identityResult: null,
            assessmentResult: null,
            canShowExportBtn: true,
            isExportBtnEnabled: true
        }
    },

    componentDidMount: function () {
        this.fetchQuizAnalyticsDetails();
        Skilltron.app.AppHelper.bind("corporateflow:progressOperationEnd", this.updateProcessStatusToEnd, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationEnd", this.updateProcessStatusToEnd, this);
    },

    loadProctoredQuizMicroApp: function(){
        var me = this;
        this.setState({
            viewState: 1
        })
        Skilltron.app.AppImportHelper
            .importApp("disprz-quiz-web-app")
            .then(function (lib) {
                var propsToSend = {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(), 
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),                       
                        skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        quizServiceUrl: Skilltron.app.AppHelper.getQuizMicroServiceAPIUrl(""),
                        user: me.props.user,
                        renderedComponent: me.state.identityResult !== null || me.state.assessmentResult !== null ? "userview":"tileview",
                        languageOptions: Skilltron.app.AppHelper.getLanguageOptions(),
                        reportConfiguration: {
                            quizId: me.props.quizId,
                            quizQuestions: me.props.quizQuestions,
                            quizSettingsQuestionCount: me.props.quizSettings.questionCount
                        }
                };
                if(me.state.identityResult != null){
                    propsToSend.identityResult = me.state.identityResult;
                    propsToSend.assessmentResult = me.state.assessmentResult;
                }
                
                propsToSend.onUserClick = function (data) {
                    me.setState({
                        identityResult: data.identityResult,
                        assessmentResult: data.assessmentResult
                    }, function () {
                        me.viewAnalyticsForUser(data)
                        me.state.unloadMicroApp();
                    })

                }

                propsToSend.onFilterChange = function(data){
                    me.setState({
                        identityResult: data.identityResult,
                        assessmentResult: data.assessmentResult,
                        isExportBtnEnabled: data.identityResult === null && data.assessmentResult === null ? true : me.state.isExportBtnEnabled
                    })
                }

                propsToSend.toogleEnableExportBtn = function(isExportBtnEnabled){
                    me.setState({
                        isExportBtnEnabled: isExportBtnEnabled
                    })
                }

                propsToSend.toggleDisplayExportBtn = function(displayExportBtn){
                    me.setState({
                        canShowExportBtn: displayExportBtn
                    })
                }
                propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent;
                //micro app default method is CreateApp which accepts
                //node and props as parameters
                var unloadMicroApp = lib.default(me.refs.proctoredQuizAnalytsis, propsToSend);
                me.setState({
                    isExternalComponentLoaded: true,
                    unloadMicroApp: unloadMicroApp
                })
            })
            .catch(function (err) {
                console.error(err);
                throw 'Error while rendering micro app';
            });

    },

    showData: function () {
        var scoreReportDetailedView = "";
        if (this.state.viewState == 1) {
            scoreReportDetailedView = this.renderAnalyticsByUsers();
        }
        else if (this.state.viewState == 2) {
            scoreReportDetailedView = this.renderAnalyticsForUser();
        }

        var isProctoredQuizUnderUserTab = this.props.quizSettings.isProctoredQuiz && this.props.fieldId === null
        return (
            <div className={"quiz-score-report quiz-widget-container {0} {1}".format(isProctoredQuizUnderUserTab? "proctored-quiz-view" : "",this.props.ctrCls)}>
                {scoreReportDetailedView}
            </div>);
    },

    showEmptyData: function () {
        if(this.state.searchText.length > 0) {
            return (
                <div>
                    {this.renderTopBar(true)}
                    <SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                displayMsg={S.getLocaleText("widgets.userSelectionWidget.noUsersMatching")}/>
                </div>
            )
        }
        return (<SkilltronUI.util.EmptyDataView ctrCls="quiz-score-report col-xs-12"
                                                displayMsg={S.getLocaleText("quizView.scoreDistribution.emptyMessage")}/>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("quizView.scoreDistribution.fetchingMessage"),
            containerCls = " fetching-message quiz-score-report {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    setSearchText: function (e) {
        var value = e.currentTarget.value;
        if(value.length === 0){
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            })
            this.clearSearch();
        }
        var isSearchInputAvailable = value.length > 0 ? true : false;
        this.setState({
            searchText: value,
            isSearchInputAvailable: isSearchInputAvailable
        });
    },

    clearSearch: function () {
        this.setState({
            searchText: "",
            isSearchInputAvailable: false
        }, function() {
            this.fetchQuizAnalyticsDetails();
        });
    },

    renderSearchUser: function () {
        var searchBtn = !this.state.isSearchInProgress ?
            <AppButton buttonCls="search-button" buttonIconCls="icon-search" clickHandler={this.triggerSearch}
                       buttonLabel={""}/> :
            <div className={"spinner-container"}>
                <div className="loading-spinner enabled-status"/>
            </div>;
        return (
            <div className="search-link-wrapper">
                <div className={"search-form-wrapper"}>
                    <form className="search-container" onSubmit={this.onSearch}>
                        <input type="text"
                                placeholder={S.getLocaleText("widgets.userSelectionWidget.searchUserLabel")}
                                className="search-input"
                                onChange={this.setSearchText}
                                value={this.state.searchText}/>
                        {searchBtn}
                    </form>
                    {this.state.searchText &&
                        <AppButton buttonCls="user-search-clear" buttonIconCls="corp-close-icon"
                                    clickHandler={this.clearSearch} isNewIcon
                        />
                    }
                </div>
            </div>
        )
    },

    renderTopBar: function (isEmpty) {

        var isProctoredQuizUnderUserTab = this.props.quizSettings.isProctoredQuiz && this.props.fieldId === null

        return (
            <div className="analytics-details-header text-center">
                {!isProctoredQuizUnderUserTab && this.props.isUDFFilterToBeApplied 
                    ? <AppButton
                        buttonLabel={"common.goBack"}
                        clickHandler={this.props.onBack} /> : ""}
                {(!isProctoredQuizUnderUserTab || this.state.canShowExportBtn) &&
                        <div className="analytics-details-title">
                        {!isProctoredQuizUnderUserTab && this.renderSearchUser()}

                        {!this.props.user.isK12Segment() ? (<AppButton buttonLabel={
                            this.state.isDownloading && !this.state.isDownloadingDetailedReport
                                ? "common.exporting"
                                : "common.exportToExcel"
                        }
                                                                    disabled={this.state.isDownloading || isEmpty || !this.state.isExportBtnEnabled}
                                                                    clickHandler={this.exportToExcel}
                                                                    buttonIconCls="icon-download"
                        />) : null}
                        <AppButton buttonLabel={
                            this.state.isDownloading && this.state.isDownloadingDetailedReport
                                ? "common.exporting"
                                : S.getLocaleText("quizView.quizAnalytics.exportDetailedReport")
                        }
                                disabled={this.state.isDownloading || isEmpty || !this.state.isExportBtnEnabled}
                                clickHandler={this.exportDetailsToExcel}
                                buttonIconCls="icon-download"
                        />
                    </div>
                }
            </div>
        )
    },

    renderAnalyticsForUser: function () {
        var me = this;
        var columns = [
            {
                key: "questionText",
                name: S.getLocaleText("quizView.quizAnalytics.questionText"),
                cls: "break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(data.questionText);
                }
            },
            {
                key: "sectionName",
                name: S.getLocaleText("quizView.quizAnalytics.sectionName"),
                cls: "break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "difficultyLevel",
                name: S.getLocaleText("quizView.quizAnalytics.difficultyLevel"),
                cls: "break-long-text text-center half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var difficultyLevel = "";
                    switch (data.difficultyLevel) {
                        case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY:
                            difficultyLevel = S.getLocaleText("quizView.quizAnalytics.easyLabel");
                            break;
                        case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM:
                            difficultyLevel = S.getLocaleText("quizView.quizAnalytics.mediumLabel");
                            break;
                        case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT:
                            difficultyLevel = S.getLocaleText("quizView.quizAnalytics.difficultLabel");
                            break;
                    }
                    return difficultyLevel;
                }
            },
            {
                key: "participantAnswerValue",
                name: S.getLocaleText("quizView.quizAnalytics.participantAnswer"),
                cls: "break-long-text text-left",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var isAnswerHaveImg = data.participantAnswerValue.filter(function (item) {
                        return item.itemText.match(/<img/)
                    });
                    var allParticipantValue = data.participantAnswerValue.map(function (item) {
                        return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(item.itemText);
                    });
                    if (isAnswerHaveImg.length === 0) {
                        return allParticipantValue.map(function (item) {
                            return item
                        }).join(';');
                    }
                    else {
                        return allParticipantValue;
                    }
                }
            },
            {
                key: "correctAnswers",
                name: S.getLocaleText("quizView.quizAnalytics.correctAnswer"),
                cls: "break-long-text text-left",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var isCorrectAnswerHaveImg = data.correctAnswers.filter(function (item) {
                        return item.itemText.match(/<img/)
                    });
                    var allCorrectAnswerValue = data.correctAnswers.map(function (item) {
                        return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(item.itemText);
                    });
                    if (isCorrectAnswerHaveImg.length === 0) {
                        return allCorrectAnswerValue.map(function (item) {
                            return item
                        }).join(';');
                    }
                    else {
                        return allCorrectAnswerValue;
                    }
                }
            },
            {
                key: "isCorrect",
                name: S.getLocaleText("quizView.quizAnalytics.isCorrect"),
                cls: "break-long-text text-center half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return data.isCorrect ? S.getLocaleText("common.yesButton") : S.getLocaleText("common.noButton");
                }
            },
            {
                key: "score",
                name: S.getLocaleText("quizView.quizAnalytics.score"),
                cls: "break-long-text text-center one-third-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return me.getIndividualQuestionScore(data);
                }
            }
        ];
        var totalScore = this.state.userData.score;
        var maximumScore = this.state.userData.totalScore;
        var fullName = this.state.userData.firstName + " " + this.state.userData.lastName;
        var exportButtons = (<div className={"buttons-container col-xs-12"}>
            <div className={"attempt-count-ctr"}>
                <AppButton buttonCls="prev-btn"
                           isNewIcon={true}
                           buttonIconCls="icon-next-resp"
                           disabled={this.state.currentAttempt <= 1}
                           clickHandler={this.changeCurrentAttempt.bind(null, this.state.currentAttempt - 1)}/>
                {S.getLocaleText("quizView.quizAnalytics.attemptPerParticipant").format(this.state.currentAttempt, this.state.participantAttempts.length)}
                <AppButton buttonCls="next-btn"
                           isNewIcon={true}
                           buttonIconCls="icon-next-resp"
                           disabled={this.state.currentAttempt === this.state.participantAttempts.length}
                           clickHandler={this.changeCurrentAttempt.bind(null, this.state.currentAttempt + 1)}/>
            </div>
            {!this.props.isUDFFilterToBeApplied ?
                <AppButton buttonLabel={
                    this.state.isDownloading
                        ? "common.exporting"
                        : S.getLocaleText("quizView.quizAnalytics.exportAllUsers")
                }
                           disabled={this.state.isDownloadingForAllUser || this.state.participantQuestionDetails.length === 0}
                           clickHandler={this.exportAllUsers}
                           buttonIconCls="icon-download"
                /> : ""}
            {!this.props.user.isK12Segment() ? (<AppButton buttonLabel={
                this.state.isDownloadingForUserWithPastAttempts
                    ? "common.exporting"
                    : S.getLocaleText("quizView.quizAnalytics.exportAllAttempts")
            }
                                                           disabled={this.state.isDownloadingForUserWithPastAttempts || this.state.participantQuestionDetails.length === 0}
                                                           clickHandler={this.exportForUserWIthPastAttempts}
                                                           buttonIconCls="icon-download"
            />) : null}

            {!this.props.user.isK12Segment() ? (<AppButton buttonLabel={
                this.state.isDownloadingForUser
                    ? "common.exporting"
                    : S.getLocaleText("quizView.quizAnalytics.exportThisAttempt")
            }
                                                           disabled={this.state.isDownloadingForUser || this.state.participantQuestionDetails.length === 0}
                                                           clickHandler={this.exportForUser}
                                                           buttonIconCls="icon-download"
            />) : null}

        </div>);
        var currentAttemptScore = this.getCurrentAttemptScore(this.state.participantAttempts[this.state.currentAttempt - 1].values);
        var isProctoredQuizUnderUserTab = this.props.quizSettings.isProctoredQuiz && this.props.fieldId === null
        return (
            <div className={"quiz-analytics-user-view"}>
                {exportButtons}
                <div className={"quiz-analytics-header col-xs-12"}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn"}
                                                            onBack={isProctoredQuizUnderUserTab
                                                                ? this.loadProctoredQuizMicroApp
                                                                : this.hideDetailedView}/>
                    <div
                        className={"quiz-analytics-header-title col-xs-12 text-center"}>{S.getLocaleText("quizView.quizAnalytics.userDetailsandTotalScore").format(fullName, currentAttemptScore, maximumScore)}</div>
                </div>
                <SkilltronUI.util.SearchWidget key={this.state.currentAttempt}
                                               nonSelectable={true}
                                               identifierColumn="index"
                                               ctrCls={"col-xs-12"}
                                               rowsData={this.state.participantAttempts[this.state.currentAttempt - 1].values}
                                               columns={columns}
                                               editable={false}
                                               hideBottomButtons={true}
                                               searchable={false}
                                               isPagingNeeded={true}/>
            </div>)
    },
    renderAnalyticsByUsers: function () {
        var me = this;
        var quizAnalyticsSummary = me.state.quizAnalyticsSummary;
        var isIrregularityInQuestionsPresent = this.isIrregularityInQuestionsPresent();
        var scoreFieldDisplayName, questionsRightFieldName;
            var questionCount = this.props.quizQuestions.length;
            if (this.props.quizSettings.questionCount) {
                questionCount = this.props.quizSettings.questionCount;
            }

            questionsRightFieldName = S.getLocaleText("quizView.scoreDistribution.rightQuestionsColumnHeading").format(questionCount);
            scoreFieldDisplayName = S.getLocaleText("quizView.scoreDistributionView.maxScore").format(quizAnalyticsSummary[0].totalScore);

        var columns = [
            {
                key: "fullName",
                name: S.getLocaleText("quizView.scoreDistributionView.participantColumnHeading"),
                cls: "col-sm-2 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                isClickable: function () {
                    return true
                },
                onClick: function (data) {
                    me.viewAnalyticsForUser(data);
                },
                renderer: function (data) {
                    return (<div>
                        {"{0} {1}".format(data.firstName, data.lastName)}
                    </div>)
                }
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "col-sm-1 col-xs-12 break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "email",
                name: S.getLocaleText("common.userEmail"),
                cls: "col-sm-1 col-xs-12 break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "break-long-text user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return Skilltron.model.User.getUserStatus(data.userStatus);
                }
            },
            {
                key: "completionDate",
                name: S.getLocaleText("quizView.quizAnalytics.dateOfAttempt"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return moment(data.completionDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                }
            },
            {
                key: "timeSpent",
                name: S.getLocaleText("quizView.scoreDistribution.timeTakenColumnHeading"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var humanizedText = Date.formatToHumanizedText(data.timeSpent / 1000);
                    return (<div>
                        {humanizedText}
                    </div>)
                }
            },

            {
                key: "correctQuestionCount",
                name: questionsRightFieldName,
                cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<div>
                        <div className="hidden-sm hidden-md hidden-lg">
                            Count: {data.correctQuestionCount}
                        </div>
                        <div className="hidden-xs">
                            {data.correctQuestionCount}
                        </div>
                    </div>)
                }
            },
            {
                key: "score",
                name: scoreFieldDisplayName,
                cls: "col-sm-2 col-xs-6 break-long-text text-center progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "scorePercentage",
                name: S.getLocaleText("quizView.quizAnalytics.scorePercentage"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var scorePercentage = data.scorePercentage < 0 ? 0 : data.scorePercentage;
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="quiz-analytics-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={15}
                                                                 value={scorePercentage}
                                                                 identifier={"progressbar_{0}".format(data.userId)
                                                                 }
                        />
                    );
                }
            },
            {
                key: "status",
                name: S.getLocaleText("quizView.quizAnalytics.status"),
                cls: "col-sm-1 col-xs-6 break-long-text one-third-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    if (data.quizCompletionStatus !== "Pass") {
                        return (<span className={'fail'}>{S.getLocaleText("orgReport.analytics.failLabel")}</span>);
                    }
                    else {
                        return (<span className={'pass'}>{S.getLocaleText("orgReport.analytics.passLabel")}</span>);
                    }
                }
            },
            {
                key: "attemptCount",
                name: S.getLocaleText("quizView.quizAnalytics.attemptCount"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "resetCount",
                name: S.getLocaleText("quizView.quizAnalytics.moduleReset"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center progressbar-container",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            }
        ];

        var isContentLanguageEnabled = me.props.user.isMultiContentLanguageEnabled();
        if (isContentLanguageEnabled) {
            var languageOptions = Skilltron.app.AppHelper.getLanguageOptions();
            columns.splice(4, 0, {
                key: "contentLanguage",
                name: S.getLocaleText("common.language"),
                cls: "col-sm-2 col-xs-6 break-long-text text-center half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var languageOption = languageOptions.find(function (lang) {
                        return lang.lang === data.contentLanguage;
                    });
                    return languageOption ? languageOption.display : "-";
                }
            });
        }

        this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
            columns.push({
                key: metaField.fieldName.toLowerCase().split(' ').join('_'),
                name: metaField.fieldName,
                cls: "half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            });
        });

        var backBtnLabel = "<{0}".format(S.getLocaleText("common.goBack"));
        var isProctoredQuizUnderUserTab = this.props.quizSettings.isProctoredQuiz && this.props.fieldId === null        

        return (<SkilltronUI.util.LocalizedOverlay ctrCls="white-overlay">
            <div className="overlay-container text-left score-detailed-report">
                {this.renderTopBar()}
                {
                   isProctoredQuizUnderUserTab 
                    ? this.renderProctoredQuizAnalytics()
                    : <SkilltronUI.util.SearchWidgetV2 key={1}
                                                    nonSelectable={true}
                                                    identifierColumn="userId"
                                                    rowsData={this.state.quizAnalyticsSummary}
                                                    columns={columns}
                                                    ctrCls=" quiz-analytics-view-detail"
                                                    editable={false}
                                                    hideBottomButtons={false}
                                                    searchable={false}
                                                    isPagingNeeded={true}
                                                    serverSidePaging={true}
                                                    totalCount={this.state.totalCount}
                                                    pagingType={Skilltron.model.PagingType.NUMBERED}
                                                    currentPaginationIndex={this.state.currentPaginationIndex}
                                                    isProcessing={this.state.pageLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                                                    pageSize={this.state.rowCount}
                                                    onPageIndexChange={this.handlePageIndexChange}
                                                    sortColumn={"firstName"}
                                    /> 
                }
                
            </div>
        </SkilltronUI.util.LocalizedOverlay>);
    },

    renderProctoredQuizAnalytics: function(){
        return (
            <div className={"proctored-quiz-analytsis"} ref={"proctoredQuizAnalytsis"}>
                {
                    !this.state.isExternalComponentLoaded
                        ? (
                            <div className={"loading-container center-message"}>
                                <div className={"spinner"}></div>
                                <span>{S.getLocaleText("common.loading")}</span>
                            </div>
                        )
                        : (null)
                }
            </div>
        )
    },
    
    handlePageIndexChange: function (index) {
        if (this.state.pageLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return;
        }
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            this.fetchQuizAnalyticsDetails();
        });
    },

    viewAnalyticsForUser: function (data) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("quizView.quizAnalytics.fetchingAllAnswers")});
        var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getParticipantAnswerForQuizWithPastAttempts?quizId={0}&userId={1}".format(data.quizId, data.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (resp) {
                var response = JSON.parse(resp);
                var participantQuestionDetails = me.curateParticiantAnswer(response.latestAttempt);
                var participantAllAttempts = participantQuestionDetails.concat(Object.assign([], me.curateParticiantAnswer(response.pastAttempts)));
                participantAllAttempts = participantAllAttempts.map(function (attempt, index) {
                    attempt.index = index;
                    return attempt;
                });
                var participantAttempts = participantAllAttempts.groupBy(function (attempt) {
                    return attempt.attemptCount;
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    viewState: 2,
                    userData: data,
                    currentAttempt: 1,
                    participantAttempts: participantAttempts,
                    participantQuestionDetails: participantQuestionDetails
                });
            }
        });
        getQuizAnalyticsDetails.submitRequest();
    },

    curateParticiantAnswer: function (participantDetails) {
        participantDetails.forEach(function (item) {
            var questionObject = new Heuristix.Serializer.deSerialize(item.serializedString);
            questionObject.curateData(); // Reg backward compatibility for Quiz question object with z_correctAnswers
            var answersData = JSON.parse(item.participantAnswerData);
            item.participantAnswerData = answersData;
            item.questionText = questionObject.question.itemText;
            item.correctAnswers = questionObject.options.filter(function (item, index) {
                return questionObject.getCorrectAnswers().indexOf(index + 1) >= 0
            });
            item.participantAnswerValue = answersData ?
                questionObject.options.filter(function (item, index) {
                    return answersData.answers.indexOf(index + 1) >= 0
                }) : null;
        });
        return participantDetails;
    },

    hideDetailedView: function () {
        this.setState({
            viewState: 1,
            userData: null,
            participantQuestionDetails: null
        });
    },

    onSearch: function (e) {
        e.preventDefault();
        this.setState({
            currentPaginationIndex: 1,
            totalUserCount: 0
        });
        this.fetchQuizAnalyticsDetails();
    },

    fetchQuizAnalyticsDetails: function () {
        var me = this;
        this.setState({
            pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            var offset = (me.state.currentPaginationIndex - 1) * me.state.rowCount;
            var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/getQuizAnalyticsByUser?quizId={0}&offSet={1}&rowCount={2}&timezoneOffsetInMins={3}&isUDFFilterToBeApplied={4}&metaDataId={5}&fieldName={6}&fieldId={7}&isSearchInputAvailable={8}&searchText={9}".format(this.props.quizId, offset, this.state.rowCount, new Date().getTimezoneOffset(), this.props.isUDFFilterToBeApplied, this.props.metadataId, this.props.fieldName, this.props.fieldId, this.state.isSearchInputAvailable, this.state.searchText)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var resp = JSON.parse(data)
                    var quizAnalyticData = [];
                    resp.quizAnalytics.forEach(function (item, index) {
                        item.index = index;
                        quizAnalyticData.push(item);
                    })
                    if (quizAnalyticData.length > 0) {
                        me.setState({
                            quizAnalyticsSummary: quizAnalyticData,
                            totalCount: resp.completedParticipantCount,
                            totalQuestionCount: quizAnalyticData[0].totalQuestionCount,
                            key: new Date().valueOf(),
                            pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    } else {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        });
                    }
                    if(me.props.quizSettings.isProctoredQuiz){
                        me.loadProctoredQuizMicroApp();
                    }
                }
            });
            getQuizAnalyticsDetails.submitRequest();
        });
    },

    getAnswerValueForExport: function (data) {
        var isAnswerHaveImg = data.filter(function (item) {
            return item.itemText.match(/<img/)
        });
        var answerValue;
        if (isAnswerHaveImg.length !== 0) {
            answerValue = data.map(function (item) {
                return item.itemText
            }).join(';');
        }
        else {
            answerValue = data.map(function (item) {
                return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(item.itemText);
            }).join(';');
        }
        return answerValue;
    },

    exportForUserWIthPastAttempts: function () {
        var columns = [
            {
                fieldName: 'participantName',
                fieldDisplayName: S.getLocaleText("common.userFullName")
            },
            {
                fieldName: 'userName',
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: 'userStatus',
                fieldDisplayName: S.getLocaleText("common.userStatus")
            },
            {
                fieldName: 'email',
                fieldDisplayName: S.getLocaleText("common.userEmail")
            },
            {
                fieldName: 'attemptCount',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.attemptNumber")
            },
            {
                fieldName: 'questionText',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.questionText")
            },
            {
                fieldName: 'sectionName',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.sectionName")
            },
            {
                fieldName: 'difficultyLevel',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.difficultyLevel")
            },
            {
                fieldName: "participantAnswerValue",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.participantAnswer")
            },
            {
                fieldName: "correctAnswers",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.correctAnswer")
            },
            {
                fieldName: "isCorrect",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.isCorrect")
            },
            {
                fieldName: 'score',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.score")
            }
        ];
        var rowsData = [], udfFields = [];
        this.state.participantAttempts.forEach(function (data, index) {
            data.values.forEach(function (item) {
                var score = this.state.userData.score;
                var maximumScore = this.state.userData.totalScore;
                var currentRow = {};
                var participantName = this.state.userData.firstName + " " + this.state.userData.lastName;
                var difficultyLevel = "";
                if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY) {
                    difficultyLevel = S.getLocaleText("quizView.quizAnalytics.easyLabel");
                }
                else if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM) {
                    difficultyLevel = S.getLocaleText("quizView.quizAnalytics.mediumLabel");
                }
                else if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT) {
                    difficultyLevel = S.getLocaleText("quizView.quizAnalytics.difficultLabel");
                }
                currentRow.participantName = participantName;
                currentRow.userName = this.state.userData.userName;
                currentRow.userStatus = Skilltron.model.User.getUserStatus(this.state.userData.userStatus);
                currentRow.email = this.state.userData.email;
                currentRow.questionText = item.questionText.match(/<img/) ? item.questionText : Skilltron.model.quiz.QuizQuestion.getQuestionAsText(item.questionText);
                currentRow.sectionName = item.sectionName;
                currentRow.correctAnswers = this.getAnswerValueForExport(item.correctAnswers);
                currentRow.participantAnswerValue = this.getAnswerValueForExport(item.participantAnswerValue);
                currentRow.difficultyLevel = difficultyLevel;
                currentRow.isCorrect = item.isCorrect ? S.getLocaleText("common.yesButton") : S.getLocaleText("common.noButton");
                currentRow.score = this.getIndividualQuestionScore(item);
                currentRow.attemptCount = item.attemptCount;
                this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                    var fieldName = metaField.fieldName.toLowerCase().split(' ').join('_');
                    currentRow[fieldName] = this.state.userData[fieldName];
                }, this);
                rowsData.push(currentRow);
            }, this);
        }, this);

        this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
            columns.push({
                fieldName: metaField.fieldName.toLowerCase().split(' ').join('_'),
                fieldDisplayName: metaField.fieldName
            });
        });

        var me = this;
        this.setState({isDownloadingForUserWithPastAttempts: true});
        var reporteeData = {
            excelFields: columns,
            data: rowsData,
            workSheetName: S.getLocaleText("quizView.quizAnalytics.quizReport")
        };

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(reporteeData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("Quiz-report-user-" + me.state.userData.firstName + me.state.userData.lastName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloadingForUserWithPastAttempts: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    exportForUser: function () {
        var columns = [
            {
                fieldName: 'participantName',
                fieldDisplayName: S.getLocaleText("common.userFullName")
            },
            {
                fieldName: 'userName',
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: 'userStatus',
                fieldDisplayName: S.getLocaleText("common.userStatus")
            },
            {
                fieldName: 'email',
                fieldDisplayName: S.getLocaleText("common.userEmail")
            },
            {
                fieldName: 'attemptCount',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.attemptNumber")
            },
            {
                fieldName: 'questionText',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.questionText")
            },
            {
                fieldName: 'sectionName',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.sectionName")
            },
            {
                fieldName: 'difficultyLevel',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.difficultyLevel")
            },
            {
                fieldName: "participantAnswerValue",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.participantAnswer")
            },
            {
                fieldName: "correctAnswers",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.correctAnswer")
            },
            {
                fieldName: "isCorrect",
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.isCorrect")
            },
            {
                fieldName: 'score',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.score")
            }
        ];
        var rowsData = [], udfFields = [];
        this.state.participantAttempts[this.state.currentAttempt - 1].values.forEach(function (item, index) {
            var score = this.state.userData.score;
            var maximumScore = this.state.userData.totalScore;
            var currentRow = {};
            var participantName = this.state.userData.firstName + " " + this.state.userData.lastName;
            var difficultyLevel = "";
            if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY) {
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.easyLabel");
            }
            else if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM) {
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.mediumLabel");
            }
            else if (item.difficultyLevel === Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT) {
                difficultyLevel = S.getLocaleText("quizView.quizAnalytics.difficultLabel");
            }
            currentRow.participantName = participantName;
            currentRow.userName = this.state.userData.userName;
            currentRow.userStatus = Skilltron.model.User.getUserStatus(this.state.userData.userStatus);
            currentRow.email = this.state.userData.email;
            currentRow.questionText = item.questionText.match(/<img/) ? item.questionText : Skilltron.model.quiz.QuizQuestion.getQuestionAsText(item.questionText);
            currentRow.sectionName = item.sectionName;
            currentRow.correctAnswers = this.getAnswerValueForExport(item.correctAnswers);
            currentRow.participantAnswerValue = this.getAnswerValueForExport(item.participantAnswerValue);
            currentRow.difficultyLevel = difficultyLevel;
            currentRow.attemptCount = item.attemptCount;
            currentRow.isCorrect = item.isCorrect ? S.getLocaleText("common.yesButton") : S.getLocaleText("common.noButton");
            currentRow.score = this.getIndividualQuestionScore(item);
            this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                var fieldName = metaField.fieldName.toLowerCase().split(' ').join('_');
                currentRow[fieldName] = this.state.userData[fieldName];
            }, this);
            rowsData.push(currentRow);
        }, this);

        this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
            columns.push({
                fieldName: metaField.fieldName.toLowerCase().split(' ').join('_'),
                fieldDisplayName: metaField.fieldName
            });
        });

        var me = this;
        this.setState({isDownloadingForUser: true});
        var reporteeData = {
            excelFields: columns,
            data: rowsData,
            workSheetName: S.getLocaleText("quizView.quizAnalytics.quizReport")
        };

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(reporteeData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("Quiz-report-user-" + me.state.userData.firstName + me.state.userData.lastName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloadingForUser: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    getIndividualQuestionScore: function (data) {
        var markingSchemeForLevel = this.props.quizSettings.getMarkingSchemeForDifficultyLevel(data.difficultyLevel);
        if (data.isCorrect) {
            return markingSchemeForLevel.positivePoints.toString();
        }
        else {
            return markingSchemeForLevel.negativePoints.toString();
        }
    },

    isIrregularityInQuestionsPresent: function () {
        return this.props.quizQuestions.length != this.state.quizAnalyticsSummary[0].totalQuestionCount;
    },

    exportToExcel: function () {
        var request = Utils.extend({});
        request.workSheetName = S.getLocaleText("quizView.quizAnalytics.quizReport");
        request.summary = {};
        if(this.state.searchText.length > 0){
            request.searchText = this.state.searchText;
        }
        if(this.state.identityResult != null && this.state.assessmentResult != null){
            request.identityResultType = this.state.identityResult.type;
            request.assessmentResultType = this.state.assessmentResult.type;
        }
        request.isProctoredQuiz = this.props.quizSettings.isProctoredQuiz;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format(S.getLocaleText("quizView.quizAnalytics.quizReport"), Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
        request.quizId = this.props.quizId;
        request.isUDFFilterToBeApplied = this.props.isUDFFilterToBeApplied;
        request.metaDataId = this.props.metadataId;
        request.fieldName = this.props.fieldName;
        request.fieldId = this.props.fieldId;
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        this.getExcelExport("exportQuizActivityAnalyticsByUsers", request);
    },

    exportDetailsToExcel: function () {
        this.setState({
            isDownloadingDetailedReport:true
        })
        var request = Utils.extend({});
        request.workSheetName = "Quiz-Detailed-Report";
        request.summary ={};
        if(this.state.searchText.length > 0){
            request.searchText = this.state.searchText;
        }
        if(this.state.identityResult != null && this.state.assessmentResult != null){
            request.identityResultType = this.state.identityResult.type;
            request.assessmentResultType = this.state.assessmentResult.type;
        }
        request.isProctoredQuiz = this.props.quizSettings.isProctoredQuiz;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("Quiz-Detailed-Report", Skilltron.app.SimpleFileHelper.getTimestampForFileExport());
        request.quizId = this.props.quizId;
        request.isUDFFilterToBeApplied = this.props.isUDFFilterToBeApplied;
        request.metaDataId = this.props.metadataId;
        request.fieldName = this.props.fieldName;
        request.fieldId = this.props.fieldId;
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        this.getExcelExport("exportDetailedQuizActivityAnalyticsByUsers", request);
    },

    updateProcessStatusToEnd: function () {
        this.setState({
            isDownloadingDetailedReport:false
        })
    },

    exportAllUsers: function () {
        var request = Utils.extend({});
        request.workSheetName = S.getLocaleText("quizView.quizAnalytics.quizReport");
        request.summary = {};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}.xlsx".format("Quiz-report-for-all-users");
        request.quizId = this.props.quizId;
        request.quizQuestions = this.getQuestionsForExport();
        this.getExcelExport("exportQuizActivityAnalytics", request);
    },

    getQuestionsForExport: function () {
        var questionsForExport = [];
        this.props.quizQuestions.forEach(function (item) {
            var request = Utils.extend({});
            request.questionText = Skilltron.model.quiz.QuizQuestion.getQuestionAsTextForExport(item.questionObject.question.itemText);
            request.sectionName = item.sectionName;
            request.questionNo = item.questionNo;
            switch (item.difficultyLevel) {
                case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.EASY:
                    request.difficultyLevel = S.getLocaleText("quizView.quizAnalytics.easyLabel");
                    break;
                case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.MEDIUM:
                    request.difficultyLevel = S.getLocaleText("quizView.quizAnalytics.mediumLabel");
                    break;
                case Skilltron.model.quiz.QuizQuestion.DifficultyLevels.DIFFICULT:
                    request.difficultyLevel = S.getLocaleText("quizView.quizAnalytics.difficultLabel");
                    break;
            }
            ;
            var options = [];
            var correctAnswer = [];
            item.questionObject.options.forEach(function (option, index) {
                var optionText = Skilltron.model.quiz.QuizQuestion.getQuestionAsTextForExport(option.itemText);
                options.push({
                    optionText: optionText,
                    optionNo: index + 1
                });
                if (item.questionObject.getCorrectAnswers().contains(index + 1)) {
                    correctAnswer.push(optionText);
                }
            });
            request.options = options;
            request.correctAnswers = correctAnswer.join(";");
            var markingSchemeForLevel = this.props.quizSettings.getMarkingSchemeForDifficultyLevel(item.difficultyLevel);
            request.positivePoints = markingSchemeForLevel.positivePoints.toString();
            request.negativePoints = markingSchemeForLevel.negativePoints.toString();
            questionsForExport.push(request);
        }, this);
        return questionsForExport;
    },

    changeCurrentAttempt: function (currentAttempt) {
        this.setState({
            currentAttempt: currentAttempt
        })
    },

    getCurrentAttemptScore: function (participantAnswers) {
        var rightCount = [0, 0, 0];
        var wrongCount = [0, 0, 0],
            correctQuestionCount = 0, timeSpent = 0;
        participantAnswers.forEach(function (question) {
            var participantAnswerData = question.participantAnswerData;
            var levelIndex = question.difficultyLevel - 1;
            if (question.isCorrect) {
                rightCount[levelIndex]++;
                correctQuestionCount++;
            }
            else if (participantAnswerData.answers.length != 0) {
                wrongCount[levelIndex]++;
            }
        });
        return this.getDifficultyLevelScore(0, rightCount, wrongCount) + this.getDifficultyLevelScore(1, rightCount, wrongCount) + this.getDifficultyLevelScore(2, rightCount, wrongCount);
    },

    getDifficultyLevelScore: function (difficultyLevelIndex, rightCount, wrongCount) {
        var difficultyLevelId = difficultyLevelIndex + 1, // ASSUMPTION: levelIndex + 1 = LevelId
            markingSchemeForLevel = this.props.quizSettings.getMarkingSchemeForDifficultyLevel(difficultyLevelId);
        return rightCount[difficultyLevelIndex] * markingSchemeForLevel.positivePoints +
            wrongCount[difficultyLevelIndex] * markingSchemeForLevel.negativePoints;
    }
});
