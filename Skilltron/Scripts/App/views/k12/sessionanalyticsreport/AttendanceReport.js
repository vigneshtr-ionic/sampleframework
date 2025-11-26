Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.AttendanceReport = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        planItemId: React.PropTypes.number,
        batchId: React.PropTypes.number,
        user: React.PropTypes.object,
        isExternalProvider: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isExternalProvider: false
        }
    },

    getInitialState: function () {
        return {
            sessionAndAttendanceDetailSummary: {},
            isDownloading: false,
            udfLoaded: false,
            inviteesListParsingInProgress: false,
            conferenceId: '',
            isSyncingInProgress: false,
            showSyncForDraftModule: false
        };
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.fetchInProgress"),
            containerCls = "student-analytics-ctr text-center";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    showData: function () {
        return (
            <div className="attendance-outer-ctr">
                    <div className="attendance-details-ctr">
                        {this.state.showSyncForDraftModule && <div className="session-analytics-attendance-list sync-container-for-draft">
                            {this.renderSyncTriggerContainer()}
                        </div>}
                        {!this.state.showSyncForDraftModule && this.showOverallSessionHighlights()}
                        {!this.state.showSyncForDraftModule && this.showSessionAttendanceReportOfStudents()}
                    </div>
            </div>
        );
    },

    showEmptyData: function () {
        var message = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.emptyMessage"),
            containerCls = "student-analytics-ctr text-center";
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    componentDidMount: function () {
        if (this.props.moduleData.isDraft()) {
            this.setState({
                showSyncForDraftModule: true,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            })
        }
        else {
            this.getAttendanceDetails();
        }
    },

    getAttendanceDetails: function () {
        var me = this;

        var apiEndpoint = me.props.user.isK12Segment()
            ? ("api/lessonplanning/getClassAttendanceDetails/{0}/{1}".format(me.props.planItemId, me.props.batchId))
            : ("api/module/getLiveModuleAttendanceDetails/{0}".format(me.props.moduleData.moduleId));


        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var getSessionReportDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiEndpoint),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var sessionAndAttendanceDetails = JSON.parse(data);
                var userIdArrays = [];
                sessionAndAttendanceDetails.sessionParticipants.forEach(function (user) {
                    if (!user.isGuest) {
                        userIdArrays.push(user.userId);
                    }
                });
                var sessionAndAttendanceDetailsSummary = new Skilltron.model.analytics.AttendanceReport({
                    analyticsData: sessionAndAttendanceDetails
                })
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    sessionAndAttendanceDetailSummary: sessionAndAttendanceDetailsSummary
                }, function () {
                    me.renderProgressBars();
                    me.getAndMergeUserDefinedFieldsOfUsers(userIdArrays, sessionAndAttendanceDetails);
                });
            }
        });

        getSessionReportDetails.submitRequest();
    },

    showOverallSessionHighlights: function () {
        var sessionDetailSummary = this.state.sessionAndAttendanceDetailSummary;
        var liveAndReplayAttended = sessionDetailSummary.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.LIVE_AND_REPLAY);
        var activeStudents = liveAndReplayAttended.concat(sessionDetailSummary.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.LIVE_ONLY));
        var replayAttendedStudents = liveAndReplayAttended.concat(sessionDetailSummary.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.REPLAY_ONLY));

        var totalSessionsByTeacher = [], totalClassDurationInSeconds = 0,
            totalNoOfStudentsCount = sessionDetailSummary.getStudentCount() + sessionDetailSummary.getGuestCount();
        var studentsAttendancePercentageCount = 0, averageStudentsParticipationPercentageCount = 0, replayAverageStudentsParticipationPercentageCount = 0, replayAttendancePercentageCount = 0,
            liveAndReplayAttendancePercentageCount = 0, liveAndReplayParticipationAverageCount = 0, liveAndReplayViewedDurationCount = 0,
            attendancePercentageGraph, averageParticipationGraph, replayAverageParticipationGraph, replayAttendancePercentageGraph, liveAndReplayAttendancePercentageGraph, liveAndReplayAverageParticipationGraph;
        if(totalNoOfStudentsCount > 0) {
            studentsAttendancePercentageCount = Math.round((activeStudents.length / totalNoOfStudentsCount) * 100);
            replayAttendancePercentageCount = Math.round((replayAttendedStudents.length / totalNoOfStudentsCount) * 100);
            liveAndReplayAttendancePercentageCount = Math.round((liveAndReplayAttended.length / totalNoOfStudentsCount) * 100);
        }
        // Calculation averageStudentsParticipationPercentageCount
        activeStudents.forEach(function (student) {
            student.participationLogs.forEach(function (individualTime) {
                individualTime.participationDurationLogs.forEach(function (participation) {
                    averageStudentsParticipationPercentageCount += this.getTimeDifferenceInSeconds(participation.startTime, participation.endTime);
                }, this);
            }, this);
        }, this);

        liveAndReplayAttended.forEach(function (student) {
            student.participationLogs.forEach(function (individualTime) {
                individualTime.participationDurationLogs.forEach(function (participation) {
                    liveAndReplayParticipationAverageCount += this.getTimeDifferenceInSeconds(participation.startTime, participation.endTime);
                }, this);
            }, this);
            liveAndReplayViewedDurationCount += student.replayAnalytics.totalViewedDuration;
        }, this);

        replayAttendedStudents.forEach(function (student) {
            replayAverageStudentsParticipationPercentageCount += student.replayAnalytics.totalViewedDuration;
        }, this);

        averageStudentsParticipationPercentageCount = this.getMinutesForSeconds(averageStudentsParticipationPercentageCount);
        liveAndReplayParticipationAverageCount = this.getMinutesForSeconds(liveAndReplayParticipationAverageCount);
        liveAndReplayViewedDurationCount = this.getMinutesForSeconds(liveAndReplayViewedDurationCount);
        replayAverageStudentsParticipationPercentageCount = this.getMinutesForSeconds(replayAverageStudentsParticipationPercentageCount);

        //Loading totalSessionsByTeacher which is classes taken by Teacher
        sessionDetailSummary.getClassDurationLogs().forEach(function (teacherSession, index) {
            var identifier = teacherSession.sessionDeliveryId.toString();
            var currentSessionDurationInSeconds = this.getTimeDifferenceInSeconds(teacherSession.durationLog.startTime, teacherSession.durationLog.endTime);
            totalClassDurationInSeconds += currentSessionDurationInSeconds;

            //Constraint from showing class timing less than 1 min
            if (currentSessionDurationInSeconds > 0) {
                var teacherSessionObject = {
                    "startTime": teacherSession.durationLog.startTime,
                    "endTime": teacherSession.durationLog.endTime
                };
                totalSessionsByTeacher.push(
                    <SkilltronUI.view.PercentageAndTiming sessionTimings={teacherSessionObject} key={"session" + index}
                        id={identifier} showClassDuration={true} />
                );
            }
        }, this);

        //Converting totalClassDurationInSeconds to totalClassDurationInMinutes
        var totalClassDurationInMins = this.getMinutesForSeconds(totalClassDurationInSeconds).toFixed(0);

        averageStudentsParticipationPercentageCount = activeStudents.length > 0 ? Math.round(averageStudentsParticipationPercentageCount / activeStudents.length) : 0;

        replayAverageStudentsParticipationPercentageCount = replayAttendedStudents.length > 0 ? Math.round(replayAverageStudentsParticipationPercentageCount / replayAttendedStudents.length) : 0;

        liveAndReplayParticipationAverageCount = liveAndReplayAttended.length > 0 ? Math.round(liveAndReplayParticipationAverageCount / liveAndReplayAttended.length) : 0;
        //Loading two circle graphs.
        attendancePercentageGraph = (
            <div className="progressbar-item circle" key="attendancePercentageGraph">
                <div id="progressbar_graph" className="progress-circle" data-value={studentsAttendancePercentageCount} />
            </div>
        );

        replayAttendancePercentageGraph = (
            <div className="progressbar-item circle" key="replayAttendancePercentageGraph">
                <div id="progressbar_graph_replay" className="progress-circle" data-value={replayAttendancePercentageCount} />
            </div>
        );

        /*liveAndReplayAttendancePercentageGraph = (
            <div className="progressbar-item circle" key="liveAndReplayAttendancePercentageGraph">
                <div id="progressbar_graph_liveandreplay" className="progress-circle" data-value={liveAndReplayAttendancePercentageCount} />
            </div>
        );*/

        averageParticipationGraph = (
            <div className="progressbar-item circle" key="averageParticipationGraph">
                <div id="progressbar_graph_attendance" className="progress-circle"
                    data-value={averageStudentsParticipationPercentageCount} data-total={totalClassDurationInMins} />
            </div>
        );

        replayAverageParticipationGraph = (
            <div className="progressbar-item circle" key="replayAverageParticipationGraph">
                <div id="progressbar_graph_replay_attendance" className="progress-circle"
                    data-value={replayAverageStudentsParticipationPercentageCount} data-total={totalClassDurationInMins} />
            </div>
        );
        /*liveAndReplayAverageParticipationGraph = (
            <div className="progressbar-item circle" key="liveAndReplayAverageParticipationGraph">
                <div id="progressbar_graph_liveandreplay_attendance" className="progress-circle"
                    data-value={liveAndReplayParticipationAverageCount} data-total={totalClassDurationInMins} />
            </div>
        );*/
        var sessionData = sessionDetailSummary.getData();
        var classData = [
            {
                identifier: 1,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.deliveredBy"), "icon-delivered-by"),
                display: sessionData.deliveredBy
            },
            {
                identifier: 2,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.deliveredOn"), "icon-schedule"),
                display: moment(sessionData.deliveredOn).format("Do MMM, ddd [at] h:mm A")
            },
            {
                identifier: 3,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.classDuration"), "icon-class-duration"),
                display: (
                    <div className="total-class-ctr" key="total-class">
                        {Date.formatToHumanizedText(totalClassDurationInSeconds)}
                        {/*<div className="class-duration-ctr">
                            {totalSessionsByTeacher}
                        </div> */}
                    </div>
                )
            },

        ];

        var liveAttendance = [
            {
                identifier: 0,
                display: attendancePercentageGraph
            },
            {
                identifier: 1,
                display: averageParticipationGraph
            }
        ];

        var replayAttendance = [
            {
                identifier: 0,
                display: replayAttendancePercentageGraph
            },
            {
                identifier: 1,
                display: replayAverageParticipationGraph
            }
        ];

        /*var liveAndReplayAttendance = [
            {
                identifier: 0,
                display: liveAndReplayAttendancePercentageGraph
            },
            {
                identifier: 1,
                display: liveAndReplayAverageParticipationGraph
            }
        ];*/

        return (
            <div className="session-details-ctr">
                <div className="col-xs-12 attendance-analytics col-lg-offset-1 col-lg-10">
                    <div className={"data-row"}>
                        {
                            classData.map(function (item, index) {
                                return (
                                    <div key={index} className={"col-xs-2 break-long-text row-item column"}>
                                        <div className="col-xs-12  break-long-text heading row-item">
                                            {item.title}
                                        </div>
                                        <div className="col-xs-12 break-long-text details row-item">
                                            {item.display}
                                        </div>
                                    </div>
                                );
                            }, this)
                        }
                        <div className={"col-xs-6"} >
                            {this.renderOneDetailedGraphRow(liveAttendance, "liveAttendance", this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.attedancePercentage"), "icon-attendance-overall"))}
                            {!this.props.isExternalProvider && this.renderOneDetailedGraphRow(replayAttendance, "replayAttendance", this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.replayPercentage"), "icon-attendance-overall"))}
                        </div>
                    </div>
                </div>
            </div>
        );
    },
    
    syncRecord: function () {
        var me = this;
        var apiUrl = this.props.moduleData.isZoomModule() ?  "api/livewebhook/syncZoomMeeting?dbPointer={0}&meetingId={1}&moduleId={2}".format(this.props.user.dbPointer, this.state.conferenceId, this.props.moduleData.moduleId) :
                 "api/livewebhook/syncTeamsCallRecord?dbPointer={0}&callRecordId={1}".format(this.props.user.dbPointer, this.state.conferenceId);
        this.setState({
            isSyncingInProgress: true
        });
        var syncRecordCollections = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLiveMicroServiceAPIUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials:true,
            callback: function callback(data) {
                var isRecordSynced = JSON.parse(data);
                if (isRecordSynced) {
                    me.setState({
                        isSyncingInProgress: false,
                        showSyncForDraftModule: false,
                        conferenceId: ""
                    }, function () {
                        me.getAttendanceDetails();
                    })
                }
            }
        });
        syncRecordCollections.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                me.setState({
                    isSyncingInProgress: false,
                    conferenceId: ""
                }, function () {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                })
            }
        });
    },

    setRecordId: function (event) {
        this.setState({
            conferenceId: event.target.value
        });
    },

    renderSyncTriggerContainer: function () {
        var syncLabel = this.props.moduleData.isZoomModule() ? S.getLocaleText("analyticsView.sessionAnalytics.syncData.enterRecordIdForZoom") :
            S.getLocaleText("analyticsView.sessionAnalytics.syncData.enterRecordId")
        return (<div className={"sync-container corp-trainer-search-form"}>
            <input type="text"
                   className={"combined-input-box search-enable"}
                   value={this.state.conferenceId}
                   placeholder={syncLabel}
                   onChange={this.setRecordId}
            />
            <div className={"sync-button"}>
                <AppButton buttonLabel={this.state.isSyncingInProgress ? "analyticsView.sessionAnalytics.syncData.syncingLabel" : "analyticsView.sessionAnalytics.syncData.syncLabel"}
                           disabled={!this.state.conferenceId || this.state.isSyncingInProgress}
                           buttonIconCls={"icon-search"} clickHandler={this.syncRecord}>
                    <div className={"loading-spinner " + (!this.state.isSyncingInProgress ? "hide" : "")}/>
                </AppButton>
            </div>
        </div>);
    },

    showLearnerAddPanel: function(){ 
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            viewState: 2
        });
    },

    promptForUserImportExcelFileSelection: function(){
        if (!this.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.localFileSelector = localFileSelector;
            localFileSelector.openFileBrowser();
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        var displayAlertForEmptyImport = function(){
            me.setState({
                inviteesListParsingInProgress: false,
                viewState: 1
            }, function () {
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
            });
        }
        this.setState({
            inviteesListParsingInProgress: true,
            viewState: 3
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}".format(this.props.moduleData.moduleId, this.props.moduleData.skillId)),
                fileObj: this.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result);
                    if (parsedResult !== "[]" && parsedResult.message !== "[]") {
                        var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                        if (me.props.isExternalProvider) {
                            resultUsers = resultUsers.filter(function (userData) {
                                var userObject = new Skilltron.model.User(userData);
                                return userObject.isValidEmail();
                            });
                        }
                        resultUsers.forEach(function (userData) {
                            usersForImport.push(userData);
                        });
                        if(usersForImport.length > 0){
                            me.setState({
                                usersForImport: usersForImport,
                                inviteesListParsingInProgress: false
                            });
                        }
                        else{
                            displayAlertForEmptyImport();
                        }
                        
                    } else {
                        displayAlertForEmptyImport();
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                    me.setState({
                        inviteesListParsingInProgress: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },

    renderUserSelection: function () {
        if(this.state.viewState === 2){
            var learnerIds = this.state.sessionAndAttendanceDetailSummary.getStudents().map(function(learner){
                return learner.userId
            })

            return (
                <SkilltronUI.util.LocalizedOverlay>
                <div className="col-xs-10 col-xs-offset-1 learner-selection">
                    <SkilltronUI.util.UserSelectionWidget key={this.props.moduleData.skillId}
                                                        ctrCls=""
                                                        onProcessSelection={this.addSelectedLearners}
                                                        user={this.props.user}
                                                        userIdsToExclude={learnerIds}
                                                        moduleId={this.props.moduleData.moduleId}
                                                        excludeSelectedUsers={false}
                                                        toValidateEmailIds={this.props.isExternalProvider}
                                                        proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                        onCancel={this.backToAnalyticsView}
                                                        extraQueryParams={{
                                                            restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                            fetchAllLearners: true
                                                        }}
                                                        />
                </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    getLearnerUserIdsFromParticipantsState: function () {
        var selectedStudents =  this.state.sessionAndAttendanceDetailSummary.getStudents()
        var learnerIdsSelected = selectedStudents.map(function (userId) {
            return parseInt(userId);
        });
        var learnerIdObject = [];
        learnerIdsSelected.forEach(function (learner) {
            learnerIdObject.push({
                userId: learner
            });
        });
        return learnerIdsSelected;
    },

    renderImportLearners: function(){
        var toRender = ""
        var ctrCls = "col-xs-12 col-lg-offset-1 col-lg-10 data-input-form module-details-input-form module-creation live-module-creation publish-options-selector data-input-form import-users";
        if(this.state.viewState === 3){
            if(this.state.inviteesListParsingInProgress){
                var infoFetchMessage = S.getLocaleText("common.processingExcel");
                toRender = <SkilltronUI.util.EmptyDataView ctrCls={ctrCls + " excel-process"}
                                                   iconCls="icon-whiteboard"
                                                   displayMsg={infoFetchMessage}
                                                   displayAddBtn={false}/>;
            }
            else{
                if (this.state.usersForImport.length > 0) {

                    toRender = (<SkilltronUI.util.SearchWidget ctrCls={ctrCls}
                                                            rowsData={this.state.usersForImport}
                                                            identifierColumn="userId"
                                                            needHorizontalScroll={true}
                                                            onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                                            isPagingNeeded={true}
                                                            title={this.getSearchWidgetTitle}
                                                            proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                            onProcessSelection={this.addSelectedLearners}
                                                            onCancel={this.backToAnalytics}
                                                            columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>);
                }
            }
            
            return <SkilltronUI.util.LocalizedOverlay>
                        {toRender}
                    </SkilltronUI.util.LocalizedOverlay>;
        }
    },
    backToAnalytics: function(){
        this.setState({
            viewState: 1
        })
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    backToAnalyticsView: function () {
        this.setState({
            viewState: 1
        });
    },

    addSelectedLearners: function (selectedLearners) {
        
        var selectedUserIds = selectedLearners.map(function(learner){
            return learner.userId;
        })
        
        this.setState({
            viewState: 1
        },function(){
            this.addUsersToModule(selectedUserIds)
        })
    },

    addUsersToModule: function (learnerIds) {

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.liveModuleItem.savingModuleMsg")
        });

        var usersToAddList = {
            "moduleId": this.props.moduleData.moduleId,
            "learnerIds": learnerIds
        }
        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/addUsersToLiveModule"),
            parameterString: JSON.stringify(usersToAddList),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onInviteLearners()            
            }
        });
        createModuleOperation.submitRequest();
    },

    showSessionAttendanceReportOfStudents: function () {
        var sessionDetailSummary = this.state.sessionAndAttendanceDetailSummary;
        var sessionData = sessionDetailSummary.getData();
        var sessionParticipants = sessionDetailSummary.getStudents();
        /*if (this.props.isExternalProvider) {
            sessionParticipants = Object.keys(sessionParticipants).reduce(function(student, key) {
                if (key === "liveOnlyAttended") {
                    student[key] = sessionParticipants[key]
                }
                return student;
            }, {});
        }*/

        var columnsForStudents = this.getColumnsForStudents();

        //Adding empty classes for students when they attend atleast one session
        sessionData.sessionParticipants.forEach(function (currentStudent, i) {
            sessionData.classDurationLogs.forEach(function (currentClassDuration, index) {
                if (currentStudent.participationLogs.length > 0 && currentStudent.participationLogs.length < sessionData.classDurationLogs.length) {
                    var isSessionDeliveryIdAvailable = currentStudent.participationLogs.findIndex(function (array) {
                        return array.sessionDeliveryId === currentClassDuration.sessionDeliveryId;
                    });
                    if (isSessionDeliveryIdAvailable === -1) {
                        var customObject = {
                            "sessionDeliveryId": currentClassDuration.sessionDeliveryId,
                            "participationDurationLogs": [{
                                "startTime": "2017-01-01T00:00:00.507Z",
                                "endTime": "2017-01-01T00:00:00.507Z"
                            }]
                        };
                        currentStudent.participationLogs.insertArrayAt(index, customObject);
                    }
                }
            });
        });

        var title = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.reportTitle_1");
        if (sessionParticipants.length > 1) {
            title = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.reportTitle_n").format(sessionParticipants.length)
        }

        return (
            <div className={"session-analytics-attendance-list col-xs-12 col-lg-10"}>
                <div className="header">
                    <div className={"report-title"}>{title}</div>
                    {this.props.moduleData.isSyncingNeeded() && this.renderSyncTriggerContainer()}
                </div>
                <SkilltronUI.util.SearchWidget key={"liveAndReplayAttendedStudents"}
                                               nonSelectable={true}
                                               rowsData={sessionParticipants}
                                               columns={columnsForStudents}
                                               identifierColumn="identifier"
                                               ctrCls={"session-analytics-attendance-report"}
                                               editable={false}
                                               deletable={false}
                                               searchable={false}
                                               needHorizontalScroll={true}
                                               hideBottomButtons={true}
                                               isPagingNeeded={true}
                                               sortColumn="displayName"
                                               sortOrder="asc" >
                    <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                               buttonCls={"session-analytics-export-btn"}
                               disabled={this.state.isDownloading || !this.state.udfLoaded}
                               clickHandler={this.exportSessionHighlights}
                               buttonIconCls="icon-download" />
                </SkilltronUI.util.SearchWidget>
            </div>
        );
    },

    showProgressBar: function (id, fraction, textToAdd) {
        var element = id;
        var themelist = new Skilltron.model.ThemeList();
        var bar = new ProgressBar.Circle(element, {
            strokeWidth: 10,
            easing: 'easeInOut',
            duration: 1400,
            color: themelist.getCurrentAccentColor(),
            trailColor: '#eee',
            trailWidth: 10,
            svgStyle: {
                height: "85px",
                width: "85px"
            }
        });
        bar.animate(fraction, {
            duration: 250,
            step: function (state, circle) {
                circle.setText(parseInt(element.getAttribute("data-value")) + textToAdd);
            }
        });
    },

    renderProgressBars: function () {
        var element = document.querySelector("#progressbar_graph");
        var fraction = parseInt(element.getAttribute("data-value")) / 100;
        this.showProgressBar(element, fraction, " %");

        element = document.querySelector("#progressbar_graph_attendance");
        fraction = parseInt(element.getAttribute("data-value")) / element.getAttribute("data-total");
        this.showProgressBar(element, fraction, " min(s)");

        element = document.querySelector("#progressbar_graph_replay");
        if (element) { // case of External provider
            fraction = parseInt(element.getAttribute("data-value")) / 100;
            this.showProgressBar(element, fraction, " %");
        }

        element = document.querySelector("#progressbar_graph_replay_attendance");
        if (element) { // case of External provider
            fraction = parseInt(element.getAttribute("data-value")) / element.getAttribute("data-total");
            this.showProgressBar(element, fraction, " min(s)");
        }

        // element = document.querySelector("#progressbar_graph_liveandreplay");
        // fraction = parseInt(element.getAttribute("data-value")) / 100;
        // this.showProgressBar(element, fraction, " %");
        //
        // element = document.querySelector("#progressbar_graph_liveandreplay_attendance");
        // fraction = parseInt(element.getAttribute("data-value")) / element.getAttribute("data-total");
        // this.showProgressBar(element, fraction, " min(s)");
    },

    showStudentsReplayGraph: function (student) {
        var replayByStudents = [];
        if (student.recordingViews.length > 0) {
            var startTime = this.state.sessionAndAttendanceDetailSummary.getSessionStartTime();
            var totalSessionObject = {
                "startTime": moment(startTime),
                "endTime": moment(startTime).add(this.state.sessionAndAttendanceDetailSummary.getRecordingDuration() / 1000, "seconds")
            };
            replayByStudents.push(
                <SkilltronUI.view.PercentageAndTiming
                    studentSessionTimings={student.replayAnalytics.analytics}
                    key={"replay_" + student.userId}
                    highlightSessionActiveTime={true}
                    sessionTimings={totalSessionObject}
                    id={"replay_" + student.userId} />
            );
        }

        return (student.replayAnalytics.totalViewedDuration === 0 ? "-" :
            <div className="total-class-ctr" key={student.userId}>
                {S.getLocaleText("analyticsView.sessionAnalytics.percentageAndTiming.minutes").format(this.getMinutesForSeconds(student.replayAnalytics.totalViewedDuration).toFixed(0))}
                {/*<div className="class-duration-ctr">
                    {replayByStudents}
                </div>*/}
            </div>
        );

    },

    showStudentsAttendancePercentageGraph: function (student) {
        //To show ProgressBar for student
        var allTeacherSessionDurationLogs = this.state.sessionAndAttendanceDetailSummary.getClassDurationLogs();
        var presentStudent = student;
        var attendedSessionsByStudent = [];
        var identifier = presentStudent.userId;
        var studentParticipationInfo = presentStudent.participationLogs;
        var totalSessionForAStudentInSeconds = 0;

        studentParticipationInfo.map(function (studentParticipationLog, i) {
            var currentSessionsDeliveryId = studentParticipationLog.sessionDeliveryId;
            totalSessionForAStudentInSeconds += this.getSessionAttendanceOfAStudent(studentParticipationLog);
            for (var count = 0; count < allTeacherSessionDurationLogs.length; count++) {
                var currentSessionTeacherDurationLog = allTeacherSessionDurationLogs[count];

                if (currentSessionsDeliveryId === currentSessionTeacherDurationLog.sessionDeliveryId) {

                    var totalSessionTimeInSeconds = this.getTimeDifferenceInSeconds(currentSessionTeacherDurationLog.durationLog.startTime, currentSessionTeacherDurationLog.durationLog.endTime);
                    if (totalSessionTimeInSeconds > 0) {

                        var totalSessionObject = {
                            "startTime": currentSessionTeacherDurationLog.durationLog.startTime,
                            "endTime": currentSessionTeacherDurationLog.durationLog.endTime
                        };
                        attendedSessionsByStudent.push(
                            <SkilltronUI.view.PercentageAndTiming
                                studentSessionTimings={studentParticipationLog.participationDurationLogs}
                                key={currentSessionsDeliveryId}
                                highlightSessionActiveTime={true}
                                sessionTimings={totalSessionObject}
                                id={(currentSessionsDeliveryId + identifier.toString()).toString()} />
                        );
                    }

                    break;
                }
            }
        }, this);

        return ( totalSessionForAStudentInSeconds === 0 ? "-" :
            <div className="total-class-ctr" key={identifier}>
                {S.getLocaleText("analyticsView.sessionAnalytics.percentageAndTiming.minutes").format(this.getMinutesForSeconds(totalSessionForAStudentInSeconds).toFixed(0))}
                {/*<div className="class-duration-ctr">
                    {attendedSessionsByStudent}
                </div> */}
            </div>
        );
    },

    exportSessionHighlights: function () {
        this.setState({ isDownloading: true });
        var columnsForStudents = this.getColumnsForStudents(), dataModel = this.state.sessionAndAttendanceDetailSummary;

        var liveAndReplayAttendedStudents = dataModel.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.LIVE_AND_REPLAY);
        var liveOnlyAttended = dataModel.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.LIVE_ONLY);
        var replayOnlyAttended = dataModel.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.REPLAY_ONLY);
        var liveNorReplayAttended = dataModel.getStudents(Skilltron.model.analytics.AttendanceReport.AttendanceStatus.NONE);

        var totalReplayDuration = this.state.sessionAndAttendanceDetailSummary.getData().recordingDuration / 1000;
        var excelColumns = columnsForStudents.map(function (column, index) {
            var fieldDisplayName = column.name;
            if (column.key === "attendance") {
                fieldDisplayName = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.attendedFor");
            }
            if (column.key === "replayDuration") {
                fieldDisplayName = S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.replayAttendedFor");
            }
            return {
                fieldName: column.key,
                fieldDisplayName: fieldDisplayName
            };
        });

        var totalClassDuration = 0, excelRows = [];

        liveAndReplayAttendedStudents.forEach(function (activeStudent, index) {
            var participantObject = {
                attendance: "-",
                liveParticipationPercentage: "-",
                replayDuration: "-",
                replayParticipationPercentage: "-",
                duration: "-"
            };
            var liveDetail = this.getLiveClassAttendedDetail(activeStudent);
            totalClassDuration = liveDetail.totalSessionDuration;
            participantObject.userName = activeStudent.userName;
            participantObject.displayName = activeStudent.displayName;
            participantObject.attendance = liveDetail.attendance;
            participantObject.liveParticipationPercentage = liveDetail.liveParticipationPercentage;
            participantObject.duration = liveDetail.duration;
            var replayViewedInMins = this.getMinutesForSeconds(activeStudent.replayAnalytics.totalViewedDuration);
            participantObject.replayDuration = Math.round(replayViewedInMins);
            participantObject.replayParticipationPercentage = ((activeStudent.replayAnalytics.totalViewedDuration / totalReplayDuration) * 100).toFixed(0) + "%";
            this.getMetaDataList().forEach(function (field) {
                participantObject[field.fieldKey] = activeStudent[field.fieldKey]
            });
            excelRows.push(participantObject);
        }, this);

        liveOnlyAttended.forEach(function (activeStudent, index) {
            var participantObject = {
                attendance: "-",
                liveParticipationPercentage: "-",
                replayDuration: "-",
                replayParticipationPercentage: "-",
                duration: "-"
            };
            var liveDetail = this.getLiveClassAttendedDetail(activeStudent);
            if (totalClassDuration === 0) {
                totalClassDuration = liveDetail.totalSessionDuration;
            }
            participantObject.userName = activeStudent.userName;
            participantObject.displayName = activeStudent.displayName;
            participantObject.attendance = liveDetail.attendance;
            participantObject.liveParticipationPercentage = liveDetail.liveParticipationPercentage;
            participantObject.duration = liveDetail.duration;
            this.getMetaDataList().forEach(function (field) {
                participantObject[field.fieldKey] = activeStudent[field.fieldKey]
            });
            this.props.moduleData.discoverabilityData.moduleAttributeValues.forEach(function(attribute){
                if(attribute.attributeValue){
                    participantObject[attribute.attributeName] = attribute.attributeValue;
                }
            });

            excelRows.push(participantObject);

        }, this);
        replayOnlyAttended.forEach(function (activeStudent, index) {
            var participantObject = {
                attendance: "-",
                liveParticipationPercentage: "-",
                replayDuration: "-",
                replayParticipationPercentage: "-",
                duration: "-"
            };
            participantObject.userName = activeStudent.userName;
            participantObject.displayName = activeStudent.displayName;
            var replayViewedInMins = this.getMinutesForSeconds(activeStudent.replayAnalytics.totalViewedDuration);
            participantObject.replayDuration = Math.round(replayViewedInMins);
            participantObject.replayParticipationPercentage = ((activeStudent.replayAnalytics.totalViewedDuration / totalReplayDuration) * 100).toFixed(0) + "%";
            this.getMetaDataList().forEach(function (field) {
                participantObject[field.fieldKey] = activeStudent[field.fieldKey]
            });
            this.props.moduleData.discoverabilityData.moduleAttributeValues.forEach(function(attribute){                
                if(attribute.attributeValue){
                    participantObject[attribute.attributeName] = attribute.attributeValue;
                }
            });

            excelRows.push(participantObject);
        }, this);
        liveNorReplayAttended.forEach(function (activeStudent, index) {
            var participantObject = {
                attendance: "-",
                liveParticipationPercentage: "-",
                replayDuration: "-",
                replayParticipationPercentage: "-",
                duration: "-"
            };
            participantObject.userName = activeStudent.userName;
            participantObject.displayName = activeStudent.displayName;
            this.getMetaDataList().forEach(function (field) {
                participantObject[field.fieldKey] = activeStudent[field.fieldKey]
            });
            this.props.moduleData.discoverabilityData.moduleAttributeValues.forEach(function(attribute){                
                if(attribute.attributeValue){
                    participantObject[attribute.attributeName] = attribute.attributeValue;
                }
            });
            excelRows.push(participantObject);
        }, this);
        excelColumns.push(
            {
                fieldName: "liveParticipationPercentage",
                fieldDisplayName: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.participationPercentage")
                    .format(this.getMinutesForSeconds(totalClassDuration).toFixed(0))
            },
            {
                fieldName: "duration",
                fieldDisplayName: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.fromTo")
            }
        );
        if (!this.props.isExternalProvider) {
            excelColumns.push({
                fieldName: "replayParticipationPercentage",
                fieldDisplayName: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.replayParticipationPercentage")
                    .format(this.getMinutesForSeconds(totalReplayDuration).toFixed(0))
            });
        }

        this.props.moduleData.discoverabilityData.moduleAttributeValues.forEach(function(attribute){
            if(attribute.attributeValue){
                excelColumns.push({
                    fieldName: attribute.attributeName,
                    fieldDisplayName: attribute.attributeName
                });
            }            
        });

        // Sort excel rows by displayName
        excelRows.sort(function (r1, r2) {
            return r1.displayName.toLowerCase() > r2.displayName.toLowerCase() ? 1 : (r1.displayName.toLowerCase() < r2.displayName.toLowerCase() ? -1 : 0);
        });

        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows,
            workSheetName: "SessionAttendanceReport"
        };

        var me = this;
        var exportSessionAttendanceReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("LiveSessionAttendanceReport", moment(new Date()).format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({ isDownloading: false });
            }
        });
        exportSessionAttendanceReport.submitRequest({ responseType: "arraybuffer" });
    },
    getLiveClassAttendedDetail: function (activeStudent) {
        var sessionsTiming = [];
        var sessionAttendanceOfStudent = 0, totalSessionDuration = 0;
        if(this.props.isExternalProvider){ //For external providers we dont have delivery log id, so adding up total duration with all chunks
            this.state.sessionAndAttendanceDetailSummary.getClassDurationLogs().forEach(function (classDuration, j) {
                totalSessionDuration += this.getTimeDifferenceInSeconds(classDuration.durationLog.startTime, classDuration.durationLog.endTime);
            }, this);
        }
        activeStudent.participationLogs.forEach(function (log, i) {
            sessionAttendanceOfStudent += this.getMinutesForSeconds(this.getSessionAttendanceOfAStudent(log));
            if(!this.props.isExternalProvider) {
                this.state.sessionAndAttendanceDetailSummary.getClassDurationLogs().forEach(function (classDuration, j) {
                    if (log.sessionDeliveryId === classDuration.sessionDeliveryId) {
                        totalSessionDuration += this.getTimeDifferenceInSeconds(classDuration.durationLog.startTime, classDuration.durationLog.endTime);
                    }
                }, this);
            }
            log.participationDurationLogs.forEach(function (participationDurationLog, k) {
                var currentSessionDuration = this.getTimeDifferenceInSeconds(participationDurationLog.startTime, participationDurationLog.endTime);
                if (currentSessionDuration > 0) {
                    sessionsTiming.push(
                        this.getLocalTime(participationDurationLog.startTime) + " - " + this.getLocalTime(participationDurationLog.endTime)
                    );
                }
            }, this);

        }, this); 
        var attendedPercentage = Math.round((sessionAttendanceOfStudent / this.getMinutesForSeconds(totalSessionDuration)) * 100);
        var completionPercentage = this.props.user.getLiveModuleCompletionThreshold();
        if(attendedPercentage >= completionPercentage){
            attendedPercentage = 100;
        }
        return {
            attendance: sessionAttendanceOfStudent.toFixed(0),
            liveParticipationPercentage: ((sessionAttendanceOfStudent / this.getMinutesForSeconds(totalSessionDuration)) * 100).toFixed(0) + "%",
            totalSessionDuration: totalSessionDuration,
            duration: sessionsTiming.join(", ")
        }
    },

    renderOneDetailedGraphRow: function (columns, type, title) {
        var oneColumnDetail = [];

        columns.forEach(function (column, index) {
            oneColumnDetail.push(
                <div className={"graph-ctr graph-" + index} key={"graph" + type + index}>
                    <div className="col-xs-12 break-long-text details row-item graph">
                        {column.display}
                    </div>
                </div>
            );
        }, this);
        return (<div className={"{0} break-long-text row-item column".format(this.props.isExternalProvider ? "col-xs-12" : "col-xs-6")}>
            <div className="col-xs-12 break-long-text heading row-item">
                {title}
            </div>
            <div className="col-xs-12 break-long-text row-item">
                {oneColumnDetail}
            </div>
        </div>);
    },

    addAppIconAndTextHeading: function (text, iconCls) {
        return (
            <div className="list-item-heading">
                <AppIcon iconCls={iconCls} />
                <span className={"list-item-text"}>{text}</span>
            </div>
        );
    },

    getSessionAttendanceOfAStudent: function (student) {
        var sessionAttendanceOfStudent = 0;
        student.participationDurationLogs.forEach(function (duration, index) {
            sessionAttendanceOfStudent += this.getTimeDifferenceInSeconds(duration.startTime, duration.endTime);
        }, this);
        return sessionAttendanceOfStudent;
    },

    getColumnsForStudents: function () {
        var me = this;
        var columnConfig = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text  username half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "displayName",
                name: S.getLocaleText("common.userFullName"),
                cls: "break-long-text half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.displayName)
                }
            },
            {
                key: "attendance",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.attendedForColumnHeading"),
                cls: "percentage-graph half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (student) {
                    return me.showStudentsAttendancePercentageGraph(student);
                }
            }
        ];

        if (!this.props.isExternalProvider) {
            columnConfig.push({
                key: "replayDuration",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.replayHeading"),
                cls: " percentage-graph half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (student) {
                    return me.showStudentsReplayGraph(student);
                }
            });
        }

        this.getMetaDataList().forEach(function (field) {
            columnConfig.push({
                key: field.fieldKey,
                name: field.fieldName,
                cls: " break-long-text heading half-string-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            });
        });

        return columnConfig;

    },

    getTimeDifferenceInSeconds: function (startTime, endTime) {
        var t1 = moment(startTime);
        var t2 = moment(endTime);
        return t2.diff(t1, "seconds");
    },

    getMinutesForSeconds: function (seconds) {
        // return parseFloat(moment.duration(seconds * 1000).asMinutes().toFixed(1));
        return Math.round(moment.duration(seconds * 1000).asMinutes()); // we are rounding off in all analytics sync for v1,v2 and external providers
    },

    getLocalTime: function (time) {
        return moment(time).format("HH:mm");
    },

    getAndMergeUserDefinedFieldsOfUsers: function (userIdArrays, sessionAndAttendanceDetails) {
        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIdArrays),
            callback: function (response) {
                var data = JSON.parse(response);
                var metaDataList = me.getMetaDataList();
                sessionAndAttendanceDetails.sessionParticipants.forEach(function (participant) {
                    if (!participant.isGuest) {
                        data.forEach(function (user) {
                            if (user.userId === participant.userId) {
                                user.userDefinedFields.forEach(function (metaField) {
                                    participant[Skilltron.model.UserDefinedField.getFormattedFieldKey(metaField.fieldName)] = metaField.fieldValue;
                                })
                            }
                        });
                    } else {
                        metaDataList.forEach(function (metaField) {
                            participant[metaField.fieldKey] = '-'
                        });
                    }
                });
                me.setState({
                    udfLoaded: true
                });
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },

    getMetaDataList: function () {
        return this.props.user.organizationalMetaDataFields.map(function (field) {
            return {
                fieldName: field.fieldName,
                fieldKey: Skilltron.model.UserDefinedField.getFormattedFieldKey(field.fieldName),
                fieldId: field.fieldId
            };
        });
    }

});
