Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentAnalyticsByUserView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.ProgressExportMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        assignmentData: React.PropTypes.object.isRequired,
        assignmentId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        activityTitle: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            activityTitle: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: 1,
            offset:0,
            rowCount:25,
            totalCount:0,
            key:new Date().valueOf(),
            currentPaginationIndex: 1,
            assignmentAnalytics: [],
            isDataLoading: false,
            isFilterChanged: false,
            userSelectedValues: [],
            userFilteredValues: {},
            showUserAnalytics: false,
            currentUsersView: this.getDefaultUsersView(),
            showExportOptions: false,
            userSearchFilter: {}
        };
    },

    componentDidMount: function () {
        this.fetchAssignmentAnalyticsDetails();
    },

    showEmptyData: function () {
        return <div className={"assignment-analytics-user-view"}>
            <div className={"assignment-analytics-user-header"}>
                {S.getLocaleText("assignmentView.analytics.overallLearners").format(this.state.totalCount)}
            </div>
            {this.getHeader()}
            <div className={"fetching-message"}>
                {S.getLocaleText("assignmentView.analytics.emptyMsg")}
            </div>
        </div>
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("assignmentView.analytics.fetchingUserAnalytics"),
            containerCls = " fetching-message {0}".format(this.props.ctrCls);

        return <div className={"assignment-analytics-user-view"}>
            <div className={"assignment-analytics-user-header"}>
                {S.getLocaleText("assignmentView.analytics.overallLearners").format(this.state.totalCount)}
            </div>
            {this.getHeader()}
            <div className={containerCls}>
                <div className="loading-spinner"></div>
                {message}
            </div>
        </div>
    },

    getDateFormat: function(data,key) {        
        if (data[key] === null) {
            return "-";
        } else {
            return moment(data[key]).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
        }
    },

    showData: function () {
        var me = this;
        var columns = [
            {
                key: "user Full Name",
                name: S.getLocaleText("assignmentView.analytics.userName"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                isClickable: function (data) {
                    return data["participant Status"] === 'Submitted and Graded'
                },
                onClick: function (data) {
                    me.viewAnalyticsForUser(data);
                },
            },
            {
                key: "user Name",
                name: S.getLocaleText("assignmentView.analytics.userId"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "user Email",
                name: S.getLocaleText("assignmentView.analytics.userEmail"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "total Score",
                name: S.getLocaleText("assignmentView.analytics.totalScore"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "user Score",
                name: S.getLocaleText("assignmentView.analytics.userScore"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER                
            },
            {
                key: "participant Status",
                name: S.getLocaleText("assignmentView.analytics.participantStatus"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "enrolled On",
                name: S.getLocaleText("assignmentView.analytics.enrolledOn"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: (data) => me.getDateFormat(data,"enrolled On")
            },
            {
                key: "started On",
                name: S.getLocaleText("assignmentView.analytics.startedOn"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: (data) => me.getDateFormat(data,"started On")    
            },
            {
                key: "completed On",
                name: S.getLocaleText("assignmentView.analytics.completedOn"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: (data) => me.getDateFormat(data,"completed On")
            }
        ]

        if(this.props.assignmentData.isGradingAllowed()){
            columns.push(
                {
                    key :"scorePercentage",
                    name:S.getLocaleText("assignmentView.analytics.ScorePercentage"),
                    cls:"row-padding number-expanded-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        var index = me.state.assignmentAnalytics.indexOf(data);
                        return ( data.scorePercentage ?
                            <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                ctrCls="assessment-progress"
                                trailAccent="accent1"
                                progressElementType="Line"
                                strokeWidth={14}
                                value={data.scorePercentage}
                                identifier={"assignment_analytics_progressbar_{0}".format(index)}
                            />
                            :
                            '-'
                        );
                    }
                },
                {
                    key:"result",
                    name: S.getLocaleText("assignmentView.analytics.result"),
                    cls: "break-long-text half-string-column ",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        var ctrCls = (data.result === 'PASS') ? "pass" : "fail";
                        return(
                            data?.result ?
                                <div className={"result " + ctrCls}>{data.result}</div>
                                :
                                '-'
                        );
                    }
                },
                {
                    key:"numberOfAttempts",
                    name: S.getLocaleText("assignmentView.analytics.numberofAttempts"),
                    cls: "row-padding number-expanded-column",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER
                }
            );
        }

        this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
            columns.push({
                key: metaField.fieldName.toLowerCase().split(' ').join('_'),
                name: metaField.fieldName,
                cls:"half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            });
        });


        return (
            <div className={"assignment-analytics-user-view"}>
                <div className={"assignment-analytics-user-header"}>
                    {S.getLocaleText("assignmentView.analytics.overallLearners").format(this.state.totalCount)}
                </div>
                {this.getHeader()}
                <SkilltronUI.util.SearchWidgetV2 key={this.state.key}
                                                 nonSelectable={true}
                                                 identifierColumn="index"
                                                 rowsData={this.state.assignmentAnalytics}
                                                 columns={columns}
                                                 ctrCls=" quiz-analytics-view-detail"
                                                 editable={false}
                                                 hideBottomButtons={false}
                                                 searchable={false}
                                                 isPagingNeeded={true}
                                                 serverSidePaging={true}
                                                 totalCount={this.state.totalCount}
                                                 pagingType={Skilltron.model.PagingType.NUMBERED}
                                                 currentPaginationIndex={this.state.currentPaginationIndex}
                                                 isProcessing = {this.state.pageLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                                                 pageSize={this.state.rowCount}
                                                 onPageIndexChange={this.handlePageIndexChange}
                                                 sortColumn={"firstName"}
                />
                {this.renderUserAnalytics()}
            </div>)
    },

    getHeader: function () {
        const { 
            isDownloading, 
            loadingState, 
            assignmentAnalytics, 
            currentUsersView, 
            isFilterChanged, 
            userFilteredValues, 
            isDataLoading,
            showExportOptions
        } = this.state

        const { user } = this.props;

        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"rubric-template-item"}>
                    <div className="item-text">{dropdownItem.name}</div>
                </div>);
        };

        var displayRenderer = function (dropdownItem) {
            return (
                <div className={"rubric-template-item"}>
                    <div className="item-text display-text">{dropdownItem.name}</div>
                </div>);
        };

        const isExportIconDisabled = (isDownloading 
                                        || loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                                            || assignmentAnalytics.length === 0)

        return  <div className={"analytics-view-option-container"}>
            <SelectControl name="form-field-name" className={""}
                           ref={"dropdownbox"} value={currentUsersView} optionRenderer={optionRenderer}
                           valueRenderer={displayRenderer} searchable={false}
                           clearable={false} options={this.getUserStatusOptions()}
                           onChange={this.selectUserStatus}/>
            <div className={"assignment-analytics-filter-ctr"}>
                <SkilltronUI.util.UserSearchFilter key={"assignment-analytics-filter"}
                                                   isSearchInProgress={isDataLoading}
                                                   onSearch={this.triggerFilter}
                                                   isFilterChanged={isFilterChanged}
                                                   userFilteredValues={userFilteredValues}
                                                   user={user} />
            </div>
            <div className={"analytics-btn"} onBlur={this.hideDownloadOptions}>
                <AppButton buttonIconCls="icon-download"
                           disabled={isExportIconDisabled}
                           clickHandler={this.showDownloadOptions}/>
                <div className={"download-options-ctr {0}".format(showExportOptions ? "open-view" : "")}>
                    <div className={"option-item"} onMouseDown={this.triggerDownload.bind(this,1)}>
                        {S.getLocaleText("assignmentView.analytics.exportAnalytics")}
                    </div>
                    <div className={"option-item"} onMouseDown={this.triggerDownload.bind(this,2)}>
                        {S.getLocaleText("assignmentView.analytics.exportDetailedAnalytics")}
                        <div className={"info-ctr"}>
                            <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                            <div className={"permission-ctr"}>
                                {S.getLocaleText("assignmentView.analytics.detailExportMsg")}
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    },


    fetchAssignmentAnalyticsDetails: function () {
        var me = this;
        var param = {
            rowCount: this.state.rowCount,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 25,
            assignmentId: this.props.assignmentId,
            timezoneOffsetInMins: new Date().getTimezoneOffset(),
            participantStatus: this.state.currentUsersView.id,
            searchText: this.state.searchText
        }
        param = this.getFilters(param);

        const searchFilterParam = {
            searchText: param.searchText ? encodeURIComponent(param.searchText) : "",
            userName: param.userId ? encodeURIComponent(param.userId) : "",
            firstName: param.firstName ? encodeURIComponent(param.firstName) : "",
            lastName: param.lastName ? encodeURIComponent(param.lastName) : "",
            email: param.email ? encodeURIComponent(param.email) : "",
            fieldId: param.fieldId || [],
            fieldValue: param.fieldValue?.length>0 ? param.fieldValue.map(value=>encodeURIComponent(value)) : []
        }
        this.setState({
            pageLoadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            assignmentAnalytics:[],
            key: new Date().valueOf()
        },function () {
            var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentAnalytics"),
                parameterString: JSON.stringify(param),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                callback: function (data) {
                    var resp = JSON.parse(data)
                    var assignmentAnalytics = [];
                    resp.assignmentAnalytics.forEach(function (item, index) {
                        item.index = index;
                        item['scorePercentage'] = (item['user Score'] === null || item['total Score'] === null) ? null : me.getScorePercentage(item['user Score'],item['total Score']);
                        item['result'] = (item['user Score'] === null || item['total Score'] === null) ? null : me.getUserResult(item['user Score'],item['total Score']);
                        item['numberOfAttempts'] = (item['user Score'] === null || item['total Score'] === null) ? '-' : item['reattemptCount']+1; //Added +1 for
                        assignmentAnalytics.push(item);
                    })
                    if (assignmentAnalytics.length > 0) {
                        me.setState({
                            assignmentAnalytics: assignmentAnalytics,
                            totalCount: resp.totalUserCount,
                            key: new Date().valueOf(),
                            pageLoadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            userSearchFilter: searchFilterParam
                        });
                    } else {
                        me.setState({
                            assignmentAnalytics:[],
                            totalCount:0,
                            key: new Date().valueOf(),
                            pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            userSearchFilter: searchFilterParam
                        });
                    }
                }
            });
            getQuizAnalyticsDetails.submitRequest();
        });
    },

    getScorePercentage :function(userScore,totalScore){
        return Math.round(Math.max(0,userScore) / totalScore * 100);
    },

    isUserPassed :function(userScore,totalScore){
        var userScorePercent = this.getScorePercentage(userScore,totalScore);
        var passPercent = this.props.assignmentData.getPassPercentage();
        return passPercent <= userScorePercent;
    },

    getUserResult :function(userScore,totalScore){
        var isUserPassed = this.isUserPassed(userScore,totalScore);
        return isUserPassed ? 'PASS' : 'FAIL';
    },

    getFilters: function (queryParam) {
        var fieldIds = [];
        var fieldValues = [];
        this.state.userSelectedValues.forEach(function (item) {
            queryParam["userName"] = item["userId"] ? item["userId"] : item["userName"];
            var keys = Object.keys(item);
            if(keys.length > 1) {
                fieldIds.push(item["fieldId"]);
                if(typeof item["fieldValue"] === 'object') {
                    fieldValues.push(item["fieldValue"].join(","))
                } else {
                    fieldValues.push(item["fieldValue"])
                }
            }else {
                var key = Object.keys(item)[0];
                queryParam[key] = item[key];
            }
        });
        queryParam.fieldId = fieldIds;
        queryParam.fieldValue = fieldValues;
        return queryParam;
    },

    handlePageIndexChange: function (index) {
        if (this.state.pageLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return;
        }
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            this.fetchAssignmentAnalyticsDetails();
        });
    },

    selectUserStatus: function (data) {
      this.setState({
          currentUsersView: data,
          currentPaginationIndex: 1
      }, function () {
          this.fetchAssignmentAnalyticsDetails();
      })
    },

    getDefaultUsersView: function () {
      var options = this.getUserStatusOptions();
      return options.find(function (item) {
          return item.id === 10
      })
    },

    getUserStatusOptions: function () {
      return [{
                  name: S.getLocaleText("assignmentView.gradeListing.allLearners"),
                  id: 10
            },
              {
                  name: S.getLocaleText("assignmentView.gradeListing.notStarted"),
                  id: Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED
              },
              {
                  name: S.getLocaleText("assignmentView.gradeListing.user.inProgress"),
                  id: Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS
              },
              {
                  name: S.getLocaleText("assignmentView.gradeListing.user.submitAndNotGraded"),
                  id: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED
              },
              {
                  name: S.getLocaleText("assignmentView.gradeListing.user.submitAndGraded"),
                  id: Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED
              }
      ]
    },

    viewAnalyticsForUser: function (data) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.analytics.retrievingUserAnalytics")});
        var me = this;
        var getAnalyticsForUser = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentUserAnalytics?assignmentId={0}&learnerUserId={1}".format(me.props.assignmentId,data.user_Id)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                var groupedUserAnalytics =  resp.groupBy(function(item) {
                                        return item.graded_by_id
                                    })
                groupedUserAnalytics.forEach(function(item){
                    item.groupedValues = item.values.groupBy(function(data) {
                        return data.question_id
                    })
                })
                me.setState({
                    showUserAnalytics: true,
                    currentUserId: data.user_Id,
                    currentUserAnalytics: groupedUserAnalytics
                })
            }
        });
        getAnalyticsForUser.submitRequest();
    },

    renderUserAnalytics: function () {
      if(this.state.showUserAnalytics) {
          return <SkilltronUI.util.LocalizedOverlay key={1} ctrCls={"full-app-overlay"}>
                    <SkilltronUI.view.assignment.AssignmentUserAnalyticsView  key={this.state.currentUserId}
                                                                              user={this.props.user}
                                                                              currentUserAnalytics={this.state.currentUserAnalytics}
                                                                              ctrCls={""}
                                                                              assignmentId={this.props.assignmentId}
                                                                              assignmentData={this.props.assignmentData}
                                                                              onClose={this.closeUserAnalytics}
                                                                                />
                 </SkilltronUI.util.LocalizedOverlay>
      }
      return "";
    },

    closeUserAnalytics: function () {
        this.setState({
            showUserAnalytics: null,
            currentUserId: 0,
            currentUserAnalytics: []
        })
    },

    triggerFilter: function (selections, udfSelectedValues) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            currentPaginationIndex: 1,
            searchText: selections.searchString,
            isFilterChanged: true
        }, function () {
            me.fetchAssignmentAnalyticsDetails()
        })
    },

    showDownloadOptions: function () {
        var showExportOptions = this.state.showExportOptions
        this.setState({
            showExportOptions: !showExportOptions
        })
    },

    hideDownloadOptions: function () {
        this.setState({
            showExportOptions: false
        })
    },

    triggerDownload: function (downloadType,e) {
        e.preventDefault();
        if(downloadType === 1) {
            this.triggerNormalExport();
        } else {
            this.triggerDetailedAnalyticsExport();
        }
        this.setState({
            showExportOptions: false
        })
    },

    triggerNormalExport: function () {
        var request = Utils.extend({});
        request.workSheetName = "Assignment-Analytics";
        request.summary ={};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-Assessment-Analytics-{1}.xlsx".format(this.props.activityTitle, moment().format('YYYY-MM-DD'));
        request.assignmentId = this.props.assignmentId;
        request.participantStatus = this.state.currentUsersView.id
        request.userSearchFilter = this.state.userSearchFilter || {};
        this.getExcelExport("exportAssignmentAnalytics", request);
    },

    triggerDetailedAnalyticsExport: function () {
        var request = Utils.extend({});
        request.workSheetName = "Assignment-Detailed-Analytics";
        request.summary ={};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-Assessment-Detailed-Analytics-{1}.xlsx".format(this.props.activityTitle, moment().format('YYYY-MM-DD'));
        request.assignmentId = this.props.assignmentId;
        request.participantStatus = this.state.currentUsersView.id
        request.userSearchFilter = this.state.userSearchFilter || {};
        this.getExcelExport("exportAssignmentAnalyticsByUser", request);
    }
})
