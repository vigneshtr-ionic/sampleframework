Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.organizationalanalytics");

SkilltronUI.view.organizationalanalytics.ModuleLevelDrilldown = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        managerTypeId: React.PropTypes.number,
        managerId: React.PropTypes.number,
        reporteeType: React.PropTypes.number,
        tabName: React.PropTypes.string,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 0,
            drilldownModuleName: "",
            drilldownLearnerCount: "",
            canDrilldown: false,
            udfData: []
        }
    },

    getDefaultProps: function () {
        return {
            isComplete: false,
            isParticipation: false
        };
    },

    componentDidMount: function () {
        this.getRowData(0);

        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/organisationalanalytics/getUserDefinedFieldList");

        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "My People Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Module Level",
                reportLevel: 1
            }
        })
        var startTime = new Date();
        var getUserDefinedFields = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "My People Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Module Level",
                        reportLevel: 1
                    }
                })
                var userDefinedFieldsData = JSON.parse(data);
                me.setState({
                    udfData: userDefinedFieldsData,
                    canDrilldown: true
                });
            }
        });
        getUserDefinedFields.submitRequest();

    },

    getRowData: function(moduleData){
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var me = this,
            parameters = {
                managerTypeId: this.props.managerTypeId,
                managerId: this.props.managerId,
                reporteeType: this.props.reporteeType,
            };

        if(this.props.isComplete === 1){
            parameters['isComplete'] = 1;
        }

        if(this.props.isParticipation === 1){
            parameters['isParticipation'] = 1;
        }

        this.setState({
            drilldownModuleName: moduleData.moduleName,
            drilldownLearnerCount: moduleData.userCount
        });

        if(moduleData !== 0){
            parameters['moduleId'] = moduleData.moduleId;
            parameters['timezoneOffsetInMins'] = new Date().getTimezoneOffset();
        }

        var urlWithParams = Skilltron.app.AppHelper.getServerUrl(
            moduleData === 0 ? "api/organisationalanalytics/getOrganisationReportByModules"
                : "api/organisationalanalytics/getOrganisationReportCompletionDetailsForModule"
        );

        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "My People Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Module Level",
                reportLevel: 2
            }
        })
        var startTime = new Date();

        var getDataForTables = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(parameters),
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "My People Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Module Level",
                        reportLevel: 2
                    }
                })
                var result = JSON.parse(data);
                if(moduleData !== 0){
                    me.setState({
                        viewState: 1,
                        drilldownModuleName: moduleData.moduleName,
                        drilldownRowData: result.map(function(data , index){
                            var assesments = [], assesmentPercentage = 0, assesmentResult, assesmentResultPass = 0, assesmentResultFail = 0, assesmentCount = 0, assesmentDetail;
                            data['id'] = index + 1;
                            data['completedOn'] = data.completedOn === null ? 0 : data.completedOn;
                            data['publishedOn'] = data.publishedOn === null ? 0 : moment(data.publishedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                            data['completionPercentage'] = "{0}%".format(data.completionPercentage === 0 ? 0 : Math.round(data.completionPercentage));
                            assesmentDetail = JSON.parse(data.assesmentDetail);
                            if (assesmentDetail === null){
                                assesments = [];
                                assesmentPercentage = '-';
                            }
                            else {
                                assesmentDetail.forEach(function (assesmentData) {
                                    assesments = assesments.concat(assesmentData.Activity_Name);
                                    assesmentPercentage = assesmentPercentage + (assesmentData.UserScorePercentage === null ? 0 : assesmentData.UserScorePercentage);
                                    assesmentCount = assesmentData.UserScorePercentage !== null ? (assesmentCount + 1) : assesmentCount
                                    switch (assesmentData.Result) {
                                        case "Pass":
                                            assesmentResultPass += 1;
                                            break;
                                        case "Fail":
                                            assesmentResultFail += 1;
                                            break;
                                        default:
                                            assesmentResult = null;
                                            break;
                                    }
                                });
                                if (assesmentDetail.length === 1) {
                                    if (assesmentDetail[0].Result === "Pass") {
                                        assesmentResult = S.getLocaleText("orgReport.analytics.passLabel");
                                    } else if (assesmentDetail[0].Result === "Fail") {
                                        assesmentResult = S.getLocaleText("orgReport.analytics.failLabel");
                                    } else {
                                        assesmentResult = '-';
                                    }
                                }
                                else if (assesmentResultPass > 0 && assesmentResultFail > 0) {
                                    assesmentResult = S.getLocaleText("orgReport.analytics.passAndFailCountLabel").format(assesmentResultPass, assesmentResultFail);
                                }
                                else if (assesmentResultPass > 0) {
                                    assesmentResult = assesmentResultPass === 1 ? S.getLocaleText("orgReport.analytics.passLabel") : S.getLocaleText("orgReport.analytics.passCountLabel").format(assesmentResultPass);
                                }
                                else if (assesmentResultFail > 0) {
                                    assesmentResult = assesmentResultFail === 1 ? S.getLocaleText("orgReport.analytics.failLabel") : S.getLocaleText("orgReport.analytics.failCountLabel").format(assesmentResultFail);
                                }
                                else {
                                    assesmentResult = null;
                                }

                                assesmentPercentage = assesmentCount === 0 ? '-' : assesmentPercentage / assesmentCount;
                            }
                            data["assesments"] = (assesments.length === 0 || assesmentResult === null) ? '-' : assesments.length;
                            data["assesmentPercentage"] = assesmentPercentage === '-' ? '-' : "{0}%".format(assesmentPercentage === 0 ? 0 : Math.round(assesmentPercentage));
                            data["assesmentResult"] = (assesments.length === 0 || assesmentResult === null) ? '-' : assesmentResult;
                            var moduleType = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function(moduleData){
                                return moduleData.moduleType === data.moduleType;
                            });
                            data['moduleType'] = moduleType.typeName;
                            return data;
                        }),
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }else{
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        drilldownModuleName: moduleData.moduleName,
                        rowData : result.map(function(data , index){
                            data['id'] = index + 1;
                            data['participationPercent'] = "{0}%".format(data.participationCount === 0 ? 0 : Math.round(data.participationCount * 100/ data.userCount));
                            data['completionPercent'] = "{0}%".format(data.completionCount === 0 ? 0 : Math.round(data.completionCount * 100/ data.userCount));
                            data['passPercentage'] = data.assesmentCount === 0 ? '-' : "{0}%".format(data.passPercentage === 0 ? 0 : Math.round(data.passPercentage));
                            data['averageScore'] = data.assesmentCount === 0 ? '-' : "{0}%".format(Math.round(data.averageScore));
                            data['assesmentUserCount'] = data.assesmentUserCount === 0 ? '-' : data.assesmentUserCount;
                            data['assesmentCount'] = data.assesmentCount === 0 ? '-' : data.assesmentCount;
                            data['userCount'] = data.userCount === 0 ? '-' : data.userCount;
                            return data;
                        })
                    });
                }
            }
        });
        getDataForTables.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("orgReport.analytics.loadingDataMsg");
        return (
            <div className="full-height">
                {this.getCenteredMessageDisplay("" , message, true)}
            </div>
        );
    },

    showData: function() {
        var headingText;

        switch (this.props.tabName) {
            case S.getLocaleText("orgReport.analytics.directReporteesModulesLabel"):
            case S.getLocaleText("orgReport.analytics.everyOneUnderMeModulesLabel"):
                if (this.state.viewState === 1) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.dataForLearnersUnderModulesLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    }
                }
                else if (this.state.viewState >= 2) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.activityListLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    };
                }
                else {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.dataForLbl")),
                        highlighted: "{0}".format(S.getLocaleText("common.modules"))
                    };
                }
                break;
            case S.getLocaleText("orgReport.analytics.directReporteesParticipationLbl"):
            case S.getLocaleText("orgReport.analytics.everyOneUnderMeParticipationLbl"):
                if (this.state.viewState === 1) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.participationDataForLearnersLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    }
                }
                else if (this.state.viewState >= 2) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.participationActivityListLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    };
                }
                else {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.participationDataOnLbl")),
                        highlighted: "{0}".format(S.getLocaleText("common.modules"))
                    };
                }
                break;
            case S.getLocaleText("orgReport.analytics.directReporteeCompletionLbl"):
            case S.getLocaleText("orgReport.analytics.everyOneUnderMeCompletionLbl"):
                if (this.state.viewState === 1) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.completionDataForLearnersUnderModulesLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    }
                }
                else if (this.state.viewState >= 2) {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.completionActivityLsitLbl")),
                        highlighted: (this.state.drilldownModuleName)
                    };
                }
                else {
                    headingText = {
                        normal: (S.getLocaleText("orgReport.analytics.completionDataOnLbl")),
                        highlighted: "{0}".format(S.getLocaleText("common.modules"))
                    };
                }
                break;
            default:
                headingText = "";
                break;
        }

        return (
            <div className="tab-table-ctr">
                <div className="heading-ctr">
                    <div className="heading-and-back-ctr">
                        {this.state.viewState === 0 ? null : <AppButton buttonIconCls="icon-back" clickHandler={this.toggleViewState.bind(null , 0, "")}/>}
                        <div>{headingText.normal} <b><i>{headingText.highlighted}</i></b></div>
                    </div>
                    {this.state.viewState < 2 ? <AppButton buttonLabel="common.exportToExcel" buttonIconCls="icon-download" disabled={this.state.isDownloading} clickHandler={this.exportToExcel}/> : null}
                </div>
                {this.renderAnalyticsView()}
            </div>
        );
    },

    renderAnalyticsView: function(){
        var toRender, defaultSortColumn;
        if (this.props.tabName) {
            switch (this.props.tabName) {
                case S.getLocaleText("orgReport.analytics.directReporteesModulesLabel"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeModulesLabel"):
                case S.getLocaleText("orgReport.analytics.directReporteeCompletionLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeCompletionLbl"):
                    defaultSortColumn = this.state.viewState === 0 ? 'completionPercent' : 'completionPercentage';
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesParticipationLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeParticipationLbl"):
                    defaultSortColumn = this.state.viewState === 0 ? 'userCount' : 'completionPercentage';
                    break;
                default:
                    defaultSortColumn = this.state.viewState === 0 ? 'completionPercent' : 'completionPercentage';
                    break;
            }
        }
        switch (this.state.viewState) {
            case (2):
                toRender = (<SkilltronUI.view.organizationalanalytics.SelfPacedModuleLevelDrilldown serviceUrl = {"api/organisationalanalytics/GetOrganisationReportByActivitiesForModule"}
                                                                                                    user={this.props.user}
                                                                                                    serviceParams = {this.state.drilldownParams}/>);
                break;
            case (5):
                toRender = (<Scrollbars>
                    <SkilltronUI.view.organizationalanalytics.ClassroomModuleLevelDrilldown user={this.props.user} {...this.state.drilldownParams} />
                </Scrollbars>);
                break;
            default:
                toRender = (<SkilltronUI.util.SearchWidget
                    nonSelectable={true}
                    key={this.state.viewState}
                    rowsData={this.state[this.state.viewState === 0 ? 'rowData' : 'drilldownRowData']}
                    columns={this.getcolumnData()}
                    identifierColumn={this.state.viewState === 0 ? "moduleId" : "userId"}
                    ctrCls={""}
                    editable={false}
                    deletable={false}
                    needHorizontalScroll={true}
                    searchable={false}
                    isPagingNeeded={true}
                    pageSize={25}
                    sortColumn={defaultSortColumn}
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    hideBottomButtons={true}
                />);
        }

        return toRender;

    },

    toggleViewState: function(viewState , drilldownModuleName, drilldownParams){
        console.log(viewState , drilldownModuleName, drilldownParams)
        this.setState({
            viewState: viewState,
            drilldownModuleName: drilldownModuleName,
            drilldownParams: drilldownParams
        });
    },

    getcolumnData: function(){
        var me = this;
        var moduleTypesArray = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();

        var mainTableColumns = [{
                key: "id",
                name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
                cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "moduleName",
                name: S.getLocaleText("orgReport.analytics.moduleNameLbl"),
                cls: "col-sm-3 col-xs-3 name-column row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function(data){
                    var clsName = data.moduleType === 2 ? "" : "clickable"; // To be changed once Live Module Implemented
                    var moduleType = moduleTypesArray.find(function(moduleData){
                        return moduleData.moduleType === data.moduleType;
                    });
                    return (
                        <div className="module-name-ctr">
                            <div onClick={data.moduleType === 2 ? "" : me.toggleViewState.bind(null, (1 + data.moduleType)  , data.moduleName , {
                                managerTypeId: me.props.managerTypeId,
                                managerId: me.props.managerId,
                                reporteeType: me.props.reporteeType,
                                moduleId: data.moduleId
                            })} className={clsName}>{data.moduleName}</div>
                            <div className="module-name">{"({0})".format(moduleType.typeName)}</div>
                        </div>);
                }
            },
            {
                key: "skillName",
                name: S.getLocaleText("orgReport.analytics.skillNameLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
            },
            {
                key: "userCount",
                name: "# {0}".format(S.getLocaleText('common.learners')),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER,
                isClickable: function(data){
                    return (me.state.canDrilldown && data.userCount !== 0 && data.userCount !== "-")
                },
                onClick: me.getRowData
            },
            {
                key: "participationPercent",
                name: S.getLocaleText("orgReport.analytics.participationPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.participationPercent.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"participation-percent-{0}".format(data["moduleId"])}
                        />
                    );
                }
            },
            {
                key: "completionPercent",
                name: S.getLocaleText("orgReport.analytics.completionPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.completionPercent.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"completion-percent-{0}".format(data["moduleId"])}
                        />
                    );
                }
            },
            {
                key: "assesmentCount",
                name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "assesmentUserCount",
                name: S.getLocaleText("orgReport.analytics.assessmentUsersLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr number-expanded-column row-padding text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "averageScore",
                name: S.getLocaleText("orgReport.analytics.averageScorePercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        data.assesmentCount === 0 || data.assesmentCount === '-' ? '-' : <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.averageScore.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"average-score-percent-{0}".format(data["moduleId"])}
                        />
                    );
                }
            },
            {
                key: "passPercentage",
                name: S.getLocaleText("orgReport.analytics.passPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        data.assesmentCount === 0 || data.assesmentCount === '-' ? '-' : <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.passPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"pass-passPercentage-{0}".format(data["moduleId"])}
                        />
                    );
                }
            }
        ];

        var drilldownColumns = [{
                key: "id",
                name: S.getLocaleText("orgReport.analytics.serialNumberLabel"),
                cls: "col-sm-4 col-xs-4 row-padding name-column invisible",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "half-string-column col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "half-string-column col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "moduleName",
                name: S.getLocaleText("orgReport.analytics.moduleNameLbl"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleType",
                name: S.getLocaleText("orgReport.analytics.moduleTypeLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "enrollmentType",
                name: S.getLocaleText("orgReport.analytics.enrollmentTypeLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "publishedOn",
                name: S.getLocaleText("orgReport.analytics.enrolledOnLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
            },
            {
                key: "completedOn",
                name: S.getLocaleText("orgReport.analytics.completedOnStatusLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding completed-status text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data.completionPercentage === "100%" && data.completedOn) {
                        return 1;
                    }
                    else if (data.startedOn !== null) {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "completionPercentage",
                name: S.getLocaleText("orgReport.analytics.completionPercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.completionPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"module-completion-percent-{0}".format(data["userId"])}
                        />
                    );
                }
            },
            {
                key: "assesments",
                name: S.getLocaleText("orgReport.analytics.assessmentsLabel"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "assesmentPercentage",
                name: S.getLocaleText("orgReport.analytics.assessmentScorePercentageLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data){
                    return (
                        (data.assesments === 0 || data.assesmentPercentage === '-') ? '-' : <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(Number(data.assesmentPercentage.split('%')[0]))}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"assesment-score-percent-{0}".format(data["userId"])}
                        />
                    );
                }
            },
            {
                key: "assesmentResult",
                name: S.getLocaleText("orgReport.analytics.assessmentResultLabel"),
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var assesmentResult;
                    switch (data.assesmentResult) {
                        case "Pass":
                            assesmentResult = (<AppIcon ctrCls={"action"}  iconCls={"icon-correct"} />);
                            break;
                        case "Fail":
                            assesmentResult = (<AppIcon ctrCls={"secondary-button"}  iconCls={"icon-wrong"} />);
                            break;
                        default:
                            assesmentResult = data.assesmentResult;
                            break;
                    }
                    return (assesmentResult)
                }
            }
        ]

        this.state.udfData.forEach(function(data){
            drilldownColumns.push({
                key: data.fieldId,
                name: data.fieldName,
                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            })
        });

        return this.state.viewState === 0 ? mainTableColumns : drilldownColumns;
    },

    showEmptyData: function () {
        return (
            <div className="full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("orgReport.analytics.noAnalyticsDataFoundMsg")}
                    iconCls="icon-user"
                />
            </div>
        );
    },

    exportToExcel: function () {
        var me = this, data, summary = {}, exportTitle, dataToRender, exportFileName;
        var excelColumns = this.getcolumnData().map(function(data){
            return {
                fieldDisplayName: data.name,
                fieldName: data.key
            }
        });
        if (this.props.tabName) {
            switch (this.props.tabName) {
                case S.getLocaleText("orgReport.analytics.directReporteesModulesLabel"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeModulesLabel"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.dataForAllModulesLbl") : S.getLocaleText("orgReport.analytics.completionDataofLearnersUnderModulesLbl").format(this.state.drilldownLearnerCount, this.state.drilldownModuleName);
                    exportFileName = this.state.viewState === 0 ? "{0}-completions-{1}".format(S.getLocaleText('common.module'), this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "data-for-{0}-under-{1}-{2}".format(S.getLocaleText('common.learners'), S.getLocaleText('common.module'), this.state.drilldownModuleName);
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteesParticipationLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeParticipationLbl"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.participationOnModulesLbl") : S.getLocaleText("orgReport.analytics.completionDataofLearnersUnderModulesLbl").format(this.state.drilldownLearnerCount, this.state.drilldownModuleName);
                    exportFileName = this.state.viewState === 0 ? "participation-data-{0}-{1}".format(S.getLocaleText('common.module'), this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "participation-data-for-{0}-under-{1}-{2}".format(S.getLocaleText('common.learners'), S.getLocaleText('common.module'), this.state.drilldownModuleName);
                    break;
                case S.getLocaleText("orgReport.analytics.directReporteeCompletionLbl"):
                case S.getLocaleText("orgReport.analytics.everyOneUnderMeCompletionLbl"):
                    exportTitle = this.state.viewState === 0 ? S.getLocaleText("orgReport.analytics.completionDataOnModulesLbl") : S.getLocaleText("orgReport.analytics.completionDataofLearnersUnderModulesLbl").format(this.state.drilldownLearnerCount, this.state.drilldownModuleName);
                    exportFileName = this.state.viewState === 0 ? "completion-data-{0}-completions-{1}".format(S.getLocaleText('common.module'), this.props.reporteeType === 1 ? "directreportees" : "everyoneunderme") : "completion-data-for-{0}-under-{1}-{2}".format(S.getLocaleText('common.learners'), S.getLocaleText('common.module'), this.state.drilldownModuleName);
                    break;
                default:
                    exportTitle = "";
                    break;
            }
        }
        summary["Title"] = exportTitle;
        summary["Data context:"] = this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel");
        dataToRender = this.state.viewState === 0 ? JSON.parse(JSON.stringify(this.state.rowData)) : JSON.parse(JSON.stringify(this.state.drilldownRowData));
        data = dataToRender.map(function (data){
            if (data.completionPercentage === "100%" && data.completedOn) {
                data['completedOn'] = data.completedOn === null ? '-' : moment(data.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            }
            else if (data.startedOn !== null) {
                data['completedOn'] = S.getLocaleText("orgReport.analytics.inProgressLabel");
            } else {
                data['completedOn'] = S.getLocaleText("orgReport.analytics.notStartedLabel");
            }
            return data;
        });

        if (this.state.viewState === 1) {
            summary["Skill name:"] = data[0].skillName
        }

        var downloadData = {
            excelFields: excelColumns,
            data: data,
            summary: summary,
            workSheetName: S.getLocaleText("orgReport.analytics.drillDownBySheetName").format(this.props.reporteeType === 1 ? S.getLocaleText("orgReport.analytics.directReporteesLabel") : S.getLocaleText("orgReport.analytics.everyOneUnderMeLabel"))
        };

        this.setState({
            isDownloading: true
        });

        var urlWithParams = Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel");

        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Export Starting",
            host: window.location.host,
            level: "INFO",
            logSender: "My People Analytics",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Module Level",
                reportLevel: 1
            }
        })
        var startTime = new Date();

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(downloadData)),
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Export Starting",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "My People Analytics",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Module Level",
                        reportLevel: 1
                    }
                })
                var fileData = [data];
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    "{0}-{1}.xlsx".format(exportFileName, Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});

    }


});
