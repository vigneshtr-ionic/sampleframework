var LogoLoader = {};

LogoLoader.ClientSegments = {
    CORP: "corp", // Corp CSS classname that will apply the corp.svg graphic
    K12: "k12"    // K12 CSS classname that will apply the k12.svg graphic
};

LogoLoader.SignInProviders = {
    LINKEDIN: 1,
    OFFICE365: 2,
    GOOGLE: 3,
    FACEBOOK: 4,
    SHINE: 5,
    RECAPTCHA: 6,
    CLIENTAUTHENTICATION: 7
};

LogoLoader.UiLayout = {
    DEFAULT_LAYOUT: "defaultLayout",
    LOGIN_RIGHT_LAYOUT: "loginPageRightLayout"
};

LogoLoader.clientConfigurations = {
    "baseConfig": {
        toplogoSmall: "",
        toplogo: "",
        leftLogo: "",
        rightLogo: "",
        bgColor: "white",
        themeColor: "#6A1CA6",
        leftCaption: "",
        rightCaption: "",
        clientIdentifier: "",
        clientSegment: null,
        faviconUrl: "",
        version: "2.2.6.060",
        server: "http://localhost.disprz.com/SkilltronAPI/",
        resFilesBlobLocation: "https://disprztranslations.blob.core.windows.net/resfiles/web/",
        additionalSignInButtons: [],
        authManager: 1,
        isControlled: false,
        languages: [], // by default dont load lang dropdown
        uiOptions_hideClientLogo: true, // Setting default as true in base config to hide UI elements initially, else rendering will be jerky if hiding later
        uiOptions_hideLoginForm: true,
        uiOptions_layout: LogoLoader.UiLayout.DEFAULT_LAYOUT,
        federatedRemotes: {
            "@disprz/components": {
                name: "disprzComponents",
                url: "https://disprzmicrofrontend.disprz.com/disprz-components/3.0.21-beta.40/remoteEntry.js",
                scope: "default",
                importName: "@disprz/components"
            },
            "react-library": {
                name: "reactLibrary",
                url: "https://disprzmicrofrontend.disprz.com/react-library/17.0.2/production/remoteEntry.js",
                devUrl: "https://disprzmicrofrontend.disprz.com/react-library/17.0.2/development/remoteEntry.js",
                scope: "default",
                importName: "react-library"
            },
        },
        skipLoginPage: false,
        highlightProjectId: "6gl2pqze",
        highlightUrlBlocklist: [
            // insert full or partial urls that you don't want to record here
            // Out of the box, Highlight will not record these URLs (they can be safely removed):
            "https://www.googleapis.com/identitytoolkit",
            "https://securetoken.googleapis.com",
            "https://disprzcdn.disprz.com",
            "https://disprzmicrofrontendapp.azureedge.net",
            "https://disprzmicrofrontend.disprz.com",
            "https://disprzdubaiblobmfe.disprz.com",
            "https://disprzsaudiblobmfe.disprz.com",
            "https://disprzukblobmfe.disprz.com",
            "https://disprzblobuscdnmfe.disprz.com",
            "https://disprzseablobmfe.disprz.com",
            "https://disprzqablobmfe.disprz.com",
            "https://qastorage.disprz.com"

        ],
        highlightTracingOrigin :true,
        enableHighlight : false
    },
    "defaultConfig": {
        toplogoSmall: "https://disprzcdn.disprz.com/skilltronassetspublic/logo/Disprz-logo.webp",
        toplogo: "https://disprzcdn.disprz.com/skilltronassetspublic/logo/Disprz-logo.webp",
        bnwTopLogo: "https://disprzcdn.disprz.com/skilltronassetspublic/logo/Disprz-logo-bw.webp",
        leftLogo: "",
        rightLogo: "",
        bgColor: "white",
        themeColor: "#6A1CA6",
        leftCaption: "",
        rightCaption: "",
        allowedEmailDomains: ["disprz", "naspers"],
        clientIdentifier: "",
        clientSegment: LogoLoader.ClientSegments.CORP,
        faviconUrl: "https://disprzcdn.disprz.com/skilltronassetspublic/logo/disprz_fav.ico",
        additionalSignInButtons: [
        ],
        loginBgStyle: "white url('Images/ClientSegmentGraphic/login-banner.webp') no-repeat 50% 50% / cover",
        languages: null, // This will load lang dropdown with all language options
        uiOptions_hideClientLogo: false, // Setting these props to false here, to display UI elements
        uiOptions_hideLoginForm: false,
        enableCookieConsent: false,
        cookieConsentScriptId: "84ea328b-2121-43e9-9501-d5be13db9b6a",
        enableAutoBlockCookie: true,
        skipLoginPage: false, // This setting is applicable for customers, having only a single additional sign-in button on their login page with default login form hidden. When set to true, accessing our login page will automatically redirect users to their login provider page.
        highlightProjectId: "6gl2pqze",
        highlightUrlBlocklist: [
            // insert full or partial urls that you don't want to record here
            // Out of the box, Highlight will not record these URLs (they can be safely removed):
            "https://www.googleapis.com/identitytoolkit",
            "https://securetoken.googleapis.com",
            "https://disprzcdn.disprz.com",
            "https://disprzmicrofrontendapp.azureedge.net",
            "https://disprzmicrofrontend.disprz.com",
            "https://disprzdubaiblobmfe.disprz.com",
            "https://disprzsaudiblobmfe.disprz.com",
            "https://disprzukblobmfe.disprz.com",
            "https://disprzblobuscdnmfe.disprz.com",
            "https://disprzseablobmfe.disprz.com",
            "https://disprzqablobmfe.disprz.com"

        ],
        highlightTracingOrigin :true,
        enableHighlight : false
    },
    "microApps": {
        "disprz-live-engagement": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontendapp.azureedge.net/disprz-live-engagement/"
        },
        "disprz-video-player": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontendapp.azureedge.net/disprz-video-player/"
        },
        "coaching-web-app": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontendapp.azureedge.net/disprz-coaching-web/"
        },
        "disprz-quiz-web-app": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontendapp.azureedge.net/disprz-quiz-web/"
        },
        "assessment-web-app": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontendapp.azureedge.net/disprz-subjectiveassesment-web/"
        },
        "search-web-component": {
            "version": "*",
            "baseUrl": "https://disprzmicrofrontend.disprz.com/disprz-search/"
        }
    }
    // }
    /*"prasanna.learntron.net": {
        toplogoSmall: "https://heuristixapac.blob.core.windows.net/skilltronassets/logo/learntron-logo-small.png",
        toplogo: "https://heuristixapac.blob.core.windows.net/skilltronassets/logo/Learntron_200px.png",
        leftLogo: "",
        rightLogo: "",
        bgColor: "white",
        leftCaption: "",
        rightCaption: "",
        clientIdentifier: "Dev",
        clientSegment: LogoLoader.ClientSegments.CORP,
        additionalSignInButtons: [
            /*{
                provider: LogoLoader.SignInProviders.LINKEDIN, buttonLabel: "Sign-in with LinkedIn", providerUrl: "https://www.linkedin.com/oauth/v2/authorization?response_type=code&client_id=81333y7j0eudel&scope=r_basicprofile%20r_emailaddress&redirect_uri={0}&state={1}"
            },#1#
            /*{ provider: LogoLoader.SignInProviders.GOOGLE, buttonLabel: "Sign-in with Google", providerUrl: "https://accounts.google.com/o/oauth2/v2/auth?scope={0}&include_granted_scopes=true&state={1}&redirect_uri={2}&response_type=code&client_id=345221488988-i93efpi1c4m1hslavqg3vpsc8ibpmg7h.apps.googleusercontent.com" },#1#
            { provider: LogoLoader.SignInProviders.FACEBOOK, buttonLabel: "Sign-in with Facebook", providerUrl: "https://www.facebook.com/v3.1/dialog/oauth?client_id=2296788677004486&redirect_uri={0}&state={1}" }
        ]
    }*/
};

