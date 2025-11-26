Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");


SkilltronUI.view.teams.OrganizationTeamsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        selectedType: React.PropTypes.number,
        onDrillDownDisplay: React.PropTypes.func,
        mainReportView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onDrillDownDisplay: Utils.emptyFn,
            selectedType: 1,
            mainReportView: true
        };
    },

    getInitialState: function () {
        return {
            drillDownForAnalyticsByUDF: true,
            drillDownForManagerAnalytics: false,
            drillDownUDFAnalyticsData: {analyticsInfo: [], UDFselected: "", UDFvalueSelected: ""},
            reportCategory: 1, // 1 - By UDF, 2 - By Manager
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            managerDrillDownState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            managerAnalyticsState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            managercompletion: [],
            managerDrillDownData: [],
            selectedManagerTypeId: (this.props.selectedType),
            managerTypeDefinitions: [],
            isDirectLearnerReport: false,
            selectedManager: null,
            managerTypeData: [],
            availableManagerTypes: [],
            selectedManagerType: null,
            currentManagerData: null
        }
    },

    componentDidMount: function () {
        this.getCompletionRatioByUserDefinedFields();
    },

    getCompletionRatioByUserDefinedFields: function () {
        var me = this;

        me.setState({
            drillDownForAnalyticsByUDF: true,
            loadingMessage: "Retrieving details of your organization...",
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/analytics/getManagersCompletionRatioByUserDefinedFields/{0}".format(this.state.selectedManagerTypeId)
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data), potentialManagerTypes = [];
                var moduleAnalyticsData = new Skilltron.activity.model.UDFModuleConpletionMetricsModel({
                    onDrilldown: me.switchAnalyticsByUDF,
                    isJourneyView: true,
                    UDFModuleConpletionMetrics: response.userCompletionRatioSummary,
                    metaDataFieldList: response.organizationMetaFieldSummary
                });


                var analyticsData = moduleAnalyticsData.getUDFModuleConpletionMetrics();
                response.managerTypeDefinitions.forEach(function (managerType) {
                    var managerTypeData = [];
                    moduleAnalyticsData.tableData.analyticsDrilldownInfo.forEach(function (fieldInfo) {
                        Object.keys(fieldInfo).forEach(function (field) {
                            fieldInfo[field].fieldData.forEach(function (fieldRecord) {
                                if (managerType.managerTypeId === fieldRecord.associatedManagerLevel) {
                                    managerTypeData.push(managerType);
                                }
                            });
                        });
                    });
                    if (managerTypeData.length > 0) {
                        potentialManagerTypes.push(managerType);
                    }
                });
                //response.organizationMetaFieldSummary = response.organizationMetaFieldSummary.concat([{fieldName: "Managers"}]);
                me.setState({
                    UDFModuleConpletionMetrics: analyticsData,
                    selectedManagerTypeId: me.state.selectedManagerTypeId,
                    managerTypeDefinitions: potentialManagerTypes,
                    managerTypeData: response.managerTypeDefinitions,
                    metaDataFieldList: response.organizationMetaFieldSummary,
                    currentUDFselected: analyticsData.currentUDFselected,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    viewState: 3,
                    reportCategory: 1
                });

            }
        });
        getRowData.submitRequest();

    },

    checkAndRenderManagerTypeDropdown: function () {
        var managerTypes = [];

        this.state.managerTypeDefinitions.forEach(function (managerType) {
            if (managerType.managerTypeId !== 3) {
                managerTypes.push({display: managerType.managerTypeName, value: managerType.managerTypeId});
            }
        });

        var selectedIndex = 0,
            index = managerTypes.findIndex(function (managerType) {
                return managerType.value === this.state.selectedManagerTypeId;
            }, this);
        if (index >= 0) {
            selectedIndex = index;
        }
        return <SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown" items={managerTypes}
                                          key={new Date().valueOf()}
                                          onSelect={this.updateManagerTypeSelection} defaultItemIndex={selectedIndex}/>;
    },

    updateManagerTypeSelection: function (selectedManagerType) {
        var me = this;
        this.setState({
            selectedManagerTypeId: selectedManagerType.value
        });
    },

    switchAnalyticsByUDF: function (fieldData) {
        var me = this;
        me.toggleAnalyticsByUDFDrilldown();
        me.state.UDFModuleConpletionMetrics.analyticsDrilldownInfo.forEach(function (fieldInfo) {
            Object.keys(fieldInfo).forEach(function (field) {
                fieldInfo[field].fieldData.forEach(function (fieldRecord) {
                    if (me.state.currentUDFselected.fieldName === fieldInfo[field].fieldName) {
                        me.setState({
                            drillDownUDFAnalyticsData: {
                                analyticsInfo: fieldInfo[fieldData],
                                UDFselected: fieldInfo[field].fieldName,
                                UDFvalueSelected: fieldData
                            }
                        })
                    }
                });

            });
        })
    },

    toggleAnalyticsByUDFDrilldown: function () {
        this.setState({
            drillDownForAnalyticsByUDF: !this.state.drillDownForAnalyticsByUDF,
            drillDownForManagerAnalytics: false
        }, function () {
            if (!this.state.drillDownForAnalyticsByUDF) {
                this.props.onDrillDownDisplay(false);
            }
            else {
                this.props.onDrillDownDisplay(true);
            }
        });
    },

    completionRatioByManager: function () {
        if (this.state.managerAnalyticsState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return (<div className={this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView ctrCls={"team-view-below-tabbar skill-empty-view "}
                                                iconCls="icon-roles"
                                                displayMsg={"Retrieving details of managers..."}/>
            </div>);
        }
        var me = this;
        var columns = [
            {
                key: "managerName",
                name: "Manager Name",
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4
            },
            {
                key: "directLearners",
                name: "Direct Learners",
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return (<div
                        className="program-name-text"
                        onClick={me.getManagerDrillDownData.bind(this, data, true)}>{data.directLearners}</div>)
                }
            },
            {
                key: "indirectLearners",
                name: "Indirect Learners",
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return (<div
                        className="program-name-text"
                        onClick={me.getManagerDrillDownData.bind(this, data, false)}>{data.indirectLearners}</div>)
                }
            },
            {
                key: "completionRatio",
                name: "Completion Ratio",
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                    animationDuration={1400} trailAccent="accent1"
                                                                    progressElementType="Circle"
                                                                    value={Math.round(data.completionRatio)}
                                                                    identifier={"{0}-for-skill".format(data.managerId + Math.round(data.completionRatio) + new Date().valueOf())}
                                                                    height={50} width={50} strokeWidth={10}/>
                }
            },
            {
                key: "completionLevel",
                name: "Completion Level",
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                    animationDuration={1400} trailAccent="accent1"
                                                                    progressElementType="Circle"
                                                                    value={Math.round(data.completionLevel)}
                                                                    identifier={"{0}-for-completion-level".format(data.managerId + Math.round(data.completionLevel) + new Date().valueOf())}
                                                                    height={50} width={50} strokeWidth={10}/>
                }
            }
        ];
        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              nonSelectable={true}
                                              rowsData={this.filterManagerByManagerType(this.state.managerCompletion, this.state.selectedManagerTypeId)}
                                              columns={columns}
                                              identifierColumn="managerId"
                                              ctrCls={"col-lg-12 col-xs-12"}
                                              editable={false}
                                              deletable={false}
                                              searchable={false}
                                              sortColumn="displayName"
                                              sortOrder="asc"
                                              hideBottomButtons={true}
        />;
    },

    filterManagerByManagerType: function (data, condition) {
        return data.filter(function (managerReport) {
            return managerReport.associatedManagerLevel === condition;
        }, this);
    },

    getManagerDrillDownData: function (manager, isDirect) {
        var me = this, potentialManagerTypes = [];
        me.setState({
            managerAnalyticsState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            isDirectLearnerReport: isDirect,
            selectedManager: manager
        });
        var apiUrl = (isDirect) ? "api/analytics/getManagersDirectLearnersAnalytics/{0}/{1}" : "api/analytics/getManagersInDirectLearnersAnalytics/{0}/{1}";
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                apiUrl.format(manager.managerId, this.state.selectedManagerType)
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var responses = JSON.parse(data);
                var availableManagerTypes = [];
                me.state.managerTypeData.forEach(function (managerType) {
                    var typeMatchingRecords = [];
                    responses.learnerAnalytics.forEach(function (learnerAnalytics) {
                        if (managerType.managerTypeId === learnerAnalytics.associatedManagerLevel) {
                            typeMatchingRecords.push(managerType);
                        }
                    });
                    if (typeMatchingRecords.length > 0) {
                        availableManagerTypes.push(managerType);
                    }
                });
                var managerData = {
                    learnerName: manager.managerName,
                    learnerId: manager.managerId,
                    skillCount: responses.managerJourney.skillCount,
                    modulesCount: responses.managerJourney.moduleCount,
                    journeyStartDate: responses.managerJourney.managerJourneyStartDate,
                    journeyDuration: responses.managerJourney.managerJourneyDuration,
                    journeyModules: responses.managerJourney.managerJourneyModules,
                    completionPercentage: responses.managerJourney.completionPercentage
                };
                me.setState({
                    managerDrillDownData: responses.learnerAnalytics,
                    currentManagerData: managerData,
                    drillDownForManagerAnalytics: true,
                    drillDownForAnalyticsByUDF: false,
                    availableManagerTypes: availableManagerTypes,
                    selectedManagerType: availableManagerTypes[0],
                    managerDrillDownState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    managerAnalyticsState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }, function () {
                    me.props.onDrillDownDisplay(false);
                });
            }
        });
        getRowData.submitRequest();
    },

    renderManagersDrillDownWidget: function () {
        if (this.state.managerDrillDownState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return (<div className={this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView ctrCls={"team-view-below-tabbar skill-empty-view "}
                                                iconCls="icon-roles"
                                                displayMsg={"Retrieving details of reportees..."}/>
            </div>);
        }
        var me = this, managerId = this.state.currentManagerData.learnerId;
        var columns = [
            {
                key: "learnerName",
                name: "Learner Name",
                cls: "col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-xs-3 live-classes-ctr";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return <span>{data.learnerName}</span>;
                }
            },
            {
                key: "skillCount",
                name: "Skills Count",
                cls: "col-xs-2 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-xs-2 live-classes-ctr";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }

                    return <span>{data.skillCount}</span>;
                }
            },
            {
                key: "modulesCount",
                name: "Modules Count",
                cls: "col-xs-2 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-xs-2 live-classes-ctr";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return <span>{data.modulesCount}</span>;
                }
            },
            {
                key: "journeyStartDate",
                name: "Journey Start Date",
                cls: "col-sm-2 col-xs-2",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-sm-2 col-xs-2";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return <span>{data.journeyStartDate ? moment(data.journeyStartDate).format("Do MMM, YYYY") : "-"}</span>;
                }
            },
            {
                key: "journeyDuration",
                name: "Journey Duration",
                cls: "col-sm-2 col-xs-2",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-sm-2 col-xs-2";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return <span>{data.journeyDuration ? data.journeyDuration : "-"}</span>;
                }
            },
            {
                key: "journeyModules",
                name: "Journey Modules",
                cls: "col-sm-2 col-xs-2",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-sm-2 col-xs-2";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return <span>{data.journeyModules ? data.journeyModules : "-"}</span>;
                }
            },
            {
                key: "completion",
                name: "Completion %",
                cls: "col-xs-1 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    this.cls = "col-xs-1 live-classes-ctr";
                    if (data.learnerId === managerId) {
                        this.cls = this.cls + " manager-record";
                    }
                    return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle" height={50}
                                                                     width={50} strokeWidth={10}
                                                                     value={data.completionPercentage > 0 ? Math.round(data.completionPercentage) : 0}
                                                                     identifier={"completionRatio-UDF-drilldown-for{0}".format(data.learnerId)}/>)
                }
            }
        ];

        var gridData = this.filterManagerByManagerType(this.state.managerDrillDownData, this.state.selectedManagerType.managerTypeId);
        gridData.splice(0, 0, this.state.currentManagerData);
        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              nonSelectable={true}
                                              rowsData={gridData}
                                              columns={columns}
                                              identifierColumn="learnerId"
                                              ctrCls={"col-lg-12 col-xs-12"}
                                              editable={false}
                                              deletable={false}
                                              searchable={false}
                                              hideBottomButtons={true}
        />;
    },

    completionGridByUDF: function () {
        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              nonSelectable={true}
                                              rowsData={this.filterByCurrentManagerType(this.state.currentUDFselected.rowData)}
                                              columns={this.state.currentUDFselected.columnData}
                                              identifierColumn="id"
                                              ctrCls={"col-lg-12 col-xs-12"}
                                              editable={false}
                                              deletable={false}
                                              searchable={false}
                                              sortColumn="displayName"
                                              sortOrder="asc"
                                              hideBottomButtons={true}
        />;
    },

    filterDrillDownDataByManagerType: function (fieldData) {
        var newRowData = [], newRowIds = [], me = this;
        if (fieldData) {
            fieldData.forEach(function (data) {
                if (data.associatedManagerLevel === me.state.selectedManagerTypeId) {
                    if (!newRowIds.contains(data.id)) {
                        newRowData.push(data);
                        newRowIds.push(data.id);
                    }
                }
            });
        }
        return newRowData;
    },

    filterByCurrentManagerType: function (rowData) {
        var newRowData = [], newRowIds = [], me = this;
        rowData.forEach(function (rowDateEntry) {
            rowDateEntry.fieldData.forEach(function (data) {
                if (data.associatedManagerLevel === me.state.selectedManagerTypeId) {
                    if (!newRowIds.contains(rowDateEntry.id)) {
                        var learnersCount = 0;
                        for (var i = 0; i < rowDateEntry.fieldData.length; i++) {
                            if (rowDateEntry.fieldData[i].associatedManagerLevel === me.state.selectedManagerTypeId) {
                                learnersCount++;
                            }
                        }
                        rowDateEntry.totalUserCount = learnersCount;
                        newRowData.push(rowDateEntry);
                        newRowIds.push(rowDateEntry.id);
                    }
                }
            });
        });
        return newRowData;
    },

    render: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return <div className={this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView ctrCls={"team-view-below-tabbar skill-empty-view "}
                                                iconCls="icon-roles"
                                                displayMsg={"Retrieving details of your teams..."}/>
            </div>
        }
        else {
            var drilldown = "";
            if (this.state.drillDownForManagerAnalytics) {
                drilldown = this.renderManagersDrillDownWidget();
            }
            else {
                drilldown = (<SkilltronUI.util.SearchWidget
                        key={new Date().valueOf()}
                        nonSelectable={true}
                        columns={this.state.drillDownUDFAnalyticsData.analyticsInfo.columnData}
                        rowsData={this.filterDrillDownDataByManagerType(this.state.drillDownUDFAnalyticsData.analyticsInfo.fieldData)}
                        identifierColumn="id"
                        ctrCls={"col-lg-12 col-xs-12"}
                        editable={false}
                        deletable={false}
                        searchable={false}
                        pageSize={100}
                        isPagingNeeded={true}
                        includeUseButttonInMyChildren={true}
                        hideBottomButtons={false}
                        sortColumn="displayName"
                        sortOrder="asc"
                    />
                );
            }

            var drillDownView = !this.state.drillDownForAnalyticsByUDF || this.state.drillDownForManagerAnalytics ? drilldown : null;

            var heading = null;
            if (this.state.managerTypeDefinitions.length === 1) {
                var managerTypeDefinition = this.state.managerTypeDefinitions[0];
                heading = (
                    <span>
                    {S.getLocaleText("analyticsView.managerReporteeView.managerReporteeViewHeadingSingleManagerType")
                        .format(managerTypeDefinition.managerTypeName)}
                </span>);
            } else {
                heading = [
                    <span
                        key={1}>{S.getLocaleText("analyticsView.managerReporteeView.managerReporteeViewHeading")}</span>,
                    this.checkAndRenderManagerTypeDropdown(),
                    <span key={2}
                          className={"text-center"}>{S.getLocaleText("analyticsView.managerReporteeView.groupedByText")}</span>
                ];
            }

            var analyticsByProgramView = (<div className={"teams-completion completion-ratio-analytics"}>
                <div className={"completionFunnel-view"}>
                    <div
                        className={"completion-funnel " + (this.state.drillDownForAnalyticsByUDF || (!this.state.drillDownForManagerAnalytics && (this.state.reportCategory === 2)) ? "funnel-view" : "funnel-drilldown")}>
                        <div className={"completion-funnels CompletionRatioAnalyticsTable"}>
                            <div className="completion-funnel-header analytics-by-udf-header text-left">
                                {heading}
                                <SkilltronUI.util.Dropdown items={this.state.metaDataFieldList}
                                                           onSelect={this.changeUDFSelection}
                                                           valueProperty="fieldName"/>
                            </div>
                            {(this.state.reportCategory === 1) ? this.completionGridByUDF() : this.completionRatioByManager()}
                            <div className="export-btn-ctr">
                                <AppButton
                                    buttonLabel={
                                        this.state.isDownloading
                                            ? "common.exporting"
                                            : "Export to Excel"
                                    }
                                    buttonCls="session-analytics-export-btn"
                                    disabled={this.state.isDownloading}
                                    clickHandler={this.exportFeedbackDetails}
                                    buttonIconCls="icon-download"
                                />
                            </div>
                        </div>

                        <div className="funnel-drilldown-view">
                            {(!this.state.drillDownForManagerAnalytics) ? <div className={"batch-analytics-title-ctr"}>
                                <AppIcon iconCls="icon-analytics"/>


                                <div
                                    className="session-analytics-title">{S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatioByUDF")
                                    .format(this.state.drillDownUDFAnalyticsData.UDFselected,
                                        this.state.drillDownUDFAnalyticsData.UDFvalueSelected)} </div>
                                {(!this.state.drillDownForManagerAnalytics) ? <AppButton
                                    buttonLabel={
                                        this.state.isDownloading
                                            ? "common.exporting"
                                            : "Export to Excel"
                                    }
                                    buttonCls="session-analytics-export-btn "
                                    disabled={this.state.isDownloading}
                                    clickHandler={this.exportFeedbackDetails}
                                    buttonIconCls="icon-download"
                                /> : ""}
                                {/*<AppButton
                                    buttonIconCls="icon-close-delete"
                                    buttonCls="batch-analytics-close-icon"
                                    clickHandler={this.toggleAnalyticsByUDFDrilldown}
                                />*/}
                            </div> : this.renderManagerDrillDownHeading()}
                            {drillDownView}
                        </div>

                    </div>
                </div>
            </div>);
            return (analyticsByProgramView)
        }
    },

    renderManagerDrillDownHeading: function () {
        var headingText = "";
        if (this.state.isDirectLearnerReport) {
            headingText = "Completion Ratio of Direct Learners under ";
        } else {
            headingText = "Completion Ratio of Indirect Learners under ";
        }
        return (<div className={"batch-analytics-title-ctr managerdrilldown-title"}>
            <AppButton buttonCls="back-button" buttonLabel={"Back"}
                       buttonIconCls="icon-right-chevron"
                       clickHandler={this.toggleAnalyticsByUDFDrilldown}/>
            <AppIcon iconCls="icon-analytics"/>
            {headingText}
            {this.checkAndRenderMangerListDropDown()}
            {this.checkAndRenderDrillDownManagerTypeDropDown()}
            {/*<AppButton
                buttonIconCls="icon-close-delete"
                buttonCls="batch-analytics-close-icon"
                clickHandler={this.toggleAnalyticsByUDFDrilldown}
            />*/}
        </div>);
    },


    checkAndRenderMangerListDropDown: function () {
        var managers = this.filterManagerByManagerType(this.state.managerCompletion, this.state.selectedManagerTypeId);
        if (managers.length > 1) {
            var options = managers.map(function (manager) {
                return {value: manager.managerId, label: manager.managerName};
            });
            return <SelectControl name="form-field-name" className={"profile-option-dropdown"}
                                  searchable={false} value={this.state.selectedManager.managerId}
                                  clearable={false} options={options}
                                  onChange={this.changeManagerSelection}/>;
        }
        else {
            return managers[0].managerName;
        }
    },

    checkAndRenderDrillDownManagerTypeDropDown: function () {
        var managerType = "";
        if (this.state.managerDrillDownData.length > 0 && this.state.availableManagerTypes.length > 1) {
            var options = this.state.availableManagerTypes.map(function (managerType) {
                return {label: managerType.managerTypeName, value: managerType.managerTypeId};
            });
            managerType = <SelectControl name="form-field-name" className={"profile-option-dropdown"}
                                         searchable={false} value={this.state.selectedManagerType.managerTypeId}
                                         clearable={false} options={options}
                                         onChange={this.changeManagerTypeSelection}/>;
        }
        else {
            managerType = this.state.selectedManagerType.managerTypeName;
        }
        return <div className={"manager-types"}>as {managerType}</div>;
    },

    changeManagerSelection: function (selectedManager) {
        this.setState({
            managerDrillDownState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            this.getManagerDrillDownData({
                managerId: selectedManager.value,
                managerName: selectedManager.label
            }, this.state.isDirectLearnerReport);
        });
    },

    changeManagerTypeSelection: function (selectedManagerType) {
        this.setState({
            selectedManagerType: {managerTypeName: selectedManagerType.label, managerTypeId: selectedManagerType.value}
        });
    },

    changeUDFSelection: function (fieldData) {
        if (fieldData.fieldName.toLowerCase() === "managers") {
            this.setState({
                reportCategory: 2,
                drillDownForManagerAnalytics: false,
                currentUDFselected: fieldData
            }, function () {
                this.getManagersCompleteionAnalytics();
            });
        }
        else {
            this.state.UDFModuleConpletionMetrics.analyticsInfo.forEach(function (UDFField) {
                if (UDFField.fieldName === fieldData.fieldName) {
                    this.setState({
                        drillDownForManagerAnalytics: false,
                        currentUDFselected: UDFField,
                        reportCategory: 1
                    })
                }
            }, this);
        }
    },

    getManagersCompleteionAnalytics: function () {
        var me = this;

        me.setState({
            managerAnalyticsState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/analytics/getManagersCompletionAnalytics"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var responses = JSON.parse(data);
                responses.forEach(function (response, index) {
                    response.id = index;
                });
                me.setState({
                    managerCompletion: responses,
                    managerAnalyticsState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getRowData.submitRequest();
    },

    exportFeedbackDetails: function () {
        var columns = this.state.drillDownUDFAnalyticsData.analyticsInfo.columnData,
            rows = this.state.drillDownUDFAnalyticsData.analyticsInfo.fieldData, sortBycolumn = "userName",
            workSheetName = "CompletionRatioByMetaData";
        var tableRows = [];
        this.setState({isDownloading: true});
        var excelColumns = [];
        var columnslength = columns.length - 1;
        columns.map(function (column, index) {
            excelColumns.push({
                fieldName: column.key,
                fieldDisplayName: column.name
            });
        });

        rows.forEach(function (tableRow) {
            var rowData = {};
            Object.keys(tableRow).forEach(function (key) {
                tableRowData = tableRow[key];
                if ((typeof tableRowData) !== "object") {
                    (rowData[key] = tableRowData)
                }
            });
            tableRows.push(rowData)
        })

        var exportRequest = {
            excelFields: excelColumns,
            data: tableRows.sort(function (field1, field2) {
                var nameA = field1[sortBycolumn].toUpperCase();
                var nameB = field2[sortBycolumn].toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
            workSheetName: workSheetName
        };
        var me = this;


        this.exportToExcel(exportRequest, workSheetName);

    },
    exportToExcel: function (exportRequest, workSheetName) {
        var me = this, exportFeedbackDetailsRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/user/exportDataToExcel"
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format(
                    workSheetName,
                    moment(new Date()).format("MM-DD-YYYY HH:MM")
                );
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({isDownloading: false});
            }
        });

        exportFeedbackDetailsRequest.submitRequest({responseType: "arraybuffer"});
    },
});