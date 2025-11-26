
// TODO: Check and remove this class
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.SessionAttendanceReportOfStudents = React.createClass({

    propTypes: {
        attendance: React.PropTypes.object.isRequired
    },

    getInitialState: function () {
        return {
            hideInactiveStudents: false,
            isDownloading: false
        };
    },

    render: function () {
        var toRenderForInactiveStudents, toRenderForActiveStudents = (
            <div className="empty-students col-xs-12 col-lg-offset-1 col-lg-10 text-center">
                {S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.emptyMessagePresentStudents")}
            </div>
        );
        var currentSessionStudentsAttendanceDetails = this.props.attendance;
        var activeStudents = [], inActiveStudents = [];
        currentSessionStudentsAttendanceDetails.sessionParticipants.forEach(function (currentStudent, i) {
            currentSessionStudentsAttendanceDetails.classDurationLogs.forEach(function (currentClassDuration, index) {
                if (currentStudent.participationLogs.length > 0 && currentStudent.participationLogs.length < currentSessionStudentsAttendanceDetails.classDurationLogs.length) {
                    var isSessionDeliveryIdAvailable = currentStudent.participationLogs.findIndex(function (arr) {
                        return arr.sessionDeliveryId === currentClassDuration.sessionDeliveryId;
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
        currentSessionStudentsAttendanceDetails.sessionParticipants.forEach(function (student, index) {
            if (student.participationLogs.length === 0) {
                student.identifier = index;
                student.displayName = student.firstName + " " + student.lastName;
                inActiveStudents.push(student);
            } else {
                student.identifier = index;
                student.displayName = student.firstName + " " + student.lastName;
                activeStudents.push(student);
            }
        });
        var inActiveStudentsCount = inActiveStudents.length, activeStudentsCount = activeStudents.length;
        var columns = this.getColumnsForActiveStudent();
        var columnsForInactiveStudents = this.getColumnsForInactiveStudents();
        var showOrHideInactiveStudents = {
            transform: "translate3d(0,0,0)"
        };
        var rotateAngle = {
            transform: "rotate(180deg)"
        };
        if (inActiveStudentsCount > 0) {
            if (this.state.hideInactiveStudents) {
                rotateAngle = {
                    transform: "rotate(0deg)"
                };
                showOrHideInactiveStudents = {
                    transform: "translate3d(0,-1000px,0)"
                };
            }
            toRenderForInactiveStudents = (
                <div>
                    <div className="col-lg-offset-1 col-lg-10 col-xs-12 inactive-heading">
                        {S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.inActiveStudentsTitle")}
                        <div className="inactive-count">
                            {inActiveStudentsCount}
                        </div>
                        <div className="inactive-count-icon" onClick={this.hideInactiveStudents}
                             style={rotateAngle}>
                            <AppIcon iconCls="icon-dropdown"/>
                        </div>
                    </div>
                    <div className="animate-wrapper" style={showOrHideInactiveStudents}>
                        <SkilltronUI.util.SearchWidget key={"absentStudents"}
                                                       nonSelectable={true}
                                                       rowsData={inActiveStudents}
                                                       columns={columnsForInactiveStudents}
                                                       identifierColumn="identifier"
                                                       ctrCls={"session-analytics-attendance-list inactive col-lg-offset-1 col-lg-10 col-xs-12 display-details"}
                                                       editable={false}
                                                       deletable={false}
                                                       searchable={false}
                                                       hideBottomButtons={true}
                                                       sortColumn="displayName"
                                                       sortOrder="asc"/>
                    </div>
                </div>
            );
        }
        if (activeStudentsCount > 0) {
            toRenderForActiveStudents = (
                <SkilltronUI.util.SearchWidget key={"presentStudents"}
                                               nonSelectable={true}
                                               rowsData={activeStudents}
                                               columns={columns}
                                               title={S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.activeStudentsTitle")}
                                               identifierColumn="identifier"
                                               ctrCls="session-analytics-attendance-list col-lg-offset-1 col-lg-10 col-xs-12 "
                                               editable={false}
                                               deletable={false}
                                               searchable={false}
                                               hideBottomButtons={true}
                                               sortColumn="displayName"
                                               sortOrder="asc">
                </SkilltronUI.util.SearchWidget>
            );
        }
        var exportButtonCls = Heuristix.support.os.ios || activeStudents.length === 0 ? " hide" : "";
        return (
            <div className="student-details-ctr">
                {toRenderForActiveStudents}
                {toRenderForInactiveStudents}
                <div className="buttons-ctr hidden-xs">
                    <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.export"}
                               buttonCls={"session-analytics-export-btn" + exportButtonCls}
                               disabled={this.state.isDownloading}
                               clickHandler={this.exportSessionHighlights.bind(this, activeStudents)}
                               buttonIconCls="icon-publish"/>
                </div>
            </div>
        );
    },

    getColumnsForActiveStudent: function () {
        var me = this;
        return [
            {
                key: "userName",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.studentUserNameColumnHeading"),
                cls: "col-sm-2 col-xs-6 break-long-text heading username",
                sortable: false,
                searchable: false,
                filterable: false
            },
            {
                key: "displayName",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.studentDisplayNameColumnHeading"),
                cls: "col-sm-3 col-xs-6 break-long-text heading",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "attendance",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.attendedForColumnHeading"),
                cls: "col-sm-7 col-xs-12 heading percentage-graph",
                sortable: false,
                searchable: false,
                filterable: false,
                renderer: function (student) {
                    return me.showStudentsAttendancePercentageGraph(student);
                }
            }
        ];
    },

    getColumnsForInactiveStudents: function () {
        return [
            {
                key: "userName",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.studentUserNameColumnHeading"),
                cls: "col-sm-2 col-xs-6 break-long-text heading username",
                sortable: false,
                searchable: false,
                filterable: false
            },
            {
                key: "displayName",
                name: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.studentDisplayNameColumnHeading"),
                cls: "col-sm-3 col-xs-6  break-long-text heading",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            }
        ];
    },

    showStudentsAttendancePercentageGraph: function (student) {
        var allClassDurations = this.props.attendance.classDurationLogs;
        var presentStudent = student;
        var totalPercentageAndTiming = [];
        var identifier = presentStudent.userId;
        var studentParticipationInfo = presentStudent.participationLogs;
        var sessionAttendanceOfStudent = 0;
        studentParticipationInfo.map(function (student, i) {
            var sessionDeliverId = student.sessionDeliveryId;
            sessionAttendanceOfStudent += this.getSessionAttendanceOfAStudent(student);
            for (var count = 0; count < allClassDurations.length; count++) {
                var classDuration = allClassDurations[count];
                if (sessionDeliverId === classDuration.sessionDeliveryId) {
                    var totalSessionTime = this.getTimeDifferenceInSeconds(classDuration.durationLog.startTime, classDuration.durationLog.endTime);
                    if (totalSessionTime > 0) {
                        totalSessionTime = {
                            "startTime": classDuration.durationLog.startTime,
                            "endTime": classDuration.durationLog.endTime
                        };
                        totalPercentageAndTiming.push(
                            <SkilltronUI.view.PercentageAndTiming
                                studentSessionTimings={student.participationDurationLogs}
                                key={sessionDeliverId}
                                highlightSessionActiveTime={true}
                                sessionTimings={totalSessionTime}
                                id={(sessionDeliverId + identifier.toString()).toString()}/>
                        );
                    }
                    break;
                }
            }
        }, this);

        return (
            <div className="total-class-ctr" key={identifier}>
                {S.getLocaleText("analyticsView.sessionAnalytics.percentageAndTiming.minutes").format(this.getMinutesForSeconds(sessionAttendanceOfStudent).toFixed(0))}
                <div className="class-duration-ctr">
                    {totalPercentageAndTiming}
                </div>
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

    exportSessionHighlights: function (activeStudents) {
        this.setState({isDownloading: true});
        var excelColumns = this.getColumnsForActiveStudent().map(function (column, index) {
            return {
                fieldName: column.key,
                fieldDisplayName: column.key === "attendance" ? S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.attendedFor") : column.name
            };
        });

        var totalClassDuration = 0;

        var excelRows = activeStudents.map(function (activeStudent, index) {
            var sessionsTiming = [];
            var sessionAttendanceOfStudent = 0, totalSessionDuration = 0;
            activeStudent.participationLogs.forEach(function (log, i) {
                sessionAttendanceOfStudent += this.getMinutesForSeconds(this.getSessionAttendanceOfAStudent(log));
                this.props.attendance.classDurationLogs.forEach(function (classDuration, j) {
                    if (log.sessionDeliveryId === classDuration.sessionDeliveryId) {
                        totalSessionDuration += this.getTimeDifferenceInSeconds(classDuration.durationLog.startTime, classDuration.durationLog.endTime);
                    }
                }, this);
                log.participationDurationLogs.forEach(function(participationDurationLog,k){
                    var currentSessionDuration = this.getTimeDifferenceInSeconds(participationDurationLog.startTime, participationDurationLog.endTime);
                    if (currentSessionDuration > 0) {
                        sessionsTiming.push(
                            this.getLocalTime(participationDurationLog.startTime) + " - " + this.getLocalTime(participationDurationLog.endTime)
                        );
                    }
                },this);

            }, this);
            totalClassDuration = totalSessionDuration;

            return {
                userName: activeStudent.userName,
                displayName: activeStudent.firstName + " " + activeStudent.lastName,
                attendance: sessionAttendanceOfStudent.toFixed(0),
                participationPercentage: ( (sessionAttendanceOfStudent / this.getMinutesForSeconds(totalSessionDuration)) * 100 ).toFixed(0) + "%",
                duration: sessionsTiming.join(", ")
            };
        }, this);

        excelColumns.push(
            {
                fieldName: "participationPercentage",
                fieldDisplayName: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.participationPercentage").format(this.getMinutesForSeconds(totalClassDuration).toFixed(0))
            },
            {
                fieldName: "duration",
                fieldDisplayName: S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.exportOption.fromTo")
            }
        );

        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows.sort(function (student1, student2) {
                var nameA = student1.displayName.toUpperCase();
                var nameB = student2.displayName.toUpperCase();
                if (nameA < nameB) {
                    return -1;
                }
                if (nameA > nameB) {
                    return 1;
                }
                return 0;
            }),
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
                var fileName = "{0}-{1}.xlsx".format("SessionAttendanceReportOfStudents", moment(new Date()).format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        exportSessionAttendanceReport.submitRequest({responseType: "arraybuffer"});
    },

    getTimeDifferenceInSeconds: function (startTime, endTime) {
        var t1 = moment(startTime);
        var t2 = moment(endTime);
        return t2.diff(t1, "seconds");
    },

    getLocalTime: function (time) {
        return moment(time).format("HH:mm");
    },

    getMinutesForSeconds: function (seconds) {
        return parseFloat(moment.duration(seconds * 1000).asMinutes().toFixed(1));
        /*return Math.round(moment.duration(seconds * 1000).asMinutes());*/
    },

    hideInactiveStudents: function () {
        this.setState({hideInactiveStudents: !this.state.hideInactiveStudents},
            function () {
                var element = document.querySelector(".inactive");
                if (this.state.hideInactiveStudents) {
                    setTimeout(function () {
                        element.style.display = "none";
                    }, 250);
                } else {
                    setTimeout(function () {
                        element.style.display = "block";
                    }, 200);
                }
            });
    }
});
