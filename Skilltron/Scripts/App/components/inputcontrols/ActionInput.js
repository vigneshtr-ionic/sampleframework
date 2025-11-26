Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ActionInput = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        placeholder: React.PropTypes.string,
        allowOnlyNumbers: React.PropTypes.bool,
        allowDecimal: React.PropTypes.bool,
        value: React.PropTypes.any,
        onChange: React.PropTypes.func,
        clickHandler: React.PropTypes.func,
        onBlur: React.PropTypes.func,
        onKeyPress: React.PropTypes.func,
        readonly: React.PropTypes.bool,
        onEnter: React.PropTypes.func,
        buttonCtrCls: React.PropTypes.string,
        inputType: React.PropTypes.string,
        min: React.PropTypes.number,
        max: React.PropTypes.number,
        validationFunction: React.PropTypes.func,
        valueSymbol: React.PropTypes.string,
        parseValue: React.PropTypes.bool,
        autoFocus: React.PropTypes.bool,
        onFocus: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            iconCls: "",
            placeholder: "",
            onChange: Utils.emptyFn,
            clickHandler: Utils.emptyFn,
            onBlur: Utils.emptyFn,
            onKeyPress: Utils.emptyFn,
            onEnter: Utils.emptyFn,
            inputType: "text",
            valueSymbol: "",
            parseValue: false,
            autoFocus: false,
            onFocus: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            value: this.props.value
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if(this.props.value !== nextProps.value){
            this.setState({
                value : nextProps.value
            });
        }
    },

    render: function () {
        if (this.props.valueSymbol !== "") {
            return <div className={"input-with-symbol"}>
                <div className={"symbol-label"}>
                    {this.props.valueSymbol}
                </div>
                <input type={this.props.inputType} readOnly={this.props.readonly} ref="combinedInputRef"
                       className={this.props.ctrCls} value={this.state.value}
                       placeholder={this.props.placeholder} min={this.props.min} max={this.props.max}
                       onBlur={this.blurValue} onKeyPress={this.keyPress} onChange={this.changeValue}/>
            </div>
        }
        return (
            <input type={this.props.inputType} readOnly={this.props.readonly} ref="combinedInputRef"
                   className={this.props.ctrCls} value={this.state.value}
                   placeholder={this.props.placeholder} min={this.props.min} max={this.props.max}
                   onBlur={this.blurValue} onKeyPress={this.keyPress} onChange={this.changeValue} autoFocus={this.props.autoFocus}
                   onFocus={this.props.onFocus}
                   />);
    },
   
    getParsedValue (value) {
        let currentValue = value?.trim();

        if (this.props.inputType == "number" || this.props.allowOnlyNumbers) {
            if (this.props.parseValue && !this.props.allowDecimal) {
                currentValue = currentValue ? parseInt(currentValue) : currentValue
            } else {
                currentValue = Number(currentValue)
            }
        }
        return currentValue;
    },

    blurValue: function (e) {
        if (this.props.readonly) {
            return;
        }
        if (this.props.allowDecimal) {
            var decimalRegex = /^[0-9]+[,.]+([0-9]+)?$/g;
            var isDecimalNumber = decimalRegex.test(e.currentTarget.value);
            if (!isDecimalNumber && isNaN(e.currentTarget.value)) {
                e.preventDefault();
                e.stopPropagation();
                return;
            }
        }
        this.setState({
            value: this.getParsedValue(e.currentTarget.value)
        }, function () {
            this.props.onBlur(this.state.value);
        });
    },

    keyPress: function (e) {
        if (this.props.readonly) {
            return;
        }
        var key = e.key;
        var checkIfDecimalPrevent = (this.props.allowDecimal && key != "." || !this.props.allowDecimal)
        if (isNaN(key) && this.props.allowOnlyNumbers && checkIfDecimalPrevent) {
            e.preventDefault();
            e.stopPropagation();
        }

        this.setState({
            value: this.getParsedValue(e.currentTarget.value)
        }, function () {
            if (this.props.onKeyPress)
                this.props.onKeyPress(this.state.value);
            if (this.props.onEnter && key == "Enter") {
                this.props.onEnter(this.state.value);
            }
        });
    },

    changeValue: function (e) {
        if (this.props.allowDecimal) {
            var decimalRegex = /^[0-9]+[,.]+([0-9]+)?$/g;
            var isDecimalNumber = decimalRegex.test(e.currentTarget.value);
            if (!isDecimalNumber && isNaN(e.currentTarget.value)) {
                e.preventDefault();
                e.stopPropagation();
                return;
            }
        }
        if (this.props.validationFunction) {
            var isValid = this.props.validationFunction((this.props.inputType == "number" || this.props.allowOnlyNumbers) ? Number(e.currentTarget.value) : e.currentTarget.value);
            if (!isValid) {
                e.preventDefault();
                e.stopPropagation();
                return;
            }
        }

        if (this.props.max) {
            if (e.currentTarget.value > this.props.max) {
                e.preventDefault();
                e.stopPropagation();
                return;
            }
        }

        if (this.props.min) {
            if (e.currentTarget.value < this.props.min) {
                e.preventDefault();
                e.stopPropagation();
                return;
            }
        }

        this.setState({
            value: this.getParsedValue(e.currentTarget.value)
        }, function () {
            this.props.onChange(this.state.value);
        });
    },
    getValue: function () {
        return this.refs.combinedInputRef.value;
    }
});

