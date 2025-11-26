Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.teams");

SkilltronUI.view.teams.TeamsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewState: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        tabView: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            viewState: 1,
            tabView: 1
        };
    },

    getInitialState: function () {
        return {
            myReportees: [],
            myOrganization: [],
            viewState: this.props.viewState,
            loadingMessage: "Retrieving details of your teams...",
            tabView: this.props.tabView,
            drillDownForAnalyticsByUDF: true,
            selectedReporteeType: null,
            selectedManagerType: null,
            reporteeManagerTypes: [],
            organizationManagerTypes: [],
            currentReporteeType: 1,
            currentOrgType: 1,
            managerTypeData: [],
            learningTeamCollection: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }
    },

    componentDidMount: function () {
        this.getTeamDetail();
    },

    renderReporteesFilter: function () {
        return this.checkAndRenderTypeDropdown(this.state.reporteeManagerTypes, this.state.currentReporteeType, 1);
    },

    renderOrganizationFilter: function () {
        return this.checkAndRenderTypeDropdown(this.state.organizationManagerTypes, this.state.currentOrgType, 2);
    },

    checkAndRenderTypeDropdown: function () {
        var dropDown = "", options = this.state.managerTypeData;
        if (options.length > 1) {
            var managerTypes = [];
            options.forEach(function (managerType) {
                /*if(managerType.managerTypeId !== 3) {*/
                managerTypes.push({display: managerType.managerTypeName, value: managerType.managerTypeId});
                /*}*/
            });

            var selectedIndex = 0,
                index = managerTypes.findIndex(function (managerType) {
                    return managerType.value === this.state.currentReporteeType;
                }, this);
            if (index >= 0) {
                selectedIndex = index;
            }
            //var onSelection = (type === 1) ? this.updateSelectedReporteeType : this.updateSelectedOrgType;
            dropDown = <SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown" items={managerTypes}
                                                  key={new Date().valueOf()}
                                                  onSelect={this.updateSelectedReporteeType}
                                                  defaultItemIndex={selectedIndex}/>;
        }
        else if (options.length === 1) {
            dropDown = options[0].managerTypeName;
        }
        return dropDown;
    },

    updateSelectedReporteeType: function (selectedManagerType) {
        this.setState({
            currentReporteeType: selectedManagerType.value
        }, function () {
            this.getTeamDetail();
        });
    },

    updateSelectedOrgType: function (selectedManagerType) {
        this.setState({
            currentOrgType: selectedManagerType.value
        });
    },

    filterOrganizations: function () {
        var organizationDetail = this.state.myOrganization.find(function (reportee) {
            return reportee.managerType === this.state.currentReporteeType;
        }, this);
        if (organizationDetail) {
            organizationDetail.teamSummary.managerType = organizationDetail.managerType;
        }
        return (organizationDetail) ? organizationDetail.teamSummary : {
            userCount: 0, skillCount: 0, moduleCount: 0, completionRatio: 0
        };
    },

    filterReportee: function () {
        var reporteesDetail = this.state.myReportees.find(function (reportee) {
            return reportee.managerType === this.state.currentReporteeType;
        }, this);
        if (reporteesDetail) {
            reporteesDetail.teamSummary.managerType = reporteesDetail.managerType;
        }
        return (reporteesDetail) ? reporteesDetail.teamSummary : {
            userCount: 0, skillCount: 0, moduleCount: 0, completionRatio: 0
        };
    },

    render: function () {
        var toRender = "", dropdownHeading = "", reporteeCard = "", organizationCard = "";

        var isUserHasReportee = this.props.user.hasReportees();
        var countDetail = this.filterReportee();
        if (isUserHasReportee) {
            dropdownHeading = (
                <div
                    className={"col-xs-6 col-xs-offset-3 text-center heading show-loading-placeholder reportee-type-selector"}>
                    <span className={"heading-text"}>{"My Organization as "}</span>{this.checkAndRenderTypeDropdown()}
                </div>
            );
            if (this.state.loadingState !== 2 || countDetail.userCount > 0) {
                reporteeCard = (
                    <div
                        className={"col-xs-6 category-card-container {0}".format(this.state.loadingState === 2 ? "" : "loading-view")}>
                        <div className={"col-xs-12 text-center heading show-loading-placeholder"}>
                            <span className={"heading-text"}>{"My Direct Reportees"}</span>
                            <span
                                className={"sub-heading-text"}>{S.getLocaleText("teamsView.cardsView.directReporteesHeading")}</span>{/*{this.renderReporteesFilter()}*/}
                        </div>
                        <SkilltronUI.view.admin.TeamCategoryCardView
                            cardHeading={"My Reportees"}
                            loadingState={this.state.loadingState}
                            clickHandler={this.renderReportees}
                            cardData={this.filterReportee()}
                            isProgressbarItem={true}/>
                    </div>
                );
                organizationCard = (
                    <div
                        className={"col-xs-6 category-card-container {0}".format(this.state.loadingState === 2 ? "" : "loading-view")}>
                        <div className={"col-xs-12 text-center heading show-loading-placeholder"}>
                        <span
                            className={"heading-text"}>{"My Organization Structure"}</span>
                            <span
                                className={"sub-heading-text"}>{S.getLocaleText("teamsView.cardsView.organizationHeading")}</span>{/*{this.renderOrganizationFilter()}*/}
                        </div>
                        <SkilltronUI.view.admin.TeamCategoryCardView
                            cardHeading={"My Organization"}
                            cardData={this.filterOrganizations()}
                            loadingState={this.state.loadingState}
                            clickHandler={this.renderOrganizationReport}
                            isProgressbarItem={true}/>
                    </div>
                )
            }
        }
        /*
                if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
                    toRender = <div className={this.props.ctrCls}>
                        <SkilltronUI.util.EmptyDataView ctrCls={"team-view-below-tabbar skill-empty-view "}
                                                        iconCls="icon-roles"
                                                        displayMsg={"Retrieving details of your teams..."}/>
                    </div>
                }
                else {*/
        if (this.state.viewState === 1) {
            var userLearningTeamMemberCount = 0;
            if (this.state.learningTeamCollection.length > 0) {
                this.state.learningTeamCollection.forEach(function (teamItem) {
                    userLearningTeamMemberCount += teamItem.totalMemberCount;
                });
            }

            var customTeams = "";
            if (this.props.user.isLearningTeamsEnabled()) {
                customTeams = (<div
                    className={"col-xs-6 category-card-container {0}".format(this.state.loadingState === 2 ? "" : "loading-view")}>
                    <div className={"col-xs-12 text-center heading show-loading-placeholder"}>
                        <span className={"heading-text"}>{S.getLocaleText("teamsView.cardsView.myTeamsLabel")}</span>
                        <span
                            className={"sub-heading-text"}>{S.getLocaleText("teamsView.cardsView.myTeamsHeading")}</span>
                    </div>
                    <div
                        className={"col-xs-12 card-content team-card-content {0}".format(this.state.loadingState === 2 ? "" : "loading-view")}
                        onClick={this.state.loadingState === 2 ? this.renderTeamListing : Utils.emptyFn}
                        key={new Date().valueOf()}>
                        <div className={"col-xs-12 card-row"}>

                            <div className={"card-item skill-card text-center col-xs-6"}>
                                <AppIcon iconCls={"icon-participants"}/>
                                <div className={"card-info show-loading-placeholder"}>
                                    {"{0} Groups".format(this.state.learningTeamCollection.length)}
                                </div>
                            </div>

                            <div className={"card-item  text-center col-xs-6"}>
                                <AppIcon iconCls={"icon-peers"}/>
                                <div className={"card-info show-loading-placeholder"}>
                                    {"{0} Users".format(userLearningTeamMemberCount)}
                                </div>
                            </div>
                        </div>
                    </div>
                </div>);
            }

            toRender = (<div
                className={"col-xs-10 col-xs-offset-1 my-teams-view {0}".format(this.state.loadingState === 2 ? "" : "loading-view")}>
                {dropdownHeading}
                {reporteeCard}
                {organizationCard}
                {customTeams}
            </div>);
        } else if (this.state.viewState === 2) {
            var tabbar = "";
            if (this.props.user.toDisplayJourneyTab()) {
                var tabs = [
                    {
                        ctrCls: "",
                        iconCls: "",
                        name: "Employee {0} Maps".format(S.getLocaleText("common.skill")),
                        active: (this.state.tabView === 1),
                        data: 1
                    }
                ];

                if (this.state.currentReporteeType === 1) {
                    tabs.push({
                        ctrCls: "",
                        iconCls: "",
                        name: "Employee Journeys",
                        active: (this.state.tabView === 2),
                        data: 2
                    });
                }


                tabbar = (
                    <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection}
                                     ctrCls="team-view-tabbar landing-page-tab-switcher center-tab-switch new-tabs-container"/>);
            }
            toRender = (
                <div className={"col-xs-12 full-height"}>
                    {tabbar}
                    {this.getTabContent()}
                </div>);
        }
        else if (this.state.viewState === 3) {
            toRender = <SkilltronUI.view.teams.OverallCompletionReport user={this.props.user}
                                                                       managerTypeData={this.state.managerTypeData}
                                                                       selectedType={this.state.currentReporteeType}
                                                                       hideBackButton={this.hideBackButton}
                                                                       userContext={this.props.userContext}
                                                                       ctrCls={""}/>;
            /*<SkilltronUI.view.teams.OrganizationTeamsView user={this.props.user}
                                                                     selectedType={this.state.currentOrgType}
                                                                     onDrillDownDisplay={this.hideBackButton}
                                                                     userContext={this.props.userContext}/>*/
        }
        var backButton = (this.state.viewState !== 1 && this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING && this.state.drillDownForAnalyticsByUDF) ?
            <AppButton buttonCls="back-button" buttonLabel={"Back"} buttonIconCls="icon-right-chevron"
                       clickHandler={this.goBack}/> : "";
        return (<div className={"teamsview-container " + this.props.ctrCls}>
            {backButton}
            {toRender}
        </div>);
    },

    renderReportees: function () {
        this.setState({
            drillDownForAnalyticsByUDF: true,
            viewState: 2
        }/*, function () {
            Skilltron.app.AppHelper.navigateToUrl("/myteams/2");
        }*/);
    },

    hideBackButton: function (state) {
        this.setState({
            drillDownForAnalyticsByUDF: state
        });
    },

    renderOrganizationReport: function () {
        this.setState({
            viewState: 3
        });
    },

    renderTeamListing: function () {
        Skilltron.app.AppHelper.navigateToUrl("/myLearningTeams");
    },

    getTeamDetail: function () {
        var me = this;
        var isUserHasReportee = this.props.user.hasReportees();

        me.setState({
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var getMyReportDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/analytics/getMyTeamsAnlayticsSummary/{0}".format(this.state.currentReporteeType)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);
                var reportees = response.reportees;
                var organizations = response.organization;
                var reporteeManagerTypes = [], organizationManagerTypes = [];
                response.managerTypeDefinitions.forEach(function (managerType) {
                    reportees.forEach(function (reportee) {
                        if (reportee.managerType === managerType.managerTypeId) {
                            reporteeManagerTypes.push(managerType);
                        }
                    });
                    organizations.forEach(function (organization) {
                        if (organization.managerType === managerType.managerTypeId) {
                            organizationManagerTypes.push(managerType);
                        }
                    });
                });
                if (isUserHasReportee) {
                    me.setState({
                        myReportees: reportees,
                        myOrganization: organizations,
                        managerTypeData: response.managerTypeDefinitions,
                        reporteeManagerTypes: reporteeManagerTypes,
                        /*currentReporteeType: reporteeManagerTypes[0].managerTypeId,*/
                        /*currentOrgType: organizationManagerTypes[0].managerTypeId,*/
                        organizationManagerTypes: organizationManagerTypes,
                        learningTeamCollection: response.learningTeamInfo,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                } else {
                    me.setState({
                        myReportees: reportees,
                        myOrganization: organizations,
                        managerTypeData: response.managerTypeDefinitions,
                        reporteeManagerTypes: reporteeManagerTypes,
                        organizationManagerTypes: organizationManagerTypes,
                        learningTeamCollection: response.learningTeamInfo,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }

            }
        });
        getMyReportDataOperation.submitRequest();

    },

    getTabContent: function () {
        var toRender = "";
        switch (this.state.tabView) {
            case 1:
                toRender = (
                    <SkilltronUI.view.admin.ManagerReporteesTracker ctrCls="team-view-below-tabbar"
                                                                    selectedType={this.state.currentReporteeType}
                                                                    user={this.props.user}
                                                                    userContext={this.props.userContext}/>
                );
                break;
            case 2:
                toRender = (
                    <SkilltronUI.view.JourneyListingViewForManager
                        user={this.props.user}
                        ctrCls="team-view-below-tabbar courses-view journey-listing reportee-listing"
                        userContext={this.props.userContext}/>
                );
                break;
        }
        return toRender;
    },

    goBack: function () {
        this.setState({
            viewState: 1
        });
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({tabView: tabIndex});
    }

});
