Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");

SkilltronUI.view.teams.OverallCompletionReport = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        selectedType: React.PropTypes.number,
        managerTypeData: React.PropTypes.array,
        hideBackButton: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            selectedType: 1,
            hideBackButton: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            overallCompletionData: [],
            journeyCompletionData: [],
            selectedManager: null,
            selectedManagers: [],
            showBackButton: false,
            showDrillDownBackButton: false,
            mainReportView: true,
            reporteesFilters: [],
            currentReporteesFilterList: [],
            availableManagerTypes: this.props.managerTypeData,
            tabView: 1, // 1 - by UDF, 2 - By Manager Type 3 - Journey
            currentManagerType: (this.props.selectedType),
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }
    },

    componentDidMount: function () {

    },

    render: function () {
        var backClickMethod = (this.state.showDrillDownBackButton) ? this.backToMainView : this.goToMyView;
        return <div className={"col-xs-12 organization-team-report"}>
            {this.state.showBackButton ?
                <AppButton buttonCls="back-button" buttonLabel={"Back"} buttonIconCls="icon-right-chevron"
                           clickHandler={backClickMethod}/> : ""}
            {this.renderTabs()}
            {this.getTabContent()}
        </div>;
    },

    getTabContent: function () {
        if (this.state.tabView === 1) {
            return <SkilltronUI.view.teams.OrganizationTeamsView user={this.props.user}
                                                                 ref={"organizationreport"}
                                                                 mainReportView={this.state.mainReportView}
                                                                 selectedType={this.props.selectedType}
                                                                 onDrillDownDisplay={this.showDrilldownBackBtn}
                                                                 userContext={this.props.userContext}/>
        }
        else {
            var gridContent = "";
            if (this.state.tabView === 2) {
                gridContent = this.completionRatioByManager();
            }
            if (this.state.tabView === 3) {
                gridContent = <SkilltronUI.view.teams.ReportByJourney key={new Date().valueOf()}
                                                                      managerTypeData={this.props.managerTypeData}
                                                                      hideBackButton={this.displayCustomBack}
                                                                      onManagerSelection={this.getManagerDrillDownData}
                                                                      journeyData={this.state.journeyCompletionData}
                                                                      loadingState={this.state.loadingState}
                                                                      userContext={this.props.userContext}
                                                                      user={this.props.user}
                                                                      selectedType={this.state.currentManagerType}/>;
            }
        }
        return (<div className={"teams-completion completion-ratio-analytics overall-completion"}>
            <div className={"completionFunnel-view"}>
                <div className={"completion-funnels CompletionRatioAnalyticsTable"}>
                    <div className={"col-xs-12 no-padding team-report-content"}>
                        {this.renderReporteeHeaders()}
                        <div className="completion-funnel-header analytics-by-udf-header">
                            Reportees
                            under {this.checkAndRenderManagersDropDown()} as {this.checkAndRenderTypeDropdown()}
                        </div>
                        {this.renderGroupHeaders()}
                        {gridContent}
                    </div>
                </div>
            </div>
        </div>);
    },

    renderGroupHeaders: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return "";
        }

        var reportingManagerHeading = "", hrManagerHeading = "";
        var directReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 1;
        });
        var hrReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 2;
        });
        if (directReportingType) {
            reportingManagerHeading = <div className={"col-xs-3"}>
                {S.getLocaleText("teamsView.groupHeading.groupTreeHeading").format(directReportingType.managerTypeName)}
            </div>;
        }
        if (hrReportingType) {
            hrManagerHeading = <div className={"col-xs-3"}>
                {S.getLocaleText("teamsView.groupHeading.groupTreeHeading").format(hrReportingType.managerTypeName)}
            </div>;
        }

        var nameCls = (this.state.tabView === 3) ? "col-xs-2" : "col-xs-3";


        return <div className={"col-xs-12 group-header"}>
            <div className={nameCls}>
            </div>
            <div className={"col-xs-4"}>
                {"For {0}".format(S.getLocaleText("common.singleUser"))}
            </div>
            {reportingManagerHeading}
            {hrManagerHeading}
        </div>
    },


    renderTabs: function () {
        var tabs = [
            {
                ctrCls: "",
                iconCls: "",
                name: "Report by Groups",
                active: (this.state.tabView === 1),
                data: 1
            },
            {
                ctrCls: "",
                iconCls: "",
                name: "Report by {0}".format(S.getLocaleText("common.multipleUsers")),
                active: (this.state.tabView === 2),
                data: 2
            }
        ];

        if (this.props.user.toDisplayJourneyTab()) {
            tabs.push({
                ctrCls: "",
                iconCls: "",
                name: "Report by Journey",
                active: (this.state.tabView === 3),
                data: 3
            });
        }

        return (
            <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls="team-view-tabbar"/>);
    },

    onTabSelection: function (tabIndex) {
        this.setState({
            tabView: tabIndex,
            selectedManagers: [],
            selectedManager: null,
            currentReporteesFilterList: [],
            reporteesFilters: [],
            showBackButton: false,
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            this.props.hideBackButton(true);
            if (tabIndex === 2) {
                this.getManagersCompleteionAnalytics();
            }
            else if (tabIndex === 3) {
                this.getJourneyReports();
            }
        });
    },

    getManagerTypeText: function () {
        var currentManagerTypeOption = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === this.state.currentManagerType;
        }, this);
        return currentManagerTypeOption.managerTypeName;
    },

    renderReporteeHeaders: function () {
        var reporteeHeaderRecords = "", reporteeHeaders = [];
        if (this.state.selectedManagers.length > 0) {
            this.state.selectedManagers.forEach(function (manager, index) {
                reporteeHeaders.push(<SkilltronUI.view.teams.ReporteeHeaderRow user={this.props.user}
                                                                               key={manager.managerId}
                                                                               onManagerSelection={this.onManagerFilterSelection}
                                                                               userContext={this.props.userContext}
                                                                               headerType={(this.state.tabView === 3) ? 2 : 1}
                                                                               isArrowNeeded={(this.state.selectedManagers.length !== 1 && index !== (this.state.selectedManagers.length - 1))}
                                                                               selectedManager={this.state.selectedManager}
                                                                               managerTypeData={this.props.managerTypeData}
                                                                               managerData={manager}/>);
            }, this);
            reporteeHeaderRecords = (<div className={"col-xs-12 no-padding reportee-header-container"}>
                {reporteeHeaders}
            </div>);
        }
        return reporteeHeaderRecords;
    },

    getManagersCompleteionAnalytics: function () {
        var me = this;
        var managerId = (this.state.selectedManager) ? this.state.selectedManager.managerId : this.props.user.userId;

        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/analytics/getManagersCompletionAnalytics/{0}/{1}".format(managerId, this.state.currentManagerType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var responses = JSON.parse(data);
                var potentialManagerTypes = [];
                responses.forEach(function (response, index) {
                    response.id = index;
                });
                me.props.managerTypeData.forEach(function (managerType) {
                    var managerTypeData = [];
                    responses.forEach(function (response) {
                        if (response.associatedManagerLevel === managerType.managerTypeId) {
                            managerTypeData.push(managerType);
                        }
                    });
                    if (managerTypeData.length > 0) {
                        potentialManagerTypes.push(managerType);
                    }
                });

                responses = responses.sort(function (user1, user2) {
                    return (user1.managerName !== user2.managerName) ? (user1.managerName > user2.managerName ? 1 : -1) : 0;
                });

                me.setState({
                    overallCompletionData: responses,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getRowData.submitRequest();
    },

    getJourneyReports: function () {
        var me = this;
        var managerId = (this.state.selectedManager) ? this.state.selectedManager.managerId : this.props.user.userId;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/analytics/getManagerJourneyReport/{0}/{1}".format(managerId, this.state.currentManagerType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var responses = JSON.parse(data);
                var potentialManagerTypes = [];
                responses.learnerAnalytics.forEach(function (response, index) {
                    response.id = index;
                });
                me.props.managerTypeData.forEach(function (managerType) {
                    var managerTypeData = [];
                    responses.learnerAnalytics.forEach(function (response) {
                        if (response.associatedManagerLevel === managerType.managerTypeId) {
                            managerTypeData.push(managerType);
                        }
                    });
                    if (managerTypeData.length > 0) {
                        potentialManagerTypes.push(managerType);
                    }
                });

                responses = responses.learnerAnalytics.sort(function (user1, user2) {
                    return (user1.managerName !== user2.managerName) ? (user1.managerName > user2.managerName ? 1 : -1) : 0;
                });

                me.setState({
                    journeyCompletionData: responses,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getRowData.submitRequest();
    },

    completionRatioByManager: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return (<div className={this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView ctrCls={"col-xs-12 team-view-below-tabbar skill-empty-view "}
                                                iconCls="icon-roles"
                                                displayMsg={"Retrieving details of managers..."}/>
            </div>);
        }
        var me = this;

        var columns = [
            {
                key: "managerName",
                name: S.getLocaleText("common.userFullName"),
                cls: "col-sm-3 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return (<div
                        className={"program-name-text clickable"}
                        onClick={me.getManagerDrillDownData.bind(this, data, true)}>{Skilltron.app.AppHelper.toTitleCase(data.managerName)}</div>)
                }
            },

            {
                key: "skillsCount",
                name: S.getLocaleText("teamsView.skillsCount"),
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var cls = (data.skillsCount > 0) ? "clickable" : "";
                    return (<div
                        className={"program-name-text "}>{data.skillsCount}</div>)
                }
            },
            {
                key: "modulesCount",
                name: S.getLocaleText("teamsView.modulesCount"),
                cls: "col-sm-1 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var cls = (data.modulesCount > 0) ? "clickable" : "";
                    return (<div
                        className={"program-name-text "}>{data.modulesCount}</div>)
                }
            },
            {
                key: "completionRatio",
                name: "Completion Ratio",
                cls: "col-sm-1 col-xs-3 live-classes-ctr ",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    return <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                    animationDuration={1400} trailAccent="accent1"
                                                                    progressElementType="Circle"
                                                                    value={Math.round(data.completionRatio)}
                                                                    identifier={"{0}-for-skill".format(data.managerId + Math.round(data.completionRatio) + (new Date().valueOf() * data.managerId))}
                                                                    height={50} width={50} strokeWidth={10}/>
                }
            }];


        var rowData = this.filterManagerByManagerType(this.state.overallCompletionData, this.state.currentManagerType);


        var reportingAvailable = false, hrAvailable = false;

        rowData.forEach(function (data) {
            var hrLearners = data.managerDrilldownList.find(function (drillDownData) {
                return drillDownData.associatedManagerType === 2;
            });
            var reportingLearners = data.managerDrilldownList.find(function (drillDownData) {
                return drillDownData.associatedManagerType === 1;
            });
            if (hrLearners) {
                hrAvailable = true;
            }
            if (reportingLearners) {
                reportingAvailable = true;
            }
        });

        if (reportingAvailable) {
            columns.push({
                key: "directReportingLearners",
                name: "# {0}".format(S.getLocaleText("common.multipleUsers")),
                cls: "col-sm-1 col-xs-3 live-classes-ctr direct-reportee",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var reportingLearners = data.managerDrilldownList.find(function (drillDownData) {
                        return drillDownData.associatedManagerType === 1;
                    });
                    //var cls = (reportingLearners && reportingLearners.directLearners > 0) ? "" : "";
                    var learnerCount = reportingLearners ? reportingLearners.directLearners : 0;
                    return (<div
                        className={"program-name-text direct-reportee"}>{learnerCount}</div>)
                }
            });
            columns.push({
                key: "directReportingCompletionRatio",
                name: "Completion Ratio",
                cls: "col-sm-2 col-xs-3 live-classes-ctr direct-reportee",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var completionRatioData = data.managerDrilldownList.find(function (drillDownData) {
                        return drillDownData.associatedManagerType === 1;
                    });
                    return <div className={"direct-reportee"}><SkilltronUI.util.ProgressDisplayElement
                        setCompletionAccents={true}
                        animationDuration={1400} trailAccent="accent1"
                        progressElementType="Circle"
                        value={Math.round(completionRatioData.completionRatio)}
                        identifier={"{0}-for-report-learner-skill".format(data.managerId + Math.round(completionRatioData.completionRatio) + (new Date().valueOf() * data.managerId))}
                        height={50} width={50} strokeWidth={10}/>
                    </div>
                }
            });
        }

        if (hrAvailable) {
            columns.push({
                key: "directHrLearners",
                name: "# {0}".format(S.getLocaleText("common.multipleUsers")),
                cls: "col-sm-1 col-xs-3 live-classes-ctr hr-reportee",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var hrLearners = data.managerDrilldownList.find(function (drillDownData) {
                        return drillDownData.associatedManagerType === 2;
                    });
                    //var cls = (hrLearners && hrLearners.directLearners > 0) ? "" : "";
                    var learnerCount = hrLearners ? hrLearners.directLearners : 0;
                    return (<div
                        className={"program-name-text hr-reportee"}
                        onClick={me.getModulesList.bind(this, data, true)}>{learnerCount}</div>)
                }
            });
            columns.push({
                key: "directHrlearnerCompletionRatio",
                name: "Completion Ratio",
                cls: "col-sm-2 col-xs-3 live-classes-ctr hr-reportee",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var hrLearners = data.managerDrilldownList.find(function (drillDownData) {
                        return drillDownData.associatedManagerType === 2;
                    });
                    return <div className={"hr-reportee"}>
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 animationDuration={1400} trailAccent="accent1"
                                                                 progressElementType="Circle"
                                                                 value={Math.round(hrLearners.completionRatio)}
                                                                 identifier={"{0}-for-learner-skill".format(data.managerId + Math.round(hrLearners.completionRatio) + (new Date().valueOf() * data.managerId))}
                                                                 height={50} width={50} strokeWidth={10}/>
                    </div>
                }
            });
        }


        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              nonSelectable={true}
                                              rowsData={this.filterManagerByManagerType(this.state.overallCompletionData, this.state.currentManagerType)}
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

    checkAndRenderTypeDropdown: function () {
        var dropDown = "", managerTypes = this.state.availableManagerTypes;
        if (managerTypes.length > 1) {
            var managerTypeOptions = [];
            managerTypes.forEach(function (managerType) {
                /*if (managerType.managerTypeId !== 3) {*/
                managerTypeOptions.push({display: managerType.managerTypeName, value: managerType.managerTypeId});
                /* }*/
            });

            var selectedIndex = 0,
                index = managerTypeOptions.findIndex(function (managerType) {
                    return managerType.value === this.state.currentManagerType;
                }, this);
            if (index >= 0) {
                selectedIndex = index;
            }
            dropDown = <SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown" items={managerTypeOptions}
                                                  key={new Date().valueOf()}
                                                  onSelect={this.updateSelectedManagerType}
                                                  defaultItemIndex={selectedIndex}/>;
        }
        else if (managerTypes.length === 1) {
            dropDown = managerTypes[0].managerTypeName;
        }
        return dropDown;
    },

    updateSelectedManagerType: function (selectedManagerType) {
        this.setState({
            currentManagerType: selectedManagerType.value
        }, function () {
            if (this.state.tabView === 2) {
                this.getManagersCompleteionAnalytics();
            }
            else if (this.state.tabView === 3) {
                this.getJourneyReports();
            }
        });
    },

    filterManagerByManagerType: function (data, condition) {
        return data.filter(function (managerReport) {
            return managerReport.associatedManagerLevel === condition;
        }, this);
    },

    getManagerDrillDownData: function (manager, newList) {
        if (this.state.selectedManager && manager.managerId === this.state.selectedManager.managerId) {
            this.setState({});
            return;
        }

        var me = this, managers = this.state.selectedManagers;
        var existingRecordIndex = managers.findIndex(function (managerRecord) {
            return managerRecord.managerId === manager.managerId;
        });
        if (existingRecordIndex === -1) {
            if (newList) {
                manager.associatedManagerLevel = this.state.currentManagerType;
                managers.push(manager);
            }
            else {
                managers[managers.length - 1] = manager;
            }
        }
        else {
            managers.splice(existingRecordIndex + 1, ((managers.length - 1) - existingRecordIndex));
        }

        var reporteesFilters = [], currentReporteeFilter = [];
        if (managers.length > 0) {
            if (!newList) {
                currentReporteeFilter = me.state.currentReporteesFilterList;
                reporteesFilters = this.state.reporteesFilters;
            }
            else {
                if (this.state.reporteesFilters.length > 0) {
                    reporteesFilters = this.state.reporteesFilters;
                    var selectedReportList = this.state.reporteesFilters.find(function (filter) {
                        return filter.find(function (record) {
                            return record.managerId === manager.managerId;
                        });
                    });
                    if (selectedReportList) {
                        currentReporteeFilter = this.filterManagerByManagerType(selectedReportList, manager.associatedManagerLevel);
                    }
                    else {
                        currentReporteeFilter = this.filterManagerByManagerType((me.state.tabView === 3) ? me.state.journeyCompletionData : me.state.overallCompletionData, me.state.currentManagerType);
                        reporteesFilters.push((me.state.tabView === 3) ? me.state.journeyCompletionData.filter(function (data) {
                            return data.associatedManagerLevel !== 3;
                        }) : me.state.overallCompletionData.filter(function (data) {
                            return data.associatedManagerLevel !== 3;
                        }));
                    }
                }
                else {
                    currentReporteeFilter = this.filterManagerByManagerType((me.state.tabView === 3) ? me.state.journeyCompletionData : me.state.overallCompletionData, me.state.currentManagerType);
                    reporteesFilters.push((me.state.tabView === 3) ? me.state.journeyCompletionData : me.state.overallCompletionData);
                }
            }
        }

        me.setState({
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            selectedManager: manager,
            selectedManagers: managers,
            reporteesFilters: reporteesFilters,
            currentReporteesFilterList: currentReporteeFilter,
        }, function () {
            this.showCustomBack();
            if (me.state.tabView === 2) {
                me.getManagersCompleteionAnalytics();
            } else if (me.state.tabView === 3) {
                me.getJourneyReports();
            }
        });
    },

    checkAndRenderManagersDropDown: function () {
        if (this.state.currentReporteesFilterList.length === 0) {
            return "Me";
        }
        this.state.currentReporteesFilterList.forEach(function (reportee) {
            reportee.value = reportee.managerId;
            reportee.display = reportee.managerName;
        });
        var selectedIndex = 0, index = this.state.currentReporteesFilterList.findIndex(function (reportee) {
            return reportee.managerId === this.state.selectedManager.managerId;
        }, this);
        if (index > 0) {
            selectedIndex = index;
        }
        return <SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown" items={this.state.currentReporteesFilterList}
                                          key={new Date().valueOf() + this.state.selectedManager.managerId}
                                          onSelect={this.onManagerSelection}
                                          defaultItemIndex={selectedIndex}/>;
    },

    onManagerSelection: function (manager) {
        this.getManagerDrillDownData(manager, false);
    },

    onManagerFilterSelection: function (manager, newList) {
        if (this.state.selectedManager.managerId !== manager.managerId) {
            this.getManagerDrillDownData(manager, newList);
        }
    },

    goToMyView: function () {
        this.setState({
            selectedManagers: [],
            selectedManager: null,
            currentReporteesFilterList: [],
            reporteesFilters: [],
            showBackButton: false,
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            this.props.hideBackButton(true);
            if (this.state.tabView === 2) {
                this.getManagersCompleteionAnalytics();
            } else if (this.state.tabView === 3) {
                this.getJourneyReports();
            }
        });
    },

    backToMainView: function () {
        var orgReport = this.refs.organizationreport;
        orgReport.toggleAnalyticsByUDFDrilldown();
    },

    showCustomBack: function () {
        this.setState({
            showBackButton: (this.state.selectedManagers.length > 0)
        }, function () {
            this.props.hideBackButton(!(this.state.selectedManagers.length > 0));
        });
    },

    displayCustomBack: function (state) {
        this.setState({
            showBackButton: !state
        }, function () {
            this.props.hideBackButton(state);
        });
    },

    showDrilldownBackBtn: function (state) {
        this.setState({
            showBackButton: !state,
            mainReportView: false,
            showDrillDownBackButton: !state
        }, function () {
            this.props.hideBackButton(state);
        });
    },

    onManagerRecordSelection: function (selectedManager) {

        this.setState({});
    },

    getSkillsList: function (manager) {

    },

    getModulesList: function (manager) {

    }
});
