Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.parent");

SkilltronUI.view.parent.ParentStudentsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        onStudentSelection: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onStudentSelection: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            students: [],
            studentAnalyticsData: null,
            viewState: 1, //
            isLeftPaneCollapsed: false,
            studentIndex: 0,
            availableUntil: moment(),
            availableFrom: moment().subtract(7, "d"),
            analyticsWidgetKey:new Date().valueOf()
        };
    },

    componentDidMount: function () {
        var me = this;
        var getStudentsForParent = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getStudentsForParent"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var studentUsers = JSON.parse(responseText), students = [];
                studentUsers.forEach(function (studentUser) {
                    students.push(new Skilltron.model.K12User(studentUser));
                });
                me.setState({
                    loadingState: students.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    students: students,
                    studentIndex: 0 // show first student as selected
                }, function () {
                    me.selectStudent();
                    if (students.length > 0) {
                        setTimeout(function () {
                            me.setState({
                                isLeftPaneCollapsed: true
                            });
                        }, 1000);
                    }
                });
            }
        });
        getStudentsForParent.submitRequest();
    },

    showFetchingMessage: function () {
        var containerCls = "student-analytics-ctr white-bg text-center";
        var panelClass = "";
        if (this.state.isLeftPaneCollapsed) {
            panelClass = "collapsed ";
        }
        if (this.state.viewState === 2 && this.state.students) {
            var selectedStudent = this.state.students[this.state.studentIndex];
            var message = S.getLocaleText("parentStudentsView.fetchInProgressForStudent")
                .format(selectedStudent.getFullName().trim());
            return (
                <div className={"v-span-viewport-below-top-bar parent-wards-container " + panelClass}>
                    {this.state.students.length > 1 ? this.getLeftPane() : ""}
                    <div className="right-pane">
                        {this.getCenteredMessageDisplay(containerCls, message, true)}
                    </div>
                </div>);
        }
        return (
            <div className={"v-span-viewport-below-top-bar parent-wards-container " + panelClass}>
                {this.getCenteredMessageDisplay(containerCls, S.getLocaleText("parentStudentsView.loadingStudentDetails"), true)}
            </div>
        );
    },

    getLeftPane: function () {
        var collarIconCls = this.state.isLeftPaneCollapsed ? "right-pointing" : "left-pointing";
        return (
            <div className="left-pane col-xs-3">
                <div className={"col-xs-12 panel-header text-uppercase"}>
                    {S.getLocaleText("parentStudentsView.wardSelectTitle")}
                </div>
                <ul className="parent-students-list">{this.getStudentUsers()}</ul>
                <AppButton buttonCls={"collapsable-collar " + collarIconCls} buttonIconCls="icon-next"
                           clickHandler={this.onCollapsibleClick}/>
            </div>);
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                               iconCls={"icon-learner"}
                                               displayMsg={S.getLocaleText("parentStudentsView.emptyMessage")}/>;
    },

    showData: function () {
        var tableData = "";
        if (this.state.viewState === 2) {
            if (this.state.studentAnalyticsData.length > 0) {
                tableData = <SkilltronUI.util.SearchWidget
                    key={this.state.analyticsWidgetKey}
                    nonSelectable={true}
                    rowsData={this.getRowsForTable()}
                    columns={this.getColumnsForTable()}
                    identifierColumn="identifier"
                    ctrCls={"student-summary col-lg-10 col-xs-12"}
                    editable={false}
                    title={" "}
                    deletable={false}
                    searchable={false}
                    hideBottomButtons={true}
                    sortColumn="displayName"
                    sortOrder="asc"
                />;
            } else {
                tableData = <div className="summary-text text-center">{S.getLocaleText("parentStudentsView.emptyProgram")}</div>;
            }
        }

        var panelClass = "";
        if (this.state.isLeftPaneCollapsed) {
            panelClass += "collapsed ";
        }

        return (
            <div className={"v-span-viewport-below-top-bar parent-wards-container " + panelClass}>
                {this.state.students.length > 1 ? this.getLeftPane() : ""}
                <div className={"right-pane admin-feedback col-xs-12 "}>
                    <div className="button-container access-button">
                        <AppButton buttonIconCls="icon-join" buttonLabel={S.getLocaleText("parentStudentsView.accessCourses")}
                                   clickHandler={this.impersonateUser}/>
                    </div>
                    <div className="title">
                        {S.getLocaleText("parentStudentsView.studentAnalyticsDashboardTitle").format(
                            this.state.students[this.state.studentIndex].getFullName())}
                    </div>
                    {this.getSearchContainer()}
                    {tableData}
                </div>
            </div>
        );
    },

    getSearchContainer: function () {
        return (
            <div className="admin-analytics">
                <div className="input-item datepicker-flex datepicker-container">
                    <div className="input-label-item datepicker-container">
                        {S.getLocaleText(
                            "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableBetweenText"
                        )}
                    </div>
                    <SkilltronUI.util.DateTimePicker
                        ref="fromDate"
                        ctrCls="datepicker available-from feedback-widget"
                        placeholder={S.getLocaleText(
                            "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableFromDatePlaceHolder"
                        )}
                        includeTimeSelection={false}
                        initialValue={this.state.availableFrom}
                        onDateChange={this.setAvailableFrom}
                        disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                    />
                </div>
                <div className="input-item datepicker-flex datepicker-container">
                    <div className="input-label-item datepicker-container">
                        {S.getLocaleText(
                            "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableAndText"
                        )}
                    </div>
                    <SkilltronUI.util.DateTimePicker
                        ref="toDate"
                        ctrCls="datepicker available-until feedback-widget"
                        placeholder={S.getLocaleText(
                            "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableUntilPlaceholder"
                        )}
                        includeTimeSelection={false}
                        initialValue={this.state.availableUntil}
                        onDateChange={this.setAvailableUntil}
                        disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                    />
                </div>
                <div className="filter-btn-container">
                    <AppButton
                        buttonLabel="Search"
                        buttonCls="filter-btn app-button"
                        buttonIconCls="icon-filter-search"
                        clickHandler={this.selectStudent}
                        disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                    />
                </div>
            </div>);
    },

    getRowsForTable: function () {
        var allRows = this.state.studentAnalyticsData;
        var customRows = [];
        for (var index = 0; index < allRows.length; index++) {
            var customObject = {};
            customObject.identifier = index;
            customObject.programName = allRows[index].programName;
            customObject.courseName = allRows[index].courseName;
            customObject.attendedLiveClasses = allRows[index].attendedLiveClasses;
            customObject.totalLiveClasses = allRows[index].totalLiveClasses;
            customObject.courseId = allRows[index].courseId;
            customObject.completedHomeActivities = allRows[index].completedHomeActivities;
            customObject.totalHomeActivities = allRows[index].totalHomeActivities;
            customRows.push(customObject);
        }
        return customRows;
    },
    getColumnsForTable: function () {
        var defaultColumns = [
            {
                key: "program",
                name: S.getLocaleText("parentStudentsView.program"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2,
                renderer: function (data) {
                    return data.programName;
                }
            },
            {
                key: "course",
                name: S.getLocaleText("parentStudentsView.course"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2,
                renderer: function (data) {
                    return data.courseName;
                }
            },
            {
                key: "liveClassAttendance",
                name: S.getLocaleText("parentStudentsView.liveClassAttendance"),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2,
                renderer: function (data) {
                    if (data.totalLiveClasses > 0) {
                        return <SkilltronUI.view.LiveClassCompletionProgressBar
                            completionCount={data.attendedLiveClasses}
                            totalCount={data.totalLiveClasses} prefixName="class"
                            identifier={"key" + data.courseId}/>
                    } else {
                        return S.getLocaleText("parentStudentsView.noLiveClass");
                    }
                }
            },
            {
                key: "homeActivitiesCompletion",
                name: S.getLocaleText(
                    "parentStudentsView.homeActivityCompletion"
                ),
                cls: "col-sm-3 col-xs-3 student-name-ctr course-name-ctr row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: 2,
                renderer: function (data) {
                    if (data.totalHomeActivities) {
                        return <SkilltronUI.view.HomeActivityCompletionProgressBar
                            completionCount={data.completedHomeActivities}
                            totalCount={data.totalHomeActivities} prefixName="activity"
                            identifier={"activitykey" + data.courseId}/>
                    } else {
                        return S.getLocaleText("parentStudentsView.noActivities");
                    }
                }
            }
        ];
        return defaultColumns;
    },

    getStudentUsers: function () {
        var studentUsers = [];
        this.state.students.forEach(function (studentUser, i) {
            var userInitials = studentUser.getFullName().split(" ").map(function (nameParts) {
                return nameParts.length > 1 ? nameParts[0] : "";
            }).join("");
            var activeClass = "", clickHandler = this.selectStudent;
            if (this.state.studentIndex === i) {
                activeClass = "active";
                clickHandler = Utils.emptyFn;
            }
            studentUsers.push(
                <li className={"list-item student-item " + activeClass} key={studentUser.userId}
                    onClick={clickHandler}
                    data-studentindex={i}>
                    {
                        studentUser.userImage === "" ?
                            <div className="round-thumbnail user-thumbnail-list">
                                <div className="thumbnail-name">{userInitials}</div>
                            </div> :
                            <SkilltronUI.util.SlickImage ctrCls="round-thumbnail"
                                                         imageUrl={studentUser.userImage}/>
                    }
                    <div className="student-fullname">{studentUser.getFullName()}</div>
                </li>);
        }, this);
        return studentUsers;
    },
    onCollapsibleClick: function () {
        this.setState({
            isLeftPaneCollapsed: !this.state.isLeftPaneCollapsed
        });
    },
    setAvailableFrom: function (value) {
        this.setState({
            availableFrom: value
        });
    },

    setAvailableUntil: function (value) {
        this.setState({
            availableUntil: value
        });
    },
    selectStudent: function (e) {
        var studentIndex;
        if (e && e.currentTarget.getAttribute("data-studentindex")) {
            studentIndex = parseInt(e.currentTarget.getAttribute("data-studentindex"));
        } else {
            studentIndex = this.state.studentIndex;
        }

        var me = this;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            viewState: 2,
            studentIndex: studentIndex
        });
        var requestData = {
            userId: this.state.students[studentIndex].userId,
            startDate: moment(this.state.availableFrom),
            endDate: moment(this.state.availableUntil)
        };

        var getAnalyticsForStudentOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAnalyticsForStudent"),
            parameterString: JSON.stringify(requestData),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (responseText) {
                var analyticsObject = JSON.parse(responseText);
                me.setState({
                    studentAnalyticsData: analyticsObject,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    analyticsWidgetKey:new Date().valueOf()
                }, function () {
                    setTimeout(function () {
                        me.setState({
                            isLeftPaneCollapsed: true
                        });
                    }, 1000);
                });
            }
        });
        getAnalyticsForStudentOperation.submitRequest();
    },

    impersonateUser: function () {
        var student = this.state.students[this.state.studentIndex];
        console.log("Impersonating students {0}...".format(student.getFullName()));
        var me = this;
        var getStudentsForParent = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/impersonateUser/" + student.userId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var result = JSON.parse(responseText);
                if (result) {
                    var UserContexts = Skilltron.app.AppHelper.UserContexts;
                    me.props.onStudentSelection(UserContexts.PARENT, UserContexts.STUDENT, student);
                }
            }
        });
        getStudentsForParent.submitRequest();
    }

});
