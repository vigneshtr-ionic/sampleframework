import passwordResetErrorCode from '../errors/passwordResetErrorCode';
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ResetPasswordView = React.createClass({

    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        onPasswordReset: React.PropTypes.func,
        stringParameter: React.PropTypes.oneOfType([React.PropTypes.string, React.PropTypes.object]),
        topLogoStyle: React.PropTypes.object,
        isNewPasswordFlow: React.PropTypes.bool,
        onAuthenticationCompletion: React.PropTypes.func,
        canLoginAfterReset: React.PropTypes.bool,
        isDefaultPasswordChangeFlow: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onPasswordReset: Utils.emptyFn,
            stringParameter: "",
            isNewPasswordFlow: false,
            onAuthenticationCompletion: Utils.emptyFn,
            canLoginAfterReset: false,
            isDefaultPasswordChangeFlow: false
        };
    },

    getInitialState: function () {
        return {
            updatingPassword: false,
            confirmPassword: "",
            errorMessage: "",
            password: "",
            passwordStrengthValidate: false,
            passwordResetParams: {},
            linkExpired: false,
            passwordUpdated: false,
            toShowPasswordPolicy: false
        };
    },

    componentDidMount: function () {
        if (this.props.isNewPasswordFlow) {
            this.verifyLinkForNewPassword();
        } else {
            this.validateResetLink();
        }
    },

    verifyLinkForNewPassword: function () {
        var me = this;
        var newPasswordLinkVerification = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/validateWelcomeEmailLink"),
            parameterString: JSON.stringify({
                authRef: me.props.encryptedAuthRef
            }),
            callback: function (response) {
                var data = JSON.parse(response);
                if (data.isValid) {
                    return;
                }
            }
        });
        newPasswordLinkVerification.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                Skilltron.app.AppHelper.navigateToUrl("/", true);
                response = JSON.parse(responseText);
                var message = response.message;
                if (message === "Invalid Link") {
                    errorMessage = S.getLocaleText("newPasswordFlow.invalidLinkMessage");
                } else if (message === "Link Expired") {
                    errorMessage = S.getLocaleText("newPasswordFlow.expiredMessage");
                } else if (message === "Link already consumed") {
                    errorMessage = S.getLocaleText("newPasswordFlow.alreadyUsedMessage");
                }
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: errorMessage
                });
            }
        });
    },

    validateResetLink: function () {
        var me = this;
        var validateResetLinkOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/validatePasswordResetLink"),
            parameterString: JSON.stringify({
                stringParameter: this.props.stringParameter.data ? this.props.stringParameter.data : this.props.stringParameter,
                uniqueID: new Date().valueOf(),
                referrer: document.referrer || ""
            }),
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                if (response.errorResponse !== null) {
                    me.setState({
                        errorMessage: response.errorResponse,
                        linkExpired: true
                    });
                } else {
                    me.setState({
                        passwordResetParams: response
                    });
                }
            }
        });

        validateResetLinkOperation.submitRequest();
    },

    showPasswordPolicy: function () {
        this.setState({
            toShowPasswordPolicy: true
        });
    },

    closePolicy: function () {
        this.setState({
            toShowPasswordPolicy: false
        });
    },

    render: function () {
        const {
            confirmPassword,
            errorMessage,
            linkExpired,
            password,
            passwordUpdated,
            passwordStrengthValidate,
            toShowPasswordPolicy,
            updatingPassword,
        } = this.state;

        const {
            canLoginAfterReset,
            isNewPasswordFlow,
            stringParameter,
            topLogoStyle
        } = this.props;

        let buttonLabel = !updatingPassword ? S.getLocaleText("resetPasswordView.resetPassword") : S.getLocaleText("resetPasswordView.resetingPassword");
        let passwordsMatch = password === confirmPassword && password.length !== 0 && confirmPassword.length !== 0;
        let confirmPwdIsSubstring = password.indexOf(confirmPassword) !== -1;
        let confirmPwdIconCls = confirmPwdIsSubstring ? (passwordsMatch ? "icon-correct" : "") : "icon-wrong";
        let pwdIconCls = passwordStrengthValidate ? "icon-correct" : (errorMessage.length === 0 ? "" : "icon-wrong");
        let postResetButtonLabel = passwordUpdated ? S.getLocaleText("resetPasswordView.postResetButtonLabel") : S.getLocaleText("resetPasswordView.postResetingButtonLabel");
        let errorMessageCtr, formInputs;
        let toRender = "", loadingMessage = "";

        if (stringParameter.passwordComplexityRules) {
            toRender = stringParameter.passwordComplexityRules.map(function (item, index) {
                return <div key={index} className="password-policy">
                    <div className="policy-number">{index + 1}.</div>
                    <div className="policy-text">{item}</div>
                </div>
            });
        }
        if (toShowPasswordPolicy) {
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <div className="password-agreement">
                        <div className="password-header">
                            <AppButton
                                buttonCls="close-button-icon deletion-icon"
                                buttonIconCls="icon-close-delete"
                                clickHandler={this.closePolicy}
                            />
                            <div className="password-heading">
                                {S.getLocaleText("loginView.passwordPolicy")}
                            </div>
                        </div>
                        {toRender}
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        if (errorMessage.length === 0) {
            errorMessageCtr = confirmPwdIsSubstring ? null : (
                <div key="errorMessage" className="login-error">
                    {S.getLocaleText("resetPasswordView.error.pwdDoesnotMatch")}
                </div>
            );
        } else {
            errorMessageCtr = (<div key="errorMessage" className="login-error">{errorMessage}</div>);
        }
        let canSubmit = passwordsMatch && !updatingPassword;
        let onClickHandler = () => {
            if(!canSubmit){
                return;
            }
            else if(isNewPasswordFlow){
                this.setNewPasswordAndLoginUser();
            }
            else{
                this.resetPassword();
            }
        };

        if (passwordUpdated) {
            if (!canLoginAfterReset) {
                loadingMessage = (
                    <div className="success-message text-center">
                        {S.getLocaleText("newPasswordFlow.passwordUpdatedMessage")}
                        <br />
                        {S.getLocaleText("newPasswordFlow.redirectingToLoginPage")}
                    </div>
                );
            } else {
                loadingMessage = (
                    <div className="success-message text-center">
                        {S.getLocaleText("newPasswordFlow.passwordUpdatedMessage")}
                        <br />
                        {S.getLocaleText("newPasswordFlow.loggingYouIn")}
                    </div>
                );
            }
            formInputs = (
                <div className="success-message-ctr">
                    <div className="success-message text-center">
                        {loadingMessage}
                    </div>
                    <div className={"loading-spinner "} />
                </div>
            );
        }
        else if (!linkExpired) {
            if (updatingPassword) {
                formInputs = (
                    <AppButton
                        buttonLabel={postResetButtonLabel}
                        buttonCls={"input-item action "}
                        disabled={true}
                    >
                        <div className="loading-spinner" />
                    </AppButton>
                );
            } else {
                formInputs = (
                    <div className="form-inputs-ctr">
                        <div key="username" className="input-item">
                            <div className="input-label-item">{S.getLocaleText("resetPasswordView.newPassword")}</div>
                            <SkilltronUI.util.InputWithIcon
                                iconCls={linkExpired ? "icon-password" : pwdIconCls}
                                value={password}
                                ctrCls={"full-width " + (linkExpired ? "icon-password" : pwdIconCls)}
                                ref="passwordRef"
                                inputType="password"
                                onChange={this.requestChange("password", "passwordRef")}
                                onBlur={this.passwdIsRegexPassed}
                                placeholder={S.getLocaleText("resetPasswordView.setPwdPlaceholder")}
                            />
                        </div>
                        <div key="password" className="input-item">
                            <div className="input-label-item">{S.getLocaleText("resetPasswordView.confirmPassword")}</div>
                            <SkilltronUI.util.InputWithIcon
                                inputType="password"
                                ctrCls={"full-width " + confirmPwdIconCls}
                                iconCls={confirmPwdIconCls}
                                value={confirmPassword}
                                ref="confirmPasswordRef"
                                onChange={this.requestChange("confirmPassword", "confirmPasswordRef")}
                                placeholder={S.getLocaleText("resetPasswordView.confirmPwdPlaceholder")}
                            />
                        </div>
                        <div className="reset-container">
                            <AppButton
                                buttonLabel={buttonLabel}
                                buttonCls={"input-item action "}
                                buttonIconCls={updatingPassword ? "icon-login" : ""}
                                clickHandler={onClickHandler}
                                disabled={!passwordsMatch || updatingPassword}>
                                <div className={"loading-spinner " + (updatingPassword ? "" : "hide")}/>
                            </AppButton>
                            {!!(
                                stringParameter.passwordComplexityRules &&
                                stringParameter.passwordComplexityRules.length > 0 &&
                                stringParameter.passwordRegex !== ""
                            ) && (
                                <a className="text-center help" onClick={this.showPasswordPolicy}>
                                    {S.getLocaleText( "loginView.passwordPolicy")}
                                </a>
                            )}
                        </div>
                    </div>
                )
            }
        }

        return (
            <form
                className="center-align login-fields-container data-input-form"
                onSubmit={onClickHandler}
            >
                <div className="client-logo" style={topLogoStyle} />
                {formInputs}
                {errorMessageCtr}
            </form>
        );
    },

    setNewPasswordAndLoginUser: function () {
        this.setState({
            updatingPassword: true
        });
        var me = this;
        var setNewPasswordOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/resetPasswordfortheFirstTime"),
            suppressEvents: true,
            parameterString: JSON.stringify({
                authRef: me.props.encryptedAuthRef,
                newPassword: me.state.password,
                uniqueID: new Date().valueOf()
            }),
            callback: function (response) {
                var loginResponse = JSON.parse(response);
                me.setState({
                    updatingPassword: false
                }, function () {
                    me.props.onAuthenticationCompletion(loginResponse);
                });
            }
        });
        setNewPasswordOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                let response = JSON.parse(responseText);
                let errorMessage = response.message;
                me.setState({
                    updatingPassword: false,
                    password: "",
                    errorMessage: errorMessage,
                    confirmPassword: "",
                    passwordUpdated: false
                })
            }
        });
    },

    resetPassword: function () {
        var me = this;
        var resetPassword = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/resetPassword"),
            suppressEvents: true,
            parameterString: JSON.stringify({
                userInfo: this.props.stringParameter.data ? this.props.stringParameter.data : this.props.stringParameter,
                password: this.state.password
            }),
            callback: function (responseText) {
                me.setState({
                        updatingPassword: false,
                        password: "",
                        errorMessage: "",
                        confirmPassword: "",
                        passwordUpdated: true
                    },
                    function () {
                        if(me.props.isDefaultPasswordChangeFlow){
                            me.props.onAuthenticationCompletion()
                        }else{
                            setTimeout(me.props.onPasswordReset, 2000)
                        }
                    });
            }
        });

        this.setState({
            errorMessage: "",
            updatingPassword: true
        }, function () {
            resetPassword.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    const response = JSON.parse(responseText);
                    let errorMessage;
                    if(response.errorCode){
                        errorMessage = passwordResetErrorCode[response.errorCode];
                    }
                    else{
                        errorMessage = response.message;
                    }
                    me.setState({
                        updatingPassword: false,
                        password: "",
                        errorMessage: errorMessage,
                        confirmPassword: "",
                        passwordUpdated: false
                    })
                }
            });
        });
    },

    passwdIsRegexPassed: function () {
        this.setState({
            errorMessage: ""
        }, ()=>{
            const {passwordComplexity} = this.state.passwordResetParams;
            if (passwordComplexity !== "") {
                const passwordRegex = new RegExp(passwordComplexity);
                const passwordStrengthValidate = passwordRegex.test(this.state.password);
                this.setState({
                    errorMessage: !passwordStrengthValidate ? S.getLocaleText("resetPasswordView.error.pwdStrengthValidateErr") : "",
                    passwordStrengthValidate: passwordStrengthValidate
                });
            }
        });
    },


});
