Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");

SkilltronUI.view.teams.ReportByJourney = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        selectedType: React.PropTypes.number,
        managerTypeData: React.PropTypes.array,
        journeyData: React.PropTypes.array,
        hideBackButton: React.PropTypes.func,
        onManagerSelection: React.PropTypes.func,
        loadingState: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            selectedManager: null,
            currentReporteesFilterList: [],
            selectedManagers: [],
            showBackButton: false,
            availableManagerTypes: this.props.managerTypeData,
            currentManagerType: (this.props.selectedType),
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        };
    },

    componentDidMount: function () {
    },

    render: function () {
        return (this.completionRatioByJourney());
    },

    completionRatioByJourney: function () {
        if (this.props.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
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
                cls: "col-sm-2 col-xs-3 live-classes-ctr",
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
                key: "journeyCount",
                name: "# Journeys",
                cls: "col-sm-1 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    /*var reportingLearners = data.managerDrilldownList.find(function (drillDownData) {
                        return drillDownData.associatedManagerType === 1;
                    });*/
                   // var cls = (data.journeyCount > 0) ? "" : "";
                    return (<div
                        className={"program-name-text"}>{data.journeyCount}</div>)
                }
            },

            {
                key: "skillCount",
                name: S.getLocaleText("teamsView.skillsCount"),
                cls: "col-sm-1 col-xs-3 live-classes-ctr",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 4,
                renderer: function (data) {
                    var cls = (data.skillCount > 0) ? "clickable" : "";
                    return (<div
                        className={"program-name-text "}>{data.skillCount}</div>)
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
                    //var cls = (data.modulesCount > 0) ? "clickable" : "";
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
                                                                    value={Math.round(data.completionPercentage)}
                                                                    identifier={"{0}-for-journey".format(data.managerId + Math.round(data.completionPercentage) + (new Date().valueOf() * data.managerId))}
                                                                    height={50} width={50} strokeWidth={10}/>
                }
            }

        ];


        var rowData = this.filterManagerByManagerType(this.props.journeyData, this.props.selectedType);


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
                key: "directLearners",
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
                    var cls = (reportingLearners.directLearners > 0) ? "" : "";
                    return (<div
                        className={"program-name-text direct-reportee"}>{reportingLearners.directLearners}</div>)
                }
            });
            columns.push(
                {
                    key: "journeyCount",
                    name: "# Journeys",
                    cls: "col-sm-1 col-xs-3 live-classes-ctr direct-reportee",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: 4,
                    renderer: function (data) {
                        var reportingLearners = data.managerDrilldownList.find(function (drillDownData) {
                            return drillDownData.associatedManagerType === 1;
                        });
                        var cls = (reportingLearners.directLearners > 0) ? "" : "";
                        return (<div
                            className={"program-name-text direct-reportee"}>{reportingLearners.journeyCount}</div>)
                    }
                });
            columns.push(
                {
                    key: "directReportingCompletionRatio",
                    name: "Completion Ratio",
                    cls: "col-sm-1 col-xs-3 live-classes-ctr direct-reportee",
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
                            identifier={"{0}-for-report-learner-journey".format(data.managerId + Math.round(completionRatioData.completionRatio) + (new Date().valueOf() * data.managerId))}
                            height={50} width={50} strokeWidth={10}/>
                        </div>
                    }
                })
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
                    var cls = (hrLearners.directLearners > 0) ? "" : "";
                    return (<div
                        className={"program-name-text hr-reportee" + cls}>{hrLearners.directLearners}</div>)
                }
            });
            columns.push(
                {
                    key: "journeyCount",
                    name: "# Journeys",
                    cls: "col-sm-1 col-xs-3 live-classes-ctr hr-reportee",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: 4,
                    renderer: function (data) {
                        var hrLearners = data.managerDrilldownList.find(function (drillDownData) {
                            return drillDownData.associatedManagerType === 2;
                        });
                        var cls = (hrLearners.directLearners > 0) ? "" : "";
                        return (<div
                            className={"program-name-text hr-reportee"}>{hrLearners.journeyCount}</div>)
                    }
                });
            columns.push(
                {
                    key: "directHrlearnerCompletionRatio",
                    name: "Completion Ratio",
                    cls: "col-sm-1 col-xs-3 live-classes-ctr hr-reportee",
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
                                                                     identifier={"{0}-for-hr-learner-journey".format(data.managerId + Math.round(hrLearners.completionRatio) + (new Date().valueOf() * data.managerId))}
                                                                     height={50} width={50} strokeWidth={10}/>
                        </div>
                    }
                });
        }


        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              nonSelectable={true}
                                              rowsData={this.filterManagerByManagerType(this.props.journeyData, this.props.selectedType)}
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

    renderGroupHeaders: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return "";
        }
        var directReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 1;
        });
        var hrReportingType = this.props.managerTypeData.find(function (managerType) {
            return managerType.managerTypeId === 2;
        });
        return <div className={"col-xs-12 group-header"}>
            <div className={"col-xs-2"}>
            </div>
            <div className={"col-xs-4"}>
                {"For {0}".format(S.getLocaleText("common.singleUser"))}
            </div>
            <div className={"col-xs-3"}>
                {S.getLocaleText("teamsView.groupHeading.groupTreeHeading").format(directReportingType.managerTypeName)}
            </div>
            <div className={"col-xs-3"}>
                {S.getLocaleText("teamsView.groupHeading.groupTreeHeading").format(hrReportingType.managerTypeName)}
            </div>
        </div>
    },

    renderReporteeHeaders: function () {
        var reporteeHeaderRecords = "", reporteeHeaders = [];
        if (this.state.selectedManagers.length > 0) {
            this.state.selectedManagers.forEach(function (manager, index) {
                reporteeHeaders.push(<SkilltronUI.view.teams.ReporteeHeaderRow user={this.props.user}
                                                                               key={manager.managerId}
                                                                               onManagerSelection={this.onManagerFilterSelection}
                                                                               userContext={this.props.userContext}
                                                                               headerType={2}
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

    onManagerFilterSelection: function (manager, newList) {
        if (this.state.selectedManager.managerId !== manager.managerId) {
            this.getManagerDrillDownData(manager, newList);
        }
    },

    checkAndRenderManagersDropDown: function () {
        if (this.state.currentReporteesFilterList.length === 0) {
            return "Me";
        }
        this.state.currentReporteesFilterList.forEach(function (reportee) {
            reportee.value = reportee.managerId;
            reportee.display = reportee.managerName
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

    checkAndRenderTypeDropdown: function () {
        var dropDown = "", managerTypes = this.state.availableManagerTypes;
        if (managerTypes.length > 1) {
            var managerTypeOptions = [];
            managerTypes.forEach(function (managerType) {
                if (managerType.managerTypeId !== 3) {
                    managerTypeOptions.push({display: managerType.managerTypeName, value: managerType.managerTypeId});
                }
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
        });
    },

    filterManagerByManagerType: function (data, condition) {
        return data.filter(function (managerReport) {
            return managerReport.associatedManagerLevel === condition;
        }, this);
    },

    getManagerDrillDownData: function (manager, newList) {
        if (this.state.selectedManager && manager.managerId === this.state.selectedManager.managerId) {
            return;
        }
        this.props.onManagerSelection(manager, newList);
    },

    showCustomBack: function () {
        this.props.hideBackButton(!(this.state.selectedManagers.length > 0));
    },

    getJourneyReports: function () {
        var me = this;
        var managerId = (this.state.selectedManager) ? this.state.selectedManager.managerId : this.props.user.userId;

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
    }
});