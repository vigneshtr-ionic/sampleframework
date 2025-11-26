Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ProgressOperationMixin = {
    progressTimerId: null,
    endProgressStatus: false,
    initiateGenericProcess: function (request,operationKey,methodName,callback) {
        var me = this;
        callback = callback || Utils.emptyFn;
        Skilltron.app.AppHelper.fire("corporateflow:progressOperationStart",true);
        var param = {
            methodName: methodName,
            operationKey:operationKey,
            request:JSON.stringify(request)
        }
        var initiateProcess = new Heuristix.AjaxCaller({
            serviceUrl:  Skilltron.app.AppHelper.getServerUrl("api/process/initiateGenericProcess2"),
            parameterString:JSON.stringify(param),
            callback: function (uploadResponse) {
                var result = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                var parsedResult = JSON.parse(result);
                if (parsedResult.exceptionMessage) {
                    Skilltron.app.AppHelper.fire("corporateflow:progressOperationEnd",false);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.processTerminated")
                    });
                }
                else{
                    var processResponse = JSON.parse(parsedResult),
                        progressProcessResponse = new Skilltron.model.ProgressProcessResponse(processResponse);
                    this.progressTimerId = setTimeout(me.checkProcessProgress.bind(me, processResponse), 10000);
                }
                callback();
            }
        });
        initiateProcess.submitRequest();

    },

    checkAndTrackProcessStatus:function (progressProcessResponse) {

        switch (progressProcessResponse.processStatus){
            case Skilltron.model.ProgressProcessResponse.processStatus.COMPLETED:
                Skilltron.app.AppHelper.fire("corporateflow:progressOperationEnd",false);
                break;
            case Skilltron.model.ProgressProcessResponse.processStatus.INPROGRESS:
                this.progressTimerId = setTimeout(this.checkProcessProgress.bind(this, progressProcessResponse), 10000);
                /*Skilltron.app.AppHelper.fire("corporateflow:progressOperationStart", operationKey);*/
                break;
            case Skilltron.model.ProgressProcessResponse.processStatus.ERROR:
                Skilltron.app.AppHelper.fire("corporateflow:progressOperationEnd", false);
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("common.processTerminated")
                });
                break;
        }
        
        Skilltron.app.AppHelper.fire("corporateflow:progressOperationData", progressProcessResponse.progressedData);
    },

    clearProgressStatus: function(){
        clearTimeout(this.progressTimerId);
        this.progressTimerId = null;
        this.endProgressStatus = true;
    },

    checkProcessProgress: function (conversionStatusRequest) {
        if(!this.endProgressStatus){
            var me = this;

            var getProcessStatusOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/getProcessProgressStatus"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(conversionStatusRequest),
                callback: function (fileResponseMessage) {
                    var responseMessage = JSON.parse(fileResponseMessage);
                    var processResponse = new Skilltron.model.ProgressProcessResponse(responseMessage);
                        me.checkAndTrackProcessStatus(processResponse);
                }
            });
            getProcessStatusOperation.submitRequest();
        } 
    }

}