// Logo configuration alias for whitelabelled apps, which depend on sub-domain prefix
/*[
    { applookup: "vahura", weblookup: "vahura.learntron.net" },
    { applookup: "icon", weblookup: "icon.learntron.net" },
    { applookup: "edu", weblookup: "edu.aakashlive.com" },
    { applookup: "sardardoon", weblookup: "sardardoon.learntron.net" },
    { applookup: "learn", weblookup: "learn.luckyinternationalschool.org" },
    { applookup: "dasman", weblookup: "dasman.learntron.net" },
    { applookup: "learn.sadla.com.sa", weblookup: "iqra.learntron.net" }, // This is Separate Deployment thru App Gateway
    { applookup: "shikshayatan", weblookup: "shikshayatan.learntron.net" },
    { applookup: "alnibras", weblookup: "alnibras.learntron.net" },
    { applookup: "imarticus", weblookup: "imarticus.learntron.net" },
    { applookup: "nulearn", weblookup: "nulearn.learntron.net" },
    { applookup: "heromindmine", weblookup: "heromindmine.learntron.net" },
    { applookup: "bisk", weblookup: "bisk.learntron.net" },
    { applookup: "sudarshan", weblookup: "sudarshan.learntron.net" },
    { applookup: "mahindra", weblookup: "mahindra.learntron.net" },
    { applookup: "speedneet", weblookup: "speedlive.learntron.net" },
    { applookup: "www.clp.learningtiger.com", weblookup: "clp.learningtiger.com" }, //This guy will use www and without www
    { applookup: "imarticusstaging.learntron.net", weblookup: "imarticus.learntron.net" },
    { applookup: "academy.delhivery.com", weblookup: "delhivery.disprz.com" }
].forEach(function (cfg) {
    LogoLoader.clientConfigurations[cfg.applookup] = LogoLoader.clientConfigurations[cfg.weblookup];
});*/

