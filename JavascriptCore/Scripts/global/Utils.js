
Utils = (function () {
    var _getById = function (id) {
        return document.getElementById(id);
    };

    var _isBrowserSupported = function () {
        var isSupported = true;
        if (BrowserDetect.browser != BrowserDetect.types.CHROME && BrowserDetect.browser != BrowserDetect.types.FIREFOX && BrowserDetect.browser != BrowserDetect.types.SAFARI && BrowserDetect.browser != BrowserDetect.types.INTERNETEXPLORER) {
            isSupported = false;
        }
        else if (BrowserDetect.browser == BrowserDetect.types.INTERNETEXPLORER && parseInt(BrowserDetect.version.toString()) < 10) {
            isSupported = false;
        }
        return isSupported;
    };
    var  _bindFunction = function(fn, scope, args, append) {
        return function () {
            var newArgs = [], i, len;
            args = args || [];

            for (i = 0, len = arguments.length; i < len; i++) { // Push all items from arguments into newArgs first
                newArgs.push(arguments[i]);
            }

            if (args) {
                if (append === false) { // Remove everything in newArgs and prepare to over-write
                    newArgs.splice(0, newArgs.length);
                }
                for (i = 0, len = args.length; i < len; i++) { // Push all items from args into newArgs next
                    newArgs.push(args[i]);
                }
            }

            // For performance reasons - call() is faster than apply()
            if (newArgs.length === 0) {
                fn.call(scope);
            } else if (newArgs.length === 1) {
                fn.call(scope, newArgs[0]);
            } else if (newArgs.length === 2) {
                fn.call(scope, newArgs[0], newArgs[1]);
            } else if (newArgs.length === 3) {
                fn.call(scope, newArgs[0], newArgs[1], newArgs[2]);
            } else {
                fn.apply(scope, newArgs);
            }
        };
    };
    /*
     Utility function to execute a certain action 'actionOnItem' on each item of an 'itemArray', such that a subsequent execution of
     actionOnItem occurs only after the previous execution of actionOnItem has completed. Useful when, actionOnItem involves asynchronous
     processsing.
     */
    var _executeInSequence = function (itemArray, actionOnItem, onSequenceComplete, options) {
        options = options || {};
        var i = options.startIndex || 0,
            iterationEndValue = options.endIndex || itemArray.length - 1,
            scope = options.scope || this;

        if (iterationEndValue < 0) {
            onSequenceComplete.call(scope);
        }

        var e = function () {
            i++;
            if (i <= iterationEndValue) {
                actionOnItem.call(scope, i, e);
            } else {
                onSequenceComplete.call(scope);
            }
        };

        actionOnItem.call(scope, i, e);
    };
    var _getQueryStringValue = function (name) {
        name = name.replace(/[\[]/, "\\\[").replace(/[\]]/, "\\\]");
        var regex = new RegExp("[\\?&]" + name + "=([^&#]*)"),
            results = regex.exec(location.search);
        return results == null ? "" : decodeURIComponent(results[1].replace(/\+/g, " "));
    };

    var _namespace = function (str) {
        var parts = str.split('.'), parent = window;
        for (var i = 0, partsLen = parts.length; i < partsLen; i++) {
            if (typeof parent[parts[i]] == 'undefined') { // Create a property if it doesn't already exist
                parent[parts[i]] = {};
            }
            parent = parent[parts[i]];
        }
        return parent;
    };

    var _extendClass = function (baseClass, subClass) {
        subClass.prototype = Object.create(baseClass.prototype);
        subClass.prototype.constructor = subClass;
    };

    var _extend = function (copyTo, copyFrom) {
        for (var prop in copyFrom) {
            copyTo[prop] = copyFrom[prop];
        }
        return copyTo;
    };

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

    var _isObject = function (obj) {
        return obj != undefined && typeof obj === "object";
    }

    var _isArray = function (obj) {
        return obj != undefined && obj instanceof Array && obj['push'] != undefined; //ios 3.1.3 doesn't have Array.isArray
    };

    var _isFunction = function (object) {
        return !!(object && object.constructor && object.call && object.apply);
    };

    var _emptyFn = function () {
        // Empty function
    };

    _namespace('Heuristix'); // Create a reference for the base path in the Platform namespace

    return {
        getById: _getById,
        isBrowserSupported: _isBrowserSupported,
        getQueryStringValue: _getQueryStringValue,
        namespace: _namespace,
        extendClass: _extendClass,
        extend: _extend,
        extendIf: _extendIf,
        isObject: _isObject,
        isArray: _isArray,
        isFunction: _isFunction,
        emptyFn: _emptyFn,
        bindFunction:_bindFunction,
        executeInSequence: _executeInSequence
    }
})();

module.exports = Utils;

