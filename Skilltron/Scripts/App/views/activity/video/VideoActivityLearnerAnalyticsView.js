import { formatToHumanizedText } from "../../../helpers/TimeDisplayHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.video")

SkilltronUI.view.video.VideoActivityLearnerAnalyticsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ProgressExportMixin],

    activityAnalyticsChart: null,

    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        onDone: React.PropTypes.func,
        videoActivity: React.PropTypes.object.isRequired,
        segmentDuration: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        onBackToVideo: React.PropTypes.func,
        pageSize: React.PropTypes.number,
        inProgressUsers: React.PropTypes.array,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            segmentDuration: 5,
            inProgressUsers: [],
            onDone: Utils.emptyFn,
            onBackToVideo: Utils.emptyFn,
            pageSize: 25
        };
    },

    getInitialState: function () {
        return {
            viewsCount: 0,
            viewersCount: 0,
            currentTabNumber: 3,
            displayNotViewData: false,
            isDownloading: false,
            videoViewCountCollection: [],
            allParticipant: [],
            userUdfFields: [],
            isDataLoading: false,
            totalUserCount: 0,
            analyticsUpdateKey: new Date().valueOf(),
            gridDataLoaded: false,
            learnerActivityData: []
        };
    },

    componentDidMount: function () {
        var me = this;
        var getVideoActivityDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/fetchVideoActivityInteractiveQuestionAnalytics?activityId={0}"
                .format(this.props.videoActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var analyticsDetails = JSON.parse(data);
                var videoViewAnalyticsChartPoints = new Skilltron.activity.model.VideoActivityLearnerAnalyticsModel({
                    viewerExperienceDetails: analyticsDetails.viewerExperienceDetails,
                    activityVolume: analyticsDetails.activityVolume,
                    segmentDuration: me.props.segmentDuration
                });
                var tablist = [];
                var byStudentTabName = S.getLocaleText("videoActivityView.learnerAnalytics.tabs.byLearner");
                if (analyticsDetails.interactiveQuestions.length > 0) {
                    tablist = [
                        {
                            name: S.getLocaleText("videoActivityView.learnerAnalytics.tabs.retentionGraphTabName"),
                            active: true,
                            ctrCls: "",
                            data: 3
                        },
                        {
                            name: byStudentTabName,
                            active: false,
                            ctrCls: "",
                            iconCls: "icon-learner",
                            data: 1
                        },
                        {
                            name: S.getLocaleText("videoActivityView.learnerAnalytics.tabs.byQuestionsTabName"),
                            active: false,
                            ctrCls: "",
                            data: 2
                        },

                    ];
                } else {
                    tablist = [
                        {
                            name: S.getLocaleText("videoActivityView.learnerAnalytics.tabs.retentionGraphTabName"),
                            active: true,
                            ctrCls: "",
                            data: 3
                        },
                        {
                            name: byStudentTabName,
                            active: false,
                            ctrCls: "",
                            iconCls: "icon-learner",
                            data: 1
                        },
                    ];
                }

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    tablist: tablist,
                    viewsCount: analyticsDetails.viewCount,
                    viewersCount: analyticsDetails.uniqueViewerCount,
                    activityVolume: analyticsDetails.activityVolume,
                    videoViewAnalyticsChartPoints: videoViewAnalyticsChartPoints.getVideoAnaluticData(),
                    interactiveQuestionCollection: analyticsDetails.interactiveQuestions,
                    questionActivityData: analyticsDetails.interactiveQuestions.map(function (data) {
                        var question = JSON.parse(data.questionObject);
                        question = JSON.parse(question.questionObject);
                        var analyticsByQuestion = new Skilltron.model.analytics.InteractiveVideoAnalytics(analyticsDetails.learnersMetaDataGroupByQuestion).getDataByRow(data.questionId);
                        var firstAttempt = 0;
                        analyticsByQuestion.forEach(function (q) {
                            if (JSON.parse(q.userMetaData).length == 1) {
                                firstAttempt++;
                            }
                        });
                        data["questionId"] = data.questionId;
                        data["questionColumnHeading"] = question.question.itemText;
                        data["noOfAttemptsColumnHeading"] = analyticsByQuestion.length;
                        data["firstAttemptAnswer"] = firstAttempt;
                        data["repeatedAttemptAnswer"] = analyticsByQuestion.length - firstAttempt;
                        return data;
                    }),
                    learnersMetaDataGroupByQuestion: new Skilltron.model.analytics.InteractiveVideoAnalytics(analyticsDetails.learnersMetaDataGroupByQuestion),
                    videoViewCountCollection: analyticsDetails.viewerExperienceDetails,
                    totalUserCount: analyticsDetails.userCount
                }, function () {
                    me.initializeChart();
                });
            }
        });
        getVideoActivityDetails.submitRequest();
    },

    getActivityLevelCompletionAnalytics: function () {
        var me = this;
        me.setState({
            isDataLoading: true
        });
        var getActivityAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: me.getVideoAnalyticsUrl(),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var analyticsDetails = JSON.parse(response);
                analyticsDetails = analyticsDetails.map(userAnalytics => {
                    return {
                        ...userAnalytics,
                        identifier: parseInt(userAnalytics.id+userAnalytics.activityId)
                    }
                })

                me.setState({
                    gridDataLoaded: true,
                    learnerActivityData: analyticsDetails,
                    isDataLoading: false,
                    analyticsUpdateKey: new Date().valueOf()
                }, function () {
                    me.assignUDFforusers();
                });
            }
        });
        getActivityAnalytics.submitRequest();
    },

    assignUDFforusers: function () {
        var userdetails = this.state.learnerActivityData;
        userdetails.forEach(function (user) {
            (user.userDefinedFields || []).forEach(
                function (udfData) {
                    user["udf_{0}".format(udfData.fieldId)] = udfData.fieldValue;
                }
            )
        }, this);
        this.setState({
            learnerActivityData: userdetails,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
    },

    getVideoAnalyticsUrl: function (overrides) {
        var url = Skilltron.app.AppHelper.getServerUrl("api/activity/getVideoActivityAnalytics/{0}"
            .format(this.props.videoActivity.activityId));
        return "{0}?{1}".format(url, this.getVideoAnalyticsQueryString(overrides));
    },

    getVideoAnalyticsQueryString: function (overrides) {
        overrides = overrides || {};
        var limit = this.props.pageSize,
            offset = ((this.state.currentPaginationIndex || 1) - 1) * limit,
            searchData = this.state.searchData,
            params = {
                limit: limit,
                offset: offset,
                sortby: this.state.sortColumn || "",
                order: this.state.sortOrder || Skilltron.model.SortOrder.ASC,
                timeZoneOffsetInMins: new Date().getTimezoneOffset()
            };
        var queryString = Object
            .keys(params)
            .reduce(function (r, k) {
                if (typeof params[k] !== "undefined") {
                    r.push("{0}={1}".format(k, params[k]))
                }
                return r;
            }, [])
            .join('&');
        return queryString;
    },

    getActivityCompletionAnalytics: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.activityLevelAnalyticsInProgress")});
        var me = this;
        var getActivityLevelAnalytics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivityCompletionAnalytics/{0}/{1}"
                .format(this.props.videoActivity.activityId, this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var analyticsInfo = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    allParticipant: analyticsInfo.allParticipant
                }, function () {
                    me.initializeChart();
                    me.getUserDefinedFieldsOfUsers();
                });
            }
        });
        getActivityLevelAnalytics.submitRequest();
    },

    getUserDefinedFieldsOfUsers: function () {
        var userIdCollection = [];
        var userIds = this.state.allParticipant.map(function (analytics) {
            return analytics.participantId;
        });

        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIds),
            callback: function (response) {
                me.setState({
                    userUdfFields: JSON.parse(response)
                });
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },


    componentWillUnmount: function () {
        if (this.activityAnalyticsChart != null) {
            this.activityAnalyticsChart.destroy();
        }
    },

    showEmptyData: function () {
        return (
            <div className="col-xs-12 v-span-viewport-below-top-bar document-activity-viewer"> empty data
                <div className="text-center buttons-ctr">
                    <AppButton buttonLabel="common.back" buttonIconCls="icon-back"
                               clickHandler={this.props.onBackToVideo}/>
                </div>
            </div>
        );
    },

    showFetchingMessage: function () {
        var msg = S.getLocaleText("videoActivityView.learnerAnalytics.fetchingInProgress");
        return this.getCenteredMessageDisplay(this.props.ctrCls || "col-xs-12 v-span-viewport-below-top-bar", msg, true);
    },

    renderExportButton: function () {
        var exportToExcelButton = "";
        if (this.state.totalUserCount > 0) {
            exportToExcelButton = (
                <AppButton buttonIconCls="icon-download"
                           buttonCls="hidden-xs"
                           buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                           disabled={this.state.isDownloading}
                           clickHandler={this.onExportClick}/>
            );
        }
        return <div className="text-center buttons-ctr analytics">
            {exportToExcelButton}
        </div>;
    },

    showData: function () {
        var tab = "";
        if (this.state.currentTabNumber === 3) {
            tab = this.renderAnalyticsByVideo();
        } else if (this.state.currentTabNumber === 2) {
            tab = this.renderAnalyticsByQuestion();
        } else if (this.state.currentTabNumber === 1) {
            tab = this.renderAnalyticsByStudent();
        }

        var ctrCls = "col-xs-12 " + (this.props.ctrCls || "v-span-viewport-below-top-bar");

        return (
            <div className={ctrCls + " document-activity-viewer include-embed-buttons"}>
                {/*remove css class col-md-offset-2 col-md-8 for increasing width*/}
                <div className="video-activity-analytics-element col-xs-12">
                    <TabbedComponent
                        ctrCls="col-xs-12 new-tabs-container center-tab-switch"
                        tabs={this.state.tablist}
                        onTabSelection={this.changeTab}
                    />
                    {tab}
                </div>
            </div>
        );
    },

    initializeChart: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.activityAnalyticschartContainer);
        var videoViewAnalyticsChartPoints = this.state.videoViewAnalyticsChartPoints;
        var themelist = new Skilltron.model.ThemeList();

        var me = this;
        this.activityAnalyticsChart = new Highcharts.Chart({
            chart: {
                type: 'line',
                renderTo: chartEl,
                backgroundColor: null,
                style: {
                    fontFamily: 'inherit',
                    fontSize: '16px'
                }
            },
            tooltip: {enabled: false},
            credits: {enabled: false},
            title: {
                text: S.getLocaleText("videoActivityView.learnerAnalytics.chartHeading"),
                style: {
                    fontWeight: "normal"
                }
            },
            xAxis: {
                allowDecimals: false,
                title: {
                    text: S.getLocaleText("videoActivityView.learnerAnalytics.chartXAxisLabel"),
                    style: {
                        fontSize: "17px"
                    }
                },
                labels: {
                    formatter: function () {
                        return me.secondsToTime(this.value * me.props.segmentDuration);
                    },
                    style: {
                        fontSize: '11px'
                    },
                    useHTML: true,
                },
                reversed: Skilltron.app.AppHelper.isRtl(),
                lineColor: "#ccd6eb",
                tickColor: "#ccd6eb"
            },
            yAxis: {
                min: 0,
                labels: {
                    style: {
                        fontSize: '11px'
                    }
                },
                title: {
                    text: S.getLocaleText("videoActivityView.learnerAnalytics.chartYAxisLabel"),
                    style: {
                        fontSize: "16px"
                    }
                },
                allowDecimals: false,
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                rtl: Skilltron.app.AppHelper.isRtl(),
                enabled: false,
                useHTML: true,
                itemHiddenStyle: {
                    "text-decoration": "none",
                    "color": "rgba(0,0,0,.3)"
                }
            },
            plotOptions: {
                line: {
                    lineWidth: 2,
                    states: {
                        hover: {
                            lineWidth: 3
                        }
                    },
                    marker: {
                        enabled: false
                    }
                },
                series: {
                    states: {
                        inactive: { opacity: 1 }
                    }
                }
            },
            series: [{
                name: S.getLocaleText("videoActivityView.learnerAnalytics.videoViewAnalyticsTitle"),
                data: videoViewAnalyticsChartPoints,
                color: themelist.getCurrentAccentColor() || "#555",
            }]
        });
    },

    // converts seconds to time format.
    // for ex if we pass 200 as input 03:20 will be the output.
    secondsToTime: function (seconds) {
        var duration = moment.duration(seconds, 's');
        var hours = duration.hours();
        var minutes = duration.minutes();
        var seconds = duration.seconds();
        var time = "";

        if (hours != 0) {
            time = hours + ":";
        }
        if (minutes != 0 || time !== "") {
            minutes = (minutes < 10 && time !== "") ? "0" + minutes : String(minutes);
            time += minutes + ":";
        }
        if (time === "") {
            time = seconds + "s";
        } else {
            time += (seconds < 10) ? "0" + seconds : String(seconds);
        }
        return time;
    },

    renderInteractiveQuestionMarkers: function () {
        // var
        var markers = [];
        // <AppButton buttonIconCls="icon-questions" buttonCls="" />
        this.state.interactiveQuestionCollection.forEach(function (questionItem) {
            var question = JSON.parse(questionItem.questionObject);
            var questionTime = question.timeToProjectQuestion / 1000;
            var leftValue = ("{0}%").format(questionTime * 100 / this.state.activityVolume);
            markers.push(
                <div key={questionItem.questionId} className="question-marker-wrapper" style={{left: leftValue}}>
                    <AppIcon iconCls="icon-question-timer-solid" ctrCls="icon-question-timer-solid"/>
                    <AppIcon iconCls="icon-diamond-marker"/>
                </div>);
        }, this);
        return markers;
    },

    changeTab: function (e, t) {
        var currentTabIndex = e - 1;
        this.state.tablist.forEach(function (tabItem) {
            tabItem.active = false;
        });
        this.state.tablist[currentTabIndex].active = true;
        // console.log(this.state.tabs,currentTabIndex);
        this.setState({currentTabNumber: t}, function () {
            if (t === 3) {
                this.initializeChart();
            }
            if (t === 1 && !this.state.gridDataLoaded) {
                this.getActivityLevelCompletionAnalytics();
            }
        });
    },

    renderAnalyticsByVideo: function () {
        return (
            <div className={"chart-timeline-container"}>
                <div className="chartContainer" ref="activityAnalyticschartContainer"/>
                {
                    (this.state.interactiveQuestionCollection.length > 0) &&
                    <div className="video-actvity-question-timeline-container">
                        <div className="timeline" ref="timeline">
                            {this.renderInteractiveQuestionMarkers()}
                        </div>
                    </div>
                }
                {this.renderExportButton()}
            </div>);
    },

    renderAnalyticsByStudent: function () {
        return (
            <SkilltronUI.util.SearchWidgetV2
                key={"Video_Learner_Analytics" + this.state.analyticsUpdateKey}
                nonSelectable={true}
                columns={this.getColumns()}
                identifierColumn={'identifier'}
                rowsData={this.state.learnerActivityData}
                ctrCls={"col-xs-12 search-widget-pagination"}
                editable={false}
                deletable={false}
                searchable={false}
                needHorizontalScroll={true}
                hideBottomButtons={true}
                isPagingNeeded={true}
                includeUseButttonInMyChildren={false}
                sortColumn={this.state.sortColumn}
                sortOrder={this.state.sortOrder}
                totalCount={this.state.learnerActivityData[0]?.totalCount}
                pageLoadingState={this.state.loadingState}
                onPageIndexChange={this.handlePageIndexChange}
                pagingType={Skilltron.model.PagingType.NUMBERED}
                isProcessing={this.state.isDataLoading}
                serverSideSorting={true}
                serverSidePaging={true}
                pageSize={this.props.pageSize}
                onSortChange={this.handleSortChange}
                currentPaginationIndex={this.state.currentPaginationIndex}>
                {this.renderExportButton()}
            </SkilltronUI.util.SearchWidgetV2>
        );
    },

    handlePageIndexChange: function (index) {
        if (this.state.isDataLoading) {
            return;
        }
        var me = this;
        this.setState({
            currentPaginationIndex: index || 1
        }, function () {
            me.getActivityLevelCompletionAnalytics();
        });
    },

    handleSortChange: function (column, sortOrder) {
        var me = this;
        this.setState({
            sortColumn: column.key,
            sortOrder: sortOrder,
        }, function () {
            me.getActivityLevelCompletionAnalytics();
        });
    },

    getColumns: function () {
        var timeSpentDisplay = "", viewLabel = "", me = this;

        var mainTableColumns = [
            {
                key: "userId",
                name: S.getLocaleText("common.userName"),
                cls: "text-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userName",
                name: S.getLocaleText("common.userFullName"),
                cls: "text-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userName)
                }
            },
            {
                key: "userStatus",
                name: S.getLocaleText("common.userStatus"),
                cls: "text-left half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "email",
                name: S.getLocaleText("common.email"),
                cls: "row-padding name-column half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "activityStatus",
                name: S.getLocaleText("common.Analytics.activityStatus"),
                cls: "row-padding name-column half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "completedOn",
                name: S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.completedOnHeading"),
                cls: "row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data.activityStatus === 'Completed' && data.completedOn) {
                        return 1;
                    } else if (parseInt(data.noOfViews) > 0) {
                        return -1;
                    } else {
                        return 0;
                    }
                }
            },
            {
                key: "duration",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.watchedduration"),
                cls: "number-expanded-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    const noOfViews = parseInt(data.noOfViews) || 0
                    if (noOfViews === 1) {
                        viewLabel = S.getLocaleText("common.view");
                    } else {
                        viewLabel = S.getLocaleText("common.views");
                    }
                    timeSpentDisplay = noOfViews === 0 ? "" : " (over {1} {2})".format(noOfViews, viewLabel);
                    let label = formatToHumanizedText(data.duration, S);
                    return (data.duration === 0 && noOfViews === 0) ? "-" : (
                        <div>{label} {timeSpentDisplay}</div>);
                }
            },
            {
                key: "lastViewedDate",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.lastviewedon"),
                cls: "number-expanded-column row-padding",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE_TIME,
                renderer: function (data) {
                    return data?.lastViewedDate ? moment(data.lastViewedDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : '-'
                }
            },
            {
                key: "noOfViews",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.noOfViewsColumnHeading"),
                cls: "number-expanded-column text-center",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            }
        ];

        if (this.state.interactiveQuestionCollection.length > 0) {
            mainTableColumns.push(
                {
                    key: "correctInFirstAttempt",
                    name: S.getLocaleText("videoActivityView.learnerAnalytics.firstAttemptAnswer"),
                    cls: "row-padding number-expanded-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.VISUAL_NUMBER
                },
                {
                    key: "correctInRepeatedAttempt",
                    name: S.getLocaleText("videoActivityView.learnerAnalytics.repeatedAttemptAnswer"),
                    cls: "row-padding number-expanded-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.VISUAL_NUMBER
                },
                {
                    key: "notAttempted",
                    name: S.getLocaleText("videoActivityView.learnerAnalytics.notAttempted"),
                    cls: "row-padding number-expanded-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.VISUAL_NUMBER
                });
        }

        var isContentLanguageEnabled = me.props.user.isMultiContentLanguageEnabled();
        if (isContentLanguageEnabled) {
            mainTableColumns.splice(4, 0, {
                key: "language",
                name: S.getLocaleText("common.language"),
                cls: "name-column half-string-column",
                sortable: true,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            });
        }

        if(this.state.learnerActivityData?.length > 0){
            const udfColumns = Skilltron.app.UserDefinedFieldHelper.getUdfs(this.state.learnerActivityData[0], this.props.user.organizationalMetaDataFields)
            mainTableColumns = mainTableColumns.concat(udfColumns)

        }
        return mainTableColumns;
    },

    sortUsers: function (users, field) {
        return users.sort(function (a, b) {
            return a[field].toLowerCase() > b[field].toLowerCase()
        });
    },

    toggleTable: function () {
        this.setState({displayNotViewData: !this.state.displayNotViewData});
    },

    renderAnalyticsByQuestion: function () {
        var getVideoActivityAnalyticsByQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getVideoActivityAnalyticsByQuestion/{0}"
                .format(this.props.videoActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
        });
        return <SkilltronUI.util.SearchWidget
            key={"Video_Question_Analytics"}
            nonSelectable={true}
            columns={this.getByQuestionColumns()}
            ajaxOperation={getVideoActivityAnalyticsByQuestion}
            ctrCls={"col-xs-12 video-analytics-by-question"}
            editable={false}
            deletable={false}
            searchable={false}
            needHorizontalScroll={true}
            hideBottomButtons={true}
            pageSize={50}
            isPagingNeeded={true}
            includeUseButttonInMyChildren={false}>
            {this.renderExportButton()}
        </SkilltronUI.util.SearchWidget>;
    },

    getByQuestionColumns: function () {
        return [
            {
                key: "questionText",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.questionColumnHeading"),
                cls: "col-sm-4 col-xs-4 row-padding name-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "noOfAttempts",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.noOfAttemptsColumnHeading"),
                cls: "col-sm-4 col-xs-4 row-padding name-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "isCorrectInFirstAttempt",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.firstAttemptAnswer"),
                cls: "col-sm-4 col-xs-4 row-padding name-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            },
            {
                key: "isCorrectInRepeatedAttempts",
                name: S.getLocaleText("videoActivityView.learnerAnalytics.repeatedAttemptAnswer"),
                cls: "col-sm-4 col-xs-4 row-padding name-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.VISUAL_NUMBER
            }
        ];
    },

    renderAnalyticsByVisual: function (total, progress) {
        var progressFlex = 0;
        if (total > 0) {
            progressFlex = progress / total;
        }
        return (
            <div className="analytics-column">
                <div className="analytics-visual">
                    <div className="analytics-visual-progress" style={{flex: progressFlex}}/>
                </div>
                {progress}
            </div>);
    },

    getExcelColumns: function () {
        var excelColumns = [
            {
                fieldName: "userFullName",
                fieldDisplayName: S.getLocaleText("common.userFullName")
            },
            {
                fieldName: "userName",
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: "userStatus",
                fieldDisplayName: S.getLocaleText("common.userStatus")
            },
            {
                fieldName: "Email",
                fieldDisplayName: S.getLocaleText("common.email")
            },
            {
                fieldName: "Language",
                fieldDisplayName: S.getLocaleText("common.language")
            },
            {
                fieldName: "NumberofViews",
                fieldDisplayName: S.getLocaleText("videoActivityView.learnerAnalytics.noOfViewsColumnHeading")
            },
            {
                fieldName: "lastViewedDate",
                fieldDisplayName: S.getLocaleText("videoActivityView.learnerAnalytics.lastvieweddate")
            },
            {
                fieldName: "hasCompleted",
                fieldDisplayName: S.getLocaleText("videoActivityView.learnerAnalytics.hasCompleted")
            },
            {
                fieldName: "completionDate",
                fieldDisplayName: S.getLocaleText("videoActivityView.learnerAnalytics.completionDate")
            }
        ];
        if (this.state.questionActivityData && this.state.questionActivityData.length > 0) {
            this.state.questionActivityData.forEach(function (field) {
                var question = JSON.parse(field.questionObject);
                question = JSON.parse(question.questionObject);
                excelColumns.push({
                    fieldName: question.question.itemText,
                    fieldDisplayName: question.question.itemText
                });
            });
        }
        if (this.state.learnerActivityData?.length > 0) {
            const notValidKeys = ['id'];
            var tableColumnKeys = excelColumns.map(function (column) {
                return column.fieldName
            })
            var toBeExcludeKeys = tableColumnKeys.concat(notValidKeys);
            Object.keys(this.state.learnerActivityData).forEach(function (keyValue) {
                var humanizeText = Skilltron.app.UserDefinedFieldHelper.removeUnderScoreFromString(keyValue);
                if (!toBeExcludeKeys.includes(keyValue)) {
                    excelColumns.push({
                        fieldName: keyValue,
                        fieldDisplayName: humanizeText
                    })
                }
            });
        }
        return excelColumns;
    },

    onExportClick: function () {
        var request = Utils.extend({});
        request.workSheetName = S.getLocaleText("videoActivityView.learnerAnalytics.videoAnalyticsLabel");
        request.summary = {};
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("ContentEngagement", moment().format('YYYY-MM-DD'));
        request.activityId = this.props.videoActivity.activityId;
        request.fileName = "video-analytics-{0}.xlsx".format(moment().format('YYYY-MM-DD')).replace(/\s+/g, '-');
        request.excelColumns = this.getExcelColumns();
        request.contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        this.getExcelExport("exportVideoAnalytics", request);
    }

});
