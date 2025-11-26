Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserPasswordChangeView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userObject: React.PropTypes.object.isRequired,
        onPasswordChange: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        isUserView: React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onPasswordChange: Utils.emptyFn,
            ctrCls: "",
            isUserView: false,
        };
    },

    getInitialState: function () {
        return {
            currentPassword: "",
            newPassword: "",
            confirmPassword: "",
        };
    },

    render: function () {
        var currentPasswordField = "";
        if (this.props.isUserView) {
            currentPasswordField = (
                <div className="input-item">
                    <SkilltronUI.util.RequiredField
                        ctrCls=""
                        invalidMessage={this.state.currentPasswordError}
                        labelItem={S.getLocaleText("admin.changePasswordView.currentPasswordLabel")}
                    >
                        <SkilltronUI.util.InputWithIcon
                            inputType="password"
                            ref="currentPasswordRef"
                            value={this.state.currentPassword}
                            onChange={this.requestChange("currentPassword", "currentPasswordRef")}
                        />
                    </SkilltronUI.util.RequiredField>
                </div>
            );
        }
        return (
            <div className={"password-change-view " + this.props.ctrCls}>
                <div className={"password-change-form data-input-form"}>
                    <div className={"form-heading"}>
                        {S.getLocaleText("admin.changePasswordView.changePasswordHeading")}
                    </div>
                    <div className={"form-section"}>
                        {currentPasswordField}
                        <div className="input-item">
                            <SkilltronUI.util.RequiredField
                                ctrCls=""
                                invalidMessage={this.state.newPasswordError}
                                labelItem={S.getLocaleText("admin.changePasswordView.newPasswordLabel")}
                            >
                                <SkilltronUI.util.InputWithIcon
                                    inputType="password"
                                    ref="newPasswordRef"
                                    value={this.state.currentPassword}
                                    onChange={this.requestChange("newPassword", "newPasswordRef")}
                                    onBlur={this.validateNewPassword}
                                />
                            </SkilltronUI.util.RequiredField>
                        </div>
                        <div className="input-item">
                            <SkilltronUI.util.RequiredField
                                ctrCls=""
                                invalidMessage={this.state.confirmPasswordError}
                                labelItem={S.getLocaleText("admin.changePasswordView.confirmPasswordLabel")}
                            >
                                <SkilltronUI.util.InputWithIcon
                                    inputType="password"
                                    ref="confirmPasswordRef"
                                    value={this.state.currentPassword}
                                    onChange={this.requestChange("confirmPassword", "confirmPasswordRef")}
                                    onBlur={this.validateNewPasswordsMatching}
                                />
                            </SkilltronUI.util.RequiredField>
                        </div>
                        <div
                            className={" button-container text-center user-form-button-container"}
                        >
                            <AppButton
                                buttonIconCls="icon-close-delete"
                                buttonLabel={S.getLocaleText("common.cancelButton")}
                                buttonCls={"secondary-button edit-password "}
                                clickHandler={this.props.onCancel}
                            />
                            <AppButton
                                buttonIconCls="icon-save"
                                buttonLabel={S.getLocaleText("common.saveButton")}
                                buttonCls={"action edit-password "}
                                disabled={!this.isFormValid()}
                                clickHandler={this.savePassword}
                            />
                        </div>
                    </div>
                </div>
            </div>
        );
    },

    validateCurrentPassword: function () {
        /*var errorMessage = "";
        if (this.props.userObject.password !== this.state.currentPassword) {
            errorMessage = "Your current password is not right";
        }
        this.setState({
            currentPasswordError: errorMessage
        });*/
    },

    validateNewPasswordsMatching: function () {
        var errorMessage = "";
        if (this.state.newPassword !== this.state.confirmPassword) {
            errorMessage = S.getLocaleText("admin.changePasswordView.passwordSuppliedNotMatchLabel");
        }
        this.setState({
            confirmPasswordError: errorMessage,
        });
    },

    validateNewPassword: function () {
        var errorMessage = "", matchingError = "";
        if (this.props.userObject.password === this.state.newPassword) {
            errorMessage = S.getLocaleText("admin.changePasswordView.newandCurrentPasswordNotMatchLabel");
        }
        else if (this.state.confirmPassword !== "" && (this.state.newPassword !== this.state.confirmPassword)) {
            matchingError = S.getLocaleText("admin.changePasswordView.passwordSuppliedNotMatchLabel")
        }
        if (!this.isRegexPassed()) {
            errorMessage = S.getLocaleText("admin.changePasswordView.passwordMoreSecureMsg");
        }
        this.setState({
            newPasswordError: errorMessage,
            confirmPasswordError: matchingError,
        });
    },

    isFormValid: function () {
        return ((((this.props.user.userId !== this.props.userObject.userId) || this.state.currentPassword !== "") && this.state.newPassword !== "" && this.state.confirmPassword !== "") && this.isNoErrorInForm());
    },

    isRegexPassed: function () {
        var passwordRegexString = this.props.user.getPasswordComplexityRegex();
        if (passwordRegexString !== "") {
            var passwordRegex = new RegExp(passwordRegexString);
            return passwordRegex.test(this.state.newPassword);
        } else {
            return true;
        }
    },

    isNoErrorInForm: function () {
        return this.state.confirmPasswordError === "" && this.state.newPasswordError === "";
    },

    savePassword: function () {
        var me = this;
        var logoConfig = LogoLoader.getLogoConfig();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.changePasswordView.updatingPasswordMsg")});
        var dataToSave = {
            UserId: this.props.userObject.userId,
            password:this.state.confirmPassword ,
            oldPassword: this.state.currentPassword
        }
        if(logoConfig.authManager === Skilltron.app.AppHelper.AuthManager.LOGIN_WITH_ENCRYPTION){
            var dataToSave = {
              UserId: this.props.userObject.userId,
              password: Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, this.state.confirmPassword) ,
              oldPassword: Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, this.state.currentPassword),
              authType: logoConfig.authManager
            };
        }
        var updatePasswordOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/updatePassword"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (data == "false") {
                    me.setState({
                        currentPasswordError: S.getLocaleText("admin.changePasswordView.currentPasswordNotRightMsg")
                    });
                } else {
                    me.props.onPasswordChange(dataToSave.password);
                }
            },
        });
        updatePasswordOperation.submitRequest();
    },
});

