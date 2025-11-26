Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LiveClassSchedulingHelper = React.createClass({

    propTypes: {
        classEndTime: React.PropTypes.number,
        classStartTime: React.PropTypes.number,
        classDate: React.PropTypes.object,
        onClassDateChange: React.PropTypes.func,
        onClassStartTimeChange: React.PropTypes.func,
        onClassEndTimeChange: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onSave: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            classEndTime: 0,
            classStartTime: 0,
            onClassDateChange: Utils.emptyFn,
            onClassStartTimeChange: Utils.emptyFn,
            onClassEndTimeChange: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onSave: Utils.emptyFn
        };
    },

    render: function () {
        var durationInMinutes = this.props.classEndTime - this.props.classStartTime;
        var durationDisplay = Date.formatToHumanizedText(60 * durationInMinutes);
        if (durationDisplay.length === 0) {
            durationDisplay = "-"
        }

        var timeDropdownOptions = [], startOfDay = moment().startOf("day"), tempMoment = moment(startOfDay);
        for (var hour = 0; hour <= 23; hour++) {
            for (var timeslots = 1; timeslots <= 12; timeslots++) {
                tempMoment.add(5, "minutes");
                timeDropdownOptions.push({
                    value: tempMoment.diff(startOfDay, "minutes"),
                    label: tempMoment.format("HH:mm")
                });
            }
        }
        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item hidden-xs">
                    <div className="item-text text-uppercase">{dropdownItem.label}</div>
                </div>);
        };

        return (
            <div className="datepicker-view">
                <div className="datepicker-wrapper scheduling-wrapper">
                    <div className="datepicker-header-container">
                        <AppIcon iconCls="icon-schedule"/>
                        <div className="summary-text text-uppercase">Schedule</div>
                    </div>

                    <div className="scheduling-input-container">
                        <div className="schedule-item">
                            <div className="schedule-item-heading">Class Date</div>
                            <SkilltronUI.util.DateTimePicker onDateChange={this.props.onClassDateChange}
                                                             initialValue={this.props.classDate}
                                                             disallowPastDateSelection={true}
                                                             ref="datepickerForSchedulingLiveClass"
                                                             ctrCls="due-date-picker"
                                                             includeTimeSelection={false}/>
                        </div>
                        <div>
                            <div className="schedule-item">
                                <div className="schedule-item-heading">Class Start Time</div>
                                <SelectControl onChange={this.props.onClassStartTimeChange}
                                               optionRenderer={optionRenderer}
                                               value={this.props.classStartTime}
                                               ctrCls="lesson-planning-options-dropdown"
                                               options={timeDropdownOptions}/>
                            </div>
                            <div className="schedule-item">
                                <div className="schedule-item-heading">Class End Time</div>
                                <SelectControl onChange={this.props.onClassEndTimeChange}
                                               optionRenderer={optionRenderer}
                                               value={this.props.classEndTime}
                                               ctrCls="lesson-planning-options-dropdown"
                                               options={timeDropdownOptions}/>
                            </div>
                            <div className="schedule-item">
                                <div className="schedule-item-heading">Duration</div>
                                <div className="total-duration">{durationDisplay}</div>
                            </div>
                        </div>
                    </div>
                    <div>
                        <AppButton buttonIconCls="icon-wrong" buttonLabel="common.cancelButton"
                                   buttonCls="secondary-button text-uppercase"
                                   clickHandler={this.cancelOperation}/>
                        <AppButton buttonIconCls="icon-correct" buttonLabel="common.okayButton"
                                   buttonCls="action text-uppercase"
                                   disabled={durationInMinutes <= 0}
                                   clickHandler={this.props.onSave}/>
                    </div>
                </div>
            </div>
        );
    },

    cancelOperation: function (e) {
        this.props.onCancel();
    }

});