// All Edu clients will use Education Theme unless specified
// All Corp clients will get the appOnlyConfig by default


// README:
// - Include a 'languages' property to a client configuration only if you need to restict the languages or hide the dropdown
// - loginBgStyle property is a HTML style attribute that will be applied in place of the SVG graphic on the Login page
// - Include a 'pageTitle' property on a client configuration if the page title needs to be customized
// - Include a 'logoutRedirectUrl' property on a client configuration if logout action needs redirect user to client desired URL
// - Include a 'mobileLogoutRedirectUrl' property on a client configuration if logout action needs redirect user to client
//   desired URL on mobile app
// - Include an 'allowedEmailDomains' property to limit user registrations
// - Include additional signin buttons with below syntax:
//       additionalSignInButtons: [
//           { provider: LogoLoader.SignInProviders.LINKEDIN, buttonLabel: "Sign-in with LinkedIn", providerUrl: "" },
//           { provider: LogoLoader.SignInProviders.OFFICE365, buttonLabel: "Sign-in with Office 365", providerUrl: "" },
//           { provider: LogoLoader.SignInProviders.GOOGLE, buttonLabel: "Sign-in with Google", providerUrl: "" },
//           { provider: LogoLoader.SignInProviders.FACEBOOK, buttonLabel: "Sign-in with Facebook", providerUrl: "" }
//       ]
// - Include an 'appOnlyConfig' set to null for Corporate accounts, if web is needed on mobile. Else this object looks like:
//       appOnlyConfig: {
//           androidAppLink: ""
//           iOSAppLink: ""
//       }
// - Include isControlled set to true for controlled UI

function setFavIcon(faviconInfo) {
    if (faviconInfo == null) {
        return;
    }
    var link = document.querySelector("link[rel*='icon']") || document.createElement('link');
    link.type = 'image/x-icon';
    link.rel = 'shortcut icon';
    link.href = faviconInfo;
    document.getElementsByTagName('head')[0].appendChild(link);
}

LogoLoader.getLogoIdentifier = function () {
    // Attempt to get clientName from localstorage (for branding in apps) - APP:LOCALSTORAGE
    return (
        window.localStorage?.getItem("clientName")?.toLowerCase() ??
        location.hostname.toLowerCase()
    ); // Extract clientName from URL, as this flow is likely to execute inside webapp
};

LogoLoader.getLogoConfig = function () {
    var clientName = LogoLoader.getLogoIdentifier();
    var logoConfig = LogoLoader.clientConfigurations[clientName] || LogoLoader.clientConfigurations.baseConfig;
    setFavIcon(logoConfig.faviconUrl);
    return logoConfig;
};

function loadClientSpecificDesignTokens() {
    var logoConfig = LogoLoader.clientConfigurations[LogoLoader.getLogoIdentifier()] || LogoLoader.clientConfigurations.baseConfig;
    var defaultClientIdentifier = "disprzindia";
    var clientIdentifier = logoConfig.clientIdentifier || defaultClientIdentifier;
    var tokensLocation = logoConfig.designTokensInitialPath ?? "disprz-design-tokens";
    var tokensToLoad = [
        {
            url: `https://disprzmicrofrontend.disprz.com/${tokensLocation}/${clientIdentifier.toLowerCase()}/light-theme-tokens.css`,
            id: "light-theme-tokens"
        },
        {
            url: `https://disprzmicrofrontend.disprz.com/${tokensLocation}/${clientIdentifier.toLowerCase()}/other-tokens.css`,
            id: "other-tokens"
        }
    ];
    var defaultTokensToLoad = {
        "light-theme-tokens":
            `https://disprzmicrofrontend.disprz.com/${tokensLocation}/${defaultClientIdentifier.toLowerCase()}/light-theme-tokens.css`,
        "other-tokens": `https://disprzmicrofrontend.disprz.com/${tokensLocation}/${defaultClientIdentifier.toLowerCase()}/other-tokens.css`
    }


    function createAndAppendLinkElement(url, id) {
        var linkElement = document.createElement("link");
        linkElement.href = `${url}?v=${Date.now()}`; // TODO: Replace with valid cache headers in the future
        linkElement.rel = "stylesheet";
        linkElement.id = id;
        linkElement.onerror = function () {
            createAndAppendLinkElement(defaultTokensToLoad[id], id);
        }
        document.head.appendChild(linkElement);
    }

    tokensToLoad.forEach((token) => {
        var isAlreadyAvailable = document.querySelector(`#${token.id}`)
        if (!isAlreadyAvailable) {
            createAndAppendLinkElement(token.url, token.id);
        }
    })
};

