Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.OTPValidationView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        clientIdentifier: React.PropTypes.string,
        intermediateToken: React.PropTypes.string,
        onCancel: React.PropTypes.func,
        topLogoStyle: React.PropTypes.object,
        logoConfig: React.PropTypes.object,
        onOtpValidationCompletion: React.PropTypes.func,
        isForgotPassWord: React.PropTypes.bool,
        authStepConfig: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onCancel: Utils.emptyFn,
            onOtpValidationCompletion: Utils.emptyFn,
            isForgotPassWord: false,
            authStepConfig: null
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - enter OTP view
            errorMessage: "",
            displayErrorMessage: false,
            sendingOtp: true,
            resendTicks: 0,
            otp: "",
            showResendLink: false,
            validatingOtp: false,
            resendingOtp: false,
            reSentCount: 0,
            reSubmitCount: 0,
            otpSentMessage: "",
            displayOtpSentMessage: false
        };
    },

    showFetchingMessage: function () {
        return <form className="center-align login-fields-container data-input-form" onSubmit={this.resetPassword}>
            <div className="client-logo" style={this.props.topLogoStyle} />
            <div className="success-message-ctr">
                <div className={"loading-spinner "} />
            </div>
        </form>
    },

    showEmptyData: function () {
        return null;
    },

    componentDidMount: function () {
        this.sendOtp();
    },

    sendOtp: function () {
        var me = this;
        var otpSendingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/sendOTP"),
            headers: [{ name: "intermediateaccesstoken", value: me.props.intermediateToken }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (data) {
                    var response = JSON.parse(data);
                    if (response.type && response.type === 'success') {
                        me.setOtpSentMessage(response);
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        }, function () {
                            this.initiateResendTimeOut();
                        });
                    }
                     else if (response.errorStatusCode) {
                         Skilltron.app.AppHelper.showUserAlert({
                             messageText: me.getErrorMessage(response.errorStatusCode, response.message),
                             okButtonClickHandler:me.props.onCancel()
                        });
                     }
                }
            }
        });
        otpSendingOperation.submitRequest();
    },

    initiateResendTimeOut: function () {
        var me = this;
        var otpResendInterval = this.props.authStepConfig.resendOtpIntervalSecs ? this.props.authStepConfig.resendOtpIntervalSecs : 30;
        setTimeout(function () {
            me.setState({
                showResendLink: true,
                reSentCount: me.state.reSentCount + 1
            });
        }, otpResendInterval * 1000);
    },
    showData: function () {
        var hideLogoCls = this.props.ctrCls;
        if (this.props.logoConfig.uiOptions_hideClientLogo === true) {
            hideLogoCls += " hide-client-logo";
        }
        var errorMessageDisplay = (this.state.displayErrorMessage ?
            <div key="errorMessage" className="forgot-password-error otp-error">{this.state.errorMessage}</div> : "");
        var otpSentMessageDisplay = (this.state.displayOtpSentMessage ?
            <div className="text-center otp-success">{this.state.otpSentMessage}</div> : "");
        var resendOtpLink = (this.state.showResendLink && !this.state.validatingOtp) ?
            <a className={"text-center help "}
                onClick={this.resendOtp}>
                {S.getLocaleText("loginView.resendOtp")}
            </a> : "";

        if (this.state.resendingOtp) {
            resendOtpLink =
                <div className={"text-center help loading-spinner " + (!this.state.resendingOtp ? "hide" : "")} />;
        }

        var validateBtnText = this.state.validatingOtp ? S.getLocaleText("loginView.validatingOtp") : S.getLocaleText("loginView.validateOtp");
        return (
            <div className={"center-align login-fields-container data-input-form " + this.props.ctrCls}>
                <div className={"client-logo {0}".format(hideLogoCls)} style={this.props.topLogoStyle} />
                <div className={"forgot-password-container otp-validation-container center-align-content"}>
                    <div key="userInputDisplay" className="input-item">
                        <SkilltronUI.util.InputWithIcon ctrCls="" value={this.state.otp}
                            iconCls="icon-user"
                            onChange={this.changeOtp}
                            placeholder={S.getLocaleText("loginView.otpFieldPlaceholder")} />
                    </div>
                    <div className="button-container">
                        {resendOtpLink}
                        <AppButton buttonLabel={validateBtnText}
                            buttonCls={"input-item action "}
                            buttonIconCls={this.state.validatingOtp ? "icon-login" : ""}
                            clickHandler={this.validateOtp}
                            disabled={this.state.otp.trim() === '' || this.state.validatingOtp}>
                            <div className={"loading-spinner " + (!this.state.validatingOtp ? "hide" : "")} />
                        </AppButton>
                    </div>
                    {errorMessageDisplay}
                    {otpSentMessageDisplay}
                </div>
            </div>);
    },

    validateOtp: function () {
        var me = this;
        this.setState({
            validatingOtp: true
        }, function () {
            var otpValidationOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/validateOTP/{0}".format(this.state.otp)),
                headers: [{ name: "intermediateaccesstoken", value: me.props.intermediateToken }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    me.setState({
                        validatingOtp: false
                    }, function () {
                        var authResponse = JSON.parse(responseText);
                        var otpReTryCount = me.props.authStepConfig.allowedRetryCount ? me.props.authStepConfig.allowedRetryCount : 3;
                        if (authResponse.error) {
                            if (me.state.reSubmitCount < otpReTryCount) {
                                me.setState({
                                    reSubmitCount: me.state.reSubmitCount + 1,
                                    displayOtpSentMessage: false
                                }, me.setErrorMessage);
                            } else {
                                me.props.onCancel();
                            }
                        } else {
                            me.setState({
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING // To display spinner while navigating or validating the user with final auth API
                            }, function () {
                                me.props.onOtpValidationCompletion(authResponse);
                            });
                        }
                    });
                }
            });
            otpValidationOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    me.setErrorMessage();
                }
            });
        });
    },

    setErrorMessage: function () {
        this.setState({
            errorMessage: S.getLocaleText("loginView.invalidOtp"),
            displayErrorMessage: true
        });
    },

    clearErrorMessage: function () {
        if (this.state.displayErrorMessage) {
            this.setState({
                errorMessage: "",
                displayErrorMessage: false
            });
        }
    },

    changeOtp: function (otpValue) {
        this.setState({
            otp: otpValue
        }, function () {
            this.clearErrorMessage();
        });
    },

    resendOtp: function () {
        var me = this;
        this.setState({
            showResendLink: false,
            resendingOtp: true,
            displayOtpSentMessage: false
        }, function () {
            var otpResendOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/resendOTP"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{ name: "intermediateaccesstoken", value: me.props.intermediateToken }],
                callback: function (data) {
                    if (data) {
                        response = JSON.parse(data);
                        if (response.type && response.type == 'success') {
                            me.setOtpSentMessage(response);
                        }
                    }
                    var otpResendCount = me.props.authStepConfig.allowedResendCount ? me.props.authStepConfig.allowedResendCount : 3;
                    me.setState({
                        resendingOtp: false
                    }, function () {
                        if (otpResendCount > me.state.reSentCount) {
                            me.initiateResendTimeOut();
                        }
                    });
                }
            });
            otpResendOperation.submitRequest();
        });
    },

    setOtpSentMessage: function (response) {
        var otpSentMessage;
        if (response.maskedMobileNumber?.length > 0 && response.maskedEmailAddress.length > 0) {
            otpSentMessage = S.getLocaleText("loginView.otpSuccessCode1").format(response.maskedMobileNumber, response.maskedEmailAddress);
        }
        else {
            var otpSentTo = response.maskedEmailAddress.length > 0 ? response.maskedEmailAddress : response.maskedMobileNumber;
            otpSentMessage = S.getLocaleText("loginView.otpSuccessCode2").format(otpSentTo);
        }
        this.setState({
            otpSentMessage: otpSentMessage,
            displayOtpSentMessage: true
        }, function () {
            this.clearErrorMessage();
        });
    },
    getErrorMessage: function (failureCode, message) {
        switch (failureCode) {
            case 1001:
                return S.getLocaleText("loginView.otpErrorCode1");
            case 1002:
                return S.getLocaleText("loginView.loginErrorCode9");
            case 1003:
                return S.getLocaleText("loginView.loginErrorCode10");
            case 1004:
                return S.getLocaleText("loginView.otpErrorCode2");
            case 9999:
                return message;
            case 9998:
            default:
                return S.getLocaleText("loginView.loginErrorCodeDefault");
        }
    }

});
