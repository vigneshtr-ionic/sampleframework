Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.activity");

SkilltronUI.view.activity.WithActivityDurationState = React.createClass({
    propTypes: {
        component: React.PropTypes.any.isRequired,
        componentProps: React.PropTypes.object,
        methodsReferenced: React.PropTypes.array
    },
    getDefaultProps: function () {
        return {
            componentProps: {},
            methodsReferenced: []
        }
    },
    getInitialState: function () {
        var activity = this.props.componentProps.activity;
        this.isFirstChange = true;
        return {
            estimatedDuration: activity.getAssessedDuration() * 60, // in seconds
            showEstimatedDurationForm: false
        };
    },

    componentDidMount: function () {
        // Passing over methods referenced from component to the composer, which in turn can be consumed by the consumer.
        var refKeyName = this.getRefKey();
        this.props.methodsReferenced.forEach(function (methodName) {
            this[methodName] = this.refs[refKeyName][methodName];
        }, this);
    },

    getRefKey: function () {
        var refKeys = Object.keys(this.refs);
        if (refKeys.length > 0) {
            return refKeys[0];
        }
    },

    render: function () {
        return (
            <this.props.component
                ref="componentRef"
                {...this.props.componentProps}
                durationManipulatorRenderer={this.durationManipulatorRenderer}
                estimatedDuration={this.state.estimatedDuration}
                onDoneValidator={this.onDoneWithValidator}
            />
        );
    },
    durationManipulatorRenderer: function () {
        return (
            <SkilltronUI.view.activity.ActivityDurationManipulator
                ref={"durationManipulator"}
                key={"activity-duration-manipulator"}
                activityId={this.props.componentProps.activity.activityId}
                user={this.props.componentProps.user}
                onDurationChange={this.updateEstimatedDuration}
                estimatedDuration={this.state.estimatedDuration}
                showForm={this.state.showEstimatedDurationForm}
                onClick={this.onDurationManipulatorClick}
                onDurationSavedOrClosed={this.onDurationSavedOrClosed}
                previousDuration={this.previousDuration}
            />
        );
    },
    updateEstimatedDuration: function (duration, triggerSave, refName) {
        if (this.isFirstChange) {
            this.previousDuration = this.state.estimatedDuration;
            this.isFirstChange = false;
        }
        this.setState({
            estimatedDuration: duration
        }, function () {
            if (triggerSave === true) {
                var viewContainingDurationManipulator = this.refs[refName || "componentRef"];
                if (viewContainingDurationManipulator && viewContainingDurationManipulator.refs.durationManipulator) {
                    viewContainingDurationManipulator.refs.durationManipulator.saveEstimatedDuration(null, true);
                }
            }
        });
    },
    onDurationManipulatorClick: function (e) {
        this.setState({
            showEstimatedDurationForm: true
        });
    },
    onDurationSavedOrClosed: function (isDurationSaved) {
        this.setState({
            showEstimatedDurationForm: false
        });
        if (isDurationSaved) {
            this.isFirstChange = true;
        }
    },

    onDoneWithValidator: function (e) {
        if (this.state.estimatedDuration > 0) {
            return true;
        } else {
            this.setState({
                showEstimatedDurationForm: true
            });
            return false;
        }
    },
});