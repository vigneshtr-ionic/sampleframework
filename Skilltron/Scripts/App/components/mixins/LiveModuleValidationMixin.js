Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.LiveModuleValidationMixin = {
    isStartingPastSession: function (scheduledDate) {
        var sessionStart = moment(scheduledDate);
        var now = moment();
        return sessionStart.diff(now, 'minutes') < -60;
    },
    isStartingFutureSession: function (scheduledDate) {
        var sessionStart = moment(scheduledDate);
        var now = moment();
        return sessionStart.diff(now, 'minutes') > 60;
    },
    isSessionContinueWithinAllowedDelay: function (scheduleDate, sessionDuration, lastEndTime) {
        var scheduledEndTime = moment(scheduleDate).add(sessionDuration, "minutes");
        var sessionEndTime = moment(lastEndTime);
        var timeToConsider = sessionEndTime.isAfter(scheduledEndTime) ? sessionEndTime : scheduledEndTime
        var now = moment();
        return now.diff(timeToConsider, 'minutes') < 60;
    },
}