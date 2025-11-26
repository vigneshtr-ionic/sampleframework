Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.VideoUploadProcessor = React.createClass({
    propTypes: {
        simultaneousUploads:React.PropTypes.number, //simulataneous chunk size to upload to server
        chunkSize:React.PropTypes.number,
        browseElement:React.PropTypes.any,
        //upload events
        onUploadStart:React.PropTypes.func,
        onFileAdded:React.PropTypes.func,
        onPause:React.PropTypes.func,
        onUploadComplete:React.PropTypes.func,
        onUploadSuccess:React.PropTypes.func,
        contextId:React.PropTypes.number,
        attachmentId:React.PropTypes.number,
        contextType:React.PropTypes.number,
        onUploadError:React.PropTypes.func,
        onUploadProgress:React.PropTypes.func,
        onCancel:React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            simultaneousUploads: 5,
            chunkSize: 5 * 1024 * 1024,
            onUploadStart: Utils.emptyFn,
            onFileAdded: Utils.emptyFn,
            onPause: Utils.emptyFn,
            onUploadComplete: Utils.emptyFn,
            onUploadSuccess: Utils.emptyFn,
            onUploadError: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            onUploadProgress: Utils.emptyFn
        };
    },
    componentDidMount: function () {
        this.videoFileUploaded = false;
        this.videoFile = null;
        var resumableComponent = new Resumablejs({
            target: Skilltron.app.AppHelper.getVideoUploadServiceApiUrl('videos/multipart/upload'),
            testChunks: this.props.testChunks || false,
            withCredentials: this.props.withCredentials || false,
            chunkSize: this.props.chunkSize,
            prioritizeFirstAndLastChunk: true,
            simultaneousUploads: this.props.simultaneousUploads
        });
        if (this.props.browseElement) {
            resumableComponent.assignBrowse(this.props.browseElement);
        }
        resumableComponent.on('fileAdded', this.onFileAdded);
        resumableComponent.on('fileSuccess', this.onUploadSuccess);
        resumableComponent.on('progress', this.onUploadProgress);
        resumableComponent.on('pause', this.onPause);
        resumableComponent.on('cancel', this.onCancel);
        resumableComponent.on('fileError', this.onUploadError);
        this.resumableComponent = resumableComponent;
    },
    onFileAdded: function(file) {
        var me = this;
        this.props.onFileAdded(file);
        var getUploadTokenCall = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/video/upload/token"),
            parameterString: JSON.stringify({
                fileName: file.fileName
            }),
            callback: function (data) {
                var response = JSON.parse(data);
                me.resumableComponent.defaults.headers = {
                    'x-upload-token': response.uploadToken
                }
                me.resumableComponent.upload();
            }
        });
        getUploadTokenCall.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                me.props.onUploadError(JSON.parse(errorMessage));
            }
        });
    },
    onUploadSuccess: function(file, message) {
        let eTags = []; // fetching ETag from response of each chunk upload API
        file.chunks.forEach(chunk => {
            let responseText = JSON.parse(chunk.xhr.responseText);
            eTags.push(responseText);
        });
        var me = this;
        this.resumableComponent.removeFile(file); // on success removing the file from queue, so that it will allow to upload same file;
        var completeUploadCall = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/video/upload/complete"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                contextId:me.props.contextId,
                attachmentId:me.props.attachmentId,
                contextType:me.props.contextType,
                uploadToken: me.resumableComponent.defaults.headers['x-upload-token'],
                eTags: eTags
            }),
            callback: function (data) {
                var response = JSON.parse(data);
                me.props.onUploadComplete({
                    contextId:response.contextId,
                    attachmentId:response.attachmentId,
                    contextType:response.contextType,
                    fileType: Skilltron.model.FileTypes.VIDEO_HTML5,
                    fileName: response.fileName,
                    isConversionRequired: false,
                    conversationStatus: Skilltron.model.document.FileProcessResponse.ConversionStatus.COMPLETED,
                    convertedPagesInfo: [{
                        pageUrl: response.videoUrl,
                        previewUrl: response.videoUrl
                    }]
                });
            }
        });
        completeUploadCall.submitRequest();

    },
    onUploadProgress: function(file) {
        var percentage = Math.floor(this.resumableComponent.progress() * 100);
        this.props.onUploadProgress(percentage);
    },
    onUploadError: function(file, message) {
        this.props.onUploadError(JSON.parse(message));
    },
    onUploadStart: function() {
        this.props.onUploadStart();
    },
    onPause: function() {
        this.props.onPause();
    },
    onCancel: function() {
        this.props.onCancel();
    },
    addFile: function(file) {
        this.resumableComponent.addFile(file);
    },
    pause: function() {
        this.resumableComponent.pause();
    },
    cancel: function() {
        this.resumableComponent.cancel();
    },

    render: function() {
        return null;
    },

    abortFileUpload: function(onAbortComplete) {
        var abortUploadCall = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("videos/multipart/abort"),
            headers: [{
                name: 'x-upload-token',
                value: me.resumableComponent.defaults.headers['x-upload-token']
            }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            isAnonymous: true,
            callback: function (data) { onAbortComplete(); }
        });
        abortUploadCall.submitRequest();
    }
})