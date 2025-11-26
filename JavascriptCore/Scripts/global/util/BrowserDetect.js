Utils.namespace("Heuristix");

// http://stackoverflow.com/questions/13316353/improving-a-javascript-browser-detection-function

Heuristix.BrowserDetect = (function () {
    var browser = "";
    var version = 0;

    var _types = {
        INTERNETEXPLORER: 1,
        FIREFOX: 2,
        CHROME: 3,
        SEAMONKEY: 4,
        OPERA: 5,
        MAXTHON: 6,
        SAFARI: 7,
        ANDROIDSTOCK: 8,
        UNKNOWN: 9
    };

    var _run = function () {
        if (/SeaMonkey[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
            version = new Number(RegExp.$1);
            browser = _types.SEAMONKEY;
        } else {

            if (/Firefox[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
                version = new Number(RegExp.$1);
                browser = _types.FIREFOX;
            } else {
                if (/MSIE (\d+\.\d+);/.test(navigator.userAgent)) {
                    version = new Number(RegExp.$1);
                    browser = _types.INTERNETEXPLORER;
                }
                else {
                    if (/Trident/.test(navigator.userAgent)) {
                        if (/rv:(\d+\.\d+)/.test(navigator.userAgent)) {
                            version = new Number(RegExp.$1);
                        }
                        else {
                            version = 0;
                        }
                        browser = _types.INTERNETEXPLORER;
                    } else {
                        if (/Opera/.test(navigator.userAgent)) {
                            if (/Version[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
                                version = new Number(RegExp.$1);
                            }
                            browser = _types.OPERA;
                        } else {

                            if (/Maxthon[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
                                version = new Number(RegExp.$1);
                                browser = _types.MAXTHON;
                            } else {

                                if (/Chrome[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
                                    version = new Number(RegExp.$1);
                                    browser = _types.CHROME;
                                } else {
                                    if (/Safari/.test(navigator.userAgent)) {
                                        if (/Android/.test(navigator.userAgent)) {;
                                            browser = _types.ANDROIDSTOCK;
                                        } else {
                                            if (/Version[\/\s](\d+\.\d+)/.test(navigator.userAgent)) {
                                                version = new Number(RegExp.$1);
                                            }
                                            browser = _types.SAFARI;
                                        }

                                    } else {
                                        if (/iPad/.test(navigator.userAgent)) {
                                            browser = _types.SAFARI;
                                        }
                                        else {
                                            browser = _types.UNKNOWN;
                                        }
                                    }

                                }
                            }
                        }
                    }
                }
            }
        }
        version = parseInt(version.toString());
    };

    var _isIE = function() {
        return (browser === _types.INTERNETEXPLORER);
    };

    var _isChrome = function () {
        return (browser === _types.CHROME);
    };

    var _isFirefox = function () {
        return (browser === _types.FIREFOX);
    };

    var _isMediaConferencingSupported = function () {
        return (browser === _types.CHROME || browser === _types.FIREFOX)
    };

    var _isSafari = function () {
        return browser === _types.SAFARI;
    };

    _run();

    return {
        Types: _types,
        isIE: _isIE,
        isChrome: _isChrome,
        isFirefox: _isFirefox,
        isSafari: _isSafari,
        isMediaConferencingSupported: _isMediaConferencingSupported
    }
})();

module.exports = Heuristix.BrowserDetect;
