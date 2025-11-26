(function () {

    var loadClientScript = function (url) {
        var newScript = document.createElement("script");
        newScript.onerror = function () {
            console.info("Load of file - '" + url + "' failed. File may not exist.");
        };
        newScript.onload = function () {
            console.log("Load of client script file succeeded.");
        };
        document.head.appendChild(newScript);
        newScript.src = url;
    };

    var loadClientCSS = function (url) {
        var newCss = document.createElement("link");
        newCss.href = url;
        newCss.rel = "stylesheet";
        document.head.appendChild(newCss);
        console.log("Load of client css file triggered.");
    };

    if (typeof window.LogoLoader === "object") {
        var logoConfig = LogoLoader.getLogoConfig();
        if (logoConfig && logoConfig.clientIdentifier) {
            var scriptFileToLoad = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprz_" +
                logoConfig.clientIdentifier.toLowerCase() + ".js?t=" + (new Date().valueOf());
            loadClientScript(scriptFileToLoad);

            var cssFileToLoad = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/appassets/disprz_" +
                logoConfig.clientIdentifier.toLowerCase() + ".css?t=" + (new Date().valueOf());
            loadClientCSS(cssFileToLoad);
        }
    }

})();
