Utils.namespace("Heuristix");

Heuristix.AjaxFileUploader = (function (parentClass) {

    var AjaxFileUploaderClass = function (config) {
        config = config || {};
        parentClass.call(this, config);

        this.fileObj = config.fileObj;
        this.progress = config.progress || null;
        this.multipleFiles = config.multipleFiles || false;
    };

    Utils.extendClass(parentClass, AjaxFileUploaderClass);

    Utils.extend(AjaxFileUploaderClass.prototype, {
        addSupplementalHeaders: function () {
            // Do Nothing
        },

        submitRequest: function (options) {
            options = options || {};
            var fd = new FormData();
            if (this.multipleFiles) {
                for (var f = 0, fLen = this.fileObj.length; f < fLen; f++) {
                    fd.append("fileStream", this.fileObj[f]);
                }
            } else {
                fd.append("fileStream", this.fileObj);
            }
            var me = this;
            this.xmlHttp.addEventListener("load", function () {
                if (this.status == 200 || this.status === 201) {
                    me.callback(this.responseText);
                } else {
                    var responseText = options.responseType != "arraybuffer" ? this.responseText : this.response;
                    if (this.status == 401 || this.status == 429) {
                        responseText = options.responseType == "arraybuffer"
                            ? String.fromCharCode.apply(null, new Uint8Array(this.response))
                            : this.responseText;
                        //Error code 429 refers to Rate limit exceeded
                        //We consider 401 errors as unauthorized. Instead of the caller handling error the system will throw unauthorized exception directly.
                        Heuristix.appEvents.fire("ajax:failure", me, this.status, this.statusText, responseText);
                        return;
                    }
                    if (options.errorHandler) {
                        options.errorHandler.call(options.scope || this,
                            this.status,
                            this.statusText,
                            this.responseText);
                    } else {
                        Heuristix.appEvents.fire("ajax:failure", me, this.status, this.statusText, responseText);
                    }
                }
            }, false);
            this.xmlHttp.open("POST", this.serviceUrl, true);
            this.addHeaders();
            if (!this.excludeCredentials) { //This will set to true for external calls where cross domain cookies not to be send
                this.xmlHttp.withCredentials = true; // This is required to send cross domain cookies
            }
            this.xmlHttp.send(fd);
        }
    });

    return AjaxFileUploaderClass;
})(Heuristix.AjaxCaller);

module.exports = Heuristix.AjaxFileUploader;
