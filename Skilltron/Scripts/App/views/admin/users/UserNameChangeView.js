Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserNameChangeView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userObject: React.PropTypes.object.isRequired,
        onUserNameChange: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        onSave: React.PropTypes.func,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onSave: Utils.emptyFn,
            onUserNameChange: Utils.emptyFn,
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            currentUserName: "",
            newUserName: "",
            confirmUserName: "",
            userNameCheckInProgress: false,
            doesNewUserNameAlreadyExist: false
        };
    },

    render: function () {
        var userNameWarningLabel = S.getLocaleText("admin.changeUserIdView.warningLabel"),
            userNameWarningText = S.getLocaleText("admin.changeUserIdView.warningText");

        var userNameExistsError = "";
        if (this.state.doesNewUserNameAlreadyExist === true) {
            userNameExistsError = S.getLocaleText("admin.changeUserIdView.UserIdAlreadyExists");
        }

        var emailWarningText = "";
        if (this.props.userObject.email === null || this.props.userObject.email === "") {
            emailWarningText = <div className={"warning-text email-warning-text"}>
                {S.getLocaleText("admin.changeUserIdView.emptyEmailWarning")}
            </div>
        }

        return <div className={"username-change-view " + this.props.ctrCls}>
            <div className={"username-change-form data-input-form"}>
                <div className={"form-heading"}>
                    {S.getLocaleText("admin.changeUserIdView.changeUserIdText")}
                </div>
                <div className={"form-section"}>
                    <div className={"warning-text"}>
                        <b>{userNameWarningLabel}</b> <br/>
                        {userNameWarningText}
                    </div>

                    <div className="input-item">
                        <SkilltronUI.util.RequiredField ctrCls="new-username-field" invalidMessage={userNameExistsError}
                            labelItem={S.getLocaleText("admin.changeUserIdView.newUserIdLabel")}>
                            <div className="new-username-field-input">
                                <input value={this.state.newUserName}
                                   disabled={this.state.userNameCheckInProgress === true}
                                   type={"text"}
                                   onBlur={this.validateNewUserName}
                                onChange={this.updateNewUserName}>
                                </input>
                                {this.state.userNameCheckInProgress === true ? <div className="loading-spinner" /> : null}
                            </div>
                        </SkilltronUI.util.RequiredField>
                    </div>
                    <div className="input-item">
                        <SkilltronUI.util.RequiredField ctrCls="" invalidMessage={this.state.confirmUserNameError}
                                                        labelItem={S.getLocaleText("admin.changeUserIdView.confirmUserIdLabel")}>
                            <input value={this.state.confirmUserName}
                                   type={"text"}
                                   onBlur={this.validateNewUserNamesMatching}
                                   onChange={this.requestChange("confirmUserName")}/>
                        </SkilltronUI.util.RequiredField>
                    </div>
                    {emailWarningText}
                    <div className={" button-container text-center user-form-button-container"}>
                        <AppButton buttonIconCls="icon-close-delete"
                                   buttonLabel={S.getLocaleText("common.cancelButton")}
                                   buttonCls={"secondary-button edit-username "}
                                   clickHandler={this.props.onCancel}/>
                        <AppButton buttonIconCls="icon-save" buttonLabel={S.getLocaleText("common.saveButton")}
                                   buttonCls={"action edit-username "}
                                    disabled={!this.isFormValid()}
                                   clickHandler={this.saveUserName}/>
                    </div>
                </div>
            </div>
        </div>
    },

    validateNewUserNamesMatching: function () {
        var errorMessage = "";
        if (this.state.confirmUserName !== "") {
            if (this.state.newUserName.toLowerCase() !== this.state.confirmUserName.toLowerCase()) {
                errorMessage = S.getLocaleText("admin.changeUserIdView.UserIdSuppliedNotMatchLabel");
            }
        }

        this.setState({
            confirmUserNameError: errorMessage
        });
    },

    validateNewUserName: function () {
        var matchingError = "", me = this;
        if (this.state.confirmUserName !== "" && (this.state.newUserName !== this.state.confirmUserName)) {
            matchingError = S.getLocaleText("admin.changeUserIdView.UserIdSuppliedNotMatchLabel");
        }
        this.setState({
            userNameCheckInProgress: true,
            confirmUserNameError: matchingError
        });

        var userNameExistsCheck = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/doesUserNameAlreadyExist"),
            parameterString: JSON.stringify({
                stringParameter: this.state.newUserName.toLowerCase()
            }),
            callback: function (data) {
                var userNameAlreadyExists = JSON.parse(data);
                var errorMessage = "";
                if (userNameAlreadyExists) {
                    errorMessage = S.getLocaleText("admin.changeUserIdView.UserIdAlreadyExists");
                }
                me.setState({
                    userNameCheckInProgress: false,
                    doesNewUserNameAlreadyExist: userNameAlreadyExists,
                    newUserNameError: errorMessage
                });
            }
        });
        userNameExistsCheck.submitRequest();
    },

    updateNewUserName: function (e) {
        this.setState({
            doesNewUserNameAlreadyExist: false,
            newUserName: e.currentTarget.value
        });
    },
 
    isFormValid: function () {
        return (this.state.newUserName.toLowerCase() !== "" && this.state.confirmUserName.toLowerCase() !== "")
            && this.isCurrentUserNameIsValid() && this.isNoErrorInForm();
    },

    isCurrentUserNameIsValid: function () {
        return this.props.user.userId !== this.props.userObject.userId ||
            this.props.user.userName === this.state.currentUserName;
    },

    isNoErrorInForm: function () {
        return this.state.confirmUserNameError === "" && this.state.newUserNameError === "";
    },

    saveUserName: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.changeUserIdView.updatingUserId")});
        var dataToSave = {
            UserId: this.props.userObject.userId,
            userName: this.state.confirmUserName,
            oldUserName: this.props.userObject.userName
        };
        var updateUserNameOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/updateUserName"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                if (response !== true) {
                    var responseObject = JSON.parse(response);
                    if (responseObject.errorCode === "USER_NAME_EXISTS") {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("admin.changeUserIdView.UserIdAlreadyExists")
                        });
                    }
                    return;
                }
                me.props.onUserNameChange(dataToSave.userName);
            }
        });
        updateUserNameOperation.submitRequest();
    }
});
