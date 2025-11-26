Utils.namespace("Heuristix");

Heuristix.AjaxCaller = (function () {

    var AjaxCallerClass = function (config) {
        config = config || {};
        this.serviceUrl = config.serviceUrl;
        this.callType = config.callType || Heuristix.AjaxCaller.MethodTypes.POST;
        this.callback = config.callback || Utils.emptyFn;
        this.xmlHttp = null;
        this.parameterString = config.parameterString || "";

        this.defaultHeaders = [
            { name: "Accept", value: "application/json" }
        ];
        this.addSupplementalHeaders();

        this.loggingEnabled = (config.loggingEnabled === true);
        this.logSender = config.logSender || "";
        this.dbPointer = config.dbPointer || "";
        this.headers = config.headers || [];
        this.isAnonymous = config.isAnonymous === true;
        this.suppressEvents = config.suppressEvents === true;
        this.isOfflineEnabled = config.isOfflineEnabled === true;
        this.userName = config.userName || "";
        this.failSilentlyOffline = config.failSilentlyOffline === true;
        this.excludeCredentials = config.excludeCredentials === true;
        this.canHideLoadingMask = config.canHideLoadingMask ?? true;
        if (this.isOfflineEnabled && (!this.userName && !this.failSilentlyOffline)) {
            throw "userName or failSilentlyOffline needs to be supplied to AjaxCaller when isOfflineEnabled is set true";
        }
        if (this.loggingEnabled && (!this.userName && !this.dbPointer)) {
            throw "userName and dbPointer needs to be supplied to AjaxCaller when loggingEnabled is set true";
        }

        this.createXmlRequestObject();
    };

    Utils.extend(AjaxCallerClass.prototype, {
        addSupplementalHeaders: function () {
            if (this.callType === Heuristix.AjaxCaller.MethodTypes.POST ||
                this.callType === Heuristix.AjaxCaller.MethodTypes.PUT ||
                this.callType === Heuristix.AjaxCaller.MethodTypes.PATCH) {
                this.defaultHeaders.push({ name: "Content-type", value: "application/json;charset=UTF-8" });
            }
        },

        createXmlRequestObject: function () {
            if (window.XMLHttpRequest) {
                this.xmlHttp = new XMLHttpRequest();
            } else if (window.ActiveXObject) {
                // In Internet Explorer check for ActiveX versions of the XHR object.
                try {
                    this.xmlHttp = new ActiveXObject("Msxml2.XMLHTTP");
                } catch (e) {
                    this.xmlHttp = new ActiveXObject("Microsoft.XMLHTTP");
                }
            } else {
                this.xmlHttp = null;
                throw "XMLHttpRequest is not supported!";
            }
        },

        addHeaders: function () {
            var allHeaders = [].concat(this.defaultHeaders, this.headers);
            for (var i = 0, l = allHeaders.length; i < l; i++) {
                this.xmlHttp.setRequestHeader(allHeaders[i].name, allHeaders[i].value);
                // this.xmlHttp.setRequestHeader(allHeaders[i].name, encodeURIComponent(allHeaders[i].value));
            }
            if (!this.isAnonymous) {
                this.xmlHttp.setRequestHeader("sid", Heuristix.CoreConnector.getStateID());
            }
        },

        submitRequest: function (options) {
            var me = this;
            if (options && options.suppressServerAccessCheck === true) {
                me.proceedToSubmitRequest(options);
                return;
            }

            Heuristix.CoreConnector.checkServerAccess(function () {
                me.proceedToSubmitRequest(options);
            }, function () {
                options = options || {};
                if (me.isOfflineEnabled === true) {
                    var offlineResponse = Heuristix.CoreConnector.retrievePersistedDataForUser(me.userName, me.serviceUrl);
                    if (offlineResponse) {
                        me.callback(offlineResponse);
                        return;
                    } else if (me.failSilentlyOffline === true) {
                        // do nothing
                        return;
                    }
                }

                if (options.offlineNotAvailableHandler) {
                    options.offlineNotAvailableHandler.call(options.scope || this);
                    return;
                }
                if (!me.suppressEvents) {
                    Heuristix.appEvents.fire("ajax:failure", me, -1, "No Network Connectivity!");
                }
                if (options.errorHandler) {
                    options.errorHandler.call(options.scope || me, -1, "No Network Connectivity!");
                    return;
                }
            });
        },

        getResponseHeader: function (type) {
            var header = this.xmlHttp.getResponseHeader(type);
            return header;
        },

        getAllResponseHeaders: function () {
            var headers = this.xmlHttp.getAllResponseHeaders();
            return headers;
        },

        proceedToSubmitRequest: function (options) {
            options = options || {};

            if (options.responseType) { // Setting this is critical
                this.xmlHttp.responseType = options.responseType;
            }

            var me = this, startTime = (new Date()).valueOf();
            this.xmlHttp.onreadystatechange = function () {
                if (this.readyState === 4) {
                    if (this.status === 200 || this.status === 201 || this.status === 202 || this.status === 204) {
                        if (me.isOfflineEnabled === true) {
                            if (options.beforeOfflinePersistence) {
                                options.beforeOfflinePersistence.call(options.scope || this, this.responseText);
                            }
                            Heuristix.CoreConnector.persistDataForUser(me.userName, me.serviceUrl, this.responseText);
                        }

                        // Logging time taken
                        if (me.loggingEnabled) {
                            var now = (new Date()).valueOf();
                            var timeElapsed = now - startTime;
                            try {
                                Heuristix.CoreConnector.logData({
                                    userName: me.userName,
                                    dbPointer: me.dbPointer,
                                    logSender: me.logSender,
                                    serviceUrl: me.serviceUrl,
                                    timeTaken: timeElapsed,
                                    userSessionIdentifier: Heuristix.CoreConnector.getStateID().slice(0, 20)
                                });
                            } catch (error) {
                                console.warn("Error while logging: " + error);
                            }
                        }

                        // Handling response callback differently according to responseType
                        if (this.responseType === "arraybuffer") {
                            me.callback(this.response);
                            Skilltron.app.AppHelper.fire("featurefeedback:show",this.serviceUrl, me.canHideLoadingMask, null, this.callType)
                        } else {
                            me.callback(this.responseText);
                            Skilltron.app.AppHelper.fire("featurefeedback:show",this.serviceUrl, me.canHideLoadingMask, null, this.callType)
                        }

                        if (options.successHandler) {
                            options.successHandler.call(options.scope || this, this.status, this.responseText);
                        }
                        if (!me.suppressEvents) {
                            Heuristix.appEvents.fire("ajax:success", me);
                        }
                        return;
                    }
                    var responseText = options.responseType != "arraybuffer" ? this.responseText : this.response;

                    // Handling failure
                    if (this.status == 401 || this.status == 429) {
                        responseText = options.responseType == "arraybuffer"
                            ? String.fromCharCode.apply(null, new Uint8Array(this.response))
                            : this.responseText;
                        //Error code 429 refers to Rate limit exceeded
                        //We consider 401 errors as unauthorized. Instead of the caller handling error the system will throw unauthorized exception directly.
                        Heuristix.appEvents.fire("ajax:failure", me, this.status, this.statusText, responseText);
                        return;
                    } else if (this.status == 400) {
                        if (me.suppressEvents && responseText){
                            var response =  JSON.parse(responseText);
                            if (response &&  response.errorCode === "INVALID_HTML_CONTENT" ){
                                Heuristix.appEvents.fire("ajax:failure", me, 400, this.statusText, responseText);
                            }
                        }
                        // Bad Request: server is unable to functionally service this call
                    } else if (this.status == 500) {
                        // Unexpected System Error on server-side
                    } else if (this.status != 0) {
                        // me.logError(me.xmlHttp.responseText, me);
                    }
                    if (!me.suppressEvents) {
                        Heuristix.appEvents.fire("ajax:failure", me, this.status, this.statusText, responseText);
                    }
                    if (options.errorHandler) {
                        options.errorHandler.call(options.scope || this, this.status, this.statusText, responseText);
                    }
                }
            };

            //check and append the version query parameter
            var qsSeparator = /(\/*\?*=)/g.test(this.serviceUrl) ? '&' : '?';
            this.xmlHttp.open(this.callType, '{0}{1}V={2}'.format(this.serviceUrl, qsSeparator, new Date().valueOf()));
            this.addHeaders();
            if(!this.excludeCredentials){ //This will set to true for external calls where cross domain cookies not to be send
                this.xmlHttp.withCredentials = true; // This is required to send cross domain cookies
            }
            this.xmlHttp.send(this.parameterString);
        },

        abortRequest(){
            this.xmlHttp.abort();
        }
    });

    //// ENUMs
    AjaxCallerClass.MethodTypes = {
        GET: "GET",
        POST: "POST",
        PUT: "PUT",
        DELETE: "DELETE",
        PATCH: "PATCH",
        HEAD: "HEAD"
    };

    return AjaxCallerClass;

})();

module.exports = Heuristix.AjaxCaller;
