Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

// Based on this awesome post - http://alistapart.com/article/expanding-text-areas-made-elegant
SkilltronUI.util.ExpandingTextArea = React.createClass({
    displayName: "SkilltronUI.util.ExpandingTextArea",

    propTypes: {
        value: React.PropTypes.any,
        labelItem: React.PropTypes.any,
        ctrCls: React.PropTypes.string,
        onChange: React.PropTypes.func,
        onBlur: React.PropTypes.func,
        readonly: React.PropTypes.bool,
        isRequired: React.PropTypes.bool,
        rows: React.PropTypes.string,
        placeholder: React.PropTypes.string,
        tabIndex: React.PropTypes.number,
        maxCharacter: React.PropTypes.number,
        type: React.PropTypes.string,
        data: React.PropTypes.any,
        dataValidator: React.PropTypes.func,
        toShowCurrentLength: React.PropTypes.bool,
        showCurrentLengthInFooter: React.PropTypes.bool,
        isDisabled: React.PropTypes.bool,
        icon: React.PropTypes.element
    },

    getDefaultProps: function () {
        return {
            value: "",
            labelItem: "",
            ctrCls: "",
            onChange: Utils.emptyFn,
            readonly: false,
            isRequired: false,
            rows: "1",
            placeholder: "",
            tabIndex: 0,
            type: "string",
            dataValidator: Utils.emptyFn,
            onBlur: Utils.emptyFn,
            maxCharacter: 0,
            toShowCurrentLength: false,
            showCurrentLengthInFooter: false,
            isDisabled: false,
            icon: null
        };
    },

    getInitialState: function () {
        return {
            textValue: this.props.value
        };
    },

    triggerOnChange: function (newValue) {
        if (this.props.data) {
            this.props.onChange(newValue, this.props.data);
        } else {
            this.props.onChange(newValue);
        }
    },

    getText: function (e) {
        e.stopPropagation();
        var newValue = this.refs.textareaItem.value;
        if (this.props.maxCharacter) {
            if (newValue.length <= this.props.maxCharacter) {
                if (this.props.type === "string") {
                    this.setState({
                        textValue: newValue
                    });
                } else if (this.props.type === "number") {
                    //var isNumber = new RegExp('^[.0-9]{0,1}*$').test(newValue);
                    var isNumber = new RegExp(/^[-+]?[0-9]*\.?[0-9]+([eE][-+]?[0-9]+)?$/g).test(newValue);
                    if (isNumber || newValue == "") {
                        //if(parseFloat(newValue) <= parseFloat(this.props.maxNumber)){
                        this.setState({
                            textValue: newValue
                        });
                        //}
                    }
                }
                this.triggerOnChange(newValue);
            } else if (newValue.length > this.props.maxCharacter) {
                var newText = newValue.slice(0, this.props.maxCharacter);
                this.setState({
                    textValue: newText
                }, function () {
                    this.triggerOnChange(newText);
                });
            }
        } else {
            var isValid = this.props.dataValidator(newValue);
            if (isValid !== false) {
                this.setState({
                    textValue: newValue
                }, function () {
                    this.triggerOnChange(newValue);
                });
            }
        }
    },

    getRemaingTextInFooter: function () {
        if (this.props.showCurrentLengthInFooter){
            let limitReachedCtrCls = this.state.textValue.length >= this.props.maxCharacter ? "max-limit-reached" :""
             return (<div className={`remaining-text-footer ${limitReachedCtrCls}`}>
                {this.getRemainingText()}
             </div> );
        }
    },

    render: function () {
        const { isRequired, ctrCls, readonly, toShowCurrentLength, labelItem, icon, isDisabled } = this.props;
        const cptCls = isRequired ? "" : ctrCls;
        let toRender = (
            <div className={`expanding-textarea active ${cptCls} ${icon ? "with-icon" : ""} ${isDisabled ? "disabled" : ""}`}>
                <pre className={readonly ? "readonly" : ""}>
                    <span title={this.state.textValue}>{this.state.textValue}</span><br/>
                </pre>
                {!readonly && this.getTextArea()}
                {toShowCurrentLength && this.getRemainingText()}
                {icon}
            </div>);

        if (isRequired) {
            toRender =
                <SkilltronUI.util.RequiredField ctrCls={ctrCls} labelItem={labelItem}>
                    {toRender}
                    {this.getRemaingTextInFooter()}
                </SkilltronUI.util.RequiredField>;
        }

        return toRender;
    },

    getRemainingText: function () {
        var characterLeft = this.state.textValue.length;
        return (
            <span className="remaining-character">
                {characterLeft}/{this.props.maxCharacter}
            </span>
        );
    },

    getTextArea: function () {
        return (
            <textarea
                ref="textareaItem"
                rows={this.props.rows}
                placeholder={this.props.placeholder}
                tabIndex={this.props.tabIndex}
                onBlur={this.props.onBlur.bind(this.state.textValue)}
                value={this.state.textValue}
                onChange={this.getText}
                onClick={this.catchClick}
                {...(this.props.focused && { autoFocus: true })}
                {...(this.props.isDisabled && { disabled: true })}
            />
        );
    },

    catchClick: function (e) {
        e.stopPropagation();
    },

    focus: function () {
        this.refs.textareaItem.focus();
    },

    getValue: function () {
        return this.refs.textareaItem.value;
    }

});
