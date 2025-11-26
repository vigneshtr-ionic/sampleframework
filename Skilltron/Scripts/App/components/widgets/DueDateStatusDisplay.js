Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.DueDateStatusDisplay = React.createClass({
    propTypes: {
        dueDate: React.PropTypes.object.isRequired,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    render: function () {
        var dueDateMoment = moment(this.props.dueDate), now = moment(),
            diff = dueDateMoment.diff(now), // Difference in milliseconds
            appIconCtrCls = "benchmark-icon not-themed {0}".format(diff > 0 ? "time-available" : "past-due"),
            message = S.getLocaleText("widgets.dueDateStatusDisplay.dueNow").format(dueDateMoment.from(now));
        var displayDate = true;
        // if same month and same year
        if(dueDateMoment.year() === now.year() && dueDateMoment.month() === now.month()){
            var dateDiff = dueDateMoment.date() - now.date();
            if(dateDiff === 0){
                displayDate = false;
                message = S.getLocaleText("widgets.dueDateStatusDisplay.dueToday").format(dueDateMoment.format('LT'));
            }else if(dateDiff === 1){
                displayDate = false;
                message = S.getLocaleText("widgets.dueDateStatusDisplay.dueTomorrow").format(dueDateMoment.format('LT'));
            }

        }

        // Re-using peer-benchmark-widget styles
        return  (
            <div className={"peer-benchmark-widget due-date-status-display " + this.props.ctrCls}>
                <AppIcon ctrCls={appIconCtrCls} iconCls="icon-timer"/>
                <span className="peers-count due-date-status-text">
                    {message}
                    {
                        (displayDate)&&<b>{dueDateMoment.format("MMM Do, YYYY")}</b>
                    }
                </span>
            </div>
        );
    }

});
