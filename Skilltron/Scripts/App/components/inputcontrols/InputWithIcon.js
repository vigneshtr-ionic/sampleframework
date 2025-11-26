Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.InputWithIcon = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        iconCls: React.PropTypes.string,
        placeholder: React.PropTypes.string,
        value: React.PropTypes.string,
        onChange: React.PropTypes.func,
        clickable: React.PropTypes.bool,
        clickHandler: React.PropTypes.func,
        buttonCtrCls: React.PropTypes.string,
        showLoading: React.PropTypes.bool,
        inputType: React.PropTypes.string,
        buttonLabel: React.PropTypes.string,
        onEnter:React.PropTypes.func,
        onBlur:React.PropTypes.func,
        disableAutoFill: React.PropTypes.bool,
        maxLength: React.PropTypes.number,
        disabled: React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            iconCls: "",
            placeholder: "",
            onChange: Utils.emptyFn,
            clickable: false,
            clickHandler: Utils.emptyFn,
            showLoading: false,
            inputType: "text",
            buttonLabel: "",
            onEnter: Utils.emptyFn,
            onBlur: Utils.emptyFn,
            disableAutoFill: false,
            disabled: false,
        };
    },

    getInitialState: function () {
        return {
            value: this.props.value || "",
            showPassword: false,
        };
    },

    onKeyPress:function (e) {
        if(e.keyCode == 13){
            this.props.onEnter();
        }
    },

    onBlur:function (e) {
        this.props.onBlur();
    },

    changeValue: function (e) {
        this.setState({
            value: e.currentTarget.value
        }, function () {
            this.props.onChange(this.state.value);
        });
    },

    getValue: function () {
        return this.refs.combinedInputRef.value;
    },

    handleButtonClick: function () {
        this.props.clickHandler();
    },

    onEyeIconClick(){
        this.setState((prevState) => ({
            showPassword: !prevState.showPassword
        }))
    },

    getAdditionalAttributes(){
        if (this.props.disableAutoFill === true){
            const uniqueId = `input_${Math.floor(10000 * Math.random(4))}`;
            return {
                id: uniqueId,
                name: uniqueId,
                autoComplete: 'off'
            }
        }
        return {};
    },

    renderInput(){
        const attrs = this.getAdditionalAttributes();
        return(<input
                    type={this.props.inputType}
                    ref="combinedInputRef"
                    className={this.props.ctrCls}
                    value={this.state.value}
                    placeholder={this.props.placeholder}
                    onKeyDown={this.onKeyPress}
                    onChange={this.changeValue}
                    maxLength={this.props.maxLength}
                    disabled={this.props.disabled}
                    {...attrs}
                />);
    },

    renderInputWithIcon(){
        const {
            buttonCtrCls,
            buttonLabel,
            ctrCls,
            clickable,
            iconCls,
            inputType,
            placeholder,
            maxLength,
            showLoading,
            disabled,} = this.props;
        const {showPassword, value} = this.state;
        const attrs = this.getAdditionalAttributes();

        let iconElement = '';
        let pwdIconElement = '';

        if(showLoading){
            iconElement = <div className='loading-spinner enabled-status'></div>;
        }
        else if(clickable) {
            iconElement = (<AppButton
                            buttonCls={buttonCtrCls}
                            buttonLabel={buttonLabel}
                            buttonIconCls={iconCls}
                            clickHandler={this.handleButtonClick}
                        />);
        }
        else if(iconCls?.trim()){
            iconElement = (<AppIcon iconCls={iconCls}/>)
        }

        let currentInputType = inputType;
        let wrapperCls = 'input-with-icon'
        if(inputType == 'password'){
            const pwdIconCls = `eye-icon-btn ${showPassword ? 'show':''} ${iconCls ? 'icon-group': ''}`;
            pwdIconElement = (<div className={pwdIconCls} onClick={this.onEyeIconClick}>
                                <AppIcon iconCls={'icon-eye'} ctrCls={'eye-icon'}/>
                            </div>);

            if(showPassword){
                currentInputType = 'text';
            }

            if(iconCls?.trim()){
                wrapperCls = 'input-with-icon-group'
            }
        }
        return (<div className={`combined-input icon-correct ${wrapperCls} ${ctrCls}`}>
                    <input
                        className={"combined-input-box"}
                        ref="combinedInputRef"
                        value={value}
                        type={currentInputType}
                        placeholder={placeholder}
                        onBlur={this.onBlur}
                        onKeyDown={this.onKeyPress}
                        onChange={this.changeValue}
                        maxLength={maxLength}
                        disabled={disabled}
                        {...attrs}
                    />
                    {pwdIconElement}
                    {iconElement}
                </div>);
    },

    render() {
        const {iconCls, inputType} = this.props;
        if(iconCls?.trim() || inputType == 'password'){
            return this.renderInputWithIcon();
        }
        return this.renderInput();
    },
});
