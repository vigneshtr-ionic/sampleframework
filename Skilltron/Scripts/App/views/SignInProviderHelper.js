Utils.namespace("Skilltron.app");

Skilltron.app.SignInProviderHelper = (function () {
    var SignInProviderHelperClass = function (providerConfig) {
        this.providerConfig = providerConfig || {};
        this.provider = providerConfig.provider;
        this.buttonIconCls = null;
        this.signInHandler = Utils.emptyFn;
        this.init();
    };


    Utils.extend(SignInProviderHelperClass.prototype, {
        init: function () {
            switch (this.provider) {
                case LogoLoader.SignInProviders.FACEBOOK:
                    this.buttonIconCls = "icon-facebook";
                    this.signInHandler = this.signInWithFacebook;
                    break;
                case LogoLoader.SignInProviders.LINKEDIN:
                    this.buttonIconCls = "icon-linkedin";
                    this.signInHandler = this.signInWithLinkedIn;
                    break;
                case LogoLoader.SignInProviders.GOOGLE:
                    this.buttonIconCls = "icon-google";
                    this.signInHandler = this.signInWithGoogle;
                    break;
                case LogoLoader.SignInProviders.OFFICE365:
                    this.buttonIconCls = "icon-office365";
                    this.signInHandler = this.signInWithOffice365;
                    break;
                case LogoLoader.SignInProviders.SHINE:
                    this.buttonIconCls = "icon-office365";
                    this.signInHandler = this.signInWithShine;
                    break;
            }
        },

        getButtonIconCls: function () {
            return this.buttonIconCls;
        },

        getSignInHandler: function () {
            return this.signInHandler;
        },

        signInWithFacebook: function (e, providerConfig) {
            var redirectURI = location.href.substring(0, location.href.indexOf(location.hash));
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER, LogoLoader.SignInProviders.FACEBOOK);
            location.href = providerConfig.providerUrl.format(redirectURI, new Date().valueOf());
        },
        signInWithLinkedIn: function (e, providerConfig) {
            var redirectURI = location.href.substring(0, location.href.indexOf(location.hash)); // removing hash section
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER, LogoLoader.SignInProviders.LINKEDIN);
            location.href = providerConfig.providerUrl.format(redirectURI, new Date().valueOf());
        },
        signInWithGoogle: function (e, providerConfig) {
            var isMoocAuth; 
            try { 
                isMoocAuth = JSON.parse(sessionStorage.getItem("isMoocAuthentication"))
            } catch (error) {
                isMoocAuth = false
            }
            var redirectURI = location.href.substring(0, location.href.indexOf(location.hash)); // removing hash section
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER, LogoLoader.SignInProviders.GOOGLE);
            var providerUrl = `${providerConfig.providerUrl}&isMoocAuth=${isMoocAuth}`
            location.href = providerUrl.format("https://www.googleapis.com/auth/userinfo.email", new Date().valueOf(), redirectURI);
        },


        signInWithOffice365: function (e, providerConfig) {
            var redirectURI = location.href.substring(0, location.href.indexOf(location.hash)); // removing hash section
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER, LogoLoader.SignInProviders.OFFICE365);
            location.href = providerConfig.providerUrl + redirectURI;
        },
        signInWithShine: function (e, providerConfig) {
            var redirectURI = location.href.substring(0, location.href.indexOf(location.hash) - 1); // removing hash section
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_REDIRECT_URI, redirectURI);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.OAUTH_PRVOVIDER, LogoLoader.SignInProviders.SHINE);
            location.href = providerConfig.providerUrl + redirectURI;
        }
    });

    return SignInProviderHelperClass;
})();

module.exports = Skilltron.app.SignInProviderHelper;
