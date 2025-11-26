var authStatus;

var onLoad = function () {
    var code = getParameterByName("code");

    if (code == '') {
        requestCode();
    } else {
        getAuthorization(code);
    }
};

var updateAuthStatus = function (status) {
    sessionStorage.setItem("AuthStat", status);
};


var getAuthStatus = function () {
    return sessionStorage.getItem("AuthStat");
};


var requestCode = function () {
    var state = new Date().valueOf();
    var redirectURI = "https://prasanna.learntron.net/skilltron/adfsauth.html";
    sessionStorage.setItem("redirectURI", redirectURI);
    //var urltoAuth = "https://login.microsoftonline.com/087c39d3-39c5-4580-aea0-c218cce5d38d/oauth2/authorize?client_id=d8e1646c-3202-4d4d-891a-0317d76ab575&response_type=code&redirect_uri=" + redirectURI + "&response_mode=query&state=" + state;// + "&resource=https://apac.learntron.net/"; //&prompt=consent
    var urltoAuth = "https://sts.learntron.net/adfs/oauth2/authorize?response_type=code&client_id=skilltronoauth&resource=skilltronmflp&redirect_uri=" + redirectURI;
    window.location.href = urltoAuth;
};

var getParameterByName = function (name) {
    name = name.replace(/[\[]/, "\\[").replace(/[\]]/, "\\]");
    var regex = new RegExp("[\\?&]" + name + "=([^&#]*)"),
        results = regex.exec(location.search);
    return results === null ? "" : decodeURIComponent(results[1].replace(/\+/g, " "));
};

function getAuthorization(code) {
    var redirectURL = sessionStorage.getItem("redirectURI");
    var uniqueId = new Date().valueOf();
    var apiURL = "https://prasanna.learntron.net/skilltronApi/api/account/performOAuth";
    sessionStorage.setItem("sessionid", uniqueId);
    var data = JSON.stringify({ authCode: code, redirectUri: redirectURL, uniqueID: uniqueId });
    var xmlhttp = new XMLHttpRequest();   // new HttpRequest instance 
    xmlhttp.open("POST", apiURL);
    xmlhttp.setRequestHeader("Content-Type", "application/json;charset=UTF-8");
    xmlhttp.send(data);

    xmlhttp.onreadystatechange = function () {
        if (xmlhttp.readyState === 4) {
            if (xmlhttp.status === 200) {
                if (xmlhttp.responseText)
                    console.log(JSON.parse(xmlhttp.responseText));
            }
        }
    };
}

window.addEventListener('load', onLoad, false);
