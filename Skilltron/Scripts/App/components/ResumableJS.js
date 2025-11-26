Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ResumableJS = React.createClass({
    propTypes: {
        simultaneousUploads:React.PropTypes.number, //simulataneous chunk size to upload to server
        throttleProgressCallbacks:React.PropTypes.number,
        headers:React.PropTypes.any,
        chunkSize:React.PropTypes.number,
        filetypes:React.PropTypes.string,
        contextId:React.PropTypes.number,
        attachmentId:React.PropTypes.number,
        browseElement:React.PropTypes.any,
        contextType:React.PropTypes.number,
        isInteractiveFile:React.PropTypes.bool,
        allowMultipleUpload:React.PropTypes.bool,
        //upload events
        onUploadStart:React.PropTypes.func,
        onFileAdded:React.PropTypes.func,
        onPause:React.PropTypes.func,
        onUploadComplete:React.PropTypes.func,
        onUploadSuccess:React.PropTypes.func,
        onUploadError:React.PropTypes.func,
        onUploadProgress:React.PropTypes.func,
        onCancel:React.PropTypes.func,
        onInvalidFileError:React.PropTypes.func,
        reUpload:React.PropTypes.bool,
    },
    getDefaultProps: function () {
        return {
            simultaneousUploads: 5,
            chunkSize: 5 * 1024 * 1024,
            allowMultipleUpload:false,
            onUploadStart:Utils.emptyFn,
            onFileAdded:Utils.emptyFn,
            onPause:Utils.emptyFn,
            onUploadComplete:Utils.emptyFn,
            onUploadSuccess:Utils.emptyFn,
            onUploadError:Utils.emptyFn,
            onCancel:Utils.emptyFn,
            onUploadProgress:Utils.emptyFn,
            onMultipleFilesUploadComplete:Utils.emptyFn,
            onInvalidFileError:Utils.emptyFn,
            reUpload:false,
        };
    },
    componentDidMount: function () {
        this.allFilesUploaded = false;
        this.allFiles = [];
        this.multipleFileResult =[];

        var headers = {
            "Access-Token": Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
            "contextType": this.props.contextType,
            "isInteractive": this.props.isInteractiveFile,
            "fileIdentifier": this.getGuid()
        };
        if(this.props.contextId){
            headers.contextId = this.props.contextId
        }
        if(this.props.attachmentId){
            headers.attachmentId = this.props.attachmentId;
        }
        if(this.props.learnerId){
            headers.learnerId = this.props.learnerId;
        }
        var resumableComponent = new Resumablejs({
            target:   Skilltron.app.AppHelper.getFileUploadApiUrl("api/fileupload/Upload"),
            testChunks: this.props.testChunks || false,
            withCredentials: this.props.withCredentials || false,
            chunkSize: this.props.chunkSize,
            prioritizeFirstAndLastChunk:true,
            headers: headers,
            simultaneousUploads: this.props.simultaneousUploads,
            isReuploaded: this.props.reUpload
        });
        if(this.props.browseElement){
            resumableComponent.assignBrowse(this.props.browseElement);
        }
        resumableComponent.on('fileAdded', this.onFileAdded);
        resumableComponent.on('fileSuccess', this.onUploadSuccess);
        resumableComponent.on('progress', this.onUploadProgress);
        resumableComponent.on('pause', this.onPause);
        resumableComponent.on('cancel', this.onCancel);
        resumableComponent.on('fileError', this.onUploadError);
        resumableComponent.on('invalidFileError', this.onInvalidFileError);

        this.resumableComponent = resumableComponent;
    },
    getGuid: function () {
        function s4() {
            return Math.floor((1 + Math.random()) * 0x10000)
                .toString(16)
                .substring(1);
        }

        return s4() + s4() + '-' + s4() + '-' + s4() + '-' +
            s4() + '-' + s4() + s4() + s4();
    },
    onFileAdded:function(file){
        this.props.onFileAdded(file);
        this.allFiles.push(file);
        this.allFiles.forEach(function (file) {
            file.uploadComplete = false;
        });
        this.resumableComponent.upload();
    },
    onUploadSuccess:function(file, message){
        this.resumableComponent.removeFile(file); // on success removing the file from queue, so that it will allow to upload same file;
        var me = this;
        var completeCall = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl("api/fileupload/completeUpload"),
            parameterString:message,
            suppressEvents: true,
            callback: function (data) {
                if(me.props.allowMultipleUpload){
                    me.allFiles.forEach(function (currentFile) {
                        if(currentFile.uniqueIdentifier == file.uniqueIdentifier){
                            currentFile.uploadComplete = true;
                        }
                    });
                    var remainingFiles = me.allFiles.filter(function (currrentFile) {
                        return !currrentFile.uploadComplete;
                    });
                    var isAllFilesUploaded = remainingFiles.length == 0;
                    me.multipleFileResult.push(JSON.parse(data));
                    if(isAllFilesUploaded){
                        me.allFiles = []; //clearing queue on all files upload complete
                        me.props.onUploadComplete(me.multipleFileResult);
                    }
                }
                else{
                    me.allFiles = [];//clearing queue on all files upload complete
                    me.props.onUploadComplete(JSON.parse(data));
                }

            }
        });
        completeCall.headers = [{
            name: "contextType",
            value:this.props.contextType
        }, {
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }, {
            name: "isInteractive",
            value: this.props.isInteractiveFile
        }];
        if(this.props.contextId){
            completeCall.headers.push({
                name: "contextId",
                value: this.props.contextId
            });
        }
        if(this.props.attachmentId){
            completeCall.headers.push({
                name: "attachmentId",
                value: this.props.attachmentId
            });
        }
        if(this.props.learnerId){
            completeCall.headers.push({
                name: "learnerId",
                value: this.props.learnerId
            });
        }
        completeCall.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                if(status === 417){
                    me.props.onInvalidFileError();
                }
                else if (status == 409){
                   setTimeout(() => me.onUploadSuccess(file, message),3000);
                }
                else{
                    me.props.onUploadError(JSON.parse(responseText));
                }
            }
        });
    }, 
    onUploadProgress:function(file){
        var percentage = Math.floor(this.resumableComponent.progress() * 100);
        this.props.onUploadProgress(percentage);
    },
    onUploadError:function(file, message){
        this.props.onUploadError(JSON.parse(message));
    },
    onInvalidFileError(){
        this.props.onInvalidFileError();
    },
    onUploadStart:function(){
        this.props.onUploadStart();
    },
    onPause:function(){
        this.props.onPause();
    },
    onCancel:function(){
        this.props.onCancel();
    },
    addFile:function(file){
        this.resumableComponent.addFile(file);
    },
    addFiles:function(files){
        this.resumableComponent.addFiles(files);
    },
    pause:function () {
        this.resumableComponent.pause();
    },
    cancel:function () {
        this.resumableComponent.cancel();
    },
    render:function() {
        return null;
    },
    abortFileUpload: function(onAbortComplete, conversionToken){
        var abortFileProcessingOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl("api/fileupload/abortFileProcessingOperation?queueId={0}".format(conversionToken)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET, 
            callback: function (data) {
                var result = JSON.parse(data);
                console.log("abortFileProcessingOperation completed with result: " + result);
                onAbortComplete();
            }
        });
        abortFileProcessingOperation.headers = [ {
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }];
        abortFileProcessingOperation.submitRequest();
    }

});

SkilltronUI.util.ResumableJS.ErrorCodes ={
    "MaliciousFile":1000,
    "MultipleExtension":1001,
    "EmptyContextType":1002,
    "EmptyContextId":1003,
    "PasswordProtectedFile":1004
}