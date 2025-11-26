import { H } from 'highlight.run';
import { connect } from 'react-redux';
import Toast from "../components/Toast";
import AuthFailureReasonCodes from "../model/enum/AuthFailureReasonCodes";
import { LoginViewState } from "../model/enum/LoginViewTypes";
import { resetImpersonatedState, setImpersonatedTimerValue, setImpersonatedUserDetails, setIsImpersonatedUser } from "../redux/actions/impersonatedUser/impersonatedUserAction";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

const LoginView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        canLogin: React.PropTypes.bool,
        postLoginLandingUrl: React.PropTypes.string,
        userRef: React.PropTypes.string,
        userRefEncrypted: React.PropTypes.bool,
        desiredUserContext: React.PropTypes.string,
        oAuthCode: React.PropTypes.string,
        onAuthenticationSuccess: React.PropTypes.func,
        samlRequest: React.PropTypes.string,
        relayState: React.PropTypes.string,
        isPasswordResetFlow: React.PropTypes.bool, // This flag along with userRefEncrypted can be combined into one.
        isNewPasswordFlow: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            postLoginLandingUrl: "",
            userRef: "",
            desiredUserContext: "",
            oAuthCode: "",
            onAuthenticationSuccess: Utils.emptyFn,
            isPasswordResetFlow: false,
            isNewPasswordFlow: false,
            intermediateAuthToken: ""
        };
    },

    getInitialState: function () {
        return {
            viewState: LoginViewState.NORMAL,
            decryptingUserRef: false,
            userName: "",
            password: "",
            errorMessage: "",
            autoSignIn: false,
            logoConfig: {},
            userRef: this.props.userRef || {},
            initialPasswordSetup: 0,
            availableAdditionalAuthSteps: [],
            onlyForFirstTime: true,
            isFromForgotPassword: false,
            redirectToOnboarding: false,
            isDefaultPasswordChangeFlow: false,
        };
    },

    componentDidMount: function () {
        this.clearUserFootprints();
        var logoConfig = LogoLoader.getLogoConfig();
        if (this.props.oAuthCode) {
            this.setState({
                logoConfig: logoConfig,
                autoSignIn: true,
                viewState: LoginViewState.SIGNING_IN
            });
        } else if (this.props.samlRequest) {
            this.setState({
                logoConfig: logoConfig,
                autoSignIn: true,
                viewState: LoginViewState.SIGNING_IN
            });
        } else if (this.props.userRef) {
            if (this.props.userRefEncrypted) {
                this.setState({ // set signing-in state on UI, get user credentials later
                    logoConfig: logoConfig,
                    decryptingUserRef: true,
                    autoSignIn: true,
                    viewState: LoginViewState.SIGNING_IN
                });
            } else { // decode userCredentials from this.props.userRef
                var userCredentials = JSON.parse(atob(this.props.userRef));
                this.setState({
                    logoConfig: logoConfig,
                    autoSignIn: true,
                    viewState: LoginViewState.SIGNING_IN,
                    userName: userCredentials.userName,
                    password: userCredentials.password
                });
            }
        } else {
            this.setState({
                logoConfig: logoConfig,
                viewState: LoginViewState.NORMAL
            });
        }

        // If Login View is invoked through a URL post sign-in
        if (this.props.canLogin === true) {
            this.proceedToSignInProcedure();
        }
    },

    componentWillReceiveProps: function (nextProps) {
        // When this component receives the property canLogin as true, when autoSignin state is true, trigger submit
        if (this.props.canLogin !== nextProps.canLogin && nextProps.canLogin === true) {
            this.proceedToSignInProcedure();
        }
    },

    proceedToSignInProcedure: function () {
        this.setState({
            logoConfig: LogoLoader.getLogoConfig()
        }, function () {
            if (this.state.autoSignIn) {
                if (this.props.isPasswordResetFlow) {
                    this.setStateToRenderPasswordResetForm();
                } else if (this.props.userRefEncrypted) {
                    this.fetchAuthTypeInfoFromUserRef();
                } else {
                    this.onSubmit();
                }
            }
        });
        if (this.props.encryptedAuthRef) {
            this.setState({
                decryptingUserRef: true,
                viewState: LoginViewState.PASSWORD_RESET
            });
        }
    },
    setRenderDirection: function (selectedLanguage) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_CHOSEN_LANGUAGE, selectedLanguage);
        this.setState({},
            function () {
                Skilltron.app.AppHelper.setRenderDirection()
            })
    },

    render: function () {
        // Commented-out code for splash screen
        /*if (this.state.viewState === 2 && this.state.decryptingUserRef === true) {
            return (
                <div className="login-container"><SkilltronUI.view.SplashScreen/></div>);
        }*/

        const { isFromForgotPassword, isDefaultPasswordChangeFlow } = this.state;

        var isDisabled = !this.canLogin() || this.state.viewState === LoginViewState.SIGNING_IN;
        var loginButtonLabel = "", loginButtonCls = "";
        if (this.state.viewState !== LoginViewState.SIGNING_IN) {
            loginButtonLabel = S.getLocaleText("loginView.loginButton");
        } else {
            if (this.state.decryptingUserRef === true) {
                return <SkilltronUI.util.EmptyDataView displayMsg={"Verifying your request..."}
                    ctrCls={"login-container"}
                    iconCls="icon-more" />;
            } else {
                loginButtonLabel = S.getLocaleText("loginView.loginButtonInProgress");
            }
        }

        // Extract branding-related metadata
        var logoConfig = this.state.logoConfig, clientSegmentCls = logoConfig.clientSegment;
        var ieSupportCls = Heuristix.BrowserDetect.isIE() ? " IE-support" : "";
        var loginPageLayoutClass = "";

        switch (logoConfig.uiOptions_layout) {
            case LogoLoader.UiLayout.LOGIN_RIGHT_LAYOUT:
                loginPageLayoutClass = " login-side-layout";
                break;
        }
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
        if (this.state.viewState === LoginViewState.LOGIN_ERROR) {
            errorMessageDisplay = <span className="error-message-ctr">
                <Toast
                    toastId={new Date().valueOf()}
                    message={this.state.errorMessage}
                    autoDismiss={false}
                    type={Toast.Type.FAIL}
                    position={Toast.Position.BOTTOM_RIGHT}
                    showTitle={false}
                    showCloseIcon={true}
                    onClose={this.hideToast}
                />
            </span>;
        }

        var loginDisplay = "", googleReCaptchaDisclaimer = "";
        var additionalButtonsCls = "";
        if (logoConfig.additionalSignInButtons && logoConfig.additionalSignInButtons.length > 0) {
            additionalButtonsCls = "form-with-additional-buttons";
        }
        if (logoConfig.uiOptions_hideClientLogo === true) {
            additionalButtonsCls += " hide-client-logo";
        }
        if (logoConfig.uiOptions_hideLoginForm === true) {
            additionalButtonsCls += " hide-login-form";
        }
        if (this.state.viewState === LoginViewState.FORGOT_PASSWORD) {
            loginDisplay = (
                <SkilltronUI.view.ForgotPasswordView
                    topLogoStyle={topLogoStyle}
                    logoConfig={this.state.logoConfig}
                    clientIdentifier={this.state.logoConfig.clientIdentifier}
                    onOtpValidationCompletion={this.onOtpValidationCompletion}
                    onCancel={this.setLoginViewState}
                />
            );
        } else if (this.state.viewState === LoginViewState.PASSWORD_RESET) {
            var authCompletionMethod = this.state.intermediateAuthToken
                ? this.proceedToFinalAuthentication
                : this.redirectToLogin;
            loginDisplay = (
                <SkilltronUI.view.ResetPasswordView
                    stringParameter={this.state.userRef}
                    onPasswordReset={this.redirectToLogin}
                    topLogoStyle={topLogoStyle}
                    canLoginAfterReset={!isFromForgotPassword}
                    isNewPasswordFlow={this.props.isNewPasswordFlow}
                    encryptedAuthRef={this.props.encryptedAuthRef}
                    onAuthenticationCompletion={authCompletionMethod}
                    isDefaultPasswordChangeFlow={isDefaultPasswordChangeFlow}
                />
            );
        } else if (this.state.viewState === LoginViewState.OTP_VALIDATION) {
            // Only OTP is supported as Additional Auth step currently. Hence taking use to OTPValidationView
            var additionalConfig = this.state.availableAdditionalAuthSteps
                ? this.state.availableAdditionalAuthSteps[0].additionalConfig
                : {};
            loginDisplay = (
                <SkilltronUI.view.OTPValidationView
                    topLogoStyle={topLogoStyle}
                    logoConfig={this.state.logoConfig}
                    authStepConfig={additionalConfig}
                    onCancel={this.setLoginViewState}
                    clientIdentifier={this.state.logoConfig.clientIdentifier}
                    intermediateToken={this.state.intermediateAuthToken}
                    onOtpValidationCompletion={this.onOtpValidationCompletion}
                />
            );
        } else {
            loginDisplay = (
                <div className={"center-align login-fields-container {0}".format(additionalButtonsCls)}>
                    <div className="client-logo" style={topLogoStyle} />
                    <form className={"data-input-form"} onSubmit={this.onSubmit}>
                        <div
                            key="username"
                            className={"input-item " + (this.state.autoSignIn ? "hide" : "")}
                        >
                            <div className="input-label-item">
                                {S.getLocaleText("loginView.usernameField")}
                            </div>
                            <SkilltronUI.util.InputWithIcon
                                iconCls="icon-user"
                                value={this.state.userName}
                                ref="userNameRef"
                                disableAutoFill={logoConfig.isControlled === true}
                                onChange={this.requestChange("userName", "userNameRef")}
                                placeholder={S.getLocaleText("loginView.usernameFieldPlaceholder")}
                            />
                        </div>
                        <div
                            key="password"
                            className={"input-item " + (this.state.autoSignIn ? "hide" : "")}
                        >
                            <div className="input-label-item">
                                {S.getLocaleText("loginView.passwordField")}
                            </div>
                            <SkilltronUI.util.InputWithIcon
                                inputType="password"
                                value={this.state.password}
                                ref="passwordRef"
                                disableAutoFill={logoConfig.isControlled === true}
                                onChange={this.requestChange("password", "passwordRef")}
                                placeholder={S.getLocaleText("loginView.passwordFieldPlaceholder")}
                            />
                        </div>
                        <div className={"signin-button-ctr " + (this.state.viewState === LoginViewState.SIGNING_IN ? "signin-loading" : "")}>
                            <AppButton
                                buttonLabel={loginButtonLabel}
                                buttonCls={"input-item action " + loginButtonCls}
                                buttonIconCls={this.state.viewState !== LoginViewState.SIGNING_IN ? "icon-login" : ""}
                                clickHandler={this.onSubmit}
                                disabled={isDisabled}
                            >
                                <div className={"loading-spinner " + (this.state.viewState !== LoginViewState.SIGNING_IN ? "hide" : "")} />
                            </AppButton>
                        </div>
                        <a className={"text-center help " + (this.state.viewState === LoginViewState.SIGNING_IN ? "hide" : "")}
                            onClick={this.setForgotPasswordState}
                        >
                            {S.getLocaleText("loginView.forgotPasswordButtonLabel")}
                        </a>
                    </form>
                    {this.checkAndRenderAdditionalSignInButtons()}
                </div>
            );
            if (this.isGoogleRecaptchaEnabled()) {
                googleReCaptchaDisclaimer = (
                    <div className={"google-recaptcha-disclaimer"}>
                        This site is protected by reCAPTCHA and the Google
                        <a href="https://policies.google.com/privacy">Privacy Policy</a> and
                        <a href="https://policies.google.com/terms">Terms of Service</a> apply.
                    </div>
                );
            }
        }

        return (
            <div className={"login-container " + clientSegmentCls + ieSupportCls + loginPageLayoutClass}>
                <div className="login-top-pane" style={topPaneStyle} />
                <div className="login-bottom-pane" />
                {this.showProductVersion()}
                <SkilltronUI.view.LanguageSelector ctrCls="language-selector"
                    onLanguageUpdate={this.setRenderDirection} />

                {errorMessageDisplay}
                {loginDisplay}
                <div className={"partner-logo " + hideLeftLogo} style={leftLogoStyle}>
                    <div className="caption-text">{logoConfig.leftCaption}</div>
                </div>
                <div className={"learntron-logo " + hideRightLogo} style={rightLogoStyle}>
                    <div className="caption-text">{logoConfig.rightCaption}</div>
                </div>
                {googleReCaptchaDisclaimer}
            </div>
        );
    },

    hideToast() {
        this.setState({
            viewState: LoginViewState.NORMAL
        })
    },

    setForgotPasswordState: function () {
        this.setState({
            viewState: LoginViewState.FORGOT_PASSWORD
        });
    },

    setLoginViewState: function () {
        this.setState({
            viewState: LoginViewState.NORMAL
        });
    },

    canLogin: function () {
        var canProceed = true;
        if (!this.props.oAuthCode && !this.props.samlRequest) { // Validate userName and Password fields only for traditional auth
            canProceed = (this.state.userName && this.state.userName.length > 0) &&
                (this.state.password && this.state.password.length > 0);
        }

        return canProceed;
    },

    showProductVersion: function () {
        var version = this.props.canLogin ? Skilltron.app.AppHelper.getVersion() : "";
        return version ? <div className="product-version">{version}</div> : "";
    },

    checkAndRenderAdditionalSignInButtons: function () {
        var logoConfig = this.state.logoConfig;
        var buttonCls = !logoConfig.uiOptions_hideLoginForm ? "secondary-button" : "";
        if (!logoConfig.additionalSignInButtons || logoConfig.additionalSignInButtons.length === 0) {
            return "";
        }
        var buttonWidthCls = !logoConfig.uiOptions_hideLoginForm && logoConfig.additionalSignInButtons.length > 1 ? "half-width" : "full-width";

        var buttons = logoConfig.additionalSignInButtons.map(function (buttonConfig, i) {
            if (!buttonConfig.provider) {
                return "";
            }
            var buttonLabel = !logoConfig.uiOptions_hideLoginForm && logoConfig.additionalSignInButtons?.length > 0 && buttonConfig.buttonLabel.startsWith("Sign-in with") ? buttonConfig.buttonLabel.substring(13) : buttonConfig.buttonLabel;
            var signInHelper = new Skilltron.app.SignInProviderHelper(buttonConfig);
            return (
                <AppButton buttonLabel={buttonLabel} buttonIconCls={signInHelper.getButtonIconCls()}
                    buttonCls={("siginin-button {0} {1}").format(buttonCls, buttonWidthCls)} clickHandler={signInHelper.getSignInHandler()} key={i}
                    buttonData={buttonConfig} />);
        }, this);

        return (
            <div className={("additional-signin-button-ctr forgot-credentials-hide")}>
                <div className="or-text">({S.getLocaleText("common.or")})</div>
                <div className="additional-buttons-ctr">
                    {buttons}
                </div>
            </div>
        );
    },

    onSubmit: function (e) {
        if (e) { // Done to surpass the issue here - https://github.com/facebook/react/issues/2840
            e.preventDefault();
        }

        if (!this.canLogin()) { // Validating since hitting enter key will attempt to login
            return;
        }

        // Check for ServerURL Easter-Egg in Native App to achieve testing with a different Web URL
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            var deviceCheckString = "show-device-options", instanceChangeString = "take-me-there";
            if (Skilltron.app.SimpleFileHelper.isHttpUrl(this.state.userName) &&
                this.state.password === instanceChangeString) {
                Skilltron.app.NativeAppHelper.resetServerUrl(this.state.userName);
                return;
            }
            else if (this.state.userName === deviceCheckString && this.state.password === deviceCheckString) {
                Skilltron.app.NativeAppHelper.showAppPreferencesMenu();
                return;
            }
        }

        this.setState({
            viewState: LoginViewState.SIGNING_IN
        });

        var serviceUrl, loginRequest, afterSAMLAuth;
        var isAnonymous = true;
        var sessionIdentifier = Skilltron.app.AppHelper.getOrCreateSessionIdentifier();
        if (!this.props.oAuthCode && !this.props.samlRequest) { // Attempt traditional authentication
            serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/account/secureSignin");
            var password = this.state.password;
            if (this.state.logoConfig.authManager == Skilltron.app.AppHelper.AuthManager.LOGIN_WITH_ENCRYPTION) {// Password Encrypted AuthManager
                password = Skilltron.app.EncryptionHelper.doAESEncryption(Skilltron.model.EncryptionKey.DISPRZ_KEY_BYTES, Skilltron.model.EncryptionKey.DISPRZ_IV_BYTES, password);
            }
            loginRequest = {
                UserName: this.state.userName,
                Password: password,
                Language: Skilltron.app.AppHelper.retrieveUserLanguage(),
                clientIdentifier: this.state.logoConfig.clientIdentifier,
                authManager: this.state.logoConfig.authManager,
                SessionIdentifier: sessionIdentifier,
                deviceId: window.localStorage ? window.localStorage.getItem("userDeviceId") : "", // APP:LOCALSTORAGE
                deviceType: window.localStorage ? window.localStorage.getItem("userDeviceType") : "", // APP:LOCALSTORAGE
                deviceNotificationId: window.localStorage ? window.localStorage.getItem("deviceNotificationId") : "" // APP:LOCALSTORAGE
            };
        } else if (this.props.samlRequest) {
            var accessToken = Skilltron.app.AppHelper.retrieveUserToken();
            if (accessToken) {
                serviceUrl = Skilltron.app.AppHelper.getSAMLAuthMicroServiceAPIUrl("api/auth/performSAMLAuth");
                afterSAMLAuth = function (data) {
                    document.open();
                    document.write(JSON.parse(data));
                    document.close();
                };
                loginRequest = {
                    SAMLRequest: this.props.samlRequest,
                    RelayState: this.props.relayState
                };
                isAnonymous = false;
            } else {
                console.log("No Access Token");
                return;
            }
        }
        else { // Attempt OAuth
            serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/account/performOAuth");
            loginRequest = {
                authCode: this.props.oAuthCode,
                clientIdentifier: this.state.logoConfig.clientIdentifier,
                redirectUri: sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI),
                uniqueID: new Date().valueOf(),
                deviceId: window.localStorage ? window.localStorage.getItem("userDeviceId") : "", // APP:LOCALSTORAGE
                deviceType: window.localStorage
                    ? window.localStorage.getItem("userDeviceType")
                    : "", // APP:LOCALSTORAGE
                deviceNotificationId:
                    window.localStorage ? window.localStorage.getItem("deviceNotificationId") : "", // APP:LOCALSTORAGE,
                authProvider: sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER)
            };
            sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI);
        }
        var me = this;
        var postAuth = afterSAMLAuth || function (responseText) {
            var loginResponse = JSON.parse(responseText);
            if (loginResponse.authResult && loginResponse.intermediateToken) {
                if (loginResponse.isDefaultPasswordChangeFlow) {
                    me.setState({
                        intermediateAuthToken: loginResponse.intermediateToken,
                        isDefaultPasswordChangeFlow: true,
                        userRef: loginResponse.passwordResetData,
                        viewState: LoginViewState.PASSWORD_RESET
                    });
                }
                else {
                    me.setState({
                        intermediateAuthToken: loginResponse.intermediateToken,
                        availableAdditionalAuthSteps: loginResponse.availableAdditionalAuthSteps,
                        onlyForFirstTime: loginResponse.onlyForFirstTime,
                        initialPasswordSetup: loginResponse.initialPasswordSetup,
                        viewState: LoginViewState.OTP_VALIDATION
                    });
                }
            } else {
                me.onAuthenticationCompletion(loginResponse);
            }
        };

        var makeLoginApiCall = function () {
            var loginOperation = new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                isAnonymous: isAnonymous,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: me.state.userName,
                callback: function (data) {
                    var response;
                    try {
                        response = JSON.parse(data);
                    } catch {
                        response = {}
                    }
                    me.setState({
                        redirectToOnboarding: !response?.isUserOnboarded ? true : false
                    })
                    postAuth(data)
                },
                parameterString: JSON.stringify(loginRequest),
                headers: [{ "name": "x-session-token", "value": sessionIdentifier }]
            });
            loginOperation.submitRequest();
        };


        if (this.isGoogleRecaptchaEnabled() && typeof grecaptcha === "object") {
            grecaptcha.ready(function () {
                grecaptcha.execute(Skilltron.app.AppHelper.getGoogleRecaptchaKey(), { action: "submit" }).then(function (token) {
                    // Append token on loginRequest
                    loginRequest.recaptchaToken = token;
                    makeLoginApiCall.call(me);
                });
            });
        } else {
            makeLoginApiCall.call(this);
        }
    },

    isGoogleRecaptchaEnabled: function () {
        return this.state.logoConfig.authManager === LogoLoader.SignInProviders.RECAPTCHA;
    },

    onOtpValidationCompletion: function (otpValidationResponse) {
        if (this.state.initialPasswordSetup || this.state.viewState === LoginViewState.FORGOT_PASSWORD) {
            var isFromForgotPassword = this.state.viewState === LoginViewState.FORGOT_PASSWORD;
            if (!isFromForgotPassword && (this.state.initialPasswordSetup === 1 && otpValidationResponse.hasSession)) {
                this.setState({
                    isFromForgotPassword: isFromForgotPassword
                }, this.proceedToFinalAuthentication);
            } else {
                this.setState({
                    viewState: LoginViewState.PASSWORD_RESET,
                    userRef: otpValidationResponse,
                    isFromForgotPassword: isFromForgotPassword
                });
            }
        } else {
            this.proceedToFinalAuthentication();
        }
    },

    proceedToFinalAuthentication: function (authResponse) {
        if (this.state.isFromForgotPassword && authResponse) {
            this.onAuthenticationCompletion(authResponse);
        } else {
            var me = this;
            var finalAuthValidationOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/finalizeAuthentication"),
                headers: [{ name: "intermediateaccesstoken", value: me.state.intermediateAuthToken }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var responseObject = JSON.parse(responseText);
                    me.onAuthenticationCompletion(responseObject);
                }
            });
            finalAuthValidationOperation.submitRequest();
        }
    },

    setLoginStateToNormal: function () {
        this.setState({ viewState: LoginViewState.NORMAL })
    },

    onAuthenticationCompletion: function (loginResponse) {
        if (loginResponse.authResult) {
            if (Skilltron.app.NativeAppHelper.isAndroidApp()) {
                Skilltron.app.NetworkListener.setNetworkStatus(true, false);
            }
            // Check if a desired User Context needs to be set, and accly alter the UserResponse object
            if (this.props.desiredUserContext && loginResponse.authenticatedUser) {
                var userPref = loginResponse.authenticatedUser.preference;
                if (userPref/* && userPref.lastLoggedInMode > 0*/) { // lastLoggedInMode is not used anymore, so commenting it
                    userPref.lastLoggedInMode = JSON.parse(this.props.desiredUserContext);
                }
            }
            Skilltron.app.StaticDataHelper.setDataInCache("accessToken", loginResponse.accessToken);
            Skilltron.app.StaticDataHelper.setDataInCache("sid", loginResponse.sid);
            Skilltron.app.StaticDataHelper.setDataInCache("userId", loginResponse.authenticatedUser.userId);
            Skilltron.app.StaticDataHelper.setDataInCache("userIdentity", loginResponse.userIdentity);//used for universal feedback component
            Skilltron.app.StaticDataHelper.setDataInCache("dbPointer", loginResponse.authenticatedUser.dbPointer);
            if (loginResponse.featureFeedbackEventUrl) {
                Skilltron.app.SimpleFileHelper.getDataFromBlob(
                    loginResponse.featureFeedbackEventUrl
                )
                    .then((data) => {
                        if (data) {
                            sessionStorage.setItem(
                                "featureFeedbackEvents",
                                JSON.stringify(data)
                            );
                        } else {
                            console.log("No data retrieved");
                        }
                    })
                    .catch((err) => console.error(err));
            }

            var authenticatedUser = Skilltron.app.AppHelper.createAuthenticatedUserFromServerResponse(loginResponse);
            //authenticatedUser.userId
            //authenticatedUser.dbPointer
            if (Skilltron.app.AppHelper.isHighlightEnabled()) {
                var highlightIdentifer = authenticatedUser.userId + '~' + authenticatedUser.dbPointer + '~' + new Date().valueOf();
                H.identify(highlightIdentifer, {});
            }

            this.checkAndSetFirstTimeLandingPage(authenticatedUser);
            Skilltron.app.NativeAppHelper.signalUserAuthToNativePlatform(authenticatedUser);
            //this.setState({
            //    autoSignIn: false
            //}, function () {
            var logoConfig = LogoLoader.getLogoConfig();
            if (logoConfig) {
                var config = { configuration: {} };
                Object.assign(config.configuration, loginResponse.msvcConfig);
                config.configuration.version = logoConfig.version;
                config.configuration.server = logoConfig.server;
                config.configuration.cdnUrl = loginResponse.cdnUrl;
                config.configuration.deploymentRegion = loginResponse.deploymentRegion;
                var featureflagApiUrl = config.configuration.featureflagApiUrl;
                if (featureflagApiUrl) {
                    Skilltron.app.AppHelper.loadModularApiConfig(featureflagApiUrl);
                }
                Skilltron.app.AppHelper.init(config);
            }
            if (authenticatedUser.userPreferredLanguage !== "") {

                if (logoConfig && logoConfig.languages && logoConfig.languages.length > 0) {
                    if (!logoConfig.languages.includes(authenticatedUser.userPreferredLanguage)) {
                        Skilltron.app.AppHelper.storeUserLanguage(logoConfig.languages[0]);
                    }
                    else {
                        Skilltron.app.AppHelper.storeUserLanguage(authenticatedUser.userPreferredLanguage);
                        Skilltron.app.AppHelper.checkAndSetDefaultLanguageAndTheme(Skilltron.app.AppHelper.retrieveUserLanguage());
                    }
                }
                else {
                    Skilltron.app.AppHelper.storeUserLanguage(authenticatedUser.userPreferredLanguage);
                    Skilltron.app.AppHelper.checkAndSetDefaultLanguageAndTheme(Skilltron.app.AppHelper.retrieveUserLanguage());
                }
            }
            var currentLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
            var selectedLanguage = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_CHOSEN_LANGUAGE);
            if (currentLanguage !== selectedLanguage && selectedLanguage !== null) {
                Skilltron.app.SimpleFileHelper.loadLanguageFile(selectedLanguage, function () {
                    Skilltron.app.AppHelper.storeUserLanguage(selectedLanguage);
                });
                Skilltron.app.AppHelper.setRenderDirection();
            }
            this.props.onAuthenticationSuccess(authenticatedUser);
            Skilltron.app.AppHelper.getUserFeatureFeedbackEvents();
            //});
            Skilltron.app.AppHelper.clearSessionToken();
            Skilltron.app.AppHelper.retrieveUserLanguage();
            Skilltron.app.AppHelper.manageImpersonatedUser(loginResponse, this.props.setIsImpersonatedUser, this.props.setImpersonatedTimerValue, this.props.setImpersonatedUserDetails, this.setLoginStateToNormal, this.props.resetImpersonatedState);
        } else {
            if (
                (loginResponse.authFailureReasonCode ==
                    AuthFailureReasonCodes.USER_ACCOUNT_IN_ACTIVE ||
                    loginResponse.authFailureReasonCode ==
                    AuthFailureReasonCodes.USER_ACCOUNT_LOCKED) &&
                this.state.autoSignIn
            ) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("loginView.loginErrorCode14"),
                    okButtonClickHandler: function () {
                        window.location = window.location.origin;
                    }
                })
            }
            else if (this.state.autoSignIn && loginResponse.authFailureReasonCode == AuthFailureReasonCodes.USER_NOT_FOUND) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("loginView.loginErrorCode15"),
                    okButtonClickHandler: function () {
                        window.location = window.location.origin;
                    }
                })
            }
            else if(loginResponse.authFailureReasonCode == AuthFailureReasonCodes.UNLICENSED_USER && loginResponse.authenticatedUser){
                var encodedUserObj = encodeURIComponent(btoa(loginResponse.authenticatedUser.userName));
                localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.UNLICENSED_USER_OBJECT,encodedUserObj);
                Skilltron.app.AppHelper.navigateToUrl("/noLisenceAssigned/"+encodedUserObj);
            }
            else {
                this.setState({
                    autoSignIn: false,
                    viewState: LoginViewState.LOGIN_ERROR,
                    decryptingUserRef: false,
                    errorMessage: this.getErrorMessage(loginResponse.authFailureReasonCode)
                });
            }

        }
    },

    checkAndSetFirstTimeLandingPage: function (user) {
        var landingUrl = null, showOnboardingView;
        showOnboardingView = this.state.redirectToOnboarding && Skilltron.model.User.isLearner(user.getBaseUserContext()) && (user.isLxpGrowthClient() || user.isLxpEssentialsClient());
        if (this.props.postLoginLandingUrl) {
            landingUrl = this.props.postLoginLandingUrl; // This get honoured over first time logic
        } else if (!user.isK12Segment() && user.isSelfServiceEnabled() && !user.hasSkillsAssigned() &&
            Skilltron.model.User.isLearner(user.getBaseUserContext())) {
            landingUrl = "/l/myskillslandingpage/2";
        }
        if (landingUrl) {
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, landingUrl);
        }
        Skilltron.app.AppHelper.fire("corporateflow:handleOnboardingView", showOnboardingView);
    },

    fetchAuthTypeInfoFromUserRef: function () {
        var me = this;
        var authTypeRepo = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/fetchAuthTypeInfoFromUserRef"),
            isAnonymous: true,
            parameterString: JSON.stringify({
                stringParameter: this.props.userRef,
                uniqueID: new Date().valueOf(),
                referrer: document.referrer || "",
                authManager: this.state.logoConfig.authManager
            }),
            suppressEvents: true,
            callback: function (responseText) {
                var authTypeInfo = JSON.parse(responseText);
                 me.setState({
                        redirectToOnboarding: !authTypeInfo.authResponse?.isUserOnboarded
                })
                switch (authTypeInfo.authType) {
                    case 1: // Default prod auth
                    case 3: // SSO without password - clients who call API
                        // authTypeInfo.authResponse will have the result of automatic authentication for this user type
                        me.onAuthenticationCompletion(authTypeInfo.authResponse);
                        break;
                    case 2: // Specific to MNM
                        me.routeToAdfsSignIn(authTypeInfo.oAuthUrl);
                        break;
                }
            }
        });
        authTypeRepo.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var errorMsg = S.getLocaleText("connectivityHelper.somethingWentWrong");
                if (status == 400) {
                    var errorObj = JSON.parse(responseText);
                    errorMsg = errorObj.error || errorObj.message;

                }
                var result = JSON.parse(responseText);

                Skilltron.app.AppHelper.showUserAlert({
                    messageText: errorMsg,
                    okButtonClickHandler: function () {
                        // Since the authentication is happening in the login view itself, we should redirect the user to default route than the current route.
                        Skilltron.app.AppHelper.navigateToUrl("/");
                    }
                });
            }
        });
    },

    setStateToRenderPasswordResetForm: function () {
        this.setState({
            viewState: LoginViewState.PASSWORD_RESET,
            decryptingUserRef: false
        })
    },

    redirectToLogin: function () {
        if (this.state.initialPasswordSetup) {
            this.proceedToFinalAuthentication();
        } else {
            this.setState({
                updatingPassword: false,
                password: "",
                viewState: LoginViewState.NORMAL,
                decryptingUserRef: false,
                errorMessage: "",
                confirmPassword: "",
                autoSignIn: false,
                userName: ""
            });
        }
    },

    routeToAdfsSignIn: function (oAuthUrl) {
        var redirectURI = location.href.substring(0, location.href.indexOf(location.hash)); // removing hash section
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
        // Needed since post-ADFS login, user should be taken to the postLoginLandingUrl
        if (this.props.postLoginLandingUrl && this.props.postLoginLandingUrl.length > 0) {
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, this.props.postLoginLandingUrl);
        }

        window.location.href = oAuthUrl + redirectURI;
    },

    clearUserFootprints: function () {
        //sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH);
    },

    getErrorMessage: function (failureCode) {
        switch (failureCode) {
            case 1:
            case 9:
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
            case 8:
                return S.getLocaleText("loginView.loginErrorCode8");
            // case 9:
            //     return S.getLocaleText("loginView.loginErrorCode9");
            case 10:
                return "HR4U system is currently upgrading, Please try later...";
            case 12:
                return S.getLocaleText("loginView.loginErrorCode12");
            case 13:
                return S.getLocaleText("loginView.loginErrorCode13");
            default:
                return S.getLocaleText("loginView.loginErrorCodeDefault");
        }
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setImpersonatedTimerValue: (data) => dispatch(setImpersonatedTimerValue(data)),
    setIsImpersonatedUser: (data) => dispatch(setIsImpersonatedUser(data)),
    setImpersonatedUserDetails: (data) => dispatch(setImpersonatedUserDetails(data)),
    resetImpersonatedState: () => dispatch(resetImpersonatedState()),
})

SkilltronUI.view.LoginView = connect(null, mapDispatchToProps)(LoginView);


