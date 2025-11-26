Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ForgotPasswordView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        clientIdentifier: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        topLogoStyle: React.PropTypes.object,
        logoConfig: React.PropTypes.object,
        onOtpValidationCompletion: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onOtpValidationCompletion: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - username input , 2 - email input, 3 - success view of password sent, 4 - OTP validation
            errorMessage: "",
            displayErrorMessage: false,
            displaySpinner: false,
            intermediateToken: ""
        };
    },

    render: function () {
        var forgotPasswordDisplay = "", buttons = [],
            isDisableSendButton = (!this.canSendPassword() || this.state.displaySpinner);
        var sendButtonLabel = this.state.displaySpinner ? S.getLocaleText("forgotPasswordView.ProceedInProgress") : S.getLocaleText("forgotPasswordView.ProceedLabel");
        var reSendButtonLabel = this.state.displaySpinner ? S.getLocaleText("forgotPasswordView.resendInProgress") : S.getLocaleText("forgotPasswordView.resendLabel");
        var centerAlignClass = this.state.viewState === 3 ? "center-align-content " : "";
        var hideLogoCls = this.props.ctrCls;
        if (this.props.logoConfig.uiOptions_hideClientLogo === true) {
            hideLogoCls += " hide-client-logo";
        }

        if (this.state.viewState === 4) {
            var additionalConfig = this.state.availableAdditionalAuthSteps ? this.state.availableAdditionalAuthSteps[0].additionalConfig : {};
            // Only OTP is supported as Additional Auth step currently. Hence taking use to OTPValidationView
            return <SkilltronUI.view.OTPValidationView
                topLogoStyle={this.props.topLogoStyle}
                isForgotPassWord={true}
                onCancel={this.props.onCancel}
                logoConfig={this.props.logoConfig}
                authStepConfig={additionalConfig}
                clientIdentifier={this.props.logoConfig.clientIdentifier}
                intermediateToken={this.state.intermediateToken}
                onOtpValidationCompletion={this.processForgotPasswordResponse}/>;
        }

        if (this.state.viewState === 3) {
            forgotPasswordDisplay = (
                <div key="successMessage" className="text-center success-msg">
                    {S.getLocaleText("forgotPasswordView.passwordInstructionsInfo")}
                </div>);

            buttons.push(
                <AppButton key="sendButton" buttonLabel="forgotPasswordView.loginNowButtonLabel"
                           buttonCls="input-item action "
                           buttonIconCls="icon-next" clickHandler={this.props.onCancel}/>);
            buttons.push(
                <AppButton key="reSendButton" disabled={isDisableSendButton} buttonLabel={reSendButtonLabel}
                           buttonIconCls={!this.state.displaySpinner ? "icon-share" : ""}
                           buttonCls="input-item action" clickHandler={this.sendPasswordToUser}>
                    <div className={"loading-spinner " + (!this.state.displaySpinner ? "hide" : "")}/>
                </AppButton>);
        } else {
            var stateInput = "";
            if (this.state.viewState === 1) {
                stateInput = (
                    <div key="userInputDisplay" className="input-item">
                        <div className="input-label-item">{S.getLocaleText("loginView.usernameField")}</div>
                        <SkilltronUI.util.InputWithIcon ctrCls="" iconCls="icon-user" value={this.state.userName}
                                                        ref="userNameRef"
                                                        onChange={this.requestChange("userName", "userNameRef")}
                                                        placeholder={S.getLocaleText("loginView.usernameFieldPlaceholder")}/>
                    </div>);
            } else {
                stateInput = (
                    <div key="emailInputDisplay" className="input-item">
                        <div
                            className="input-label-item">{S.getLocaleText("forgotPasswordView.emailUpperHeading")}</div>
                        <SkilltronUI.util.InputWithIcon ctrCls="" inputType="email" iconCls="icon-emailsettings"
                                                        value={this.state.email}
                                                        ref="emailRef"
                                                        onChange={this.requestChange("email", "emailRef")}
                                                        placeholder={S.getLocaleText("forgotPasswordView.enterEmailPlaceholder")}/>
                    </div>);
            }
            forgotPasswordDisplay = (
                <div>
                    <div key="userInputReq" className="item-row">
                        <SkilltronUI.util.Checkbox cls="forgot-password-option" checked={this.state.viewState === 1}
                                                   onCheckboxChange={this.setUserInputState}/>
                        <div className="text">{S.getLocaleText("forgotPasswordView.rememberUserName")}</div>
                    </div>
                    <div key="emailInputReq" className="item-row">
                        <SkilltronUI.util.Checkbox cls="forgot-password-option" checked={this.state.viewState === 2}
                                                   onCheckboxChange={this.setEmailInputState}/>
                        <div className="text">{S.getLocaleText("forgotPasswordView.rememberEmail")}</div>
                    </div>
                    {stateInput}
                </div>);

            buttons.push(
                <AppButton key="sendButton" disabled={isDisableSendButton}
                           buttonIconCls={!this.state.displaySpinner ? "icon-share" : ""}
                           buttonLabel={sendButtonLabel} buttonCls="input-item action "
                           clickHandler={this.sendPasswordToUser}>
                    <div className={"loading-spinner " + (!this.state.displaySpinner ? "hide" : "")}/>
                </AppButton>);
            buttons.push(
                <AppButton key="cancelButton" buttonLabel="common.cancelButton"
                           buttonCls="input-item action secondary-button"
                           buttonIconCls="icon-close-delete" clickHandler={this.props.onCancel}/>);
        }

        var errorMessageDisplay = (this.state.displayErrorMessage ?
            <div key="errorMessage" className="forgot-password-error">{this.state.errorMessage}</div> : "");
        return (
            <div className={"center-align login-fields-container data-input-form {0}".format(hideLogoCls)}>
                <div className="client-logo" style={this.props.topLogoStyle}/>
                <div className={"forgot-password-container " + centerAlignClass}>
                    {forgotPasswordDisplay}
                    <div className="button-container">
                        {buttons}
                    </div>
                </div>
                {errorMessageDisplay}
            </div>);
    },

    setUserInputState: function (value, e) {
        this.setState({
            viewState: 1,
            userName: "",
            email: "",
            displayErrorMessage: false
        });
    },

    setEmailInputState: function (value, e) {
        this.setState({
            viewState: 2,
            userName: "",
            email: "",
            displayErrorMessage: false
        });
    },

    canSendPassword: function () {
        if (!((this.state.viewState === 1 && !this.state.userName) || (this.state.viewState === 2 && !this.state.email)) || this.state.viewState === 3) {
            return true;
        }
    },

    sendPasswordToUser: function (e) {
        if (e) { // Done to surpass the issue here - https://github.com/facebook/react/issues/2840
            e.preventDefault();
        }
        if (!this.canSendPassword()) { // Validating since hitting enter key will attempt to send password
            return;
        }
        var me = this;
        var forgotPasswordRequest = {
            userName: this.state.userName,
            email: this.state.email,
            clientIdentifier: this.props.clientIdentifier
        };
        var forgotPasswordOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/secureRecoverPassword"),
            headers: [{ "name": "x-session-token", "value": Skilltron.app.AppHelper.getOrCreateSessionIdentifier() }],
            isAnonymous: true,
            userName: this.state.userName,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                if (response.intermediateToken !== '') {
                    me.setState({
                        viewState: 4,
                        intermediateToken: response.intermediateToken,
                        availableAdditionalAuthSteps: response.availableAdditionalAuthSteps
                    });
                } else {
                    me.processForgotPasswordResponse();
                }
            },
            parameterString: JSON.stringify(forgotPasswordRequest)
        });
        this.setState({
            displaySpinner: true,
            displayErrorMessage: false
        }, function () {
            forgotPasswordOperation.submitRequest();
        });
    },

    processForgotPasswordResponse: function (otpValidationResponse) {
        if (otpValidationResponse) {
            this.props.onOtpValidationCompletion(otpValidationResponse,true);
        } else {
            this.setState({
                viewState: 3,
                displaySpinner: false,
                displayErrorMessage: false
            });
        }
    },

    getErrorMessage: function (failureCode) {
        //As per VAPT test only a generic message should be shown.
        return S.getLocaleText("forgotPasswordView.passwordInstructionsInfo");
        /*switch (failureCode) {
            case 1:
                // return "Username or password does not match.";
                return S.getLocaleText("loginView.loginErrorCode1");
            case 2:
                return S.getLocaleText("loginView.loginErrorCode2");
            case 3:
                return S.getLocaleText("loginView.loginErrorCode3");
            case 4:
                return S.getLocaleText("loginView.loginErrorCode4");
            case 5:
                return S.getLocaleText("loginView.loginErrorCode5");
            case 6:
                return S.getLocaleText("loginView.loginErrorCode6");
            case 7:
                return S.getLocaleText("loginView.loginErrorCode7");
            case 11:
                return S.getLocaleText("loginView.loginErrorCode11");
            default:
                return S.getLocaleText("loginView.loginErrorCodeDefault");
        }*/
    }

});
