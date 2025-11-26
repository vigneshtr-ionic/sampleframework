import { isVersionColumnAvailable } from "../../views/versioning/helper/VersioningHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.UserDataReport = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        url:React.PropTypes.string,
        user: React.PropTypes.object,
        userSelectedValues: React.PropTypes.array,
        userSelectedIds: React.PropTypes.object,
        isSelfPaced:React.PropTypes.bool,
        isReportByUserAttribute:React.PropTypes.bool,
        isReportByUser:React.PropTypes.bool,
        queryParams:React.PropTypes.any,
        onUserClick:React.PropTypes.func,
        isCompletionReport: React.PropTypes.bool,
        onModuleClick:React.PropTypes.func,
        onFetchUserModuleCompletions:React.PropTypes.func,
        isCompletionAnalyticsForJourney: React.PropTypes.bool,
        columns: React.PropTypes.array,
        resultFormatter:React.PropTypes.func,
        displayTime: React.PropTypes.bool,
        isPIIDataSortable: React.PropTypes.bool,
        userIds: React.PropTypes.array,
        ctrCls: React.PropTypes.string
    },
    getDefaultProps: function () {
        return{
            isSelfPaced:false,
            isReportByUserAttribute:false,
            isReportByUser:false,
            userSelectedValues: [],
            userSelectedIds:null,
            isCompletionAnalyticsForJourney: false,
            onModuleClick: null,
            columns: [],
            displayTime: true,
            isPIIDataSortable: true,
            userIds: [],
            isCompletionReport: true,
            ctrCls: "",
            canFetchData: true
        }
    },
    getInitialState: function () {
        return{
            currentPaginationIndex:1,
            totalUserCount:0,
            sortColumn:"",
            sortOrder:Skilltron.model.SortOrder.ASC,
            pageSize:this.props.queryParams.fetchCount,
            updateKey: new Date().valueOf(),
            userModuleCompletions: []
        }
    },
    componentDidMount: function () {
        if(this.props.canFetchData) {
            this.getuserModuleCompletionsReport();
        } else {
            this.setState({
                updateKey: new Date().valueOf(),
                isDataLoading: false,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },
    componentWillReceiveProps: function (nextProps) {
        var isNotEqualProps = !Skilltron.app.AppHelper.areObjectsEqual(nextProps.userSelectedValues, this.props.userSelectedValues) || (JSON.stringify(this.props.userSelectedIds) !== JSON.stringify(nextProps.userSelectedIds) || JSON.stringify(this.props.userIds) !== JSON.stringify(nextProps.userIds));
        if(!nextProps.canFetchData)
        {
            this.setState({
                isDataLoading: false,
                currentPaginationIndex: 1,
                updateKey: new Date().valueOf(),
                userModuleCompletions: []
            });
            return;
        }
        if(isNotEqualProps) {
            this.setState({
                isDataLoading: true,
                currentPaginationIndex: 1
            }, function () {
                this.getuserModuleCompletionsReport()
            })
        }
    },

    showFetchingMessage: function () {
        var displayMsg = this.props.fetchingMessage || S.getLocaleText("analyticsView.completionRatioAnalytics.retrievingCompletionAnalyticsMsg");
        return <SkilltronUI.util.EmptyDataView displayMsg={displayMsg}
                                               iconCls="icon-modules" />;
    },

    showEmptyData: function () {
        var displayMsg = this.props.emptyDataMessage || S.getLocaleText("analyticsView.completionRatioAnalytics.completionAnalyticsAvailableMsg");
        return (
            <div className="admin-feedback full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={displayMsg}
                    iconCls="icon-feedback"
                    ctrCls={"student-analytics-ctr white-bg text-center " + this.props.ctrCls}
                />
            </div>
        );
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        if(this.props.skillId > 0) {
            return true;
        }
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    showData:function () {
        const isLessthan90Days = this.isDateDiffWithInRange(this.props.userSelectedValues?.find(item => item.fromTimePeriod)?.fromTimePeriod, this.props.userSelectedValues?.find(item => item.toTimePeriod)?.toTimePeriod);
        return (<div className={"module-analytics"+this.props.ctrCls}>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                             nonSelectable={true}
                                             rowsData={this.state.userModuleCompletions}
                                             currentPaginationIndex ={this.state.currentPaginationIndex}
                                             totalCount={this.state.totalUserCount}
                                             columns={this.getAnalyticsColumns()}
                                             identifierColumn="keyId"
                                             ctrCls={"col-xs-12 no-padding "}
                                             editable={false}
                                             hideBottomButtons={true}
                                             deletable={false}
                                             searchable={false}
                                             pageLoadingState={this.state.loadingState}
                                             isPagingNeeded={true}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             isProcessing={this.state.isDataLoading}
                                             onSortChange={this.handleSortChange}
                                             serverSideSorting={true}
                                             serverSidePaging={true}
                                             pageSize={this.state.pageSize}
                                             sortColumn={this.state.sortColumn}
                                             sortOrder={this.state.sortOrder}
                                             showBottomToast = {this.props.showBottomToast}
                                             displayTime={this.props.displayTime}
                                             emptyDataMessage={
                                                !this.props.canFetchData ? (
                                                        isLessthan90Days 
                                                            ? S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabelBeforeLoad")
                                                            : S.getLocaleText("analyticsView.completionRatioAnalytics.filterTimePeriodLabel")
                                                    ) : ""
                                             }
                                             bottomToastContent={this.props.bottomToastContent} />
        </div>)
    },
    handleSortChange: function (column, sortOrder) {
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
            isDataLoading: this.props.canFetchData
        }, function () {
            if(this.props.canFetchData) {
                this.getuserModuleCompletionsReport();
            }
        });
    },
    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            currentPaginationIndex: index || 1,
            isDataLoading: true
        }, function () {
            me.getuserModuleCompletionsReport();
        });
    },
    setKeyIndex: function (report) {
        return report.forEach(function (data, index) {
            data["keyId"] = index;
            return data;
        });
    },
    getuserModuleCompletionsReport:function (filterUrl) {
        var me =this;
        var params = this.props.queryParams;
        params.offset = ((this.state.currentPaginationIndex || 1) - 1) * 25;
        params.orderBy = this.state.sortColumn || "";
        params.orderByType = this.state.sortOrder || Skilltron.model.SortOrder.ASC;
        params.timezoneOffsetInMins = new Date().getTimezoneOffset();

        Object.keys(params).forEach(function (param) {
            if (param === "fetchTotalCount" || param === "fetchTotalUserCount") {
                params[param] = this.state.currentPaginationIndex === 1;
            }
        }, this);

        const userIds = this.props.userIds.reduce((userIds, userId) => `${userIds}&uId=${userId}`, '')

        var urlWithParams = "{0}?{1}{2}".format(filterUrl ? filterUrl : this.props.url, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.props.userSelectedValues), userIds);
        if(this.props.userSelectedIds)
        {
            var keysArray = Object.keys(this.props.userSelectedIds);
            var userSelectedDataArray = [];
            keysArray.forEach(function (key) {
                var dataset = me.props.userSelectedIds[key];
                var keyWiseSelectedData = dataset.map(function (data) {
                    return "{0}={1}".format(key,data);
                });
                userSelectedDataArray = userSelectedDataArray.concat(keyWiseSelectedData);
            });
            var paramString = userSelectedDataArray.join('&');
            urlWithParams = [urlWithParams,paramString].join('&');
        }

        if(this.props.supportLog){
            Logger.logInfo({
                dbPointer: me.props.user.dbPointer,
                logText: "Report loading",
                host: window.location.host,
                level: "INFO",
                logSender: me.props.logData.logSender,
                userAgentString: navigator.userAgent,
                userName: me.props.user.userName,
                additionalData: {
                    serviceUrl: urlWithParams,
                    url: window.location.href,
                    reportLevel: me.props.logData.reportLevel,
                    reportPage: me.props.logData.reportPage,
                    pageNo: (params.offset / 25) + 1
                }
            })
            var startTime = new Date();
        }

        var getUserDetailRequest = new Heuristix.AjaxCaller({
            serviceUrl:  urlWithParams,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if(me.props.supportLog){
                    var endTime = new Date();
                    Logger.logInfo({
                        dbPointer: me.props.user.dbPointer,
                        logText: "Report loaded",
                        host: window.location.host,
                        level: "INFO",
                        logSender: me.props.logData.logSender,
                        userAgentString: navigator.userAgent,
                        userName: me.props.user.userName,
                        timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                        additionalData: {
                            serviceUrl: urlWithParams,
                            url: window.location.href,
                            reportLevel: me.props.logData.reportLevel,
                            reportPage: me.props.logData.reportPage,
                            pageNo: (params.offset / 25) + 1
                        }
                    })
                }
                var report = [], totalUserCount = me.state.totalUserCount;

                if(typeof me.props.resultFormatter === "function") {
                    report = me.props.resultFormatter(JSON.parse(data));
                }
                else {
                    report = JSON.parse(data);
                }

                var fetchedReport = [];
                fetchedReport = report.list ? report.list : report;
                if (fetchedReport.length > 0 && me.state.currentPaginationIndex === 1) {
                    totalUserCount = report.totalUserCount ? report.totalUserCount : report[0].totalCount ? report[0].totalCount : totalUserCount;
                }

                me.setKeyIndex(fetchedReport);
                me.setState({
                    userModuleCompletions: fetchedReport,
                    totalUserCount: totalUserCount,
                    updateKey: new Date().valueOf(),
                    isDataLoading: false,
                    isLearnerAnalytics: report.list && report.totalUserCount,
                    loadingState:fetchedReport.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    me.props.onFetchUserModuleCompletions(fetchedReport && fetchedReport.length === 0);
                })
            }
        });
        getUserDetailRequest.submitRequest();
    },
    getAnalyticsColumns: function () {

        if(this.props.columns.length > 0) {
            return this.props.columns;
        }
        var me = this;
        var columns = [];

        const { organizationalMetaDataFields=[] } = me.props.user;
        const { userModuleCompletions =[] } = me.state;

        var isLearnerAnalytics = this.state.isLearnerAnalytics;

        function getDateFormat(data, key) {
            var value;
            if(me.props.displayTime){
                value = (data[key] === "" || data[key] === "-" || data[key] === 0 || data[key] === "0") ?
                "" : moment(data[key]).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            } else if(!me.props.displayTime){
                value = (data[key] === "" || data[key] === "-" || data[key] === 0 || data[key] === "0") ?
                "" : moment(data[key]).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime());
            }
            return value;
        }

        if(!this.props.queryParams.moduleUserId){
            columns =  columns.concat([
                {
                    key: me.props.isReportByUserAttribute || me.props.isReportByUser ? "userName" : "userDisplayName",
                    customKey:me.props.isReportByUserAttribute || me.props.isReportByUser ? "user name" : "first_name",
                    name: S.getLocaleText("common.userFullName"),
                    cls: "break-long-text half-string-column",
                    sortable: me.props.isPIIDataSortable,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return me.props.isReportByUserAttribute || me.props.isReportByUser ? Skilltron.app.AppHelper.toTitleCase(data.userName) : Skilltron.app.AppHelper.toTitleCase(data.userDisplayName)
                    },
                    isClickable: function () {
                        return !!me.props.onUserClick
                    },
                    onClick: function (data) {
                        me.props.onUserClick(data);
                    }
                },
                {
                    key: me.props.isReportByUserAttribute || me.props.isReportByUser ? "userId" : "userName",
                    customKey:me.props.isReportByUserAttribute || me.props.isReportByUser ? "user id" : "user_name",
                    name: S.getLocaleText("common.userName"),
                    cls: "break-long-text half-string-column",
                    sortable: me.props.isPIIDataSortable,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "email",
                    name: S.getLocaleText("admin.common.userEmail"),
                    cls: "raw-column-data half-string-column break-long-text",
                    sortable: me.props.isPIIDataSortable,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "userStatus",
                    name: S.getLocaleText("common.userStatus"),
                    cls: "break-long-text half-string-column",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING,
                }
            ]);
        }
        if (!this.props.queryParams.fieldId && !this.props.isReportByUser) {
            let versionColumn = {
                key: "versionNumber",
                customKey: "versionNumber",
                name: S.getLocaleText("versioning.common.versionLabel"),
                cls: "col-sm-2 col-xs-5 break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                isClickable: (data) => {
                    const {versionNumber = null,moduleTypeId = Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED} = data;
                    const isVersionAvailable = isVersionColumnAvailable(versionNumber,moduleTypeId);
                    
                    return !!me.props.onModuleClick && isVersionAvailable;
                },
                onClick: (data) => {
                    const {versionNumber = null,moduleTypeId = Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED} = data;
                    const isVersionAvailable = isVersionColumnAvailable(versionNumber,moduleTypeId);
                    
                    if(isVersionAvailable){
                        me.props.onModuleClick(data, me.props.user, me.props.isCompletionReport);
                    }
                }
            };

            columns = columns.concat([
                {
                    key: "moduleName",
                    customKey:"module_name",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.ModuleName"),
                    cls: "break-long-text half-string-column",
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
                    cls: "break-long-text half-string-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING
                }
            ]);
            if(!this.props.queryParams.moduleType) {
                columns.push(
                    {
                        key: "moduleType",
                        customKey:"module_type",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel"),
                        cls: "break-long-text half-string-column",
                        sortable: true,
                        type: Skilltron.model.ColumnType.STRING,
                        renderer: function (data) {
                            return Skilltron.model.skill.SkillModule.getModuleTypeName(data["moduleTypeId"]) || data["moduleType"];
                        }
                    }
                );

                //insert version column after module name
                var versionColumnToAdd = { 
                    ...versionColumn , 
                    renderer: ({versionNumber = null,moduleTypeId = Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}) => {
                        
                        const isVersionAvailable = isVersionColumnAvailable(versionNumber,moduleTypeId);
                        const version = `${versionNumber}.0`;
                        return isVersionAvailable ? <span style={{textAlign: 'center'}}>{version}</span> : <b>-</b>;       
                    }
                }
                const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
                
                if(versionConfig?.isVersionEnabled){
                    columns.splice( 5, 0, versionColumnToAdd);
                }
            }
            if(!this.props.queryParams.skillId){
                columns.push({
                    key: "skillName",
                    customKey:"skill_name",
                    name: S.getLocaleText("common.conditionalSkills"),
                    cls: "break-long-text half-string-column",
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
                });
            }
            columns = columns.concat([


                {
                    key: "publishedOn",
                    customKey:"Published_On",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.enrolledOnLabel"),
                    cls: "break-long-text half-string-column ",
                    sortable: true,
                    type: Skilltron.model.ColumnType.DATE,
                    renderer: function (data) {
                        if(data["publishedOn"]) {
                            return  getDateFormat(data, "publishedOn")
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
                }]);

            if (this.props.queryParams.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
                columns = columns.concat([
                    {
                        key: "startedOn",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.startedOnLabel"),
                        customKey:"Started_On",
                        cls: "break-long-text half-string-column",
                        sortable: true,
                        type: Skilltron.model.ColumnType.DATE,
                        renderer: function (data) {
                            if (data["startedOn"] &&  data["startedOn"] !== "-") {
                                return getDateFormat(data, "startedOn");
                            } else {
                                return "-";
                            }
                        }
                    }
                ]);

                //insert version column after module name
                var versionColumnToAdd = { 
                    ...versionColumn , 
                    renderer: ({versionNumber = null, moduleTypeId = Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}) => {
                        
                        const isVersionAvailable = isVersionColumnAvailable(versionNumber, moduleTypeId);
                        const version = `${versionNumber}.0`;
                        return isVersionAvailable ? <span style={{textAlign: 'center'}}>{version}</span> : <b>-</b>;       
                    }
                }
                const versionConfig = this.props?.user?.getPlatformModuleConfiguration().getVersionConfig();
                
                if(versionConfig?.isVersionEnabled){
                    columns.splice( 5, 0, versionColumnToAdd);
                }
            }


            columns = columns.concat([{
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
                    } else if(data["completionPercentage"] > "0" || data["startedOn"]) {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },{
                key: "lastAccessedOn",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.lastAccessedOnLabel"),
                customKey:"Last_Accessed_On",
                cls: "half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data["lastAccessedOn"] ? getDateFormat(data, "lastAccessedOn") : null;
                }
            },{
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
            }]);

            if(this.props.user.isContentRetirementEnabled()) {
                columns = columns.concat([{
                    key: "isRetired",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.retirementStatusLabel"),
                    cls: "col-sm-2 col-xs-5 break-long-text",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return data["isRetired"] 
                            ? S.getLocaleText("analyticsView.completionRatioAnalytics.retiredLabel") 
                            : S.getLocaleText("analyticsView.completionRatioAnalytics.activeLabel");
                    }
                }]);
            }
        }
        else {
            columns.push(
                {
                    key: "moduleCount",
                    customKey:"modules",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
                    cls: "col-sm-3 col-xs-3",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "completionRatio",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                    cls: "col-sm-3 col-xs-3 half-string-column",
                    customKey:"Completion Ratio",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data["completionRatio"])}
                                                                         identifier={"completionRatio-for-{0}".format(data["keyId"])}/>);
                    }
                },
                {
                    key: "avgCompletionPercentage",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                    customKey:"Completion Level",
                    cls: "col-sm-3 col-xs-3 half-string-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data["avgCompletionPercentage"])}
                                                                         identifier={"completionLevel-for-{0}".format(data["keyId"])}/>);
                    }
                }
            )
        }

        if(this.props.isCompletionAnalyticsForJourney) {
            var col = {
                key: "journeyName",
                customKey:"journey_name",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.journeyName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            }
            columns.splice(2, 0, col);
        }

        if ((organizationalMetaDataFields && organizationalMetaDataFields.length > 0) && userModuleCompletions.length > 0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(userModuleCompletions[0], organizationalMetaDataFields)
            columns = columns.concat(udfColumns)
        }

        return columns;
    }
});
