Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.parent");

SkilltronUI.view.parent.StudentAnalyticsTableView = React.createClass({

    propTypes: {
        studentAnalyticsData: React.PropTypes.any
    },

    getDefaultProps: function () {
        studentAnalyticsData:[]
    },

    render: function () {
        var rowData = [];
        if (this.props.studentAnalyticsData.length > 0) {
            this.props.studentAnalyticsData.forEach(function (studentData, i) {
                var progressBarHtml = "";
                var activityProgressBarHtml = "";
                if (studentData.totalLiveClases > 0) {
                    progressBarHtml = <SkilltronUI.view.LiveClassCompletionProgressBar
                        completionCount={studentData.attendedLiveClases}
                        totalCount={studentData.totalLiveClases} prefixName="class"
                        identifier={"key" + i}/>
                }
                else {
                    progressBarHtml = S.getLocaleText("parentStudentsView.noLiveClass");
                }
                if (studentData.totalHomeActivities) {
                    activityProgressBarHtml = <SkilltronUI.view.HomeActivityCompletionProgressBar
                        completionCount={studentData.completedHomeActivities}
                        totalCount={studentData.totalHomeActivities} prefixName="activity"
                        identifier={"activitykey" + i}/>
                }
                else {
                    activityProgressBarHtml = S.getLocaleText("parentStudentsView.noActivities");
                }
                rowData.push(<tr key={"row" + i}>
                    <td>{studentData.programName}</td>
                    <td>{studentData.courseName}</td>
                    <td>
                        {progressBarHtml}
                    </td>
                    <td>{activityProgressBarHtml}</td>
                </tr>);
            });

        }
        return (
            <table className={"table table-bordered student-analytics-table"}>
                <thead>
                <tr>
                    <th>{S.getLocaleText("parentStudentsView.program")}</th>
                    <th>{S.getLocaleText("parentStudentsView.course")}</th>
                    <th>{S.getLocaleText("parentStudentsView.liveClassAttendance")}</th>
                    <th>{S.getLocaleText("parentStudentsView.homeActivityCompletion")}</th>
                </tr>
                </thead>
                <tbody>
                {
                    rowData
                }
                </tbody>
            </table>
        );
    }
});
