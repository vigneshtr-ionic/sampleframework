window.CalendarDay = React.createClass({
    propTypes: {
        day: React.PropTypes.any,
        daysToCalculate: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        isFullScreen: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            notSvg: false,
            iconColor: "",
            isNewIcon:false,
            isFullScreen: false
        };
    },

    render: function () {
        var dateToShow = moment(this.props.day).add(this.props.daysToCalculate, "days");
        var day = dateToShow.format("DD");
        var month = dateToShow.format('MMM');
        return  <div className={"calendar-day-ctr {0}".format(this.props.isFullScreen ? "right-align-view" : "")} style={this.props.instyle}>
            <div className="calendar-month">{month}</div>
            <div className="calendar-day">{day}</div>
        </div>

    }
});