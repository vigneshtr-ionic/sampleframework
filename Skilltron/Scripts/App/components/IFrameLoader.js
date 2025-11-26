Utils.namespace("Skilltron.util");

Skilltron.util.IFrameLoader = (function () {

    var IFrameLoaderClass = function (config) {
        config = config || {};
        this.url = config.url;
        this.callback = config.callback || Utils.emptyFn;
        this._checkAndInvokeCallback = null;

        this.init();
    };

    Utils.extend(IFrameLoaderClass.prototype, {
        init:function () {

            this._liveClassIframe = document.createElement("iframe");
            this._liveClassIframe.id = "liveClassIframe";
            this._liveClassIframe.style.display = "none";
        },
        submitRequest: function (options) {
            this._liveClassIframe.src = this.url;
            document.body.appendChild(this._liveClassIframe);
            this._checkAndInvokeCallback =Utils.bindFunction(this.checkAndInvokeCallback, this, [options]);
            this.addMessageEventHandler(options);
        },
        addMessageEventHandler:function (options) {
            window.addEventListener("message", this._checkAndInvokeCallback, false);
        },
        removeMessageEventHandler:function (options) {
            window.removeEventListener("message", this._checkAndInvokeCallback, false);
            this._checkAndInvokeCallback = null;
        },
        parseUrl:function (url) {
          var uri = document.createElement("a");
          uri.href = url;
          return uri;
        },
        checkAndInvokeCallback:function (e, options) {
            if(this.url.indexOf(e.origin) != -1){
                this.removeMessageEventHandler();
                document.body.removeChild(this._liveClassIframe);
                this.callback(e.data);
                if(e.data.success){
                    if(options.successHandler){
                        options.successHandler.call(options.scope || this, e.data);
                    }
                }
                else{
                    if(options.errorHandler){
                        options.errorHandler.call(options.scope || this, e.data);
                    }
                }
            }
        }
    });

    return IFrameLoaderClass;

})();

module.exports = Skilltron.util.IFrameLoader;