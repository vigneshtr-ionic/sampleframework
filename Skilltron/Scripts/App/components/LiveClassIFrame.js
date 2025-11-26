Utils.namespace("Skilltron.util");

Skilltron.util.LiveClassIframe = (function () {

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
            this._liveClassIframe.id = "liveClassIframeWindow";
            this._liveClassIframe.className = "live-class-iframe ";
            this._liveClassIframe.setAttribute("allow" ,"microphone; camera");
            document.body.appendChild(this._liveClassIframe);
            this._liveClassIframe.src = this.url;
            this._checkAndInvokeCallback =Utils.bindFunction(this.checkAndInvokeCallback, this);
            this.addMessageEventHandler();
            var me = this;
            setTimeout(function () {
                 me._liveClassIframe.className += " open";
            },100);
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
        openWindow:function (value) {
            if(value){
                this._liveClassIframe.classList.add(value);
            }
            this._liveClassIframe.classList.add("open");
        },
        hideWindow:function (value) {
            if(value){
                this._liveClassIframe.classList.add(value);
            }
            this._liveClassIframe.classList.remove("open");
        },  
        checkAndInvokeCallback:function (e, options) {
            if(this.url.indexOf(e.origin) != -1) {
                this.callback(e.data);
                var me = this;
                if (e.data.logout) {
                    this.removeMessageEventHandler();
                    this._liveClassIframe.classList.remove("minimize");
                    this._liveClassIframe.classList.remove("open");
                    Skilltron.view.LiveClassOperations.destroyLiveClassWindow();
                    Skilltron.app.AppHelper.fire("eduflow:liveClassEnded", {loginState:false});
                    //document.getElementById("appContent").classList.remove("live-class-in-iFrame");
                    setTimeout(function () {
                        document.body.removeChild(me._liveClassIframe);
                    }, 500);
                }
                else if(e.data.login){
                    Skilltron.app.AppHelper.fire("eduflow:liveClassStarted", {loginState:true});
               //     document.getElementById("appContent").classList.add("live-class-in-iFrame");
                }
            }

        }
    });

    return IFrameLoaderClass;

})();

module.exports = Skilltron.util.IFrameLoader;