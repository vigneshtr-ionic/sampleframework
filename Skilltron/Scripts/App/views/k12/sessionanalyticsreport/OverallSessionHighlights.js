Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.OverallSessionHighlights = React.createClass({

    propTypes: {
        session: React.PropTypes.object.isRequired
    },

    render: function () {
        var sessionDetails = this.props.session;
        var allClassDurations = [], totalPercentageAndTiming = [];
        var totalClassTiming = 0;
        var activeStudents = [], inActiveStudents = [];
        sessionDetails.sessionParticipants.forEach(function (sessionParticipant, index) {
            if (sessionParticipant.participationLogs.length === 0) {
                sessionParticipant.identifier = index;
                inActiveStudents.push(sessionParticipant);
            } else {
                sessionParticipant.identifier = index;
                activeStudents.push(sessionParticipant);
            }
        });
        var totalStudents = sessionDetails.studentCount;
        var overallAttendancePercentageCount = (activeStudents.length / totalStudents) * 100;
        var averageParticipationTimeCount = 0;

        sessionDetails.classDurationLogs.forEach(function (time, index) {
            var identifier = time.sessionDeliveryId.toString();
            var currentSessionDuration = this.getTimeDifferenceInSeconds(time.durationLog.startTime, time.durationLog.endTime);
            totalClassTiming += currentSessionDuration;
            /*Constraint from showing class timing less than 1 min*/
            if (currentSessionDuration > 0) {
                var teacherSessionTiming = {
                    "startTime": time.durationLog.startTime,
                    "endTime": time.durationLog.endTime
                };
                totalPercentageAndTiming.push(
                    <SkilltronUI.view.PercentageAndTiming sessionTimings={teacherSessionTiming} key={index}
                                                          id={identifier}
                                                          showClassDuration={true}/>
                )
            }
        }, this);

        /*Calculating average participation count*/
        activeStudents.forEach(function (student) {
            student.participationLogs.forEach(function (individualTime) {
                individualTime.participationDurationLogs.forEach(function (participation) {
                    averageParticipationTimeCount += this.getTimeDifferenceInSeconds(participation.startTime, participation.endTime);
                }, this);
            }, this);
        }, this);
        averageParticipationTimeCount = this.getMinutesForSeconds(averageParticipationTimeCount);
        totalClassTiming = this.getMinutesForSeconds(totalClassTiming).toFixed(0);
        averageParticipationTimeCount = activeStudents.length > 0 ? Math.round(averageParticipationTimeCount / activeStudents.length) : 0;
        allClassDurations.push(
            <div className="total-class-ctr" key="total-class">
                {totalClassTiming + " min(s)"}
                <div className="class-duration-ctr">
                    {totalPercentageAndTiming}
                </div>
            </div>
        );
        var attendancePercentage = [];
        attendancePercentage.push(
            <div className="progressbar-item circle" key={new Date().valueOf()}>
                <div id={"progressbar_graph"} className="progress-circle"
                     data-value={overallAttendancePercentageCount}/>
            </div>
        );

        var averageParticipation = [];
        averageParticipation.push(
            <div className="progressbar-item circle" key={new Date().valueOf()}>
                <div id={"progressbar_graph_attendance"} className="progress-circle"
                     data-value={averageParticipationTimeCount} data-total={totalClassTiming}/>
            </div>
        );
        var deliveredOn = moment(sessionDetails.deliveredOn).format("Do MMM, ddd [at] h:mm A");
        var rows = [
            {
                identifier: 0,
                title: this.addAppIconAndTextHeading(S.getLocaleText("common.class"), "", "icon-classwork"),
                display: (
                    <span>
                        {sessionDetails.classDescription}
                        <br/> {" (under {0} > {1} > {2} )".format(sessionDetails.courseName, sessionDetails.lessonName, sessionDetails.topicName)}
                    </span>)
            },
            {
                identifier: 1,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.deliveredBy"), "", "icon-delivered-by"),
                display: sessionDetails.deliveredBy
            },
            {
                identifier: 2,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.deliveredOn"), "", "icon-schedule"),
                display: deliveredOn
            },
            {
                identifier: 3,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.classDuration"), "", "icon-class-duration"),
                display: allClassDurations
            }
        ];
        var lastRow = [
            {
                identifier: 0,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.attedancePercentage"), "", "icon-attendance-overall"),
                display: attendancePercentage
            },
            {
                identifier: 1,
                title: this.addAppIconAndTextHeading(S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.participationPercentage"), "", "icon-attendance-overall"),
                display: averageParticipation
            }
        ];
        return (
            <div className="session-details-ctr">
                <div
                    className="col-lg-offset-2 col-lg-8 col-md-offset-0 col-md-12 col-xs-offset-0 col-xs-12 attendance-analytics">
                    {this.renderDetailedRows(rows)}
                    <div className="data-row">
                        <div className="attendance-graph-ctr">
                            {this.renderOneDetailedGraphRow(lastRow)}
                        </div>
                    </div>
                </div>
            </div>
        );
    },

    componentDidMount: function () {
        this.overallAttendanceProgressBar();
        this.averageParticipationProgressBar();
    },

    renderDetailedRows: function (rows) {
        var oneDetailedRow = [];
        rows.forEach(function (row, index) {
            oneDetailedRow.push(
                <div className="data-row" key={index}>
                    <div className="col-xs-12 col-sm-offset-1 col-sm-4 break-long-text heading row-item">
                        {row.title}
                    </div>
                    <div className="col-xs-12 col-sm-7 break-long-text details row-item">
                        {row.display}
                    </div>
                </div>
            );
        }, this);
        return oneDetailedRow;
    },

    renderOneDetailedGraphRow: function (columns) {
        var oneColumnDetail = [];
        columns.forEach(function (column, index) {
            oneColumnDetail.push(
                <div className={"graph-ctr graph-" + index} key={index}>
                    <div className="col-xs-12 break-long-text heading row-item">
                        {column.title}
                    </div>
                    <div className="col-xs-12 break-long-text details row-item graph">
                        {column.display}
                    </div>
                </div>
            );
        }, this);
        return oneColumnDetail;
    },

    addAppIconAndTextHeading: function (text, textCls, iconCls) {
        return (
            <div className="list-item-heading">
                <AppIcon iconCls={iconCls}/>
                <span className={"list-item-text " + textCls}>{text}</span>
            </div>
        );
    },

    overallAttendanceProgressBar: function () {
        var element = document.querySelector("#progressbar_graph");
        var bar = new ProgressBar.Circle(element, {
            strokeWidth: 10,
            easing: 'easeInOut',
            duration: 1400,
            color: '#6e6eb4',
            trailColor: '#eee',
            trailWidth: 10,
            svgStyle: {
                height: "85px",
                width: "85px"
            }
        });

        var fraction = parseInt(element.getAttribute("data-value")) / 100;
        bar.animate(fraction, {
            duration: 250,
            step: function (state, circle) {
                circle.setText(parseInt(element.getAttribute("data-value")) + "%");
            }
        });
    },

    averageParticipationProgressBar: function () {
        var element = document.querySelector("#progressbar_graph_attendance");
        var bar = new ProgressBar.Circle(element, {
            strokeWidth: 10,
            easing: 'easeInOut',
            duration: 1400,
            color: '#6e6eb4',
            trailColor: '#eee',
            trailWidth: 10,
            svgStyle: {
                height: "85px",
                width: "85px"
            }
        });

        var fraction = parseInt(element.getAttribute("data-value")) / element.getAttribute("data-total");
        bar.animate(fraction, {
            duration: 250,
            step: function (state, circle) {
                circle.setText(parseInt(element.getAttribute("data-value")) + " min(s)");
            }
        });
    },

    getLocalTime: function (time) {
        return moment(time).format("HH:mm");
    },

    getTimeDifferenceInSeconds: function (startTime, endTime) {
        var t1 = moment(startTime);
        var t2 = moment(endTime);
        return t2.diff(t1, "seconds");
    },

    getMinutesForSeconds: function (seconds) {
        return parseFloat(moment.duration(seconds * 1000).asMinutes().toFixed(1));
        /*return Math.round(moment.duration(seconds * 1000).asMinutes());*/
    }

});
