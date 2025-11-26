Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.RegistrationView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        user: React.PropTypes.object,
        queryParams: React.PropTypes.string,
        retrievingUser:React.PropTypes.bool,
        moduleId:React.PropTypes.number,
        gameinarSessionId:React.PropTypes.string
    },

    getInitialState: function () {
        return {
            viewState: this.props.viewState ||SkilltronUI.view.RegistrationView.ViewStates.DEFAULT , // 1 - Normal, 2 - sign-up, 3 -singup error, 4 -guest thankyou
            userName: "",
            email: "",
            gameinarToken:"",
            user:null,
            moduleMetaData:null,
            errorMessage: "",
            logoConfig: {},
            queryParams: ""
        };
    },
    componentDidMount: function () {

         if(this.props.user){
             if(this.props.gameinarSessionId && this.props.user.userName){
                 this.proceedToGameinarRegistration(this.props.user);
             }
             else{
                 this.proceedToGuestLogin(this.props.user);
             }
         }
    },
    componentWillReceiveProps: function (nextProps) {
        // When this component receives the property retrievingUser as false, and we get the user info we will proceed to guest login
        if (this.props.retrievingUser !== nextProps.retrievingUser && nextProps.retrievingUser === false && nextProps.user) {
            if(this.props.gameinarSessionId && nextProps.user.userName){
                this.proceedToGameinarRegistration(nextProps.user);
            }
            else{
                this.proceedToGuestLogin(nextProps.user);
            }
        }
        if (this.props.retrievingUser !== nextProps.retrievingUser && nextProps.retrievingUser === false  ) {
            var gameinarInfoString = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_INFO)
            if (gameinarInfoString) {
                var gameinarInfo = JSON.parse(gameinarInfoString);
                this.proceedToGameinarRegistration({email: gameinarInfo.userName, firstName: gameinarInfo.displayName});
            }
        }
    },
    render: function () {
        var isDisabled = !this.canLogin() || this.state.viewState === 2;
        var logoConfig = LogoLoader.getLogoConfig();
        var loginButtonLabel = "", loginButtonCls = "";
        if (this.state.viewState !== 2) {
            loginButtonLabel = S.getLocaleText("registrationView.registerButton");
        } else {
            if (this.state.decryptingUserRef === true) {
                loginButtonLabel = "Determining your authentication type...";
                loginButtonCls = "decryption-in-progress";
            } else {
                loginButtonLabel = S.getLocaleText("registrationView.registerButton");
            }
        }

        // Extract branding-related metadata
        var clientSegmentCls = logoConfig.clientSegment;
        var ieSupportCls = Heuristix.BrowserDetect.isIE() ? " IE-support" : "";
        var topLogoStyle = {
            backgroundImage: "url({0})".format(logoConfig.toplogo),
            backgroundColor: logoConfig.bgColor
        };

        var leftLogoStyle = {}, hideLeftLogo = "";
        if (logoConfig.leftLogo) {
            leftLogoStyle.backgroundImage = "url({0})".format(logoConfig.leftLogo);
        } else {
            hideLeftLogo = "hide";
        }

        var rightLogoStyle = {}, hideRightLogo = "";
        if (logoConfig.rightLogo) {
            rightLogoStyle.backgroundImage = "url({0})".format(logoConfig.rightLogo);
        } else {
            hideRightLogo = "hide";
        }

        var topPaneStyle = {};
        if (logoConfig.loginBgStyle) {
            topPaneStyle.background = logoConfig.loginBgStyle;
        }
        var errorMessageDisplay = "";
        if (this.state.viewState === SkilltronUI.view.RegistrationView.ViewStates.ERROR) {
            errorMessageDisplay = <div key="errorMessage" className="login-error">{this.state.errorMessage}</div>;
        }
        var registrationDisplay = "";
        if (this.state.viewState === SkilltronUI.view.RegistrationView.ViewStates.GUEST_THANK_YOU_PAGE) {
            registrationDisplay = (<div className="center-align login-fields-container guest-thankyou data-input-form">
                <div className="client-logo" style={topLogoStyle}/>
                <div className={"thankyou-text"}>{S.getLocaleText("registrationView.thankyouMessage")}</div>
            </div>);
        }
        else if(this.state.viewState === SkilltronUI.view.RegistrationView.ViewStates.GAMEINAR_SESSION){
            var paramsInfo = JSON.parse(atob(this.props.queryParams))
           return( <SkilltronUI.view.live.GameinarSession
                mode={SkilltronUI.view.live.DisprzLiveV2.Modes.LIVE}
                isInstructor={false}
                user={this.state.user}
                isGuest={true}
                batchId={paramsInfo.batchId}
                moduleMetaData={this.state.moduleMetaData}
                onClose={this.closeSession}
                userContext={Skilltron.app.AppHelper.UserContexts.LEARNER}
                gameinarToken={this.state.gameinarToken}
                externalAppUrl = {paramsInfo.externalAppUrl}
                gameinarSessionId={this.props.gameinarSessionId}
                moduleId={parseInt(paramsInfo.moduleId)}/>)
        }
        else {
            registrationDisplay = (
                <form className="center-align login-fields-container data-input-form" onSubmit={this.onSubmit}>
                    <div className="client-logo" style={topLogoStyle}/>
                    <div className={"detail-text"}>{S.getLocaleText("registrationView.getStartedText")}</div>
                    <div key="username" className={"input-item " + (this.state.autoSignIn ? "hide" : "")}>
                        <div className="input-label-item">{S.getLocaleText("registrationView.usernameField")}</div>
                        <SkilltronUI.util.InputWithIcon iconCls="icon-user" value={this.state.userName}
                                                        ref="userNameRef"
                                                        onChange={this.requestChange("userName", "userNameRef")}
                                                        placeholder={S.getLocaleText("registrationView.usernameFieldPlaceholder")}/>
                    </div>
                    <div key="email" className={"input-item " + (this.state.autoSignIn ? "hide" : "")}>
                        <div className="input-label-item">{S.getLocaleText("registrationView.email")}</div>
                        <SkilltronUI.util.InputWithIcon iconCls="icon-emailsettings"
                                                        value={this.state.password}
                                                        ref="emailRef"
                                                        onChange={this.requestChange("email", "emailRef")}
                                                        placeholder={S.getLocaleText("registrationView.emailFieldPlaceholder")}/>
                    </div>
                    <AppButton buttonLabel={loginButtonLabel} buttonCls={"action " + loginButtonCls}
                               buttonIconCls={this.state.viewState !== 2 ? "icon-login" : ""}
                               clickHandler={this.onSubmit} disabled={isDisabled}>
                        <div className={"loading-spinner " + (this.state.viewState !== 2 ? "hide" : "")}/>
                    </AppButton>
                    <AppButton buttonLabel={S.getLocaleText("userUnauthorizedView.loginNowButtonLabel")}
                               buttonCls={"guest-login-btn"}
                               clickHandler={this.navigateToLogin}/>
                    {errorMessageDisplay}
                </form>);
        }
        return (
            <div className={"login-container registration-view " + clientSegmentCls + ieSupportCls}>
                {registrationDisplay}
                <div className={"partner-logo " + hideLeftLogo} style={leftLogoStyle}>
                    <div className="caption-text">{logoConfig.leftCaption}</div>
                </div>
                <div className={"learntron-logo " + hideRightLogo} style={rightLogoStyle}>
                    <div className="caption-text">{logoConfig.rightCaption}</div>
                </div>
                <a ref={"guestUrl"} className="guest-url-link" href={"#"}></a>
            </div>
        );
    },
    navigateToLogin: function () {
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath()); //This will come to the same page after login and it will take to the normal guest flow
        Skilltron.app.AppHelper.navigateToUrl("/"); //Navigation to login page
    },
    navigateToGameinarSession:function () {
        var paramsInfo = JSON.parse(atob(this.props.queryParams));
        Skilltron.app.AppHelper.navigateToUrl("/l/gameinar/join/{0}/{1}/{2}".format(paramsInfo.moduleId,paramsInfo.batchId, this.props.gameinarSessionId));
    },
    setForgotPasswordState: function () {
        this.setState({
            viewState: 4
        });
    },

    setLoginViewState: function () {
        this.setState({
            viewState: 1
        });
    },
    isEmailValid: function (email) {
        var isEmail = "",
            filter = /^([\w-+\.]+)@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.)|(([\w-]+\.)+))([a-zA-Z]{2,4}|[0-9]{1,3})(\]?)$/;
        if (filter.test(email)) {
            isEmail = true;
        } else {
            isEmail = false;
        }
        return isEmail;
    },
    closeSession:function () {
      this.setState({
          viewState:SkilltronUI.view.RegistrationView.ViewStates.GUEST_THANK_YOU_PAGE
      },function(){
          sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_INFO);
      })
    },
    canLogin: function () {
        var canProceed = (this.state.email && this.state.email.length > 0 && this.isEmailValid(this.state.email)) &&
            (this.state.userName && this.state.userName.length > 0);
        return canProceed;
    },
    proceedToGuestLogin:function (user) {
        var paramsInfo = JSON.parse(atob(this.props.queryParams));
        paramsInfo.userName = user.userName;
        paramsInfo.firstName = user.firstName;
        paramsInfo.password = user.password;
        paramsInfo.email = user.email;
        this.signUpGuest(paramsInfo)
    },

    onSubmit: function (e) {
        if (e) { // Done to surpass the issue here - https://github.com/facebook/react/issues/2840
            e.preventDefault();
        }

        if (!this.canLogin()) { // Validating since hitting enter key will attempt to login
            return;
        }

        this.setState({
            viewState: 2
        });

        //Creating a guest user acct for the user with email as User ID
        var user ={
            userName:this.state.email,
            firstName:this.state.userName,
            email: this.state.email
        }
        if(this.props.gameinarSessionId){
            this.proceedToGameinarRegistration(user);
        }
        else{
            this.proceedToGuestLogin(user)
        }

    },
    proceedToGameinarRegistration:function (user) {
        var paramsInfo = JSON.parse(atob(this.props.queryParams))
        var request = {
            userName:user.email,
            firstName:user.firstName,
            moduleId:paramsInfo.moduleId,
            batchId:paramsInfo.batchId,
            dbPointer:paramsInfo.clientIdentifier,
            gameinarSessionId:this.props.gameinarSessionId
        }
        var me = this;
        var registrationRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/registerGameinarSession"),
            isAnonymous: true,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(request),
            callback: function (data) {
                var response = JSON.parse(data);
                var currentUser = {
                    userName:user.userName,
                    firstName:user.firstName,
                    dbPointer:paramsInfo.clientIdentifier
                }
                Skilltron.app.TerminologyHelper.init(response.terminologyJSON, Skilltron.app.AppHelper.getUserLocale(), Skilltron.app.AppHelper.getAdditionalTerminologyItemsForTrainerSkillV2(me.props.user.isTrainerSkillsViewV2Enabled()));
                sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_INFO, JSON.stringify({userName:request.userName, displayName:user.firstName}));
                me.setState({
                    gameinarToken:response.token,
                    moduleMetaData:response.moduleMetaData,
                    viewState:SkilltronUI.view.RegistrationView.ViewStates.GAMEINAR_SESSION,
                    user:currentUser
                })

            }
        });
        registrationRequest.submitRequest();
    },
    signUpGuest: function (paramsInfo) {
        var me = this;
        var request = {
            userStatus: Skilltron.model.User.UserStatus.GUEST,
            userName: paramsInfo.userName,
            password: paramsInfo.password,
            contexts: "[{0}]".format(Skilltron.app.AppHelper.UserContexts.LEARNER),
            firstName: paramsInfo.firstName,
            lastName: "",
            email: paramsInfo.email,
            authType: 3,
            isMobileDevice: Heuristix.support.isMobilePhone(),
            isIOS: Heuristix.support.os.ios,
            sessionId: paramsInfo.liveSessionId,
            moduleId: paramsInfo.moduleId,
            batchId:paramsInfo.batchId,
            dbPointer: paramsInfo.clientIdentifier
        }
        var signUpRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/registerAndGetGuestUrl"),
            isAnonymous: true,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(request),
            callback: function (data) {
                var response = JSON.parse(data), errorMessage = "";
                if (response) {
                    if (response.userStatus == 4 || response.userStatus == 1) {
                        if (Heuristix.support.os.ios) {
                            setTimeout(function () {
                                window.location = response.appStoreUrl;
                            }, 100)
                            window.location = response.guestUrl;
                        }
                        else if (Heuristix.support.os.android) {
                            if (me.refs.guestUrl) {
                                me.refs.guestUrl.href = response.guestUrl;
                                me.refs.guestUrl.click();
                            }
                            setTimeout(function () {
                                if (!document.hidden) {
                                    me.refs.guestUrl.href = "market://details?id={0}".format(response.androidPackageName);
                                    me.refs.guestUrl.click();
                                }
                            }, 250);
                        }
                        else {
                            window.location = response.guestUrl;
                            window.location.reload();
                        }
                    }
                    else {
                        errorMessage = S.getLocaleText("loginView.loginErrorCodeDefault");
                        me.setState({
                            viewState: 3,
                            errorMessage: me.getErrorMessage(response.failureCode)
                        })
                    }
                }
            }
        });
        signUpRequest.submitRequest();
    },
    getErrorMessage: function (failureCode) {
        switch (failureCode) {
            case 1:
                // return "Username or password does not match.";
                return S.getLocaleText("registrationView.signupErrorCode1");
            case 2:
                return S.getLocaleText("registrationView.signupErrorCode2");
            default:
                return S.getLocaleText("registrationView.signupErrorCodeDefault");
        }
    }
});

SkilltronUI.view.RegistrationView.ViewStates ={
    DEFAULT:1,
    SIGN_UP:2,
    ERROR:3,
    GUEST_THANK_YOU_PAGE:4,
    GAMEINAR_SESSION:5
}
