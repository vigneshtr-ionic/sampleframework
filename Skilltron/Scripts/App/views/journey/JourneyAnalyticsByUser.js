Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyAnalyticsByUser = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object,
        updateKey: React.PropTypes.number,
        onRefresh: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            journayAnalyticsData: null,
            totalCount: 0,
            currentPaginationIndex: 1,
            isDataLoading: false,
            pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            pageSize: 25,
            isDownloading: false,
            isFilterChanged: false,
            userSelectedValues: [],
            userFilteredValues: {},
            selectedView:1,
            showAdditionalNotifyOptions: false,
            includeInActiveUsers: true,
            updateKey: new Date().valueOf(),
            selectedRecords:[],
            launchedDateFilterOptions:[],
            sortColumn: "",
            sortOrder: "",
            lastScoreUpdatedOn: null
        }
    },

    getDefaultProps: function () {
        return {
            updateKey: 0,
            onRefresh: Utils.emptyFn
        }
    },

    componentDidMount: function () {
        this.getAnalyticsData();
        if(this.props.journeyData.isDripJourney()){
            this.getLaunchedDateFilterOptions();
        }
    },

    getLaunchedDateFilterOptions: function(){
        var me = this;
        var getLaunchedDateFilterOptions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/{0}/launchedDate".format(this.props.journeyData.journeyId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var filterOption = JSON.parse(responseText);
                me.setState({
                    launchedDateFilterOptions: filterOption
                });
            }
        });
        getLaunchedDateFilterOptions.submitRequest();
    },

    showEmptyData: function () {
        return <div className={"journey-analytics-container journey-analytics-module-container empty-journey-analytics"}>
            <div className={"journey-analytics-filter-container"} key={"journey-analytics-by-module-filter"}>
                {this.renderActionButtons()}
            </div>
            <div className="journey-analytics-filter-option-container" key={"journey-analytics-search-bar-container"}>
                <SkilltronUI.util.UserSearchFilter key={"journey-analytics-by-module-filter"}
                                                   isSearchInProgress={this.state.isDataLoading}
                                                   onSearch={this.triggerFilter}
                                                   additionalUserFilters={this.getAdditionalFilterParams()}
                                                   isFilterChanged={this.state.isFilterChanged}
                                                   userFilteredValues={this.state.userFilteredValues}
                                                   user={this.props.user} />
                <SkilltronUI.util.Checkbox checked={this.state.includeInActiveUsers}
                                    checkBoxLabel = {S.getLocaleText("skillDetailedView.journey.analyticsView.includeInactive")}
                                    cls={"user-status-checkbox"}
                                    onCheckboxChange={this.toggleUserStatus}/>
            </div>
            {this.state.isDataLoading
                ? this.getPartialLoadingMask()
                : <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                            displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.emptyDataMsg")}
                                            iconCls="icon-buzz-bubbles"/>
            }

        </div>

    },

    getPartialLoadingMask: function(){
        return (
            <div className="rendering-rows-ctr">
                <div className="animated-spinner-2"/>
                <div>{S.getLocaleText("widgets.searchWidget.processingRequestLabel")}</div>
            </div>
        );
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                               displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.fetchingAnalyticsLabel")}
                                               iconCls="icon-buzz-bubbles"/>;
    },

    showData: function () {
        var scoreCardMeta = JSON.parse(this.props.journeyData.scorecardMetaData);
        const { organizationalMetaDataFields =[] } = this.props.user;
        const { journayAnalyticsData =[]} = this.state
        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            },
            {
                key: "email",
                name: S.getLocaleText("common.email"),
                cls: " break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "journeyType",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.journeyType"),
                cls: " break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "journeyElementsCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.journeyElementLabel"),
                cls: "text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.journeyElementsCount === 0 ? '-' : data.journeyElementsCount;
                }
            },
            {
                key: "elementCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.assignedElementsLabel"),
                cls: "text-center",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.elementCount === 0 ? '-' : data.elementCount;
                }
            },
            {
                key: "enrollmentDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.enrollmentDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data.enrollmentDate ? moment(data.enrollmentDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "startDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.startDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data.startDate ? moment(data.startDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "dueDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.dueDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data.dueDate ? moment(data.dueDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "endDate",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completionDate"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data["avgCompletionPercentage"] === 100 && data["endDate"]) {
                        return 1;
                    } else if(data["avgCompletionPercentage"] > "0") {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "participationCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.participationLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement
                        height={50}
                        value={Math.round(data.participationPercent)}
                        progressElementType="Circle"
                        setCompletionAccents={true}
                        identifier={"participation-level-{0}".format(data.userId)}
                    />
                }
            },
            {
                key: "avgCompletionPercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completionLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement
                        height={50}
                        value={Math.round(data.avgCompletionPercentage)}
                        progressElementType="Circle"
                        setCompletionAccents={true}
                        identifier={"completion-level-{0}".format(data.userId)}
                    />;
                }
            },
            {
                key: "completionCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.completedElements"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.completionCount === 0 ? '-' : data.completionCount;
                }
            },
            {
                key: "assesmentCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.assesmentsLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.assesmentCount === 0 || !data.assesmentCount ? '-' : data.assesmentCount;
                }
            },
            {
                key: "averageScore",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.averageScoreLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data.averageScorePercentage)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"pass-passPercentage-{0}".format(data.userId)}
                        />
                    );
                }
            },
            {
                key: "passPercent",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.passLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data.passPercent)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"pass-percent-{0}".format(data.userId)}
                        />
                    );
                }
            },
        ];
        if(this.props.user.getOjtConfig()?.isEnabled && (this.props.journeyData.assignmentFlow == Skilltron.model.Journey.AssignmentFlows.RIGID
             || this.props.journeyData.assignmentFlow == Skilltron.model.Journey.AssignmentFlows.DRIP))
        {
            columns = [...columns,{
                key: "ojtCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.ojtsLable"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data?.ojtCount > 0 ? data.ojtCount : '-';
                }
            },
            {
                key: "gradedOjtCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.gardedOjtsLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data?.gradedOJTCount > 0 ? data.gradedOJTCount : '-';
                }
            },
            {
                key: "ojtAvgScorePercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.ojtAvgScorePercentage"),
                cls: "learner-tooltip",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.avgOjtScoreInfoText"),
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data?.ojtScorePercentage)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"ojtAvgScorePercentage-{0}".format(data.userId)}
                        />
                    );
                }
            },
            {
                key: "ojtPassPercent",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.ojtPassPercentage"),
                cls: "learner-tooltip",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.avgOjtPassInfoText"),
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data?.passPercentage)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"ojtPassPercent-{0}".format(data.userId)}
                        />
                    );
                }
            }]
        }
        if(this.props.user.isJourneyScoreCardEnabled() && this.props.journeyData.scorecardId > 0 && scoreCardMeta?.isPublished){
            columns.push({
                key: "weightedScore",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.weightedScoreLabel"),
                cls: "weighted-score",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.lastUpdatedOn").format(moment(this.state?.lastScoreUpdatedOn).format("DD-MM-YYYY"),moment(this.state?.lastScoreUpdatedOn).format("hh:mm A")),
                renderer: function(data){

                    return <SkilltronUI.util.ProgressDisplayElement
                            height={50} width={50}
                            value={Math.round(data.weightedScore || 0)}
                            progressElementType="Circle"
                            setCompletionAccents={true}
                            identifier={"weighted-score-{0}".format(data.userId)}
                        />
                }
            })

            columns.push({
                key: 'result',
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.status"),
                sortable: true,
                searchable: false,
                filterable: false,
                cls: "date-column",
                type: Skilltron.model.ColumnType.STRING,
                rowInfoText: S.getLocaleText("skillDetailedView.journey.analyticsView.lastUpdatedOn").format(moment(this.state?.lastScoreUpdatedOn).format("DD-MM-YYYY"),moment(this.state?.lastScoreUpdatedOn).format("hh:mm A")),
                renderer: (data) => {
                    if(!data.result){
                        return "-"
                    }
                    return (
                        <div className={"result-status"}>
                            <span className={"status-dot {0}".format(data.result.toLowerCase())}></span>
                            {Skilltron.app.AppHelper.toTitleCase(data.result)}
                        </div>
                    );
                }
            })
        }

        if ((organizationalMetaDataFields && organizationalMetaDataFields.length > 0) && journayAnalyticsData.length > 0) {
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(journayAnalyticsData[0], organizationalMetaDataFields, false)
            columns = columns.concat(udfColumns)
        }

        var buttonLabel = S.getLocaleText("common.export");
        if (this.state.isDownloading) {
            buttonLabel = S.getLocaleText("common.exporting");
        }

        return <div className={"journey-analytics-container journey-analytics-module-container"}>
            <AppButton clickHandler={this.onExportClick}
                       disabled={this.state.isDownloading}
                       buttonLabel={buttonLabel}
                       buttonCls="export-journey-btn"/>
            <div className={"journey-analytics-filter-container"} key={"journey-analytics-by-module-filter"}>
                {this.renderActionButtons()}
            </div>
            <div className="journey-analytics-filter-option-container" key={"journey-analytics-search-bar-container"}>

                <SkilltronUI.util.UserSearchFilter key={"journey-analytics-by-module-filter"}
                                                   isSearchInProgress={this.state.isDataLoading}
                                                   onSearch={this.triggerFilter}
                                                   additionalUserFilters={this.getAdditionalFilterParams()}
                                                   isFilterChanged={this.state.isFilterChanged}
                                                   userFilteredValues={this.state.userFilteredValues}
                                                   user={this.props.user} />
                <SkilltronUI.util.Checkbox checked={this.state.includeInActiveUsers}
                                    checkBoxLabel = {S.getLocaleText("skillDetailedView.journey.analyticsView.includeInactive")}
                                    cls={"user-status-checkbox"}
                                    onCheckboxChange={this.toggleUserStatus}/>
            </div>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey}
                                             nonSelectable={false}
                                             rowsData={this.state.journayAnalyticsData}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             currentPaginationIndex={this.state.currentPaginationIndex}
                                             isPagingNeeded={true}
                                             columns={columns}
                                             sortColumn={this.state.sortColumn}
                                             sortOrder={this.state.sortOrder}
                                             identifierColumn="userId"
                                             ctrCls={" col-xs-12 journey-analytics with-title"}
                                             editable={false}
                                             deletable={false}
                                             totalCount={this.state.totalCount}
                                             isProcessing={this.state.isDataLoading}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             pageLoadingState={this.state.pageLoadingState}
                                             pageSize={this.state.pageSize}
                                             searchable={false}
                                             hideBottomButtons={true}
                                             onRowChecked={this.onRecordSelection}
                                             onFetchAllRecordsForSelection={this.getAllUserIdsForSelection}
                                             serverSidePaging={true}
                                             onSortChange={this.handleSortChange}
                                             onClearAllSelection={this.onClearAllSelection}
            />
            {this.renderConfirmationAlert()}
        </div>;

    },

    handleSortChange: function(column, sortOrder){
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
            isDataLoading: true
        }, function () {
            me.getAnalyticsData();
        });
    },

    onClearAllSelection: function(){
        this.setState({
            selectedRecords: []
        })
    },

    getAllUserIdsForSelection: function (cb) {
        var me = this;
        cb = cb || Utils.emptyFn;
        this.setState({
            isDataLoading: true
        });
        var queryParam ={
            includeInActiveUsers: this.state.includeInActiveUsers,
            details: false,
            isReport: false,
        };

        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learners?{1}".format(this.props.journeyData.journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(queryParam, this.state.userSelectedValues)));
        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var usersList = JSON.parse(data) || [];
                var selectedRecords = usersList.items.map(function(user){
                    return user.userId
                })
                me.setState({
                    isDataLoading: false,
                    selectedRecords: selectedRecords
                }, function () {
                    cb(selectedRecords);
                });
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    renderConfirmationAlert: function () {
        var toRender = "";
        if (this.state.showConfirmationAlert) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert 
                        messageText={<div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.wantToTriggerReminderEmail")}</div>
                            <div>{S.getLocaleText("moduleDetailedView.moduleAnalytics.notSentToCompleted")}</div>
                        </div>}
                        onSubmit={this.sendReminderEmailToUsers}
                        onCancel={this.hideConfirmationAlert}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    onRecordSelection: function(records){
        selectedRecords = records.map(function(record){
            return record.identifier;
        })
        this.setState({
            selectedRecords: selectedRecords
        });
    },

    renderActionButtons: function(){

        var overlayElement =
                (this.state.showAdditionalNotifyOptions) ? <div className={"menu-action-overlay"}/> : "";

        var reloadButton = (<div className={"reload-btn"} key={"reload-btn"}
                            onClick={this.state.isDataLoading ? Utils.emptyFn : this.reloadData}>
                    <AppIcon
                        isNewIcon={true}
                        ctrCls={"{0}".format(this.state.isDataLoading ? "disabled" : "")}
                        iconCls="corp-refresh-icon"/>
                </div>);

        buttons = [
            reloadButton,
            <div className={"input-group reminder-btn "} key={"reminder-btn"}>
                <div className={"action-heading"}>
                    {this.renderAdditionalNotifyOptions()}
                </div>
                {overlayElement}
            </div>
        ];


        return <div className="additional-filter-option">
                {buttons}
            </div>
    },

    reloadData: function(){
        this.props.onRefresh();
    },

    renderAdditionalNotifyOptions: function () {

        var isNotificationDisabled =  this.state.isDataLoading || !this.isReminderEnabled()
        var expandedOptions = <ul className={"options-list list-group template-options"}>
                                <li key="1" className={"option-item list-group-item {0}".format(isNotificationDisabled ? " disable-action" : "")}
                                    onClick={isNotificationDisabled ? Utils.emptyFn :this.showConfirmationAlert}>
                                    <AppIcon iconCls={"icon-email-new"} ctrCls="journey-planner-icon alert-icon"/>
                                    <span
                                        className="option-label alert-label">{S.getLocaleText("moduleDetailedView.moduleAnalytics.sendReminderEmail")} </span>
                                    <div className={"description-tooltip-ctr"}>
                                        <div className="description-trigger-ctr">
                                            <AppIcon iconCls={"icon-info"} ctrCls={"icon-info-ctr show-loading-placeholder"}/>
                                        </div>
                                        <div className="program-description">
                                            {S.getLocaleText("moduleDetailedView.moduleAnalytics.selectLearnerMsg")}
                                        </div>
                                    </div>
                                </li>
                            </ul>;
        var disabledCls = this.state.selectedRecords.length > 0 ? "" : "disabled";
        return (
            <div
                className={"options-button-container corp-template-options-container Select {0} {1}".format(this.state.showAdditionalNotifyOptions ? 'is-open' : '', disabledCls)}
                onClick={this.toggleTemplateOptions} onBlur={this.closeTemplateOptions} tabIndex={0}>
                <div className={"Select-control"}>
                    <div className={"Select-multi-value-wrapper"}>
                        <div className="Select-placeholder">
                            {S.getLocaleText("analyticsView.completionRatioAnalytics.journeyActions")}
                        </div>
                        <div className={"Select-arrow-zone"}><span className={"Select-arrow"}/></div>
                    </div>
                </div>
                {this.state.showAdditionalNotifyOptions ? expandedOptions : ""}
            </div>
        )
    },

    isReminderEnabled: function(){
        var enableReminderBtn = (this.isOnProgressState() && this.state.selectedRecords.length > 0);
        return enableReminderBtn;
    },

    isOnProgressState: function () {
        var isOnProgressState = this.state.userSelectedValues.find(function(filtervalue){
            return filtervalue.notStarted || filtervalue.inProgress
        })
        return isOnProgressState;
    },

    showConfirmationAlert: function (e) {
        this.setState({
            showConfirmationAlert: true
        });
    },

    sendReminderEmailToUsers: function(){
        this.setState({
            selectedRecords: [],
            updateKey: new Date().valueOf()
        })
        this.hideConfirmationAlert();
        var userIds = this.state.selectedRecords;

        var learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringReminderEmail").format(learnerText)
        });
        var moduleChangeObj = {
            journeyId: this.props.journeyData.journeyId,
            userIds: userIds
        };
        var apiUrl = "v1/api/journey/emails/send-remainders";

        var sendReminderEmailToUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getJourneyServiceUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(moduleChangeObj),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        sendReminderEmailToUsersOperation.submitRequest();
    },

    hideConfirmationAlert: function () {
        this.setState({
            showConfirmationAlert: false
        });
    },

    toggleTemplateOptions: function () {
        this.setState({
            showAdditionalNotifyOptions: !this.state.showAdditionalNotifyOptions
        });
    },

    closeTemplateOptions: function (e) {
        e.stopPropagation();
        this.setState({
            showAdditionalNotifyOptions: false
        });
    },

    toggleUserStatus: function () {
        var includeInActiveUsers = !this.state.includeInActiveUsers;
        this.setState({
            includeInActiveUsers:includeInActiveUsers,
            isDataLoading: true,
            currentPaginationIndex:1
        }, function(){
            this.getAnalyticsData(true)
        })
    },

    onExportClick: function () {
        var request = Utils.extend({}), params = Utils.extend({}), summary = {};
        var exportTitle= S.getLocaleText("skillDetailedView.journey.analyticsView.journeyName");
        summary[exportTitle] = this.props.journeyData.name;
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.fetchParticipationDetails = true;
        params.fetchAssesmentDetail = true;
        params.isReport = true;
        params.includeInActiveUsers = this.state.includeInActiveUsers;
        params.timezoneOffsetInMins = new Date().getTimezoneOffset();
        params.includeJourneyNotStartedUsers = true;
        params.includeStartAndEndDateForJourney = true;
        request.urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learners?{1}".format(this.props.journeyData.journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues)));
        if(this.state.userSelectedData)
        {
            var keysArray = Object.keys(this.state.userSelectedData);
            var userSelectedDataArray = [];
            keysArray.forEach(function (key) {
                var dataset = this.state.userSelectedData[key];
                var keyWiseSelectedData = dataset.map(function (data) {
                    return "{0}={1}".format(key,data);
                });
                userSelectedDataArray = userSelectedDataArray.concat(keyWiseSelectedData);
            },this);
            var paramString = userSelectedDataArray.join('&');
            request.urlWithParams = [request.urlWithParams,paramString].join('&');
        }
        request.bodyParams = {"workSheetName":"", "fileName": "{0}-{1}.xlsx".format(S.getLocaleText("skillDetailedView.journey.analyticsView.JourneyUserExcelName").format(S.getLocaleText("common.journey")), Skilltron.app.SimpleFileHelper.getTimestampForFileExport()), "summary": summary};
        this.getExcelExport(request);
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
            me.getAnalyticsData();
        });
    },

    getAdditionalFilterParams : function () {
        var completionStatusOptions = [
            {
                label:  S.getLocaleText("skillDetailedView.journey.completed"),
                value: Skilltron.model.JourneyModule.ModuleStatus.COMPLETED
            },
            {
                label:  S.getLocaleText("skillDetailedView.journey.inProgress"),
                value: Skilltron.model.JourneyModule.ModuleStatus.IN_PROGRESS
            },
            {
                label:   S.getLocaleText("skillDetailedView.journey.notStarted"),
                value: Skilltron.model.JourneyModule.ModuleStatus.NOT_STARTED,
            }
        ];

        var additionalUserFilters = [{
            type: "list",
            multiSelect: true,
            key: "completionStatus",
            label: S.getLocaleText("analyticsView.completionRatioAnalytics.journeyCompletionStatusLabel"),
            options: completionStatusOptions
        }];
        if(this.state.launchedDateFilterOptions.length > 0){
            var launchedDateFilterOptions = this.state.launchedDateFilterOptions.map(function(date){
                return {
                    label: moment(date).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime()),
                    value: moment(date).format("YYYY-MM-DD")
                }
            })
            additionalUserFilters.push({
                type: "list",
                multiSelect: true,
                key: "launchDateFilter",
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.launchedDateLabel"),
                options: launchedDateFilterOptions
            })
        }

        return additionalUserFilters;

    },

    getAnalyticsData: function (updateSearchWidget) {
        var queryParam ={
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            fetchTotalCount: true,
            fetchUdfDetails: true,
            fetchCompletionDetails: true,
            fetchModuleSpecificDetails: true,
            fetchParticipationDetails:true,
            fetchTotalUserCount:true,
            fetchAssesmentDetail: true,
            includeInActiveUsers: this.state.includeInActiveUsers,
            timezoneOffsetInMins : new Date().getTimezoneOffset(),
            journeyId : this.props.journeyData.journeyId,
            includeJourneyNotStartedUsers : true,
            includeStartAndEndDateForJourney : true,
            orderBy: this.state.sortColumn,
            orderByType: this.state.sortOrder
        };
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learners?{1}".format(this.props.journeyData.journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(queryParam, this.state.userSelectedValues)));
        var me = this;
        var skipCount = ((this.state.currentPaginationIndex || 1) - 1) * 25;
        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var analyticsData = JSON.parse(responseText);
                var totalCount =  analyticsData.totalCount;
                analyticsData.items.forEach(function (moduleList, index) {
                    moduleList["keyId"] = index;
                    moduleList['identifier'] = moduleList.userId;
                    moduleList['averageScorePercentage'] = !moduleList.averageScore  ? 0 : Math.round(moduleList.averageScore);
                    moduleList['endDate'] = moduleList.avgCompletionPercentage !== 100 || moduleList.endDate === null ? '-' : moduleList.endDate;
                });
                var updateKey = me.state.updateKey;
                var selectedRecords = me.state.selectedRecords;
                if (!!updateSearchWidget) {
                    updateKey = new Date().valueOf();
                    selectedRecords = []
                }
                me.setState({
                    journayAnalyticsData: analyticsData.items,
                    totalCount: me.state.currentPaginationIndex === 1 ? totalCount : me.state.totalCount,
                    updateKey: updateKey,
                    isDataLoading: false,
                    selectedRecords: selectedRecords,
                    loadingState: (analyticsData.items.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    lastScoreUpdatedOn : Math.max(...analyticsData.items.filter((data) => data.scoreUpdatedOn !== null).map((data)=>moment.utc(data.scoreUpdatedOn).local()))
                });
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);

        if(selections.searchString){
            userSelectedValues.push({searchText: selections.searchString});
        }

        if(selections.completionStatus?.length > 0){
            selections.completionStatus?.forEach(status => {
                switch(status){
                    case Skilltron.model.JourneyModule.ModuleStatus.NOT_STARTED:
                        userSelectedValues.push({ notStarted: true })
                        break;
                    case Skilltron.model.JourneyModule.ModuleStatus.IN_PROGRESS:
                        userSelectedValues.push({ inProgress: true })
                        break;
                    case Skilltron.model.JourneyModule.ModuleStatus.COMPLETED:
                        userSelectedValues.push({ isComplete: true })
                        break;
                }
            })

            userSelectedValues.forEach((filterOption, index) => {
                if(filterOption["completionStatus"]?.length > 0){
                    userSelectedValues.splice(index,1)
                }
            });
        }

        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            currentPaginationIndex:1,
            isFilterChanged: true
        }, function () {
            me.getAnalyticsData(true)
        })
    }
});
