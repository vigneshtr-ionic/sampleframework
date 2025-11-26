Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

// React adaptation of https://github.com/bevacqua/rome
SkilltronUI.util.DateTimePicker = React.createClass({
    propTypes: {
        initialValue: React.PropTypes.any,
        placeholder: React.PropTypes.string,
        ctrCls: React.PropTypes.string,
        disabled: React.PropTypes.bool,
        isRequired: React.PropTypes.bool,
        disallowPastDateSelection: React.PropTypes.bool,
        onDateChange: React.PropTypes.func,
        includeTimeSelection: React.PropTypes.bool, // datepicker without time and is used for scheduling live class in k12
        includeDateSelection: React.PropTypes.bool,
        autoClose: React.PropTypes.bool,
        isClearable: React.PropTypes.bool,
        onClear: React.PropTypes.func,
        minDateValue: React.PropTypes.any,
        maxDateValue: React.PropTypes.any,
        timeInterval: React.PropTypes.number,
        autoOpenOnValidation: React.PropTypes.bool,
        onFocusHandler: React.PropTypes.func,
        uniqueId: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            initialValue: "",
            placeholder: "",
            ctrCls: "",
            isRequired: false,
            disabled: false,
            onDateChange: Utils.emptyFn,
            includeTimeSelection: true,
            disallowPastDateSelection: false,
            includeDateSelection: true,
            autoClose: false,
            isClearable: false,
            autoOpenOnValidation: true,
            onClear: Utils.emptyFn,
            timeInterval: 1800, // Interval can be passed as seconds only
            onFocusHandler: Utils.emptyFn,
            uniqueId: ""
        };
    },

    getInitialState: function () {
        return {
            dateTimeValue: this.props.initialValue,
            picker: null
        };
    },

    componentDidMount: function () {
        var pickerContainer = ReactDOM.findDOMNode(this.refs.dtPicker),
            pickerElement = pickerContainer.querySelector("input"), me = this;

        var pickerConfig = this.getPickerConfig(this.props);
        var picker = rome(pickerElement, pickerConfig);
        picker.on("data", function (value) {
            me.props.onDateChange(value);
        });

        this.setState({
            picker: picker
        });
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.state.picker) {
            if ((!moment(this.props.minDateValue).isSame(moment(nextProps.minDateValue), "day")
                    || !moment(this.props.maxDateValue).isSame(moment(nextProps.maxDateValue), "day"))
                || this.props.canShowCalendar !== nextProps.canShowCalendar
                || nextProps.disallowPastDateSelection != this.props.disallowPastDateSelection) {
                var pickerConfig = this.getPickerConfig(nextProps);
                this.state.picker.options(pickerConfig); // updating picker config
                this.state.picker.on("data", function (value) {
                    nextProps.onDateChange(value);
                });
                if (this.props.autoOpenOnValidation) {
                    this.state.picker.show();
                }
                this.setState({picker: this.state.picker});
            } else if (nextProps.initialValue != this.props.initialValue) {
                this.state.picker.setValue(nextProps.initialValue);
            }
        }


    },

    componentWillUnmount: function () {
        if (this.state.picker) {
            this.state.picker.destroy();
        }
    },

    render: function () {
        var value = this.props.initialValue || "";
        /*if (this.state.picker && this.state.picker.getMoment()) {
            value = this.state.picker.getMoment().format("MMM Do, YYYY [at] H:mm [Hrs]");
        } else*/
        if (value) {
            if (this.props.includeTimeSelection && this.props.includeDateSelection) {
                value = moment(value).format(Skilltron.app.StaticDataHelper.getReportDateFormat());
            }
            else if (this.props.includeDateSelection) {
                value = moment(value).format("MMM Do, YYYY");
            }
        }
        var cancelButton = "";
        if (this.props.isClearable && value != "") {
            cancelButton = (
                <AppButton buttonIconCls="icon-close-delete"
                           buttonCls="secondary-button text-uppercase"
                           clickHandler={this.props.onClear}/>
            );
        }

        const commonProps = {
            type: "text",
            className: "datetime-picker-input",
            value: value,
            readOnly: true,
            placeholder: this.props.placeholder,
            "data-dz-unique-id": `${this.props.uniqueId}-datetime-picker-input`
        }

        var inputField = this.props.disabled ?
            <input
                {...commonProps}
                disabled="disabled"
            /> :
            (this.props.isClearable) ?
                <div className="datetime-picker-input-container">
                    <input
                        {...commonProps}
                    />
                    {cancelButton}
                </div> :
                <input
                    {...commonProps}
                    onFocus={(e)=>this.props.onFocusHandler(e)}
                />;
        if (this.props.isRequired) {
            inputField = <SkilltronUI.util.RequiredField>{inputField}</SkilltronUI.util.RequiredField>;
        }

        return (
            <div
                ref="dtPicker"
                className={"datetime-picker-ctr " + this.props.ctrCls}
                data-dz-unique-id={`${this.props.uniqueId}-datetime-picker-ctr`}>
                {inputField}
            </div>);
    },

    getPickerInstance: function () {
        return this.state.picker;
    },

    getPickerConfig: function (props) {
        var pickerContainer = ReactDOM.findDOMNode(this.refs.dtPicker);
        //var hideCls = (props.canShowCalendar) ? "" : " hide";
        var pickerConfig = {
            appendTo: pickerContainer,
            autoClose: props.autoClose || "time",
            autoHideOnBlur: false,
            required: false,
            time: props.includeTimeSelection,
            date: props.includeDateSelection,
            timeInterval: props.timeInterval
        };

        if (props.disallowPastDateSelection) {
            var mins = 5, mod = moment().minutes() % mins;
            if (mod !== 0) {
                mins = mins - mod; // To set round off value as initial & min
            }
            pickerConfig.min = moment().add(mins, "minutes"); // Adding 5 mins by assumption to avoid exception after the form filling time
        }
        if (props.minDateValue) {
            pickerConfig.min = moment(props.minDateValue);
        }
        if (props.maxDateValue) {
            pickerConfig.max = moment(props.maxDateValue);
        }
        if (props.initialValue) {
            pickerConfig.initialValue = props.initialValue;
        }
        else if (props.disallowPastDateSelection) {
            pickerConfig.initialValue = pickerConfig.min; // Setting min value as initial if past date&time needs to be disallowed
        }

        return pickerConfig;
    }
});
