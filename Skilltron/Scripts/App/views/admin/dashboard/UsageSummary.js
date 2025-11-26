Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UsageSummary = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        selectedReportPeriod: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            reportBy: -1,
            userDefinedFields: [],
            userSession: [],
            unIdentifiedBrowsers: []
        };
    },

    componentWillReceiveProps: function (nextProps) {
        var isFromTimeEqual = nextProps.selectedReportPeriod.fromTime === this.props.selectedReportPeriod.fromTime;
        var isEndTimeEqual = nextProps.selectedReportPeriod.endTime === this.props.selectedReportPeriod.endTime;
        if (!isFromTimeEqual || !isEndTimeEqual) {
            this.fetchUsageSummary(nextProps.selectedReportPeriod);
        }
    },


    componentDidMount: function () {
        this.fetchUsageSummary(this.props.selectedReportPeriod);
    },

    showFetchingMessage: function () {
        var message = this.state.userDefinedFields.length > 0 ?
            S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.fetchingMessageByCategory")
                .format(this.getFilterBy()) :
            S.getLocaleText("admin.dashboardView.usageAnalytics.fetchingMessage");
        var containerCls = "analytics-widget-container fetching-message " + this.props.ctrCls + " usage-summary-container";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showEmptyData: function () {
        // react expects a false value to be returned.
        return false;
    },

    showData: function () {
        //Add columns for the table
        var toRender = "";
        if (this.state.userSession.length !== 0) {
            /*
            * To sort
            * Add this to SearchWidget
            * sortColumn="fieldName"
            * sortOrder="desc"
            * */
            var columns = [
                {
                    key: "fieldName",
                    name: this.getFilterBy(),
                    cls: "col-sm-3 col-xs-12 break-long-text heading half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "webcount",
                    name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.webLoginsColumnHeading"),
                    cls: "col-sm-2 col-xs-3 text-center",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (
                            data.webcount === 0 ? '-' : data.webcount);
                    }
                },
                {
                    key: "appcount",
                    name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.appLoginsColumnHeading"),
                    cls: "col-sm-2 col-xs-3 text-center",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (
                            data.appcount === 0 ? '-' : data.appcount);
                    }
                },
                {
                    key: "bothcount",
                    name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.bothLoginsColumnHeading"),
                    cls: "col-sm-2 col-xs-3 text-center",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (
                            data.bothcount === 0 ? '-' : data.bothcount);
                    }
                },
                {
                    key: "totalcount",
                    name: S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.totalLoginsColumnHeading"),
                    cls: "col-sm-2 col-xs-3 text-center",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (
                            data.totalcount === 0 ? '-' : data.totalcount);
                    }
                }
            ];
            var canViewAnalyticsLevel2 = this.state.userSession.find(function (session) {
                return session.totalcount !== 0
            });
            toRender = (
                <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                               nonSelectable={true}
                                               rowsData={this.state.userSession}
                                               columns={columns}
                                               identifierColumn="identifier"
                                               ctrCls="col-lg-offset-1 col-lg-10 col-xs-offset-0 col-xs-12 "
                                               editable={false}
                                               deletable={false}
                                               searchable={false}
                                               hideBottomButtons={true}>
                    <div className="text-center">
                        <AppButton buttonCls={"secondary-button"} buttonLabel={"common.goBack"}
                                   clickHandler={this.backToCategorisedLogin} buttonIconCls="icon-back"/>
                        <AppButton buttonLabel={"common.showMore"}
                                   disabled={!canViewAnalyticsLevel2}
                                   clickHandler={this.showUsageAnalyticsLevel2} buttonIconCls="icon-more"/>
                    </div>
                </SkilltronUI.util.SearchWidget>);
        } else {
            toRender = (
                <div className="no-items-message text-center">
                    {S.getLocaleText("common.noItemsDisplay")}
                </div>
            );
        }

        return (
            <div className={"analytics-widget-container " + this.props.ctrCls + " usage-summary-container"}>
                <div className="chart-title panel-title usage-summary-container">
                    {S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.tableTitle").format("")}
                    {this.renderUserDefinedDropdown()}
                    <div className={"delete-hint"}>
                        <span className={"important"}>*</span> {S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.deletedUsersHint")}
                    </div>
                </div>
                {toRender}
            </div>
        );
    },

    renderUserDefinedDropdown: function () {
        var itemRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item" data-value={dropdownItem.value}>
                    <div className="item-text"> {dropdownItem.label}</div>
                </div>);
        };

        var fieldItems = this.state.userDefinedFields.map(function (field) {
            return {value: field.fieldId, display: field.fieldName};
        });
        var selectedIndex = 0,
            index = fieldItems.findIndex(function (field) {
                return field.value === this.state.reportBy;
            }, this);
        if (index >= 0) {
            selectedIndex = index;
        }

        return (
            <SkilltronUI.util.Dropdown ctrCls="udf-filter-dropdown" items={fieldItems}
                                       key={new Date().valueOf()}
                                       onSelect={this.changeReportBy} defaultItemIndex={selectedIndex}
                                       valueRenderFunction={itemRenderer}/>);
    },

    getColumnsBasedCategorisedLogin: function (uncategorisedAnalytics) {
        var resultAnalyticsData = [];
        var undetectedCount = 0, partiallyDetected = 0;
        var categorisedUsageAnalytics = uncategorisedAnalytics.groupBy(function (item) {
            return item.fieldValue;
        });

        for (var index = 0; index < categorisedUsageAnalytics.length; index++) {
            var categoryName = JSON.parse(categorisedUsageAnalytics[index].key);
            var currentField = this.state.userDefinedFields.find(function (field) {
                return field.fieldId === this.state.reportBy;
            }, this);

            var customObject = {};
            customObject.identifier = index;
            if (currentField && currentField.isListType()) {
                var valueObject = currentField.getAllowedValueObject(categoryName);
                customObject.fieldName = valueObject ? valueObject.listItemValue : "";
            } else {
                customObject.fieldName = categoryName;
            }
            customObject.appcount = 0;
            customObject.webcount = 0;
            customObject.bothcount = 0;
            customObject.totalcount = 0;
            var filterByCategory = categorisedUsageAnalytics[index].values;
            var categorisedByUser = filterByCategory.groupBy(function (item) {
                return item.userId;
            });
            for (var userIdIndex = 0; userIdIndex < categorisedByUser.length; userIdIndex++) {
                var webCountBasedOnUser = 0, appCountBasedOnUser = 0, webAndAppCountBasedOnUser = 0;
                var userId = categorisedByUser[userIdIndex].key;
                var browserDetails = categorisedByUser[userIdIndex].values;
                for (var i = 0; i < browserDetails.length; i++) {
                    if (browserDetails[i].browserDetails && browserDetails[i].browserDetails.toLowerCase() === "disprzapp") {
                        if (webCountBasedOnUser > 0) {
                            webCountBasedOnUser = 0;
                            appCountBasedOnUser = 0;
                            webAndAppCountBasedOnUser = 1;
                            break;
                        }
                        appCountBasedOnUser = 1;
                        continue;
                    }
                    if (!browserDetails[i] || !browserDetails[i].browserDetails) {
                        continue; //Skipping records with null browser details which causes error with detect library
                    }

                    var myBrowser = Detect._detect(browserDetails[i].browserDetails);
                    if (myBrowser.a) {
                        if (myBrowser.mobile || myBrowser.tablet) {
                            if (browserDetails[i].browserDetails.includes("wv") || browserDetails[i].browserDetails.includes("iosWebview") || browserDetails[i].browserDetails.includes("LearntronWebView")) {
                                if (webCountBasedOnUser > 0) {
                                    webCountBasedOnUser = 0;
                                    appCountBasedOnUser = 0;
                                    webAndAppCountBasedOnUser = 1;
                                    break;
                                }
                                appCountBasedOnUser = 1;
                            } else {
                                if (appCountBasedOnUser > 0) {
                                    webAndAppCountBasedOnUser = 1;
                                    appCountBasedOnUser = 0;
                                    webCountBasedOnUser = 0;
                                    break;
                                }
                                webCountBasedOnUser = 1;
                            }
                        } else if (myBrowser.windows || myBrowser.mac || myBrowser.linux) {
                            if (appCountBasedOnUser > 0) {
                                webCountBasedOnUser = 0;
                                appCountBasedOnUser = 0;
                                webAndAppCountBasedOnUser = 1;
                                break;
                            }
                            webCountBasedOnUser = 1;
                        }
                    }
                    //c - This browser has degraded capabilities. Serve simpler version
                    else if (myBrowser.c) {
                        partiallyDetected++;
                        webCountBasedOnUser = 1;
                        appCountBasedOnUser = 0;
                        webAndAppCountBasedOnUser = 0;
                        // console.log("The length is of partially detected browsers is/are", partiallyDetected);
                    }//x - This browser has minimal capabilities and is probably not well detected.
                    else if (myBrowser.x) {
                        undetectedCount++;
                        webCountBasedOnUser = 1;
                        appCountBasedOnUser = 0;
                        webAndAppCountBasedOnUser = 0;
                        // console.log("The length is of undetected is", undetectedCount);
                    }
                }
                customObject.bothcount += webAndAppCountBasedOnUser;
                customObject.appcount += appCountBasedOnUser;
                customObject.webcount += webCountBasedOnUser;
                customObject.totalcount = customObject.webcount + customObject.appcount + customObject.bothcount;
            }
            resultAnalyticsData.push(customObject);
        }

        var categorisedTotalLogins = {};
        categorisedTotalLogins.identifier = resultAnalyticsData.length;
        categorisedTotalLogins.fieldName = S.getLocaleText("admin.dashboardView.usageAnalytics.usageSummary.totalLoginLastRowText");
        categorisedTotalLogins.appcount = 0;
        categorisedTotalLogins.webcount = 0;
        categorisedTotalLogins.bothcount = 0;
        categorisedTotalLogins.totalcount = 0;
        for (var totalIndex = 0; totalIndex < resultAnalyticsData.length; totalIndex++) {
            categorisedTotalLogins.appcount += resultAnalyticsData[totalIndex].appcount;
            categorisedTotalLogins.webcount += resultAnalyticsData[totalIndex].webcount;
            categorisedTotalLogins.bothcount += resultAnalyticsData[totalIndex].bothcount;
        }
        categorisedTotalLogins.totalcount = categorisedTotalLogins.webcount + categorisedTotalLogins.appcount + categorisedTotalLogins.bothcount;
        resultAnalyticsData.push(categorisedTotalLogins);

        return resultAnalyticsData;
    },

    changeReportBy: function (selectReportBy) {
        var reportBy = selectReportBy.value;
        if (this.state.reportBy !== reportBy) {
            this.setState({
                reportBy: reportBy
            }, function () {
                this.fetchUsageSummary(this.props.selectedReportPeriod);
            });
        }
    },

    fetchUsageSummary: function (selectedReportPeriod) {
        var me = this;
        var urlWithParams = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("admin/udf/{0}/usage/analytics?startTime={1}&endTime={2}".format(this.state.reportBy, selectedReportPeriod.startTime.toISOString(), selectedReportPeriod.endTime.toISOString()));
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        Logger.logInfo({
            dbPointer: me.props.user.dbPointer,
            logText: "Report loading",
            host: window.location.host,
            level: "INFO",
            logSender: "Admin Dashboard",
            userAgentString: navigator.userAgent,
            userName: me.props.user.userName,
            additionalData: {
                url: window.location.href,
                serviceUrl: urlWithParams,
                reportDetail: "Usage Summary",
                reportLevel: 2
            }
        })
        var startTime = new Date();
        var getUserCountData = new Heuristix.AjaxCaller({
            serviceUrl: urlWithParams,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (data) {
                var endTime = new Date();
                Logger.logInfo({
                    dbPointer: me.props.user.dbPointer,
                    logText: "Report loaded",
                    host: window.location.host,
                    level: "INFO",
                    logSender: "Admin Dashboard",
                    userAgentString: navigator.userAgent,
                    userName: me.props.user.userName,
                    timeTaken: Math.round(((endTime - startTime) / 1000) % 60 * 10) / 10,
                    additionalData: {
                        url: window.location.href,
                        serviceUrl: urlWithParams,
                        reportDetail: "Usage Summary",
                        reportLevel: 2
                    }
                })
                var analyticsData = JSON.parse(data);
                var userDefinedFields = analyticsData.userDefinedFields.map(function (field) {
                    return new Skilltron.model.UserDefinedField(field);
                });

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    // userMetaDataItems: me.getColumnsBasedDropdownItems(analyticsData.userDefinedFields),
                    userDefinedFields: userDefinedFields,
                    reportBy: (analyticsData.userDefinedFields.length > 0 && me.state.reportBy === -1) ?
                        analyticsData.userDefinedFields[0].fieldId : me.state.reportBy
                }, function () {
                    me.setState({
                        userSession: me.getColumnsBasedCategorisedLogin(analyticsData.userSession)
                    });
                });
            }
        });
        getUserCountData.submitRequest();
    },

    backToCategorisedLogin: function () {
        this.changeViewType(Skilltron.model.AppViewTypes.AdminDashboardViewTypes.DEFAULT);
    },

    showUsageAnalyticsLevel2: function () {
        this.changeViewType(Skilltron.model.AppViewTypes.AdminDashboardViewTypes.USAGE_SUMMARY_DETAILED);
    },

    changeViewType: function (viewMode) {
        Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}/".format(Skilltron.model.AppViewTypes.AdminViewTypes.DASHBOARD, viewMode));
    },

    getFilterBy: function () {
        var selectedField = this.state.userDefinedFields.find(function (field) {
            return this.state.reportBy === field.fieldId;
        }, this);
        return selectedField ? selectedField.fieldName : "";
    }

});
