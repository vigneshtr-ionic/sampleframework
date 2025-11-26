import DisprzToggleSwitch from "../../components/disprz-components/ToggleSwitch/DisprzToggleSwitch";
import { isVersionEnabled } from "../versioning/helper/VersioningHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const TIME_PERIOD_TYPES = Object.freeze({
    ALL: 1,
    LAST_ACCESSED_ON: 2,
    ENROLLED_ON: 3
});

const ANALYTICS = Object.freeze({
    MODULE: 'learnermoduleanalytics',
    ARTIFACT: 'learnerartifactanalytics',
});

SkilltronUI.view.corporate.LearnerAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressExportMixinForMicroService],


    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        enrolledModulesCount: React.PropTypes.number,
        enrolledArtifactsCount: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            userContext: 0,
            enrolledModulesCount: 0,
            enrolledArtifactsCount: 0
        };
    },

    getInitialState: function () {
        const currentView = this.props.enrolledArtifactsCount > 0 && this.props.enrolledModulesCount == 0  ? ANALYTICS.ARTIFACT : ANALYTICS.MODULE;
        return {
            completionRatioLastUpdatedMessage:"",
            isFetchedDataEmpty: false,
            userFilteredValues: {},
            skills: [],
            userArtifactFilteredValues:{},
            selectedAnalytics: currentView,
            artifactConfigdata:{},
            isArtifactEnabled : this.props.user.isArtifactEnabled() ?? false
        };
    },

    componentDidMount: function () {
        this.getLastUpdatedTime();
        this.getSkillsForLearner();
        if(this.state.isArtifactEnabled){
            this.fetchArtifactsConfig();
        }
    },

    getLastUpdatedTime: function () {
        const getCompletionRatioLastUpdated = new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl:Skilltron.app.AppHelper.getServerUrl("api/admin/getModuleAudienceCopyLastUpdated"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: data => {
                    const response = JSON.parse(data);
                    resolve(response);
                }
            }).submitRequest();
        });
        getCompletionRatioLastUpdated.then((response)=>{
            if(response !== null){
                let localeTime = moment.utc(response).local().format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                this.setState({
                    completionRatioLastUpdatedMessage: `${S.getLocaleText("analyticsView.completionRatioAnalytics.lastRefreshedTime").format(localeTime)} ${S.getLocaleText("analyticsView.completionRatioAnalytics.latestDataInfo")}`
                });
            }
            else{
                this.setState({
                    completionRatioLastUpdatedMessage: S.getLocaleText("analyticsView.completionRatioAnalytics.lastRefreshedGenericMessage")
                });
            }
        })
    },

    fetchArtifactsConfig:  function() {
        const artifactConfig = new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl:Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("artifact/config"),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: data => {
                    const response = JSON.parse(data);
                    resolve(response);
                }
            }).submitRequest();
        });
        artifactConfig.then((response)=>{
            if(response !== null){
                this.setState({
                    artifactConfigdata : response
                });
            }
        })
    },

    render: function () {
        return this.renderLearnerAnalytics();
    },

    renderToggleSwitch: function () {
        const me = this;
        return (<DisprzToggleSwitch
            items={
                [
                    {
                        id: ANALYTICS.MODULE,
                        label: S.getLocaleText('common.modules')
                    },
                    {
                        id: ANALYTICS.ARTIFACT,
                        label: S.getLocaleText('common.artefacts')
                    }
                ]}
            onChange={(e,item) => {
                me.setState({
                    selectedAnalytics : item.id
                })
             }}
            selectedId={this.state.selectedAnalytics}
            uniqueId={1736279240261}
        />)
    },

    renderModuleAnalytics: function () {
        const {
            isFetchedDataEmpty,
            completionRatioLastUpdatedMessage,
            userFilteredValues: { timePeriodType = 0, timePeriodValues = {}, skillIds = [] }
        } = this.state;

        const queryParam = this.getQueryParams();
        const { fromTimePeriod = null, toTimePeriod = null } = timePeriodValues;
        const isFilterApplied = (timePeriodType !== TIME_PERIOD_TYPES.ALL) || fromTimePeriod || toTimePeriod || skillIds?.length;
        const emptyDataMessage = isFilterApplied
            ? S.getLocaleText("analyticsView.completionRatioAnalytics.noRecordsFound")
            : S.getLocaleText("analyticsView.completionRatioAnalytics.completionAnalyticsAvailableMsg");

        return (
            <SkilltronUI.util.UserDataReport
                key={`${timePeriodType}-${fromTimePeriod}-${toTimePeriod}-${skillIds.join(',')}`}
                ctrCls={"col-xs-32 col-md-offset-1 col-md-10 col-lg-offset-2 col-lg-8 v-span-viewport-below-top-bar search-widget learner-analytics"}
                queryParams={queryParam}
                columns={this.getAnalyticsColumn()}
                isSelfPaced={false}
                user={this.props.user}
                isSearchFilterAsButton={true}
                onFetchUserModuleCompletions={this.updateAnalyticsRecordStatus}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                url={Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics")}
                showBottomToast={true}
                bottomToastContent={completionRatioLastUpdatedMessage}
                emptyDataMessage={emptyDataMessage} />
        )
    },

    renderArtifactAnalytics: function () {
        const queryParam = this.getArtifactQueryParams();
        const {fromTimePeriod,toTimePeriod,completedStatus,artifactProvider,artifactType,skills} = queryParam
        const emptyDataMessage = S.getLocaleText("analyticsView.completionRatioAnalytics.noRecordsFound")
        return (
            <SkilltronUI.util.UserDataReport
                key={`${fromTimePeriod}-${toTimePeriod}-${completedStatus}-${artifactProvider}-${artifactType}-${skills}`}
                ctrCls={"col-xs-32 col-md-offset-1 col-md-10 col-lg-offset-2 col-lg-8 v-span-viewport-below-top-bar search-widget learner-analytics"}
                queryParams={queryParam}
                columns={this.getArtifactAnalyticsColumn()}
                isSelfPaced={false}
                user={this.props.user}
                isSearchFilterAsButton={true}
                onFetchUserModuleCompletions={this.updateAnalyticsRecordStatus}
                displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}
                isPIIDataSortable={!this.props.user.isPIIDataEncrypted()}
                url={Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("artifactByUsers/summary")}
                resultFormatter={this.formatArtifactResponse}
                fetchingMessage={S.getLocaleText("analyticsView.completionRatioAnalytics.retrievingArtifactAnalyticsMsg")}
                emptyDataMessage={emptyDataMessage} />
        )
    },

    formatArtifactResponse : function (data) {
        const list = data.items
        const totalUserCount = data.totalCount
        return {list, totalUserCount};
    },

    renderLearnerAnalytics: function () {
        const {
            isFetchedDataEmpty,
            isArtifactEnabled = false,
            selectedAnalytics
        } = this.state;
        const canShowToggleSwitch =  this.props.enrolledModulesCount > 0 && isArtifactEnabled && this.props.enrolledArtifactsCount > 0
        return (
            <div className={"bg-overlay"}>
                <div className={"learner-analytics-list-visible learner-analytics-list-ctr"}>
                    <div className="header-row">
                        <div className="head-name">{S.getLocaleText("corpLandPageView.learnerProgressWidget.learningAnalytics")}</div>
                        {canShowToggleSwitch  && this.renderToggleSwitch()}
                        <div className={"buttons-right-align"}>
                            {this.renderSearchFilter()}
                            {<AppButton
                                    buttonLabel="common.exportToExcel"
                                    buttonCls="btn-export"
                                    buttonIconCls="icon-okay"
                                    disabled={isFetchedDataEmpty}
                                    clickHandler={selectedAnalytics === ANALYTICS.ARTIFACT? this.exportArtifactToExcel : this.exportToExcel}/>}
                            <AppButton
                                buttonIconCls={"icon-close-delete"}
                                clickHandler={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }}
                                buttonLabel=""
                                buttonCls="btn-close"
                            />
                        </div>
                    </div>
                    {selectedAnalytics === ANALYTICS.ARTIFACT ? this.renderArtifactAnalytics() : this.renderModuleAnalytics()}
                </div>
            </div>
        );
    },

    updateAnalyticsRecordStatus: function (isEmpty) {
        this.setState({
            isFetchedDataEmpty: isEmpty
        })
    },

    getAnalyticsColumn: function(){
        let me = this;

        let columns = [
            {
                key: "moduleName",
                customKey:"module_name",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.ModuleName"),
                cls: "break-long-text half-string-column break-long-word",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                isClickable: function () {
                    return !!me.props.onModuleClick
                },
                onClick: function (data) {
                    me.props.onModuleClick(data, me.props.user, me.props.isCompletionReport);
                }
            },
            {
                key: "moduleAuthorId",
                customKey:"moduleAuthorId",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleAuthorId"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleAuthorName",
                customKey:"moduleAuthorName",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleAuthorName"),
                cls: "break-long-text half-string-column break-long-word",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleType",
                customKey:"module_type",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel"),
                cls: "break-long-text half-string-column break-long-word",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.model.skill.SkillModule.getModuleTypeName(data["moduleTypeId"]) || data["moduleType"];
                }
            },
            {
                key: "skillName",
                customKey:"skill_name",
                name: S.getLocaleText("common.conditionalSkills"),
                cls: "break-long-text half-string-column break-long-word",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    if(me.props.user.isMultiTaggingEnabledLxpClient() && data.skillNames ){
                        const skillNames = data.skillNames.split(",");
                        if(skillNames.length > 3) {
                            return <span className="skill-tooltip-holder">
                                <span>{skillNames.slice(0,3).join(",")}</span>
                                <SkilltronUI.util.AppTag title={data["skillName"]} titles={['',...skillNames.slice(3)]}
                                                     ctrCls={`report-tooltip-tag`}/>
                            </span>;
                        } else {
                            return data.skillNames;
                        }
                    }
                    return data["skillName"];
                }
            },
            {
                key: "publishedOn",
                customKey:"Published_On",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.enrolledOnLabel"),
                cls: "break-long-text half-string-column ",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    if(data["publishedOn"]) {
                        return  me.getDateFormat(data, "publishedOn")
                    } else {
                        return <div className={"progress-indicator enrollment-indicator"}>
                                    <span className={"color-indicator not-enrolled"}>
                                        <span className={"completion-value"}>
                                            {S.getLocaleText("analyticsView.completionRatioAnalytics.notYetEnrolled")}
                                        </span>
                                    </span>
                        </div>
                    }
                }
            },
            {
                key: "enrollmentTypeDescription",
                customKey:"enrollment_type",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.enrollmentTypeLabel"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.model.skill.SkillModule.getEnrollmentTypeDescription(data["enrollmentType"]) || data["enrollmentTypeDescription"];
                }
            },
            {
                key: "completedOn",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.completedOnStatusLabel"),
                customKey:"Completed_On",
                cls: "col-sm-2 col-xs-5 break-long-text",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data["completionPercentage"] === 100 && data["completedOn"]) {
                        return 1;
                    } else if(data["completionPercentage"] > "0"  || data["startedOn"]) {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "lastAccessedOn",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.lastAccessedOnLabel"),
                customKey:"Last_Accessed_On",
                cls: "half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data["lastAccessedOn"] ? me.getDateFormat(data, "lastAccessedOn") : null;
                }
            },
            {
                key: "completionPercentage",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.completionPercentageLabel"),
                customKey:"Completion_Percentage",
                cls: "col-sm-2 col-xs-5 break-long-text",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data) {
                    return (<SkilltronUI.util.ProgressDisplayElement
                        setCompletionAccents={true}
                        animationDuration={1400}
                        trailAccent="accent1"
                        progressElementType="Circle"
                        height={50} width={50}
                        strokeWidth={10}
                        value={Math.round(data["completionPercentage"])}
                        identifier={"completionRatio-for{0}".format(data["keyId"])}
                    />)
                }
            },
            {
                key: "estimatedDuration",
                name: S.getLocaleText("analyticsView.learnerAnalytics.estimatedDuration"),
                customKey: "Estimated Duration",
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "timeSpent",
                name: S.getLocaleText("analyticsView.learnerAnalytics.timeSpent"),
                customKey: "Time Spent",
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },{
                key: "assesmentCount",
                name: S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.assessmentCount"),
                customKey: "Assessment Count",
                cls: "col-sm-3 col-xs-3 break-long-text long-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: 4
            },
            {
                key: "averageScore",
                name: S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.averageScore"),
                customKey: "Average Score",
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    const Not_Available = 'N/A';
                    if(data?.assesmentResult === Not_Available)
                        return <span>{Not_Available}</span>
                    else if(data?.averageScore)
                        return (<SkilltronUI.util.ProgressDisplayElement
                            height={50}
                            value={Math.round(Number(data.averageScore))|| 0}
                            progressElementType="Circle"
                            ctrCls="org-report-percent"
                            setCompletionAccents={true}
                            identifier={"completion-level-{0}".format(data["keyId"])}
                        />)
                    else return <span>-</span>
                    
                }
            },
            {
                key: "assesmentResult",
                name: S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.assesmentResult"),
                customKey: "Assessment Result",
                cls: "col-sm-3 col-xs-3 half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data) {
                    const Not_Available = 'N/A';
                    if(data?.assesmentResult === Not_Available)
                        return <span>{Not_Available}</span>
                    else
                        return <span>{data.assesmentResult ? data.assesmentResult : '-' }</span>
                }
            }
        ];

        if(isVersionEnabled(me.props.user)){
            
            const versionColumn = {
                key: "versionNumber",
                customKey: "versionNumber",
                name: S.getLocaleText("versioning.common.versionLabel"),
                cls: "col-sm-2 col-xs-5 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                isClickable: () => {
                    return !!me.props.onModuleClick
                },
                onClick: (data) => {
                    me.props.onModuleClick(data, me.props.user, me.props.isCompletionReport);
                },
                renderer: ({versionNumber = null, moduleTypeId = Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}) => {
                    const isVersionAvailable = versionNumber && moduleTypeId === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
                    const version = `${versionNumber}.0`;
                    
                    return isVersionAvailable ? <span style={{textAlign: 'center'}}>{version}</span> : <b>-</b>;       
                }
            };
            
            columns.splice(1, 0, versionColumn);
        }

        return columns;
    },

    getArtifactAnalyticsColumn: function () {
        var me = this;
        let columns = [
            {
                key: 'artifactName',
                name: S.getLocaleText("common.Analytics.artefactName"),
                sortable: true,
                cls: 'break-long-text half-string-column break-long-word',
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: 'artifactProvider',
                name: S.getLocaleText("common.Analytics.provider"),
                sortable: false,
                cls: 'break-long-text half-string-column break-long-word',
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: 'artifactType',
                name: S.getLocaleText("common.type"),
                sortable: false,
                cls: 'break-long-text half-string-column break-long-word',
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: 'estimatedDuration',
                name: S.getLocaleText("common.Analytics.duration"),
                sortable: true,
                cls: 'break-long-text half-string-column',
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: data => {
                    return data['estimatedDuration'] || '-';
                }
            },
            {
                key: 'timeSpent',
                name: S.getLocaleText("common.Analytics.timespent"),
                sortable: false,
                cls: 'break-long-text half-string-column',

                type: Skilltron.model.ColumnType.NUMBER,
                renderer: data => {
                    return data['timeSpent'] || '-';
                }
            },
            {
                key: 'completedStatus',
                name: S.getLocaleText("personalisedSkillsView.completionStatus"),
                sortable: false,
                cls: 'break-long-text half-string-column',
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: 'rating',
                name: S.getLocaleText("artifactView.ratingLabel"),
                sortable: true,
                cls: 'break-long-text half-string-column',
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: 'enrolledOn',
                name: S.getLocaleText("common.Analytics.enrolledOn"),
                sortable: true,
                cls: 'break-long-text half-string-column',
                dateFormat: 'MMM D, YYYY [at] h:mm A',
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    if(data["enrolledOn"]) {
                        return  me.getDateFormat(data, "enrolledOn")
                    }
                }
            },
            {
                key: 'skills',
                name: S.getLocaleText("common.skills"),
                sortable: false,
                cls: 'break-long-text half-string-column',
                type: Skilltron.model.ColumnType.STRING
            }
            
        ];
        return columns;

    },

    exportToExcel: function () {
        const downloadAnalyticsUrl = "api/analytics/downloadLearnerModuleAnalytics";
        let request = Utils.extend({}), summary = {};
        const logData = {
            logSender: "Learner Analytics",
            reportLevel: "By Learner",
            reportPage: 1
        };

        const filterObject = this.getFilterObjects();

        const queryParam = {
            userId: this.props.user.userId,
            fetchTotalCount: true,
            fetchModuleSpecificDetails: true,
            fetchAssesmentDetail: true,
            fetchAssesmentResult: true,
            fetchCompletionDetails: true,
            fetchIltDetails: true,
            isLearnerLevelReport: true,
            includeInActiveUsers: true,
            timeZoneOffsetInMins: new Date().getTimezoneOffset(),
            isReport: true,
            ...(filterObject || {})
        };

        request.urlWithParams = "{0}?{1}{2}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(downloadAnalyticsUrl), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(queryParam, [{userName: this.props.user.userName}]), '');
        request.bodyParams = {
            "workSheetName": S.getLocaleText("analyticsView.completionRatioAnalytics.completionRaioDetailsWorkSheetName"),
            "fileName": "{0}-{1}.xlsx".format("Learner-Module-Analytics", Skilltron.app.SimpleFileHelper.getTimestampForFileExport())
        };
        this.getExcelExport(request, true, logData, this.props.user);
    },

    exportArtifactToExcel: function () {
        const downloadAnalyticsUrl = "artifactByUsers/summary";
        let request = Utils.extend({}), summary = {};
        const logData = {
            logSender: "Learner Artifact Analytics",
            reportLevel: "By Learner",
            reportPage: 1
        };

        const queryParam = {...this.getArtifactQueryParams(),isReport:true}

        request.urlWithParams = "{0}?{1}{2}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl(downloadAnalyticsUrl), Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(queryParam, []), '');
        request.bodyParams = {
            "workSheetName": S.getLocaleText("artifactView.exportWorksheetname"),
            "fileName": "{0}-{1}.xlsx".format("Learner-Artifact-Analytics", Skilltron.app.SimpleFileHelper.getTimestampForFileExport()),
            "summary": {}
        };
        this.getExcelExport(request, true, logData, this.props.user);
    },

    getSkillsForLearner () {
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: this.props.user.userName,
            loggingEnabled: this.props.user.isLoggingEnabled(),
            logSender: "MySkillsListing",
            dbPointer: this.props.user.dbPointer
        }, true)
        .then(skills => {
            const skillList = skills?.map(skill => ({
                label: skill.name,
                value: skill.skillId 
            })).sort((a, b) => {
                const nameA = a.label?.toLowerCase();
                const nameB = b.label?.toLowerCase();
                if (nameA < nameB) return -1;
                if (nameA > nameB) return 1;
                return 0;
            });
            this.setState({ skills: skillList })
        });
    },

    getArtifactQueryParams: function(){
        const {skills,completedStatus = 3,artifactProvider =0,artifactType=0,timePeriodValues ={}} = this.state.userArtifactFilteredValues;
        const { fromTimePeriod = null, toTimePeriod = null } = timePeriodValues;

        const queryParam = {
            offset: 0,
            fetchCount: 25,
            timezoneOffsetInMins: new Date().getTimezoneOffset(),
            isLearnerLevelReport:true,
            userId: this.props.user.userId,
            completedStatus,
            artifactProvider,
            artifactType,
            ...(skills && skills?.length > 0) && { 
                skills: `[${skills.map(Number).join(',')}]`
            },
            ...(fromTimePeriod) && { fromTimePeriod },
            ...(toTimePeriod) && { toTimePeriod }
        };
        return queryParam
    },

    getQueryParams () {
        const filterObject = this.getFilterObjects();
        return {
            fetchCount: 25,
            offset: 0,
            userId: this.props.user.userId,
            fetchTotalCount: true,
            fetchModuleSpecificDetails: true,
            fetchAssesmentDetail: true,
            fetchAssesmentResult: true,
            fetchCompletionDetails: true,
            fetchIltDetails: true,
            isLearnerLevelReport: true,
            includeInActiveUsers: true,
            ...(filterObject || {})
        };
    },

    getFilterObjects () {
        const { timePeriodType = 0, timePeriodValues = {}, skillIds = [] } = this.state.userFilteredValues;
        const { fromTimePeriod = null, toTimePeriod = null } = timePeriodValues;
        const isSpecificTimePeriod = timePeriodType !== TIME_PERIOD_TYPES.ALL;
        const joinedSkillIds = skillIds.join(',');

        return {
            ...(timePeriodType && isSpecificTimePeriod) && { datePeriodType: timePeriodType },
            ...(fromTimePeriod && isSpecificTimePeriod) && { fromTimePeriod },
            ...(toTimePeriod && isSpecificTimePeriod) && { toTimePeriod },
            ...(joinedSkillIds) && { skillIds: joinedSkillIds }
        }
    },

    onSearch (searchValues) {
        const { timePeriodType = 0, fromTimePeriod = null, toTimePeriod = null, skillIds } = searchValues;
        this.setState({
            userFilteredValues: {
                timePeriodValues: {
                    fromTimePeriod,
                    toTimePeriod
                },
                timePeriodType,
                skillIds
            },
        })
    },

    onArtifactSearch (searchValues) {
        const {fromTimePeriod = null, toTimePeriod = null, completedStatus = 3, artifactProvider=0, artifactType = 0, skills } = searchValues || {};
        this.setState({
            userArtifactFilteredValues: {
                completedStatus,
                artifactProvider,
                artifactType,
                skills,
                timePeriodValues:{
                    fromTimePeriod,
                    toTimePeriod
                }
            },
        })
    },

    getAdditionalFilters () {
        const { 
            timePeriodType = TIME_PERIOD_TYPES.ALL, 
            skillIds 
        } = this.state.userFilteredValues;

        const additionalUserFilters = [{
            type: "list",
            key: "timePeriodType",
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.timePeriodType"),
            multiSelect: false,
            value: timePeriodType,
            conditionToDisable: {
                condition: SkilltronUI.util.UserSearchFilter.condition.EQUAL_TO,
                valueToCheck: TIME_PERIOD_TYPES.ALL
            },
            defaultValue: TIME_PERIOD_TYPES.ALL,
            clearable: false,
            keysToDisable: ["fromTimePeriod", "toTimePeriod"],
            isRequired: true,
            options: [{
                label: S.getLocaleText("common.all"),
                value: TIME_PERIOD_TYPES.ALL
            }, {
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.enrolledOnLabel"),
                value: TIME_PERIOD_TYPES.ENROLLED_ON
            }, {
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.lastAccessedOnLabel"),
                value: TIME_PERIOD_TYPES.LAST_ACCESSED_ON
            }]
        }, {
            type: "datetime",
            key: "fromTimePeriod",
            label: S.getLocaleText("widgets.userSelectionWidget.fromTimePeriod"),
            multiSelect: false,
            isRequired: true,
            maxDateValue: moment().endOf('day'),
            value: this.state.userFilteredValues.timePeriodValues?.fromTimePeriod || null
        }, {
            type: "datetime",
            key: "toTimePeriod",
            label: S.getLocaleText("widgets.userSelectionWidget.toTimePeriod"),
            multiSelect: false,
            isRequired: true,
            maxDateValue: moment().endOf('day'),
            value: this.state.userFilteredValues.timePeriodValues?.toTimePeriod || null
        }, {
            type: "list",
            key: "skillIds",
            label: S.getLocaleText("widgets.userSelectionWidget.skillName"),
            multiSelect: true,
            value: skillIds,
            options: this.state.skills || []
        }];

        return additionalUserFilters;
    },

    getArtifactAdditionalFilters () {
        const configData = this.state.artifactConfigdata;
        const {skills,completedStatus = 3,artifactProvider =0,artifactType=0} = this.state.userArtifactFilteredValues;
        const providerOptions = [{
            value: 0,
            label: S.getLocaleText('common.all')
        }]
    
        const typeOptions = [{
            value: 0,
            label: S.getLocaleText('common.all')
        }]
    
        if (Object.keys(configData).length > 0) {
            const providerList = configData.providers?.map(({ label, optionId }) => {
                return {
                    value: optionId,
                    label
                }
            })
            providerOptions.push(...providerList);
    
            const typeList = configData.types?.map(({ label, optionId }) => {
                return {
                    value: optionId,
                    label: optionId
                }
            })
            typeOptions.push(...typeList);
        }
        const additionalUserFilters = [
            {
                type: "datetime",
                key: "fromTimePeriod",
                label: S.getLocaleText("widgets.userSelectionWidget.fromTimePeriod"),
                multiSelect: false,
                maxDateValue: moment().endOf('day'),
                value: this.state.userArtifactFilteredValues?.timePeriodValues?.fromTimePeriod || null
            }, {
                type: "datetime",
                key: "toTimePeriod",
                label: S.getLocaleText("widgets.userSelectionWidget.toTimePeriod"),
                multiSelect: false,
                maxDateValue: moment().endOf('day'),
                value: this.state.userArtifactFilteredValues?.timePeriodValues?.toTimePeriod || null
            },
            {
                type: 'list',
                key: 'skills',
                label: S.getLocaleText("widgets.userSelectionWidget.skillName"),
                multiSelect: true,
                value: skills,
                options: configData?.skills?.map(({ optionId, label }) => {
                    return {
                        value: optionId,
                        label
                    };
                })
            },
            {
                type: 'list',
                key: 'completedStatus',
                label: S.getLocaleText("personalisedSkillsView.completionStatus"),
                multiSelect: false,
                defaultValue:3,
                value:completedStatus,
                options: [
                    { value: 3, label:  S.getLocaleText("common.all") },
                    { value: 1, label: S.getLocaleText("common.completed") },
                    { value: 2, label: S.getLocaleText("common.notCompleted") }
                ]
            },
            {
                type: "list",
                key: "artifactProvider",
                label: S.getLocaleText("common.Analytics.provider"),
                value: artifactProvider,
                multiSelect: false,
                options: providerOptions
            },
            {
                type: "list",
                key: "artifactType",
                label: S.getLocaleText("common.type"),
                value:artifactType,
                multiSelect: false,
                isInsideFilter: true,
                options: typeOptions
            }
        ]

        return additionalUserFilters
    },

    renderSearchFilter () {
        const isArtifactView = this.state.selectedAnalytics === ANALYTICS.ARTIFACT;
        return <div className="filter-export-ctr">
            <SkilltronUI.util.UserSearchFilter 
                key={`assignment-analytics-filter-${this.state.selectedAnalytics}`}
                onSearch={isArtifactView ? this.onArtifactSearch : this.onSearch }
                isSearchFilterAsIcon={true}
                hideDefaultFilters={true}
                userFilteredValues={this.state.userFilteredValues}
                additionalUserFilters={isArtifactView ? this.getArtifactAdditionalFilters() : this.getAdditionalFilters()}
                user={this.props.user} 
            />
        </div>
    },
    
     getDateFormat(data, key) {
        const displayTime = Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings);
        var value;
        if(displayTime){
            value = (data[key] === "" || data[key] === "-" || data[key] === 0 || data[key] === "0") ?
            "" : moment(data[key]).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
        } else if(!displayTime){
            value = (data[key] === "" || data[key] === "-" || data[key] === 0 || data[key] === "0") ?
            "" : moment(data[key]).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
        }
        return value;
    },

    toTitleCase : (text) => text?.split(' ').map((word, i) => word.length > 0 ? word[0].toUpperCase() + word.slice(1) : '').join(' ')
});