LogoLoader.getSearchWebUrl = function(){
    if(!LogoLoader.clientConfigurations.microApps["search-web-component"]){
        return null;
    }
    const baseUrl = LogoLoader.clientConfigurations.microApps["search-web-component"].baseUrl
    const version = LogoLoader.clientConfigurations.microApps["search-web-component"].version;
    return `${baseUrl}${version == "*" ? 'latest' : version}/bundle.js?v=${new Date().valueOf()}`;
};

LogoLoader.getSearchV2 = function () {
    if(!LogoLoader.clientConfigurations.microApps["search-web-component"]){
        return null;
    }
    const alreadyExistingScript = document.getElementById('search-v2-script');
    if (!alreadyExistingScript) {
        var script = document.createElement('script');
        script.id = "search-v2-script";
        script.type = "module";
        var appBaseUrl = LogoLoader.clientConfigurations.microApps["search-web-component"].baseUrl;
        var version = LogoLoader.clientConfigurations.microApps["search-web-component"].version;
        script.src = `${appBaseUrl}${version == "*" ? 'latest' : version}/bundle.js?v=${new Date().valueOf()}`;
        script.async = true;
        document.body.append(script);
    };
};


// Adding this code to generate client-logo icon for iPad homescreen
var appHomeScreenIconForiOSDevice = function () {
    var logoConfig = LogoLoader.getLogoConfig();

    var link = document.createElement("link");
    link.setAttribute("rel", "apple-touch-icon");
    link.setAttribute("href", logoConfig.toplogoSmall || "Images/home_screen/touch-icon-ipad.png");
    document.head.appendChild(link);
};
appHomeScreenIconForiOSDevice();

// This method will called to merge the base config with the client's logo config
LogoLoader.initializeInstanceConfig = function () {
    // Assigning defaults for each client config
    for (var prop in LogoLoader.clientConfigurations) {
        if (LogoLoader.clientConfigurations.hasOwnProperty(prop)) {
            var logoConfig = LogoLoader.clientConfigurations[prop];
            /*if (logoConfig.clientSegment === LogoLoader.ClientSegments.K12 && !logoConfig.theme) {
                logoConfig.theme = "jazz";
            }*/
            if (logoConfig.clientSegment === LogoLoader.ClientSegments.CORP) {
                if (logoConfig.appOnlyConfig !== null && typeof logoConfig.appOnlyConfig !== "object") {
                    logoConfig.appOnlyConfig = {
                        androidAppLink: "https://play.google.com/store/apps/details?id=com.disprz",
                        iOSAppLink: "https://itunes.apple.com/us/app/disprz/id1458716803"
                    }
                } else {
                    // if appOnlyConfig is null or assigned to some object already, do nothing
                }
                if (logoConfig.uiOptions_hideClientLogo === undefined) { // IF this prop is not defined on client logo file, assume its false to display login form normally
                    logoConfig.uiOptions_hideClientLogo = false;
                }
                if (logoConfig.uiOptions_hideLoginForm === undefined) { // IF this prop is not defined on client logo file, assume its false to display login form normally
                    logoConfig.uiOptions_hideLoginForm = false;
                }
                if (!logoConfig.pageTitle) {
                    logoConfig.pageTitle = "Welcome to Disprz";
                }
            }
            // If a client logo config does not have login banner style, use default's
            if (!logoConfig.loginBgStyle) {
                logoConfig.loginBgStyle = LogoLoader.clientConfigurations.defaultConfig.loginBgStyle;
            }
        }
    }

    var clientName = LogoLoader.getLogoIdentifier();
    var logoConfig = LogoLoader.clientConfigurations[clientName] || LogoLoader.clientConfigurations.defaultConfig;

    // Set page title if there is one available to set
    if (logoConfig.pageTitle && logoConfig.pageTitle.length > 0) {
        window.document.title = logoConfig.pageTitle;
    }

    // Extend client config from baseConfig
    var baseConfig = LogoLoader.clientConfigurations.baseConfig;
    logoConfig = Utils.extendIf(logoConfig, baseConfig);
    LogoLoader.clientConfigurations[clientName] = logoConfig;

    loadClientSpecificDesignTokens();
};

LogoLoader.getBaseConfigProperty = function (propName) {
    return LogoLoader.clientConfigurations.baseConfig[propName];
};

LogoLoader.getClientSpecificSeasonalLoadingMask = function () {
    var logoConfig = LogoLoader.getLogoConfig();
    var link = document.querySelector("#seasonalLoadingmask");
    return !!logoConfig.seasonalLoadingMask ? logoConfig.seasonalLoadingMask : link.href;
}
