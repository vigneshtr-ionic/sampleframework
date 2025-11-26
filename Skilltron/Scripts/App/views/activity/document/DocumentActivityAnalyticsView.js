Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document");

SkilltronUI.view.document.DocumentActivityAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        documentActivity: React.PropTypes.object,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - By User 2 - By Page
            pageNumber: 1,
            resultPerPage: 25,
            totalUserCount: 0,
            isDataLoading: false,
            analyticsDetails: [],
            pageAnalytics: [],
            isDownloading: false,
            updateKey: new Date().valueOf()
        };
    },

    componentDidMount: function () {
        this.getDocumentAnalyticsByUser();
    },

    showEmptyData: function () {
        return (<div className={"full-height interactive-analytics-table-ctr"}>
            <div className={""}>
                {this.renderTabs()}
                {this.getCenteredMessageDisplay("", S.getLocaleText("interactiveActivityView.analyticsView.noAnalyticsMsg"), false)}            </div>
        </div>);
    },

    showFetchingMessage: function () {
        return (<div className={"full-height interactive-analytics-table-ctr"}>
            <div className={""}>
                {this.getCenteredMessageDisplay("", S.getLocaleText("documentActivityView.learnerAnalyticsView.fetchinganalytics"), false)}            </div>
        </div>);
    },

    showData: function () {
        var analyticsContent = this.state.viewState === 1 ? this.renderByUserAnalytics() : this.renderByPageAnalytics();
        return <div className={"full-height document-analytics-container"}>
            {this.renderTabs()}
            {analyticsContent}
        </div>
    },

    renderTabs: function () {
        var tabs = [
            {
                iconCls: "",
                ctrCls: "",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.tabs.byLearner"),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                iconCls: "",
                ctrCls: "",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.bypages"),
                active: (this.state.viewState === 2),
                data: 2
            }];
        return <TabbedComponent key={this.state.currentTab}
                                ctrCls="col-xs-12 classroom-sessions-tabs new-tabs-container left-tab-switch"
                                tabs={tabs} onTabSelection={this.changeTab}/>
    },

    changeTab: function (index, tabNumber) {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            viewState: tabNumber
        }, function () {
            if (tabNumber === 1) {
                this.getDocumentAnalyticsByUser();
            } else {
                this.getDocumentAnalyticsByPage();
            }
        });
    },

    renderByPageAnalytics: function () {
        var columns = [
            {
                key: "pageNumber",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.pageNumber"),
                cls: "break-long-text",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.pageNumber + 1;
                }
            },
            {
                key: "viewedUserCount",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.usersViewed"),
                cls: "break-long-text",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "avgViewTime",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.averagetimespent"),
                cls: "break-long-text",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var seconds = data.avgViewTime / 1000;
                    return Date.formatToHumanizedText(seconds);
                }
            },
            {
                key: "contentLanguage",
                name: S.getLocaleText("common.language"),
                cls: "break-long-text  half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
                    var languageOption = contentLanguageOptions.find(function (lang) {
                        return lang.lang === data.contentLanguage;
                    });
                    return languageOption.display;
                }
            }
        ];

        return <SkilltronUI.util.SearchWidget columns={columns}
                                              identifierColumn={"id"}
                                              deletable={false}
                                              hideBottomButtons={true}
                                              nonSelectable={true}
                                              editable={false}
                                              searchable={false}
                                              ctrCls={"av-report-search-widget full-height col-lg-12 col-xs-12 search-widget-pagination"}
                                              rowsData={this.state.pageAnalytics}>
            <div className={"child-buttons"}>
                <AppButton buttonIconCls="icon-download"
                           buttonCls="hidden-xs"
                           buttonLabel={(this.state.isDownloading ? "common.exporting" : "common.exportToExcel")}
                           disabled={this.state.isDownloading || (this.state.loadingState === 0)}
                           clickHandler={this.exportToExcel}/>
            </div>
        </SkilltronUI.util.SearchWidget>;
    },

    exportToExcel: function () {
        var excelColumns = [
            {
                fieldName: "contentLanguage",
                fieldDisplayName: S.getLocaleText("common.language")
            },
            {
                fieldName: "pageNumber",
                fieldDisplayName: S.getLocaleText("documentActivityView.learnerAnalyticsView.pageNumber")
            },
            {
                fieldName: "viewedUserCount",
                fieldDisplayName: S.getLocaleText("documentActivityView.learnerAnalyticsView.usersViewed")
            },
            {
                fieldName: "avgViewTime",
                fieldDisplayName: S.getLocaleText("documentActivityView.learnerAnalyticsView.averagetimespent")
    }],
        me = this;
        var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        var exportData = this.state.pageAnalytics.map(function (analytics) {
            var analyticsObject = Object.assign({}, analytics);
            var languageOption = contentLanguageOptions.find(function (lang) {
                return lang.lang === analyticsObject.contentLanguage;
            });
            var seconds = analyticsObject.avgViewTime / 1000;
            
            analyticsObject.contentLanguage = languageOption ? languageOption.display : "-";
            analyticsObject.avgViewTime = Date.formatToHumanizedText(seconds, true);
            analyticsObject.pageNumber = analyticsObject.pageNumber + 1;
            return analyticsObject;
        });

        this.setState({isDownloading: true});

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify({
                excelFields: excelColumns,
                data: exportData,
                workSheetName: "Document-Page-Analytics"
            })),
            callback: function (data) {
                var fileData = [data];
                var fileName = "Document-Page-Analytics-{0}.xlsx".format(moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    renderByUserAnalytics: function () {
        return <SkilltronUI.util.SearchWidgetV2
            nonSelectable={true}
            key={"learnerName" + this.state.updateKey}
            rowsData={this.state.analyticsDetails}
            columns={this.getAnalyticsColumns()}
            identifierColumn={"identifier"}
            sortColumn={"learnerName"}
            editable={false}
            searchable={false}
            ctrCls={"av-report-search-widget full-height col-lg-12 col-xs-12 search-widget-pagination"}
            deletable={false}
            hideBottomButtons={true}
            needHorizontalScroll={true}
            totalCount={this.state.totalUserCount}
            pageLoadingState={this.state.loadingState}
            isPagingNeeded={true}
            onPageIndexChange={this.handlePageIndexChange}
            pagingType={Skilltron.model.PagingType.NUMBERED}
            isProcessing={this.state.isDataLoading}
            serverSideSorting={false}
            serverSidePaging={true}
            currentPaginationIndex={this.state.pageNumber}
            pageSize={this.state.resultPerPage}>
            <div className={"child-buttons"}>
                <AppButton buttonIconCls="icon-download"
                           buttonCls="hidden-xs"
                           buttonLabel={(this.state.isDownloading ? "common.exporting" : "common.exportToExcel")}
                           disabled={this.state.isDownloading || (this.state.loadingState === 0)}
                           clickHandler={this.exportByUsersActivity}/>
            </div>
        </SkilltronUI.util.SearchWidgetV2>
    }
    ,

    exportByUsersActivity: function () {
        var request = Utils.extend({});
        request.workSheetName = "Document Analytics By User";
        request.summary = {};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("Document-Activity-Analytics-By-Learners", moment().format('YYYY-MM-DD'));
        request.activityId = this.props.documentActivity.activityId;
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        this.getExcelExport("exportDocumentAnalyticsByUser", request);

        /*   this.setState({
               isDownloading: true
           });
           var me = this;
           var getExcelReport = new Heuristix.AjaxCaller({
               serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/exportDocumentAnalyticsByUser?timezoneOffsetInMins={0}".format(new Date().getTimezoneOffset())),
               parameterString: JSON.stringify({
                   activityId: this.props.documentActivity.activityId
               }),
               callback: function (response) {
                   var fileData = [response];
                   var fileName = "{0}-{1}.xlsx".format("Document-Activity-Analytics-By-Learners", moment().format('YYYY-MM-DD'));
                   Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                   me.setState({isDownloading: false});
               }
           });
           getExcelReport.submitRequest({responseType: "arraybuffer"});*/
    },

    getAnalyticsColumns: function () {
        var columns = [
            {
                key: "userFullName",
                name: S.getLocaleText("common.userFullName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.firstName + " " + data.lastName);
                }
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return Skilltron.model.User.getUserStatus(data.userStatus);
                }
            },
            {
                key: "viewedOn",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.viewedOnColumnHeading"),
                cls: "break-long-text full-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return moment(data.viewedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
                }
            },
            {
                key: "completedOn",
                name: S.getLocaleText("assignmentView.analytics.completedOn"),
                cls: "break-long-text full-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return data.completedDate ? moment(data.completedDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : "-";
                }
            },
            {
                key: "language",
                name: S.getLocaleText("common.language"),
                cls: "name-column half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "viewedPageCount",
                name: S.getLocaleText("documentActivityView.learnerAnalyticsView.pagesViewed"),
                cls: "break-long-text ",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            }
        ];
        this.props.user.organizationalMetaDataFields.forEach(function (field) {
            columns.push({
                key: field.fieldName.toLowerCase().split(' ').join('_'),
                name: field.fieldName,
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            });
        });
        return columns;
    }
    ,

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            pageNumber: index || 1
        }, function () {
            me.getDocumentAnalyticsByUser();
        });
    }
    ,

    getDocumentAnalyticsByUser: function () {
        var me = this;
        me.setState({
            isDataLoading: true
        }, function () {
            var getDocumentActivityDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getDocumentAnalyticsByUser"),
                parameterString: JSON.stringify({
                    activityId: this.props.documentActivity.activityId,
                    pagingInfo: {
                        pageNumber: this.state.pageNumber,
                        pageSize: this.state.resultPerPage
                    },
                }),
                callback: function (data) {
                    var analyticsDetails = JSON.parse(data);
                    var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
                    var documentAnalyticsDetails = analyticsDetails.documentAnalytics.map(function (analytics, index) {
                        var languageOption = contentLanguageOptions.find(function (lang) {
                            var metaObject = JSON.parse(analytics.mappingMetaData);
                            return lang.lang === metaObject.contentLanguage;
                        });
                        analytics["identifier"] = index;
                        analytics["language"] = (languageOption) ? languageOption.display : "-";
                        return analytics;
                    });
                    me.setState({
                        loadingState: documentAnalyticsDetails.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        analyticsDetails: documentAnalyticsDetails,
                        totalUserCount: analyticsDetails.totalUserCount,
                        updateKey: new Date().valueOf(),
                        isDataLoading: false
                    });
                }
            });
            getDocumentActivityDetails.submitRequest();
        });
    }
    ,

    getDocumentAnalyticsByPage: function () {
        var me = this;
        me.setState({
            isDataLoading: true
        }, function () {
            var getDocumentActivityDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getDocumentAnalyticsByPage?activityId={0}".format(this.props.documentActivity.activityId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var analyticsDetails = JSON.parse(data);
                    analyticsDetails.forEach(function (analytics, index) {
                        analytics["id"] = index;
                    });
                    me.setState({
                        loadingState: analyticsDetails.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        pageAnalytics: analyticsDetails,
                        isDataLoading: false
                    });
                }
            });
            getDocumentActivityDetails.submitRequest();
        });
    }

});
