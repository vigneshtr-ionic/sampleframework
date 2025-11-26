Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ContentFileDownloadMixin = {

    getInitialState: function () {
        return { isDownloading: false };
    },

    contentFileDownload: function(fileUrl) {
        var me =this;
        me.setState({isDownloading: true});
        var downloadActivity = new Heuristix.AjaxCaller({
            serviceUrl:fileUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var fileData = [data];
                var mimeType = downloadActivity.getResponseHeader("content-type");
                var contentDepo = downloadActivity.getResponseHeader("Content-Disposition");
                var fileName = me.getFileName(contentDepo);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, mimeType);
                me.setState({isDownloading: false});
            }
        });

        downloadActivity.submitRequest({responseType: "arraybuffer"});
    },

    getFileName: function(data) {
        var name = "";
        if (data && data.indexOf('attachment') !== -1) {
            var filenameRegex = /filename[^;=\n]*=((['"]).*?\2|[^;\n]*)/;
            var matches = filenameRegex.exec(data);
            if (matches != null && matches[1]) {
                name = matches[1].replace(/['"]/g, '');
            }
        }
        return name;
    }
};