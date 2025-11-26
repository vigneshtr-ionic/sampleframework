Utils.namespace("Skilltron.app");
const {CertificateError} = require('../model/enum/CertificateError')

Skilltron.app.SimpleFileHelper = (function () {
    var _getFileNameFromPath = function (path) {
        var fileName = path.substring(path.lastIndexOf("/") + 1);
        if (fileName.indexOf("?") !== -1) {
            return fileName.split("?")[0];
        }
        return fileName;
    };

    var _getThumbnailUrl = function (imageUrl, isMOOCModule) {
        var thumbnailUrl = imageUrl;
        if (thumbnailUrl && isMOOCModule !== true) {
            // For MOOC module, external course provide may not have thmbnail image
            var filePathInParts = imageUrl.split(".");
            filePathInParts[filePathInParts.length - 2] += "_th";
            thumbnailUrl = filePathInParts.join(".");
        }
        return thumbnailUrl;
    };

    var _getThumbnailUrlWithStyle = function (imageUrl, style){
        var thumbnailUrl = imageUrl;
        if (thumbnailUrl && isMOOCModule !== true) {
            // For MOOC module, external course provide may not have thmbnail image
            let filePathInParts = imageUrl.split('.');
            if (style) {
              filePathInParts[
                filePathInParts.length - 2
              ] += `_${style.toLowerCase()}_th`;
            } else filePathInParts[filePathInParts.length - 2] += '_th';

            posterUrl = filePathInParts.join('.');
        }
        return thumbnailUrl;
    };

    var _getPosterImageUrl = function (imageUrl) {
        var posterUrl = imageUrl;
        if (posterUrl) {
            var filePathInParts = imageUrl.split(".");
            filePathInParts[filePathInParts.length - 2] +=
                Heuristix.support.isMobilePhone()
                    ? "_Poster_Mobile"
                    : "_Poster";
            posterUrl = filePathInParts.join(".");
        }
        return posterUrl;
    };

    var _getPosterImageUrlWithStyle = function(imageUrl, style) {
        var posterUrl = imageUrl;
        if (posterUrl) {
            let filePathInParts = imageUrl.split('.');
            if (style && style?.toLowerCase() !== 'flat') {
              filePathInParts[ filePathInParts.length - 2] +=
                     Heuristix.support.isMobilePhone()
                    ? `_${style.toLowerCase()}_Poster_Mobile`
                    : `_${style.toLowerCase()}_Poster`;
            } else filePathInParts[filePathInParts.length - 2] +=
                    Heuristix.support.isMobilePhone()
                    ? "_Poster_Mobile"
                    : "_Poster";

            posterUrl = filePathInParts.join('.');
        }
        return posterUrl;
    };

    var _defaultToPosterImageStyle = function (url) {
        return url.replace(/_(.*?)_Poster/, '_Poster');
    };

    var _isPreviewable = function (fileExtension) {
        var previewableTypes = [].concat(
            Skilltron.model.FileProcessing.SupportedDocumentFileExtensions,
            Skilltron.model.FileProcessing.SupportedVideoFileExtensions
        );
        return previewableTypes.contains(fileExtension.toLowerCase());
    };

    var _isDocumentType = function (fileExtension) {
        var documentTypes = [].concat(
            Skilltron.model.FileProcessing.SupportedDocumentFileExtensions
        );
        return documentTypes.contains(fileExtension.toLowerCase());
    };

    var _getFileIconFromExtension = function (fileExtension, defaultIcon) {
        if (fileExtension === "pptx") {
            fileExtension = "ppt";
        } else if (fileExtension === "docx") {
            fileExtension = "doc";
        } else if (fileExtension === "xls" || fileExtension === "xlsx") {
            fileExtension = "excel";
        } else if (fileExtension === "zip") {
            fileExtension = "zipped-file";
        } else if (fileExtension === "jpg") {
            fileExtension = "jpg";
        } else if (fileExtension === "png") {
            fileExtension = "png";
        } else if (!_isPreviewable(fileExtension)) {
            fileExtension = "";
        }

        return "icon-{0}".format(fileExtension || defaultIcon);
    };

    var _getFileIconFromExtensionV2 = function (fileExtension, defaultIcon = "doc") {
        if (fileExtension === "pptx") {
            fileExtension = "ppt";
        } else if (fileExtension === "docx" ) {
            fileExtension = "doc";
        } else if(fileExtension === "zip"){
            fileExtension = "zipped-file";
        } else if (fileExtension === "xls" || fileExtension === "xlsx") {
            fileExtension = "excel";
        } else if (fileExtension === "jpg" || fileExtension === "png") {
            fileExtension = "img";
        } else if(fileExtension === "pdf"){
            fileExtension = "pdf";
        } else if(fileExtension === "mp3"){
            fileExtension = "audio";
        } else if(fileExtension === "mp4"){
            fileExtension = "video";
        }
        else if (!_isPreviewable(fileExtension)) {
            fileExtension = "";
        }

        return "{0}-icon".format(fileExtension || defaultIcon);
    };

    var _getFileExtensionFromFileUrl = function (fileURL) {
        var extension = "";
        if (fileURL.lastIndexOf(".") > 0) {
            var extension = fileURL.substring(fileURL.lastIndexOf(".") + 1);
            if (extension.indexOf("?") !== -1) {
                return extension.split("?")[0];
            }
        }
        return extension.toLowerCase();
    };

    var _downloadBlobAsFile = function (fileData, fileName, mimeType) {
        var blob = new Blob(fileData, { type: mimeType });
        var a = window.document.createElement("a");
        if (Skilltron.app.NativeAppHelper.isiOS11()) {
            var reader = new FileReader();
            reader.onload = function (e) {
                var resultData = reader.result.split(",")[1];
                Skilltron.app.NativeAppHelper.downloadResourceContent(
                    resultData,
                    fileName
                );
            };
            reader.readAsDataURL(blob);
        } else {
            a.href = window.URL.createObjectURL(blob);
            a.download = fileName;
            a.download = fileName;
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);
        }
    };

    var _getDataFromBlob = async function (fileUrl) {
        try {
            const response = await fetch(fileUrl);
            const data = await response.json();
            return data;
        } catch (error) {
            console.error('Error fetching data:', error);
            return null;
        }
    };

    var _downloadUrlAsFile = function (fileUrl, newTab = false) {
        var a = window.document.createElement("a");
        if (newTab) {
            a.target = "_blank";
        }
        a.href = fileUrl;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
    };

    var _downloadUrlAsFileWithName = function (fileUrl, fileName) {
        const link = document.createElement('a');

        link.href = fileUrl;
        link.download = fileName;
        link.style.display = 'none';

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    }

    var _isHttpUrl = function (string) {
        return (
            string &&
            (string.startsWith("http://") || string.startsWith("https://"))
        );
    };

    var _isDownloadSupported = function () {
        return !(
            (Heuristix.support.isMobilePhone() ||
                Heuristix.support.isTablet()) &&
            !Skilltron.app.NativeAppHelper.isiOS11() &&
            !Heuristix.support.os.android
        );
    };

    var _getContentVaultConfig = function (user, mode, subjectId) {
        var repo = [
            {
                displayName: "My Vault",
                path: "{0}/user_{1}/".format(user.dbPointer, user.userId),
            },
        ];
        if (subjectId) {
            repo.push({
                displayName: user.isK12Segment()
                    ? "Course Vault"
                    : "Content Vault",
                path: "{0}/course_{1}/".format(user.dbPointer, subjectId),
            });
        }

        return {
            repoConfig: repo,
            mode: mode,
        };
    };

    var _getContentVaultUrl = function (user, contentVaultConfig) {
        var contentVaultUrl = "{0}?t={1}&lang={2}#!/{3}".format(
            user.systemSettings.contentVaultWebUrl,
            Date.now(),
            Skilltron.app.AppHelper.getUserLocale(),
            btoa(JSON.stringify(contentVaultConfig))
        );
        return contentVaultUrl;
    };

    var _isFileUrl = function (url) {
        var extension = _getFileExtensionFromFileUrl(_getFileNameFromPath(url));
        if (extension) {
            return true;
        }
        return false;
    };

    var _isSVGImage = function (fileUrl) {
        var extension = _getFileExtensionFromFileUrl(
            _getFileNameFromPath(fileUrl)
        );
        if (extension.toLowerCase() === "svg") {
            return true;
        }
        return false;
    };
    var _loadClientScript = function (url, callback) {
        var newScript = document.createElement("script");
        newScript.onerror = function () {
            console.warn(
                "Load of file - '" + url + "' failed. File may not exist."
            );
            if (callback) {
                callback(false);
            }
        };
        newScript.onload = function () {
            console.log("Load of file - '" + url + "' succeeded.");
            if (callback) {
                callback(true);
            }
        };
        document.head.appendChild(newScript);
        newScript.src = url;
    };

    var _loadClientScriptWithId = function (url, id) {
        if (!id) {
            throw `Id not provided for script tag, url - ${url}`;
        }
        return new Promise((resolve, reject) => {
            var script = document.getElementById(id);
            if (script === null) {
                // Script is not in the DOM
                var newScript = document.createElement("script");
                newScript.onerror = function (e) {
                    console.warn(
                        "Load of file - '" +
                            url +
                            "' failed. File may not exist."
                    );
                    resolve({id: id, error: e});
                };
                newScript.onload = function () {
                    console.log("Load of file - '" + url + "' succeeded.");
                    resolve({id: id});
                };
                document.head.appendChild(newScript);
                newScript.src = url;
                newScript.id = id;
            } else {
                resolve({id: id});
            }
        });
    };

    var _loadClientCSSWithId = function (url, id) {
        if (!id) {
            throw `Id not provided for CSS link tag, url - ${url}`;
        }
        return new Promise((resolve, reject) => {
            var link = document.getElementById(id);
            if (link === null) {
                // Link is not in the DOM
                var newCss = document.createElement("link");
                newCss.href = url;
                newCss.rel = "stylesheet";
                newCss.id = id;
                newCss.onerror = function (e) {
                    console.warn(
                        "Load of file - '" +
                            url +
                            "' failed. File may not exist."
                    );
                    resolve({id: id, error: e});
                };
                newCss.onload = function () {
                    console.log("Load of file - '" + url + "' succeeded.");
                    resolve({id: id});
                };
                document.head.appendChild(newCss);
            } else {
                resolve({id: id});
            }
        });
    };

    var _loadClientSpecificCssOrJsOverrides = function (url, id, fileType) {
        switch (fileType) {
            case Skilltron.model.OverrideFileExtensions.JS:
                return _loadClientScriptWithId(url, id);
            case Skilltron.model.OverrideFileExtensions.CSS:
                return _loadClientCSSWithId(url, id);
        }
    };

    var _loadClientCSS = function (url) {
        var newCss = document.createElement("link");
        newCss.href = url;
        newCss.rel = "stylesheet";
        document.head.appendChild(newCss);
        console.log("Load of client css file triggered.");
    };

    var _loadCSS = function (url) {
        if (
            document.querySelectorAll('link[href="' + url + '"]').length === 0
        ) {
            _loadClientCSS(url);
        }
    };

    var _getTimestampForFileExport = function () {
        return moment().format("MM-DD-YYYY-HH:mm");
    };

    var _convertDataURLToFile = function (dataurl) {
        var arr = dataurl.split(","),
            mime = arr[0].match(/:(.*?);/)[1],
            bstr = atob(arr[1]),
            n = bstr.length,
            u8arr = new Uint8Array(n);

        while (n--) {
            u8arr[n] = bstr.charCodeAt(n);
        }

        return new File([u8arr], new Date().valueOf(), { type: mime });
    };

    var _loadModularApiConfig = function(featureFlagUrl) {
       return Skilltron.app.StaticDataHelper.getModularApiConfig(featureFlagUrl);
    }

    var _loadLanguageFile = function (lang, onReady) {
        onReady = onReady || Utils.emptyFn;
        var uponLanguageFileLoad = function (resLangData) {
            window.LocalMessages = window.LocalMessages || {};
            window.LocalMessages[lang] = resLangData;
            onReady();
        };

        Skilltron.app.StaticDataHelper.getLanguageFile(lang)
            .then(uponLanguageFileLoad)
            .catch(function (er) {
                if (er && er.status === 404) {
                    // If the requested lang file is not available from blob, fallback to en
                    console.warn(
                        lang +
                            " Language file unavailable! Error = " +
                            er +
                            ". Falling back to en"
                    );
                    window.LocalMessages[lang] = {}; // This will ensure that getLocaleText for this lang will fetch from en
                    onReady();
                }
            });
    };

    var _appendStyle = function (styles) {
        /* Create style document */
        var css = document.createElement("style");
        css.type = "text/css";

        if (css.styleSheet) css.styleSheet.cssText = styles;
        else css.appendChild(document.createTextNode(styles));

        /* Append style to the tag name */
        document.getElementsByTagName("head")[0].appendChild(css);
    };

    var _hexToRgb = function (hex) {
        var result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hex);
        return result
            ? {
                  r: parseInt(result[1], 16),
                  g: parseInt(result[2], 16),
                  b: parseInt(result[3], 16),
              }
            : null;
    };

    var _lightenDarkenColor = function (color, percentage) {
        var usePound = false;
        if (color[0] == "#") {
            color = color.slice(1);
            usePound = true;
        }
        var num = parseInt(color, 16);
        var r = (num >> 16) + percentage;
        if (r > 255) r = 255;
        else if (r < 0) r = 0;
        var b = ((num >> 8) & 0x00ff) + percentage;
        if (b > 255) b = 255;
        else if (b < 0) b = 0;
        var g = (num & 0x0000ff) + percentage;
        if (g > 255) g = 255;
        else if (g < 0) g = 0;
        var hex = (g | (b << 8) | (r << 16)).toString(16);
        while (hex.length < 6) hex = "0" + hex;
        return (usePound ? "#" : "") + hex;
    };

    return {
        getThumbnailUrl: _getThumbnailUrl,
        getThumbnailUrlWithStyle : _getThumbnailUrlWithStyle,
        getPosterImageUrl: _getPosterImageUrl,
        getPosterImageUrlWithStyle : _getPosterImageUrlWithStyle,
        defaultToPosterImageStyle : _defaultToPosterImageStyle,
        getFileNameFromPath: _getFileNameFromPath,
        getFileIconFromExtension: _getFileIconFromExtension,
        isDocumentType: _isDocumentType,
        downloadBlobAsFile: _downloadBlobAsFile,
        downloadUrlAsFile: _downloadUrlAsFile,
        isHttpUrl: _isHttpUrl,
        isFileUrl: _isFileUrl,
        isSVGImage: _isSVGImage,
        isDownloadSupported: _isDownloadSupported,
        getFileExtensionFromFileUrl: _getFileExtensionFromFileUrl,
        getContentVaultConfig: _getContentVaultConfig,
        getContentVaultUrl: _getContentVaultUrl,
        loadClientScript: _loadClientScript,
        loadClientCSS: _loadClientCSS,
        loadCSS: _loadCSS,
        loadClientSpecificCssOrJsOverrides: _loadClientSpecificCssOrJsOverrides,
        loadLanguageFile: _loadLanguageFile,
        loadModularApiConfig: _loadModularApiConfig,
        getTimestampForFileExport: _getTimestampForFileExport,
        convertDataURLToFile: _convertDataURLToFile,
        appendStyle: _appendStyle,
        hexToRgb: _hexToRgb,
        lightenDarkenColor: _lightenDarkenColor,
        getFileIconFromExtensionV2: _getFileIconFromExtensionV2,
        downloadUrlAsFileWithName: _downloadUrlAsFileWithName,
        getDataFromBlob: _getDataFromBlob
    };
})();

module.exports = Skilltron.app.SimpleFileHelper;
