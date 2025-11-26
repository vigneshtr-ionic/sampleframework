Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyAnalyticsByUserModule = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object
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
            additionalFilters: {}
        }
    },

    componentDidMount: function () {
        this.getAnalyticsData();
    },

    showEmptyData: function () {
        return <div className={"journey-analytics-container journey-analytics-module-container empty-journey-analytics"}>
            <div className={"journey-analytics-filter-container"} key={"journey-analytics-by-module-filter"}>
                <SkilltronUI.util.UserSearchFilter key={"journey-analytics-by-module-filter"}
                                                   isSearchInProgress={this.state.isDataLoading}
                                                   onSearch={this.triggerFilter}
                                                   additionalUserFilters={this.getAdditionalFilterParams()}
                                                   searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                                                   isFilterChanged={this.state.isFilterChanged}
                                                   isSearchFilterAsButton={true}
                                                   userFilteredValues={this.state.userFilteredValues}
                                                   user={this.props.user} />
            </div>
            <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                            displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.emptyDataMsg")}
                                            iconCls="icon-buzz-bubbles"/>
        </div>

    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"empty-journey-analytics " + this.props.ctrCls}
                                               displayMsg={S.getLocaleText("skillDetailedView.journey.analyticsView.fetchingAnalyticsLabel")}
                                               iconCls="icon-buzz-bubbles"/>;
    },

    showData: function () {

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
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function(data) {
                    return Skilltron.model.User.getUserStatusDisplayName(data["userStatus"]) || data["userStatus"];
                }
            },
            {
                key: "skill",
                name: S.getLocaleText("common.conditionalSkill"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: this.props.user.isMultiTaggingEnabledLxpClient() ? function (data){
                    const skills = data["skill"].split(',');
                    const count = skills.length;
                    if(skills.length > 3){
                        return <span title={data['skill']}>{`${skills.splice(0,3)} +${count - 3}`}</span>;
                    } else {
                        return data['skill']
                    }
                } : null
            },
            {
                key: "element",
                name: S.getLocaleText("common.element"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "elementType",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.elementTypeLabel"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "completionLevel",
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionPercentage"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400}
                                                                     trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={data.completionLevel ? Math.round(data.completionLevel) : 0}
                                                                     identifier={"completionRatio-UDF-for{0}".format(data.identifier)}/>)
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
                    return data?.assesmentCount > 0 ? data.assesmentCount :'-';
                }
            },
            {
                key: "reattemptCount",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.reattemptsLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data?.reattemptCount > 0 ? data.reattemptCount : '-';
                }
            },
            {
                key: "avgScorePercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.averageScoreLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400}
                                                                     trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={data.avgScore ? Math.round(data.avgScore) : 0}
                                                                     identifier={"avgScorePercentage-UDF-for{0}".format(data.identifier)}/>)
                }
            },
            {
                key: "passPercentage",
                name: S.getLocaleText("skillDetailedView.journey.analyticsView.passLabel"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400}
                                                                     trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={data.passPercentage ? Math.round(data.passPercentage) : 0}
                                                                     identifier={"passPercentage-UDF-for{0}".format(data.identifier)}/>)
                }
            },
            
            {
                key: "enrolledOn",
                name: S.getLocaleText("moduleDetailedView.moduleAnalytics.enrolledOn"),
                cls: "",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    return data.enrolledOn ? moment(data.enrolledOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "completedOn",
                name: S.getLocaleText("moduleDetailedView.moduleAnalytics.completedOnStatus"),
                cls: "",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data["completionLevel"] === 100 && data["completedOn"]) {
                        return 1;
                    } else if(data["completionLevel"] > "0") {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            }
        ];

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
                <SkilltronUI.util.UserSearchFilter key={"journey-analytics-by-module-filter"}
                                                   isSearchInProgress={this.state.isDataLoading}
                                                   onSearch={this.triggerFilter}
                                                   additionalUserFilters={this.getAdditionalFilterParams()}
                                                   searchFilterLabel={S.getLocaleText("analyticsView.completionRatioAnalytics.filterSearchLabel")}
                                                   isFilterChanged={this.state.isFilterChanged}
                                                   isSearchFilterAsButton={true}
                                                   userFilteredValues={this.state.userFilteredValues}
                                                   user={this.props.user} />
            </div>
            <SkilltronUI.util.SearchWidgetV2 key={this.state.updateKey} nonSelectable={true}
                                             rowsData={this.state.journayAnalyticsData}
                                             onPageIndexChange={this.handlePageIndexChange}
                                             currentPaginationIndex={this.state.currentPaginationIndex}
                                             isPagingNeeded={true}
                                             serverSidePaging={false}
                                             columns={columns}
                                             identifierColumn="identifier"
                                             ctrCls={" col-xs-12 journey-module-analytics with-title"}
                                             editable={false}
                                             deletable={false}
                                             totalCount={this.state.totalCount}
                                             isProcessing={this.state.isDataLoading}
                                             pagingType={Skilltron.model.PagingType.NUMBERED}
                                             pageLoadingState={this.state.pageLoadingState}
                                             pageSize={this.state.pageSize}
                                             searchable={false}
                                             hideBottomButtons={true}
            />
        </div>;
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

    onExportClick: function () {
        var request = Utils.extend({}), params = Utils.extend({}), summary = {};
        var exportTitle= S.getLocaleText("skillDetailedView.journey.analyticsView.journeyName");
        summary[exportTitle] = this.props.journeyData.name;
        params.timezoneOffsetInMins = new Date().getTimezoneOffset();
        params.fetchUdfDetails = true;
        params.fetchCompletionDetails = true;
        params.fetchModuleSpecificDetails = true;
        params.isReport = true;
        params.includeInActiveUsers = true;
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();
        request.urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learner-elements?{1}".format(this.props.journeyData.journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues)));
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
        request.bodyParams = {"workSheetName":"Analytics", "fileName": "{0}-{1}.xlsx".format(S.getLocaleText("skillDetailedView.journey.analyticsView.journeyUserElementExcelName").format(S.getLocaleText("common.journey")), Skilltron.app.SimpleFileHelper.getTimestampForFileExport()), "summary": summary};
        this.getExcelExport(request);
    },

    getElementType: function(elementType){
        switch(elementType) {
            case Skilltron.model.Journey.JourneyModulesType.SELFPACED:
                return S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
            case Skilltron.model.Journey.JourneyModulesType.LIVE:
                return S.getLocaleText("skillDetailedView.moduletypes.live");
            case Skilltron.model.Journey.JourneyModulesType.MOOC:
                return S.getLocaleText("skillDetailedView.moduletypes.moocModule");
            case Skilltron.model.Journey.JourneyModulesType.CLASSROOM:
                return S.getLocaleText("skillDetailedView.moduletypes.classroom");
            case Skilltron.model.Journey.JourneyModulesType.ARTIFACT:
                return S.getLocaleText("skillDetailedView.moduletypes.artifact");
            case Skilltron.model.Journey.JourneyModulesType.EVALUATION:
                return S.getLocaleText("skillDetailedView.journey.journeySurvey");
            case Skilltron.model.Journey.JourneyModulesType.EVALUATION_360:
                return S.getLocaleText("skillDetailedView.journey.feedback");
            case Skilltron.model.Journey.JourneyModulesType.OJT:
                return S.getLocaleText("microExperiences.supervisedOjt");
        }
    },

    getOptionsForFilter: function(){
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

        var userStatusOptions = [
            {
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.active"),
                value: Skilltron.model.User.UserStatus.ACTIVE
            },
            {
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.inactive"),
                value: Skilltron.model.User.UserStatus.INACTIVE
            }
        ]

        var skillOptions = this.state.additionalFilters?.skillDetails?.map(function(skill) {
                            return {
                                label: skill.skillName,
                                value: skill.skillId
                            }    
                        })
        
        var elementTypeOptions = JSON.parse(this.state.additionalFilters?.elementTypes)?.map(function(type){
                            return {
                                label: this.getElementType(type),
                                value: type   
                            }
                        },this)
        
        var elementOptions = this.state.additionalFilters?.elementDetails?.map(function(element){
                        return {
                            label: element.elementName,
                            value: element.mandatoryId
                        }
                    })

        return {
            completionStatusOptions,
            userStatusOptions,
            skillOptions,
            elementTypeOptions,
            elementOptions
        }

    },

    getAdditionalFilterParams : function () {

        var filterOptions = this.getOptionsForFilter();

        var additionalUserFilters = [
            {
                type: "list",
                multiSelect: false,
                key: "userStatus",
                label: S.getLocaleText("common.userStatus"),
                options: filterOptions.userStatusOptions
            },
            {
                type: "list",
                multiSelect: true,
                key: "skillIds",
                label: S.getLocaleText("common.conditionalSkill"),
                options: filterOptions.skillOptions
            },
            {
                type: "list",
                multiSelect: true,
                key: "mandatoryIds",
                label: S.getLocaleText("common.element"),
                options: filterOptions.elementOptions
            },
            {
                type: "list",
                multiSelect: true,
                key: "elementTypes",
                label: S.getLocaleText("skillDetailedView.journey.analyticsView.elementTypeLabel"),
                options: filterOptions.elementTypeOptions
            },
            {
                type: "list",
                multiSelect: true,
                key: "completionStatus",
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.elementCompletionStatusLabel"),
                options: filterOptions.completionStatusOptions
            }
        ];

        return additionalUserFilters;

    },
    getAnalyticsData: function () {
        var me = this;
        var queryParam ={
            fetchCount: 25,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            fetchTotalCount: true,
            fetchUdfDetails: true,
            fetchCompletionDetails: true,
            fetchModuleSpecificDetails: true,
            includeInActiveUsers: true,
            timezoneOffsetInMins : new Date().getTimezoneOffset()
        };

        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("journeys/{0}/report/by-learner-elements?{1}".format(this.props.journeyData.journeyId, Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(queryParam, this.state.userSelectedValues)));

        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {

                var analyticsData = JSON.parse(responseText);
                var totalCount =  analyticsData.totalCount;
                analyticsData.items.forEach(function (elementList, index) {
                    elementList['identifier'] = '{0}{1}{2}'.format(elementList.elementId, elementList.userId, index);
                    //moduleList['completedOn'] = moduleList.completedOn === null ? '-' : moment(moduleList.completedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                });
                me.setState({
                    journayAnalyticsData: analyticsData.items,
                    totalCount: me.state.currentPaginationIndex === 1 ? totalCount : me.state.totalCount,
                    additionalFilters: me.state.currentPaginationIndex === 1 && analyticsData?.additionalInfoDetails?.length > 0 ? analyticsData?.additionalInfoDetails[0] : me.state.additionalFilters,
                    updateKey: new Date().valueOf(),
                    isDataLoading: false,
                    loadingState: (analyticsData.items.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);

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
            currentPaginationIndex:1,
            userFilteredValues: userFilteredValues,
            isFilterChanged: true
        }, function () {
           me.getAnalyticsData()
        })
    }
});
