var MoocHelper = (function () {

    var urlParams = new URLSearchParams(window.location.search);
    var displayDomEl = document.querySelector(".full-container");
    var textDomEl = document.querySelector(".summary-text");
    var accessToken = "";
    var moocauthUrl = "";
    var _indicateError = function (text) {
        if (!displayDomEl.classList.contains("error")) {
            displayDomEl.classList.add("error");
        }
        textDomEl.innerText = text || "Some error has occurred!";
    };

    var _indicateProgress = function (text) {
        if (displayDomEl.classList.contains("error")) {
            displayDomEl.classList.remove("error");
        }
        textDomEl.innerText = text || "Processing your request...";
    };

    var _makeApiCall = function (config) {
        var xmlHttp = new XMLHttpRequest();
        xmlHttp.onreadystatechange = function () {
            if (this.readyState === 4) {
                if (this.status === 200) {
                    config.successCallback(this.response);
                } else if (this.status === 500) {
                    config.errorCallback(500, this.response);
                } else if (this.status === 400) {
                    config.errorCallback(400, this.response);
                } else if (this.status === 401) {
                    config.errorCallback(401, this.response);
                }
            }

        };
        xmlHttp.open(config.method, config.url);
        xmlHttp.setRequestHeader("Accept", "application/json");
        xmlHttp.setRequestHeader("Content-type", "application/json;charset=UTF-8");
        if (config.withCredentials) {
            xmlHttp.withCredentials = true;
        } else {
            xmlHttp.setRequestHeader("Access-Token", accessToken);
        }
        xmlHttp.send(config.paramstring);
    };

    var _loadJS = function (file, callback, clientName) {
        // DOM: Create the script element
        var jsElm = document.createElement("script");
        jsElm.onload = function () {
            LogoLoader.initializeInstanceConfig();
            if (callback) {
                callback(true);
            }
        };
        jsElm.onerror = function () {
            console.warn("Load of file - '" + file + "' failed. File may not exist.");
            if (callback) {
                callback(false);
            }
        };
        // set the type attribute
        jsElm.type = "application/javascript";
        // make the script element load file
        jsElm.src = file;
        // finally insert the element to the body element in order to load the script
        document.body.appendChild(jsElm);
    };

    var _validatePageRequest = function (status) {
        var ssobridge=urlParams.get("ssobridge");
        var disprzConfigId=urlParams.has("disprzconfigid");
        var isMoocssoV2Enabled=((ssobridge != null && ssobridge) || (disprzConfigId))
        if (urlParams.has("code")) {
            _performAuthandRedirect();
        }
        else if (urlParams.has("SAMLRequest")) {
            _checkCookieandPerformoAuth(isMoocssoV2Enabled);
        } else if (urlParams.has("idpInitiated") || disprzConfigId) {
            _checkCookieandPerformIdpInitiatedAuth(isMoocssoV2Enabled);
        } else {
            _indicateProgress("Nothing to process here.");
            console.log("Nothing to do in this page");
        }
    };

    var _performAuthandRedirect = function () {
        _makeApiCall({
            method: "POST",
            paramstring: JSON.stringify({
                "stringParameter": urlParams.get("code"),
                "uniqueID": new Date().valueOf(),
                "referrer": "",
                "authManager": 1
            }),
            url: LogoLoader.getLogoConfig().server + "api/account/fetchAuthTypeInfoFromUserRef?V=" + new Date().valueOf(),
            successCallback: function (data) {
                if (!urlParams.has("redirectUrl")) {
                    // Nothing to do in this case
                    _indicateProgress("No 'redirectUrl' param in URL for redirection!");
                    console.log("No 'redirectUrl' param in URL for redirection");
                    return;
                }

                var response = JSON.parse(data);
                if (response.authResponse.authResult) {
                    window.location = urlParams.get("redirectUrl");
                }
            },
            errorCallback: function (errorCode, responseString) {
                var response = responseString ? JSON.parse(responseString) : {};
                if (errorCode === 400 && response.error && response.error.toLowerCase() === "authentication link expired") {
                    var urlParams = new URLSearchParams(location.search), redirectUrl = urlParams.get("redirectUrl");
                    if (redirectUrl) { // This will be available for MOOC URLs with saml auth
                        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, redirectUrl);
                        location.href = location.origin;
                    } else {
                        _indicateError("Error validating code supplied!");
                        console.log("Error: " + responseString);
                    }
                } else {
                    _indicateError("Error validating code supplied!");
                    console.log("Error: " + responseString);
                }
            }
        });
    };
    var _checkCookieandPerformIdpInitiatedAuth = function (isMoocssoV2Enabled = false) {
        _makeApiCall({
            method: "POST",
            withCredentials: true,
            paramstring: JSON.stringify({
                sessionIdentifier: new Date().valueOf(),
                language: localStorage.getItem("User-Language"),
                lastLoginTime: sessionStorage.getItem("lastlogintime"),
                dbPointer: LogoLoader.getLogoConfig().clientIdentifier
            }),
            url: LogoLoader.getLogoConfig().server + "api/account/checkWhetherUserisLoggedin?V=" + new Date().valueOf(),
            successCallback: function (data) {
                var response = JSON.parse(data);
                if (response.authResult) {
                    accessToken = response.accessToken;
                    moocauthUrl = isMoocssoV2Enabled ? response.msvcConfig.SsoServiceAPIUrl : response.msvcConfig.moocAuthBaseUrl;
                    _performIDPInitiatedAuth(isMoocssoV2Enabled);
                } else {
                    var relayState= urlParams.get("RelayState")
                    relayState=relayState == null ? "0" : encodeURIComponent(relayState);
                    var lp=encodeURIComponent(urlParams.get("lp"))
                    var disprzConfigId=(urlParams.has("disprzconfigid") ?`?disprzconfigid=${urlParams.get("disprzconfigid")}` :'');
                    var path= `/#!/handlesamlIdpInitiated/${relayState}/${lp}`+disprzConfigId
                    window.location.href = window.location.origin + path ;
                }
            },
            errorCallback: function (data) {
                console.log("Error");
                console.log(data);
            }
        });
    };
    var _checkCookieandPerformoAuth = function (isMoocssoV2Enabled =false) {
        _makeApiCall({
            method: "POST",
            withCredentials: true,
            paramstring: JSON.stringify({
                sessionIdentifier: new Date().valueOf(),
                language: localStorage.getItem("User-Language"),
                lastLoginTime: sessionStorage.getItem("lastlogintime"),
                dbPointer: LogoLoader.getLogoConfig().clientIdentifier
            }),
            url: LogoLoader.getLogoConfig().server + "api/account/checkWhetherUserisLoggedin?V=" + new Date().valueOf(),
            successCallback: function (data) {
                var response = JSON.parse(data);
                accessToken = response.accessToken;
                if (response.authResult) {
                    moocauthUrl = isMoocssoV2Enabled ? response.msvcConfig.SsoServiceAPIUrl : response.msvcConfig.moocAuthBaseUrl;
                    _performOAuth(isMoocssoV2Enabled);
                } else {
                    var relayState=encodeURIComponent(urlParams.get("RelayState"));
                    var samlRequest=encodeURIComponent(urlParams.get("SAMLRequest"));
                    var path= `/#!/handlesaml/${samlRequest}/${relayState}?ssobridge=${isMoocssoV2Enabled}`
                    window.location.href = window.location.origin + path ;
                }
            },
            errorCallback: function (data) {
                console.log("Error");
                console.log(data);
            }
        });
    };
    var _performIDPInitiatedAuth = function (isMoocssoV2Enabled = false) {
        var relayState=urlParams.get("RelayState");
        if(!isMoocssoV2Enabled)
        {
                _makeApiCall({
                    method: "POST",
                    paramstring: JSON.stringify({
                        lp: urlParams.get("lp"),
                        RelayState:relayState
                    }),
                    url: moocauthUrl + "api/auth/performidpInitiatedAuth?V=" + new Date().valueOf(),
                    successCallback: function (data) {
                        //var response = JSON.parse(data);
                        document.open();
                        document.write(JSON.parse(data));
                        document.close();
                    },
                    errorCallback: function (data) {
                        _indicateError("Error when performing SAML Auth.");
                        console.log("Error");
                        console.log(data);
                    }
                });
        }
        else
        {
            window.location.href =
            moocauthUrl + `identityprovider/initiatesinglesignon/${urlParams.get("disprzconfigid")}?accessToken=${encodeURIComponent(accessToken)}`
            + (relayState?.length > 0 ? `&RelayState=${relayState}` : '');
        }
    };

    var _performOAuth = function (isMoocssoV2Enabled =false) {
        if(!isMoocssoV2Enabled)
        {
            _makeApiCall({
                method: "POST",
                paramstring: JSON.stringify({
                    SAMLRequest: urlParams.get("SAMLRequest"),
                    RelayState: urlParams.get("RelayState")
                }),
                url: moocauthUrl + "api/auth/performSAMLAuth?V=" + new Date().valueOf(),
                successCallback: function (data) {
                    //var response = JSON.parse(data);
                    document.open();
                    document.write(JSON.parse(data));
                    document.close();
                },
                errorCallback: function (data) {
                    _indicateError("Error when performing SAML Auth.");
                    console.log("Error");
                    console.log(data);
                }
            });
        }
        else
        {
            window.location.href = moocauthUrl+`identityprovider/singlesignon?accessToken=${encodeURIComponent(accessToken)}&RelayState=${encodeURIComponent(urlParams.get("RelayState"))}&SAMLRequest=${encodeURIComponent(urlParams.get("SAMLRequest"))}`
        }
    };

    return {
        handlePageLoad: function () {
            var hostName = LogoLoader.getLogoIdentifier();
            hostName = hostName.replace(/\./g, "_");
            _loadJS("https://disprzcdn.disprz.com/clientconfigs/" + hostName + ".js?v=" + new Date().valueOf(), _validatePageRequest, LogoLoader.getLogoIdentifier());
        }
    }
})();


var Utils = (function () {
    // Method to copy only the non-existant properties of copyFrom in copyTo, to copyTo
    var _extendIf = function (copyTo, copyFrom) {
        for (var prop in copyFrom) {
            if (copyTo[prop] !== undefined) {
                continue;
            }
            copyTo[prop] = copyFrom[prop];
        }
        return copyTo;
    };
    return {
        extendIf: _extendIf
    };
})();
