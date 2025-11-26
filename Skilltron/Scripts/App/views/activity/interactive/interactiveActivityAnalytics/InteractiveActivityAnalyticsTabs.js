Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.interactive");

SkilltronUI.view.interactive.InteractiveActivityAnalyticsTabs = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.ProgressExportMixin ],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        activityId: React.PropTypes.number.isRequired,
        moduleType: React.PropTypes.number,
        pageSize: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            pageSize: 10
        };
    },

    getInitialState: function () {
        return {
            analyticsData: {
                scormDetailsByQuestion: [],
                scormQuestionsDrillDown: []
            },
            analyticsUserData: [],
            analyticsByQuestionForUserData: [],
            viewState: 1,
            loadingMessage: S.getLocaleText("interactiveActivityView.analyticsView.retrievingAnalytics"),
            rowData: [],
            columnData: [],
            isDownloading: false,
            isDataLoading: false,
            loadedTabs: [],
            sortColumn: "",
            sortOrder: "",
            filterId: "",
            filterValue: "",
            totalUserCount: 0,
            userSelectedValues: [],
            searchData: {},
            gridUpdateKey: new Date().valueOf(),
            batchNames: React.PropTypes.array,
            toShowAdditionalOptions: false,
            selectedUsersList: [],
            toShowActivityCompletionConfirmation: false
        }
    },

    componentDidMount: function () {
        var me = this;
        me.getScormReportByUserForActivity();
    },

    getScormReportByUserForActivity: function () {
        var me = this;
        const {organizationalMetaDataFields=[]} = this.props.user;
        me.setState({
            isDataLoading: true
        }, function () {
            var getRowData = new Heuristix.AjaxCaller({
                serviceUrl: this.getScormReportByUserForActivityUrl(),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    if (response.data) {

                        var columnHeaders = new Skilltron.activity.model.InteractiveAnalyticsModel({
                            analyticsInfo: response.data,
                            viewState: 1
                        });
                        var userDefinedColumns = [];

                        if ((organizationalMetaDataFields && organizationalMetaDataFields.length > 0) && response.data.length > 0) {
                            userDefinedColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(response.data[0], organizationalMetaDataFields, false, "name-column")
                        }
                

                        var isContentLanguageEnabled = me.props.user.isMultiContentLanguageEnabled();
                        if (isContentLanguageEnabled) {
                            columnHeaders.columnData.splice(4, 0, {
                                key: "language",
                                name: S.getLocaleText("common.language"),
                                cls: "name-column half-string-column",
                                sortable: false,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.STRING
                            });
                        }
                        columnHeaders.columnData = columnHeaders.columnData.concat(userDefinedColumns);

                        if (response.data.length === 0) {
                            me.setState({
                                rowData: [],
                                columnData: columnHeaders.columnData,
                                isDataLoading: false,
                                gridUpdateKey: new Date().valueOf(),
                                totalUserCount: 0,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                            });
                            return;
                        }
                        var isContentLanguageEnabled = me.props.user.isMultiContentLanguageEnabled();
                        var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
                        response.data.forEach(function (analytics, index) {
                            var languageOption = contentLanguageOptions.find(function (lang) {
                                return lang.lang === analytics.language;
                            });
                            if (isContentLanguageEnabled) {
                                analytics["language"] = (languageOption) ? languageOption.display : "-";
                            }
                            analytics.id = index;
                        });
                        response.data.forEach(function (learnerData) {
                            if (me.state.viewState === 1) {
                                learnerData["isCompleted"] = learnerData.isCompleted ? S.getLocaleText("skillDetailedView.creation.completedLabel") : S.getLocaleText("skillDetailedView.creation.notCompletedLabel");
                                learnerData["startDate"] = learnerData.startDate ? moment(learnerData.startDate).format("DD/MM/YYYY") : "-";
                                learnerData["endDate"] = learnerData.endDate ? moment(learnerData.endDate).format("DD/MM/YYYY") : "-";
                                learnerData["score"] = learnerData.score;
                            }

                        });
                        
                        me.setState({
                            columnData: columnHeaders.columnData,
                            rowData: columnHeaders.parsedAnalyticsResponse.analyticsInfo,
                            isDataLoading: false,
                            gridUpdateKey: new Date().valueOf(),
                            totalUserCount: response.pageInfo.totalUserCount,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }
                }
            }, this);
            getRowData.submitRequest();
        });
    },

    getScormReportByUserForActivityUrl: function () {
        var url = Skilltron.app.AppHelper.getServerUrl("api/activity/getScormReportByUserForActivity");
        return "{0}?{1}".format(url, this.getScormReportByUserForActivityQueryString());
    },

    getScormReportByUserForActivityQueryString: function () {
        var params = {
            activityId: this.props.activityId,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * this.props.pageSize,
            limit: this.props.pageSize,
            sortBy: this.state.sortColumn || "",
            searchText: this.state.searchData.searchString,
            order: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
            userFilter: "",
            getTotalUserCount: true
        };
        var queryString = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params,this.state.userSelectedValues);
        return queryString;
    },

    showData: function () {
        return (<div className={"full-height interactive-analytics-table-ctr module-analytics-container"}>
            {this.getTabbarConfig()}
            {this.getTabContent()}
        </div>);
    },

    onSearch: function(searchData)
    {
        if (this.state.isDataLoading) {
            return;
        }
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(searchData);
        var me = this;
        this.setState({
            userSelectedValues: userSelectedValues,
            searchData: searchData,
            currentPaginationIndex: 1,
            totalCount: 0
        }, function () {
            if (this.state.viewState === 1) {
                me.getScormReportByUserForActivity();
            } else {
                me.getScormDetailsByQuestions();
            }
        });
    },

    expandOptions: function () {
        this.setState({
            toShowAdditionalOptions: !this.state.toShowAdditionalOptions
        })
    },

    collapseOptions: function () {
        this.setState({
            toShowAdditionalOptions: false
        })
    },

    onUserSelect: function (selectedRecords, affectedRecords, isChecked) {

        var { selectedUsersList } = this.state;

        [].concat(affectedRecords).forEach(function (row) {
            var index = selectedUsersList.indexOf(row.data);
            if (!isChecked) {
                if (index !== -1) {
                    selectedUsersList.splice(index, 1);
                }
            } else {
                if (index === -1) {
                    selectedUsersList.push(row.data);
                }
            }
        })
        this.setState({
            selectedUsersList: selectedUsersList
        })
        
    },

    markActivityCompleteForUsers: function () {
        this.hideActiviyCompletionConfirmation();
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "loading"});
        var markActivityCompleteForUsers = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/markActivityCompletionForUsers/{0}".format(this.props.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(this.getSelectedUserIds())),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    gridUpdateKey: new Date().valueOf(),
                    selectedUsersList: []
                }, me.getScormReportByUserForActivity())
            }
        });
        markActivityCompleteForUsers.submitRequest();

    },

    getSelectedUserIds: function(){
        return this.state.selectedUsersList.map(user => user.userId);
    },

    getAllUserIdsForSelection: function (cb) {
        var me = this;
        cb = cb || Utils.emptyFn;
        this.setState({
            isDataLoading: true
        }, function(){
            var params = {
                activityId: this.props.activityId,
                searchText: this.state.searchData.searchString,
                getTotalUserCount: false
            };
            var queryString = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params,this.state.userSelectedValues);
    
            var getAllUsers = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getScormReportByUserForActivity?{0}".format(queryString)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function(responseData){
                    var response = JSON.parse(responseData);
                    var selectedUsersList = response?.data;
                    me.setState({
                        isDataLoading: false,
                        selectedUsersList: selectedUsersList
                    })
                }
            })
            getAllUsers.submitRequest();
        })
    },

    renderActivityCompletionConfirmation: function () {
        if(this.state.toShowActivityCompletionConfirmation){
            var message = <div className="message-list">
                        <div className="message-item">{S.getLocaleText("moduleDetailedView.moduleAnalytics.activityCompletion.analyticsMsg")}</div>
                        <div className="message-item">{S.getLocaleText("moduleDetailedView.moduleAnalytics.activityCompletion.incompleteusersMsg")}</div>
                        <div className="message-confirmation">{S.getLocaleText("moduleDetailedView.moduleAnalytics.activityCompletion.confirmationMsg")}</div>
                    </div>
            var messageContent = <div className="journey-list-msg">
                                    <div className="popup-header">
                                        {S.getLocaleText("common.confirmButton")}
                                    </div>
                                    <div className="popup-content">
                                        {message}
                                    </div>
                                </div>

            return <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                                                             yesButtonText={"common.continue"}
                                                             noButtonText={"common.cancelButton"}
                                                             onSubmit={this.markActivityCompleteForUsers}
                                                             onCancel={this.hideActiviyCompletionConfirmation}
                                                             messageText={messageContent}
                                                             />
        </SkilltronUI.util.LocalizedOverlay>
        }
        return ""
    },

    showActiviyCompletionConfirmation: function () {
        this.setState({
            toShowActivityCompletionConfirmation: true,
            toShowAdditionalOptions: false
        })
    },

    hideActiviyCompletionConfirmation: function () {
        this.setState({
            toShowActivityCompletionConfirmation: false
        })
    },

    onClearAllSelection: function () {
        this.setState({
            selectedUsersList: []
        })
    },

    getTabContent: function () {
        var content;
        var additionalOptions = "";
        var additionalUserFilters = [{
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("moduleDetailedView.moduleAnalytics.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions()
        }];
        if(this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM && this.state.viewState === 1)
        {
            var batchOptions = this.props.batchNames.map(function(batch)
            {
                return {
                    label: batch.batchName,
                    value: batch.batchId
                }
            })
            var completionStatus = {
                COMPLETED: "1",
                NOT_COMPLETED: "0"
            }
            var completionStatusOption = [
                {
                    label: S.getLocaleText("skillDetailedView.creation.completedLabel"),
                    value: completionStatus.COMPLETED
                },
                {
                    label: S.getLocaleText("skillDetailedView.creation.notCompletedLabel"),
                    value: completionStatus.NOT_COMPLETED
                }
            ]
            additionalUserFilters = additionalUserFilters.concat(
                [{
                type: "list",
                key: "batchId",
                label: S.getLocaleText("skillDetailedView.creation.batches"),
                multiSelect: true,
                options: batchOptions
            },
            {
                type: "list",
                key: "completionStatus",
                label: S.getLocaleText("skillDetailedView.journey.completion"),
                options: completionStatusOption
            }
            ]);

            var isDisabled = this.state.selectedUsersList.filter(user => user.isCompleted === S.getLocaleText("skillDetailedView.creation.notCompletedLabel")).length === 0;

            var expandedOptions=(<div className="options-container">
                                    <div key="1" className={"option-item list-group-item {0}".format(isDisabled ? "read-only" : "")} onClick={isDisabled ? Utils.emptyFn : this.showActiviyCompletionConfirmation}>
                                        {S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel")}
                                    </div>
                                    <div key="3" className={"option-item list-group-item {0}".format(this.state.isDownloading || this.state.loadingState === 0 ? "read-only" : "")} 
                                        onClick={this.exportByUsersActivity}>
                                        {this.state.isDownloading ? S.getLocaleText("common.exporting") : S.getLocaleText("common.exportToExcel")}
                                    </div>
                                </div>);

            additionalOptions = <div className={"button-container"}>
                                <div className="options-button-container"
                                    onBlur={this.collapseOptions}
                                    tabIndex={0}>
                                    <div className="dots-icon" onClick={this.expandOptions}>
                                        <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                                    </div>
                                    {this.state.toShowAdditionalOptions && <div className="setting-overlay" onClick={this.collapseOptions}></div>}
                                    {this.state.toShowAdditionalOptions && expandedOptions}
                                </div>
                            </div>
            
        }
        var moduleTypeCls = this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM ? " classroom":"self-paced";
        var searchFilter = <div className={"user-search-control-wrapper {0} {1}".format(this.state.viewState === 1 ? "with-additional-option" : "",moduleTypeCls)} 
                    ref={"userSearchFilter"}>
        <SkilltronUI.util.UserSearchFilter key="analytics-user-search-filter"
            additionalUserFilters={additionalUserFilters}
            isSearchInProgress={this.state.isDataLoading}
            isSearchFilterAsButton={true}
            hideSearchTextBox={this.state.viewState === 2}
            searchFilterLabel={S.getLocaleText("common.filterButton")}
            onSearch={this.onSearch}
            user={this.props.user} />
        {this.state.rowData.length > 0 && additionalOptions}
        </div>;
        switch (this.state.viewState) {
            case 1:
                content = (<div className={"user-wise-analytics"}>
                    {searchFilter}
                    <div className={"user-completion-listing"}>
                    <SkilltronUI.util.SearchWidgetV2 key={this.state.gridUpdateKey}
                                                             nonSelectable={this.props.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM}
                                                             currentPaginationIndex={this.state.currentPaginationIndex}
                                                             rowsData={this.state.rowData}
                                                             totalCount={this.state.totalUserCount}
                                                             columns={this.state.columnData}
                                                             identifierColumn={"id"}
                                                             ctrCls={"av-report-search-widget col-lg-12 col-xs-12 search-widget-pagination"}
                                                             editable={false}
                                                             hideBottomButtons={true}
                                                             sortOrder={this.state.sortOrder}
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
                                                             pageSize={this.props.pageSize}
                                                             onRowChecked={this.onUserSelect}
                                                             defaultSelectedList={this.getSelectedUserIds()}
                                                             onFetchAllRecordsForSelection={this.getAllUserIdsForSelection}
                                                             displayTime={Skilltron.app.AppHelper.includeTimeInDateField(this.props.user.applicationSettings)}                                                   
                                                             onClearAllSelection={this.onClearAllSelection}>
                           {this.state.rowData.length > 0 && <div className={"child-buttons"}>
                            {this.props.moduleType !== Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM && 
                                <AppButton buttonIconCls="icon-download"
                                    buttonCls="hidden-xs"
                                    buttonLabel={(this.state.isDownloading ? "common.exporting" : "common.exportToExcel")}
                                    disabled={this.state.isDownloading || (this.state.loadingState === 0)}
                                    clickHandler={this.exportByUsersActivity} />
                            }
                            </div>
                           }

                        </SkilltronUI.util.SearchWidgetV2>
                    </div>
                    {this.renderActivityCompletionConfirmation()}
                </div>);
                break;
            case 2:
                content = (<div className={"user-wise-analytics question-wise-analytics"}>
                    {searchFilter}
                    <div className={"user-completion-listing"}>
                        <SkilltronUI.util.SearchWidgetV2
                            nonSelectable={true}
                            key={this.state.gridUpdateKey}
                            rowsData={this.state.rowData}
                            columns={this.state.columnData}
                            identifierColumn={"questionId"}
                            sortColumn={"question"}
                            isProcessing={this.state.isDataLoading}
                            pageLoadingState={this.state.loadingState}
                            editable={false}
                            searchable={false}
                            ctrCls={"av-report-search-widget col-lg-12 col-xs-12"}
                            deletable={false}
                            hideBottomButtons={true}
                            needHorizontalScroll={false}>

                            {this.state.rowData.length > 0 && <AppButton buttonIconCls="icon-download"
                                buttonCls="hidden-xs"
                                buttonLabel={(this.state.isDownloading ? "common.exporting" : "common.exportToExcel")}
                                disabled={this.state.isDownloading || (this.state.loadingState === 0)}
                                clickHandler={this.exportToExcel} />}

                        </SkilltronUI.util.SearchWidgetV2>
                    </div>
                </div>);
                break;
            case 3:
                content = (<div className={"content-holder"}>
                    <SkilltronUI.view.interactive.InteractiveActivityQuestionDrilldownTable
                        rowData={this.state.rowData}
                        columnData={this.state.columnData} />
                    <div className={"text-center"}>
                        <AppButton buttonIconCls="icon-download"
                            buttonCls="hidden-xs"
                            buttonLabel={(this.state.isDownloading ? "common.exporting" : "common.exportToExcel")}
                            disabled={this.state.isDownloading || (this.state.loadingState === 0)}
                            clickHandler={this.exportQuestionDrilldownData} />
                    </div>
                </div>);
                break;
            default:
                sortColumn = "";
                identifierColumn = "";
                needHorizontalScroll = false;
                searchable = true;
                break;
        }
        return content;
    },

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            me.getScormReportByUserForActivity();
        });
    },

    handleSortChange: function (column, sortOrder) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        var sortColumn = "[{0}]".format(column.fieldData ? column.fieldData.fieldId : column.key)
        this.setState({
            sortColumn: sortColumn,
            sortOrder: sortOrder,
        }, function () {
            me.getScormReportByUserForActivity();
        });
    },

    handleFilterChange: function (filteredValue, column) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            filterId: "{0}".format(column.fieldData.fieldId),
            filterValue: "{0}".format(filteredValue.label),
        }, function () {
            me.getScormReportByUserForActivity();
        });
    },

    showEmptyData: function () {
        return (<div className={"full-height interactive-analytics-table-ctr"}>
            <div className={""}>
                {this.getTabbarConfig()}
                {this.getCenteredMessageDisplay("", S.getLocaleText("interactiveActivityView.analyticsView.noAnalyticsMsg"), false)}            </div>
        </div>);
    },

    showFetchingMessage: function () {
        return (<div className={"full-height interactive-analytics-table-ctr"}>
            <div className={""}>
                {this.getTabbarConfig()}
                {this.getCenteredMessageDisplay("", this.state.loadingMessage, true)}
            </div>
        </div>);
    },

    getTabbarConfig: function () {
        var tabs = [
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("interactiveActivityView.analyticsView.tabs.byUsers"),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("interactiveActivityView.analyticsView.tabs.byQuestions"),
                active: (this.state.viewState === 2),
                data: 2
            }/*,
            {
                ctrCls: "",
                iconCls: "",
                name: "By questions- drill down",
                active: (this.state.viewState === 3),
                data: 3
            }*/
        ];
        return (<TabbedComponent tabs={tabs}
                                 onTabSelection={this.state.loadingState === 0 ? Utils.emptyFn : this.onTabSelection}
                                 ctrCls="landing-page-tab-switcher new-tabs-container"/>);
    },

    onTabSelection: function (tabIndex) {
        this.setState({
            loadingState:
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            userSelectedValues: []
        });

        this.setState({viewState: tabIndex});
        if (tabIndex === 1) {
            this.getScormReportByUserForActivity();
        } else if (tabIndex === 2) {
            this.getScormDetailsByQuestions();
        } else {
            this.getScormDetailsByQuestionForUser();
        }
    },

    getScormDetailsByQuestions: function () {
        var me = this;
        me.setState({
                isDataLoading: true
        }, function () {
            var params = {
                activityId: this.props.activityId
            };
            var queryString = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, this.state.userSelectedValues);
            var getRowData = new Heuristix.AjaxCaller({
                serviceUrl: "{0}?{1}".format(Skilltron.app.AppHelper.getServerUrl(
                    "api/activity/getScormReportByQuestions"
                ), queryString),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    if (response) {
                        response.forEach(function (questionData, index) {
                            questionData["questionId"] = index
                        });
                        var columnHeaders = new Skilltron.activity.model.InteractiveAnalyticsModel({
                            analyticsInfo: response,
                            viewState: 2
                        });
                        me.setState({
                            analyticsUserData: response,
                            gridUpdateKey: new Date().valueOf(),
                            isDataLoading: false,
                            columnData: columnHeaders.columnData,
                            rowData: columnHeaders.parsedAnalyticsResponse.analyticsInfo,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }else
                    {
                        me.setState({
                            isDataLoading: false
                        });
                    }
                }
            }, this);
            getRowData.submitRequest();
        });
    },

    getScormDetailsByQuestionForUser: function () {
        var me = this;
        me.setState({
            viewState: 3
        });
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/activity/getScormReportByQuestionsByUser?activityId={0}".format(this.props.activityId)
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data), usersArray = [];
                if (response) {
                    if (response.length === 0) {
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        })
                    } else {
                        response.forEach(function (questionData) {
                            questionData.userDetail.forEach(function (userData) {
                                userData["userFullName"] = "{0} {1}".format(userData.firstName, userData.lastName);
                                var userInArray = usersArray.filter(function (userId) {
                                    return userId === Number(userData.userId);
                                });
                                if (userInArray.length === 0) {
                                    usersArray.push(Number(userData.userId));
                                }
                            });
                        });
                        me.setState({
                            analyticsByQuestionForUserData: response
                        });
                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    })
                }
            }
        }, this);


        getRowData.submitRequest();
    },

    exportQuestionDrilldownData: function () {
        var me = this,
            rowdata = [];
        this.state.rowData.forEach(function (rowInfo) {
            rowInfo.userDetail.forEach(function (userInfo) {
                var mainRow = Object.assign({}, rowInfo);
                var mergedRow = Object.assign(mainRow, userInfo);
                delete mergedRow.userDefinedFields;
                delete mergedRow.userDetail;
                rowdata.push(mergedRow);
            });
        });
        me.exportToExcel(rowdata);
    },

    exportByUsersActivity: function () {
        this.collapseOptions();
        var request = Utils.extend({});
        request.searchText = this.state.searchData.searchString;
        request.workSheetName = "Interactive-Activity-Analytics";
        request.summary ={};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("Interactive-Activity-Analytics-By-Learners", moment().format('YYYY-MM-DD'));
        request.activityId = this.props.activityId;
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        this.getExcelExport("exportLearnerInterativeAnalytics", request);
    },

    exportToExcel: function (rowsData) {
        var excelColumns = this.state.columnData.map(function (columnInfo) {
                return {
                    fieldName: columnInfo.key,
                    fieldDisplayName: columnInfo.name
                };
            }),
            excelRows = this.state.viewState === 3 ? rowsData : this.state.rowData.map(function (rowInfo) {
                delete rowInfo.userDefinedFields;
                return rowInfo;
            }),
            me = this;

        this.setState({isDownloading: true});

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify({
                excelFields: excelColumns,
                data: excelRows,
                workSheetName: "Interactive-Activity-Analytics"
            })),
            callback: function (data) {
                var fileData = [data];
                var fileName = "Interactive-Activity-Analytics-{0}-{1}.xlsx".format((me.state.viewState === 2 ? "By-Questions" : "By-Questions-drill-down"), moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});

    }

});
