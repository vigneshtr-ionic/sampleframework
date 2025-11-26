import timerEventEmitter from "../../helpers/Learner/TimerEventEmitter";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CountDownTimer = React.createClass({

    timerId: 0, // Pointer to timeout

    startTime: Date.now(),

    propTypes: {
        ctrCls: React.PropTypes.string,
        countDownDuration: React.PropTypes.any, // in milliseconds
        onCountDownComplete: React.PropTypes.func,
        blinkThreshold: React.PropTypes.number, // At what duration should timer start blinking
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCountDownComplete: Utils.emptyFn,
            blinkThreshold: 10 // 10 seconds
        };
    },

    getInitialState: function () {
        return {
            remainingDuration: this.props.countDownDuration
        };
    },

    componentDidMount: function () {
        this.startTime = Date.now();
        this.timerId = setTimeout(Utils.bindFunction(this.updateCountDown, this), 1000);
        timerEventEmitter.subscribe(this.handleTimerValueChange);
    },

    componentWillUnmount: function () {
        this.killTimer();
        timerEventEmitter.unsubscribe(this.handleTimerValueChange);
    },

    render: function () {
        //if the consumer has provied renderer then use it
        if (this.props.renderer) {
            return this.props.renderer({
                remainingDuration: this.state.remainingDuration,
                countDownDuration: this.props.countDownDuration
            });
        }

        var ctrCls = this.props.ctrCls + " timer-ctr text-center";
        if (this.state.remainingDuration <= this.props.blinkThreshold * 1000) {
            ctrCls += " blink"; // Blink UI for last 10 secs
        }

        return (
            <div className={ctrCls}>
                {Date.formatToTimeString(this.state.remainingDuration)}
            </div>);
    },

    killTimer: function () {
        if (this.timerId) {
            clearTimeout(this.timerId);
            this.timerId = 0;
        }
    },

    getCurrentTime: function () {
        return this.state.remainingDuration;
    },

    pauseTimer: function () {
        this.killTimer();
    },

    resumeTimer: function () {
        this.startTime = Date.now();
        this.timerId = setTimeout(Utils.bindFunction(this.updateCountDown, this), 1000);
    },

    updateCountDown: function () {
        var timeDifference = Date.now() - this.startTime;
        var newDuration = this.state.remainingDuration - timeDifference;
        timerEventEmitter.emit(newDuration);
        if (newDuration > 0) {
            this.setState({
                remainingDuration: newDuration
            });
            this.startTime = Date.now();
            this.timerId = setTimeout(Utils.bindFunction(this.updateCountDown, this), 1000);
        } else {
            this.setState({
                remainingDuration: 0
            }, function () {
                this.killTimer();
                this.props.onCountDownComplete();
            });
        }
    }

});

