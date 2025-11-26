Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LiveClassesDashboardView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        classesToFilter: React.PropTypes.array // Session Ids to filter for a moderator
    },

    getDefaultProps: function () {
        return {
            classesToFilter: [],
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            liveClasses: [],
            viewState: 1, // 1 - Live Classes Listing, 2 - Live Class Details, 3 - Live User Search
            selectedParticipant: "",
            currentSessionId: 0,
            liveClassHeading: "",
            emptyMessage: S.getLocaleText("admin.liveClassDashboard.emptyMessage")
        };
    },

    componentDidMount: function () {
        var me = this;
        var getLiveSessionConfigOperationForTeacher = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getLiveSessionConfigForAdministrator"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var liveSessionConfig = JSON.parse(responseText);
                liveSessionConfig.userContext = me.props.userContext;
                if (me.props.user.isLiveFeatureEnabled() && Skilltron.app.AppHelper.IsGameinarEnabled()) {
                    Skilltron.app.LiveSessionsHelper.init(liveSessionConfig, me.props.user);
                }
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getLiveSessionConfigOperationForTeacher.submitRequest();

        Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.checkAndGetLiveClassDetail);
        Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", this.checkAndRemoveLiveClasses);
    },
    componentWillUnmount: function () {
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.checkAndGetLiveClassDetail);
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.checkAndRemoveLiveClasses);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.liveClassDashboard.dashboardView.fetchingMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls={"light-background " + this.props.ctrCls}
                                               iconCls={"icon-whiteboard"}
                                               displayMsg={message}/>;
    },

    showEmptyData: function () {
        var message = S.getLocaleText("admin.liveClassDashboard.dashboardView.emptyMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls={"light-background " + this.props.ctrCls}
                                               iconCls={"icon-whiteboard"}
                                               displayMsg={message}/>;
    },

    openLiveClass: function (e, buttonData) {
        if(this.props.user.isK12Segment()){
            Skilltron.app.AppHelper.openClassUrl(buttonData.liveClassUrl);
        }
        else{
            if(buttonData.disallowPresenterFromModerating){
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("admin.liveClassDashboard.dashboardView.presenterAsModerator")
                });
            }
            else{
                Skilltron.app.AppHelper.openClassUrl(buttonData.liveModuleUrl);
            }
        }
    },

    openSessionDetail: function (e, buttonData) {
        this.setState({
            currentSessionId: buttonData.sessionId,
            liveClassHeading: (this.props.user.isK12Segment()) ? buttonData.courseName : buttonData.moduleName,
            viewState: 2
        });
    },

    showData: function () {
        var me = this;
        var toRender = "";
        var liveSearchBtn = "";
        if (this.state.viewState === 1) {
            liveSearchBtn = (<div className="text-center buttons-ctr">
                <AppButton
                    buttonLabel={S.getLocaleText("admin.liveClassDashboard.dashboardView.liveUserSearchButtonLabel")}
                    clickHandler={this.openUserSearch}
                    buttonIconCls="icon-search-modules"
                    buttonCls="action"/>
            </div>);

            var renderJoin = function (data) {
                return <AppButton buttonData={data}
                                  buttonLabel={S.getLocaleText("admin.liveClassDashboard.dashboardView.moderateButtonLabel")}
                                  clickHandler={me.openLiveClass}
                                  buttonIconCls="icon-join"
                                  buttonCls="action"/>;
            };

            var renderViewDetail = function (data) {
                return <AppButton buttonData={data}
                                  buttonLabel={S.getLocaleText("admin.liveClassDashboard.dashboardView.viewDetailButtonLabel")}
                                  clickHandler={me.openSessionDetail} buttonIconCls="icon-view2"
                                  buttonCls="action"/>;
            };

            var renderTeacherDetail = function (data) {
                var teacherAndBatch = S.getLocaleText("admin.liveClassDashboard.dashboardView.teacherandBatchNameLabel").format(data.teacherName, data.batchName);
                return <div className="teacher-name">{teacherAndBatch}</div>
            };

            var columns = [
                {
                    key: "sessionId",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.sessionIdColumnHeading"),
                    cls: "col-sm-1 col-xs-12 break-long-text ",
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "programName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.programNameColumnHeading"),
                    cls: "col-sm-2 col-xs-12 break-long-text ",
                    type: Skilltron.model.ColumnType.STRING
                }
            ];

            if (this.props.user.isK12Segment()) {
                columns.push({
                    key: "courseName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.courseNameColumnHeading"),
                    cls: "col-sm-1 col-xs-12 break-long-text ",
                    type: Skilltron.model.ColumnType.STRING
                });
                columns.push({
                    key: "lessonName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.lessonNameColumnHeading"),
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    type: Skilltron.model.ColumnType.STRING
                });
                columns.push({
                    key: "teacherName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.teacherNameColumnHeading"),
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: renderTeacherDetail
                });
                columns.push({
                    key: "liveClassUrl",
                    name: "",
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: renderJoin
                });
            }
            else {
                columns.push({
                    key: "skillName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.skillNameLabel"),
                    cls: "col-sm-1 col-xs-12 break-long-text ",
                    type: Skilltron.model.ColumnType.STRING
                });
                columns.push({
                    key: "moduleName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.moduleNameLabel"),
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    type: Skilltron.model.ColumnType.STRING
                });
                columns.push({
                    key: "teacherName",
                    name: S.getLocaleText("admin.liveClassDashboard.dashboardView.instructorNameLabel"),
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING
                });
                columns.push({
                    key: "liveModuleUrl",
                    name: "",
                    cls: "col-sm-2 col-xs-12 break-long-text",
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: renderJoin
                });
            }
            columns.push({
                key: "liveUrl",
                name: "",
                cls: "col-sm-2 col-xs-12 break-long-text",
                type: Skilltron.model.ColumnType.STRING,
                renderer: renderViewDetail
            });
            var liveClassesToShow = this.state.liveClasses;
            if (this.props.classesToFilter.length > 0) {
                liveClassesToShow = this.state.liveClasses.filter(function (liveClass) {
                    return this.props.classesToFilter.contains(liveClass.sessionId);
                }, this);
            }

            toRender = <SkilltronUI.util.GridWidget ctrCls="liveclasses-list" columns={columns}
                                                    rowsData={liveClassesToShow}
                                                    sortColumn="teacherName"/>;
        }
        else if (this.state.viewState === 2) {
            toRender = <SkilltronUI.view.admin.LiveClassDetail
                onBack={this.backToClassList}
                sessionId={this.state.currentSessionId}
                emptyMessage={this.state.emptyMessage}
                selectedParticipant={this.state.selectedParticipant}
                liveSessionHeading={this.state.liveClassHeading}/>;
        }
        else if (this.state.viewState === 3) {
            toRender = <SkilltronUI.view.admin.LiveUserSearch
                onSearch={this.getSearchedStudentClassDetail}
                onCancel={this.backToClassList}/>;
        }
        return <div className={"dashboard-container " + this.props.ctrCls}>
            {toRender}
            {liveSearchBtn}
        </div>;
    },

    getSearchedStudentClassDetail: function (studentToSearch) {
        Skilltron.app.LiveSessionsHelper.bind("liveclass:studentInfoReceived", this.showSearchedStudentClassDetail);
        Skilltron.app.LiveSessionsHelper.lookupLiveStudent(studentToSearch);
        this.setState({
            selectedParticipant: studentToSearch
        });
        // send username to socket and get the sessionID and pass it to LiveClass Detail along with the username as selected Participant.
    },

    showSearchedStudentClassDetail: function (studentDetail) {
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:studentInfoReceived", this.showSearchedStudentClassDetail);
        if (studentDetail !== null) {
            this.setState({
                viewState: 2,
                currentSessionId: studentDetail.sessionId,
                selectedParticipant: studentDetail.userName
            });
        } else {
            this.setState({
                viewState: 2,
                currentSessionId: 0,
                emptyMessage: S.getLocaleText("admin.liveClassDashboard.dashboardView.noLiveClassForAStudent")
            });
        }
    },

    openUserSearch: function () {
        this.setState({
            viewState: 3
        });
    },

    backToClassList: function () {
        this.setState({
            viewState: 1,
            selectedParticipant: "",
            liveClassHeading: "",
            emptyMessage: S.getLocaleText("admin.liveClassDashboard.emptyMessage")
        });
    },

    checkAndGetLiveClassDetail: function (liveSessions) {
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }

        // Make AJAX call to get Course-lesson info for liveSessionIds
        // On callback, render with setState()
        liveSessions.forEach(function (liveSession) {
            var me = this;
            var getJoinUrlRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLiveModuleJoiningDetail/{0}/{1}".format(liveSession.liveSessionId, true)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var joiningInfo = JSON.parse(data);
                    joiningInfo.teacherName = liveSession.displayName;
                    me.checkAndUpdateLiveClasses(joiningInfo);
                }
            });
            getJoinUrlRequest.submitRequest();
        }, this);
    },

    checkAndUpdateLiveClasses: function (newLiveClassInfo) {
        var existingSessionIds = this.state.liveClasses.map(function (liveClassInfo) {
            return liveClassInfo.sessionId;
        });

        var liveClasses = this.state.liveClasses;
        if (newLiveClassInfo) {
            if (existingSessionIds.indexOf(newLiveClassInfo.sessionId) === -1) { // This is a new session
                liveClasses.push(newLiveClassInfo);
            }
            else {
                liveClasses[existingSessionIds.indexOf(newLiveClassInfo.sessionId)] = newLiveClassInfo;
            }
        }

        this.setState({
            loadingState: liveClasses.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            liveClasses: liveClasses
        });
    },

    checkAndRemoveLiveClasses: function (endedSessionIds) {
        if (!endedSessionIds || endedSessionIds.length === 0) {
            return;
        }

        var existingSessionIds = this.state.liveClasses.map(function (liveClassInfo) {
            return liveClassInfo.moduleId;
        });

        var liveClasses = this.state.liveClasses;
        var liveSessionIds = endedSessionIds.map(function (elem) {
            return elem.liveSessionId;
        });
        liveSessionIds.forEach(function (endSessionId) {
            if (existingSessionIds.indexOf(endSessionId) > -1) {
                liveClasses.splice(existingSessionIds.indexOf(endSessionId));
            }
        });
        this.setState({
            loadingState: liveClasses.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            liveClasses: liveClasses
        });
    }

});
SkilltronUI.view.admin.LiveClassesDashboardView.userType = {
    INSTRUCTOR: 1,
    PARTICIPANT:2,
    MODERATOR:3,
    GUEST:4
}
