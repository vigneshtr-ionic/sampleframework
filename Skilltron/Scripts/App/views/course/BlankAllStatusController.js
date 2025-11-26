/**
 * Created by ragu on 29-03-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.BlankAllStatusController = React.createClass({
    notificationCountTimer: null,
    propTypes: {},

    getDefaultProps: function () {

    },

    getInitialState: function () {
        return {
            currentBlankDuration: 0
        }
    },

    componentDidMount: function () {

    },

    componentWillUnmount:function () {
      this.killTimer();
    },

    blankStudentScreens: function (selectedSettings) {
        Skilltron.app.LiveSessionsHelper.blankAllStudents(this.props.batchId);
        this.setState({
            currentBlankDuration: (selectedSettings.time * 60)
        }, this.createBlankAllTimer);
    },

    render: function () {

        var blankSettings = [
            {
                time: 0,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankAll")
            },
            {
                time: 5,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankFiveMins")
            },
            {
                time: 10,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankTenMins")
            },
            {
                time: 15,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankFifteenMins")
            },
            {
                time: 30,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankThirtyMins")
            },
            {
                time: 45,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankFourtyFiveMins")
            },
            {
                time: 60,
                display: S.getLocaleText("courseManagementView.blankAllStatus.blankSixtyMins")
            }
        ];

        var blankAllView = <SkilltronUI.util.Dropdown ctrCls="blankall-settings-dropdown"
                                                      items={blankSettings} onSelect={this.blankStudentScreens}
                                                      defaultItemIndex={0}/>;

        if (this.state.currentBlankDuration > 0) {
            blankAllView = <div className="blanked-view">
                <div className="blank-timing">
                    <div className="timer"> {S.getLocaleText("courseManagementView.blankAllStatus.blankStudentDeviceInProgress")}<span
                        className="time-counter"> {Date.formatToTimeString(this.state.currentBlankDuration * 1000)}</span>
                    </div>
                    <AppButton buttonCls={" hidden-xs "} buttonLabel={S.getLocaleText("courseManagementView.blankAllStatus.unblankButtonLabel")}
                               buttonIconCls="icon-embed" clickHandler={this.unblankAll}/>
                </div>
            </div>
        }

        return blankAllView;
    },

    createBlankAllTimer: function () {
        if (this.notificationCountTimer === null) {
            this.notificationCountTimer = new Heuristix.PeriodicActionTimer({
                periodicAction: this.displayTimer,
                scope: this,
                actionInterval: 1
            });
            this.notificationCountTimer.start();
        }
    },

    displayTimer: function () {
        var timerSecs = this.state.currentBlankDuration - 1;
        if (timerSecs > 0) {
            this.setState({
                currentBlankDuration: timerSecs
            });
        } else {
            this.unblankAll();
        }
    },

    killTimer: function () {
        if (this.notificationCountTimer !== null) {
            this.notificationCountTimer.kill();
            this.notificationCountTimer = null;
        }
    },

    unblankAll: function () {
        Skilltron.app.LiveSessionsHelper.unblankAllStudents(this.props.batchId);
        this.setState({
            currentBlankDuration: 0
        }, this.killTimer);
    }
});