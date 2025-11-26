Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.PercentageAndTiming = React.createClass({
    propTypes: {
        showClassDuration: React.PropTypes.bool, /*For both student and teacher*/
        showIndividualSessionDuration: React.PropTypes.bool, /*For both student and teacher*/
        highlightSessionActiveTime: React.PropTypes.bool, /*For Student only*/
        id: React.PropTypes.string.isRequired,
        studentSessionTimings: React.PropTypes.array, /*For Student only*/
        sessionTimings: React.PropTypes.object.isRequired /*For both student and teacher*/
    },

    getDefaultProps: function () {
        return {
            showClassDuration: false,
            showIndividualSessionDuration: false,
            highlightSessionActiveTime: false,
            studentSessionTimings: []
        };
    },

    render: function () {
        var timingDetails;
        var individualClassDuration;
        var width = 150;
        var totalIndividualSessionDuration;
        var percentageDetails = (
            <div className="progressbar-item">
                <div id={"progressbar_" + (this.props.id)} className="progress-bar" data-value={100}
                     style={{width: width}}/>
            </div>
        );
        if (this.props.showClassDuration) {
            timingDetails = (
                <div className="timing-ctr">
                    <span className="from-time">{this.getLocalTime(this.props.sessionTimings.startTime)}</span>
                    <span className="to-time">{this.getLocalTime(this.props.sessionTimings.endTime)}</span>
                </div>
            );
        }
        if (this.props.showIndividualSessionDuration) {
            totalIndividualSessionDuration = this.getTimeDifferenceInSeconds(this.props.sessionTimings.startTime, this.props.sessionTimings.endTime);
            if(this.props.studentSessionTimings.length > 0){
                totalIndividualSessionDuration = 0;
                this.props.studentSessionTimings.forEach(function (session, index) {
                    totalIndividualSessionDuration += this.getTimeDifferenceInSeconds(session.startTime, session.endTime);
                }, this);
            }
            individualClassDuration = (
                <div className="total-time-ctr">
                    {S.getLocaleText("analyticsView.sessionAnalytics.percentageAndTiming.minutes").format(this.getMinutesForSeconds(totalIndividualSessionDuration))}
                </div>
            );
        }
        if (this.props.highlightSessionActiveTime && this.props.studentSessionTimings.length > 0) {
            percentageDetails = (
                this.showSessionActiveTiming(this.props.sessionTimings, width, this.props.studentSessionTimings)
            );
        }
        return (
            <div className="percentage-and-timing-ctr">
                {individualClassDuration}
                {percentageDetails}
                {timingDetails}
            </div>
        );
    },

    showSessionActiveTiming: function (totalSessionTime, width, studentTimings) {
        var toRender = [];
        for (var index = 0; index < studentTimings.length; index++) {
            var teacherSessionDuration = this.getMinutesForSeconds(this.getTimeDifferenceInSeconds(totalSessionTime.startTime, totalSessionTime.endTime));
            if (teacherSessionDuration > 0) {
                var studentSessionStartTime = this.getMinutesForSeconds(Math.abs(this.getTimeDifferenceInSeconds(totalSessionTime.startTime, studentTimings[index].startTime)));
                var studentSessionEndTime = this.getMinutesForSeconds(Math.abs(this.getTimeDifferenceInSeconds(totalSessionTime.endTime,studentTimings[index].endTime)));
                var studentSingleSessionDuration = (width - this.getPercentageForSessionByWidth(studentSessionStartTime + studentSessionEndTime,teacherSessionDuration,width));
                if (studentSingleSessionDuration > 0) {
                    var style = {
                        left: this.getPercentageForSessionByWidth(studentSessionStartTime, teacherSessionDuration, width),
                        width: studentSingleSessionDuration
                    };
                    toRender.push(
                        <div className="student-session-progress" key={index} style={style}/>
                    );
                }
            }
        }
        return (
            <div className="student-progress-ctr">
                <div className="progress-bar" style={{width: width}}>
                    {toRender}
                </div>
            </div>
        );
    },

    getPercentageForSessionByWidth: function (current, total, width) {
      return ((current)/ total) * width;
    },

    getTimeDifferenceInSeconds: function (startTime, endTime) {
        var t1 = moment(startTime);
        var t2 = moment(endTime);
        return t2.diff(t1,"seconds");
    },

    getLocalTime: function (time) {
        return moment(time).format("HH:mm");
    },

    getMinutesForSeconds: function(seconds){
        return parseFloat(moment.duration(seconds * 1000).asMinutes().toFixed(1));
        /*return Math.round(moment.duration(seconds * 1000).asMinutes());*/
    }
});
