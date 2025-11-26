Utils.namespace("Heuristix");

/* CSS3 Support,  OS type and browser Type */
Heuristix.support = (function () {

    var userAgent = navigator.userAgent;
    var ua = userAgent.toLowerCase();
    var platForm = navigator.platform.toLowerCase();
    var supportClass = {};
    supportClass.os = {};
   /* supportClass.isSafari = false;
    if (ua.indexOf('safari') != -1) {
        if (ua.indexOf('chrome') > -1) {
            //do nothing as this is chrome
        } else {
            supportClass.isSafari = true;
        }
    }*/
    supportClass.isAppleChrome = false;
    if (navigator.userAgent.match('CriOS'))
        supportClass.isAppleChrome = true;

    supportClass.isSafari = navigator.userAgent.toLowerCase().indexOf("safari") != -1 && navigator.userAgent.toLowerCase().indexOf("chrome") == -1 ? true : false;
    supportClass.os.webkit = userAgent.match(/WebKit\/([\d.]+)/) ? true : false;
    supportClass.os.android = userAgent.toLowerCase().indexOf("android") != -1;  //userAgent.match(/(Android)\s+([\d.]+)/) || userAgent.match(/Silk-Accelerated/) ? true : false;
    supportClass.os.androidPhone = userAgent.toLowerCase().indexOf("android") != -1 && userAgent.toLowerCase().indexOf("mobile") != -1;
    supportClass.os.ipad = !supportClass.os.android && userAgent.match(/(iPad).*OS\s([\d_]+)/) ? true : false;
    supportClass.os.iphone = !supportClass.os.ipad && userAgent.match(/(iPhone\sOS)\s([\d_]+)/) ? true : false;
    supportClass.os.webos = userAgent.match(/(webOS|hpwOS)[\s\/]([\d.]+)/) ? true : false;
    supportClass.os.touchpad = supportClass.os.webos && userAgent.match(/TouchPad/) ? true : false;
    supportClass.os.ios = supportClass.os.ipad || supportClass.os.iphone;
    supportClass.os.iosApp = userAgent.toLowerCase().indexOf("ioswebview") !== -1;
    supportClass.os.blackberry = userAgent.match(/BlackBerry/) || userAgent.match(/PlayBook/) ? true : false;
    supportClass.os.opera = userAgent.match(/Opera Mobi/) ? true : false;
    supportClass.os.fennec = userAgent.match(/fennec/i) ? true : false;
    supportClass.os.desktop = !(supportClass.os.ios || supportClass.os.android || supportClass.os.blackberry || supportClass.os.opera || supportClass.os.fennec);
    supportClass.os.winJS = false; // Will be set from windows App overrides
    var div = document.createElement('div');
    var eventNames = {
        'transition': 'transitionEnd',
        'MozTransition': 'transitionend',
        'OTransition': 'oTransitionEnd',
        'WebkitTransition': 'webkitTransitionEnd',
        'msTransition': 'MSTransitionEnd'
    };
    var animationNames = {
        'transition': 'transitionend',
        'MozTransition': 'animationend',
        'OTransition': 'otransitionend',
        'WebkitTransition': 'webkitAnimationEnd',
        'msTransition': 'animationend'
    };

    function getVendorPropertyName(prop) {
        var prefixes = ['Moz', 'O', 'Webkit', 'ms', ''];
        var prop_ = prop.charAt(0).toUpperCase() + prop.substr(1);

        for (var i = 0; i < prefixes.length; ++i) {
            var vendorProp = prefixes[i] + prop_;
            if (vendorProp in div.style) {
                return vendorProp;
            }
        }
        if (prop in div.style) return prop;
    }

    function checkTransform3DSupport() {
        div.style[supportClass.transform] = '';
        div.style[supportClass.transform] = 'rotateY(90deg)';
        return div.style[supportClass.transform] !== '';
    }

    supportClass.transition = getVendorPropertyName('transition');
    supportClass.transitionDelay = getVendorPropertyName('transitionDelay');
    supportClass.transform = getVendorPropertyName('transform');
    supportClass.transformOrigin = getVendorPropertyName('transformOrigin');
    supportClass.transitionTimingFunction = getVendorPropertyName('transitionTimingFunction');
    supportClass.transform3d = checkTransform3DSupport();
    supportClass.transitionEnd = eventNames[supportClass.transition] || null;
    supportClass.animationEnd = animationNames[supportClass.transition] || null;
    supportClass.transform = getVendorPropertyName('transform');
    supportClass.vendor = (function () {
        var dummyStyle = document.createElement('div').style;
        var vendors = 't,webkitT,MozT,msT,OT'.split(','), t, i = 0, l = vendors.length;
        for (; i < l; i++) {
            t = vendors[i] + 'ransform';
            if (t in dummyStyle) {
                return "-" + vendors[i].substr(0, vendors[i].length - 1) + "-";
            }
        }
        return false;
    })();
    supportClass.isTouch = (('ontouchstart' in document) || (navigator.maxTouchPoints > 0));
    /* support.clickType = support.isTouch ? "touchstart" : "click";
     support.moveType = support.isTouch ? "touchmove" : "mousemove";
     support.startType = support.isTouch ? "touchstart" : "mousedown";
     support.endType = support.isTouch ? "touchend" : "mouseup";
     support.outType = support.isTouch ? "touchout" : "mouseout";*/
    supportClass.clickType = 'pointerdown';
    supportClass.moveType = 'pointermove';
    supportClass.startType = 'pointerdown';
    supportClass.endType = 'pointerup';
    supportClass.outType = 'pointerout';


    //    if (support.isTouch) {
    //        support.isTouch = support.isHybridDevice ? false : true;
    //    }
    supportClass.isTablet = function () {
        return supportClass.os.ipad || supportClass.os.android;
    };
    supportClass.isMobilePhone = function () {
        return supportClass.os.androidPhone || supportClass.os.iphone;
    };
    supportClass.isHybridDevice = function () {
        return supportClass.isTouch && 'onmousedown' in document.documentElement && !supportClass.isTablet();
    };

    var testVideoEl = document.createElement("video");
    if (testVideoEl.canPlayType) {
        supportClass.video = {
            mpeg4: "" !== testVideoEl.canPlayType('video/mp4; codecs="mp4v.20.8"'),
            h264: "" !== (testVideoEl.canPlayType('video/mp4; codecs="avc1.42E01E"')
            || testVideoEl.canPlayType('video/mp4; codecs="avc1.42E01E, mp4a.40.2"')),
            ogg: "" !== testVideoEl.canPlayType('video/ogg; codecs="theora"'),
            webm: "" !== testVideoEl.canPlayType('video/webm; codecs="vp8, vorbis"')
        };
    } else {
        supportClass.video = {
            mpeg4: false,
            h264: false,
            ogg: false,
            webm: false
        };
    }

    // Fix for Android Chrome issue with text inputs not scrolling into view - 
    // http://stackoverflow.com/questions/23757345/android-does-not-correctly-scroll-on-input-focus-if-not-body-element
    if (supportClass.os.android) {
        window.addEventListener("resize", function() {
            if (document.activeElement && document.activeElement.type == "text" || document.activeElement.type == "textarea") {
                window.setTimeout(function () {
                    document.activeElement.scrollIntoViewIfNeeded();
                }, 100); // Changed from 0 to 100
            }
        });
    }

    return supportClass;
})();

module.exports = Heuristix.support;
