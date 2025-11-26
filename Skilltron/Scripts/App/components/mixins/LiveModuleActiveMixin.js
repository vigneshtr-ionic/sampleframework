Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.LiveModuleActiveMixin = {
    updateAnalyticsTimer:null, // //This is dummy api call timer to maintain skilltron active when live session happening
    initializeTimer:function () {
        var expiryDuration = parseInt(this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.TOKEN_EXPIRY_DURATION));
        if(expiryDuration > 0){
            var intervalTime = expiryDuration > 2 ?  ((expiryDuration - 2) * 60) : 60; //triggering dummy ajax call before 2mins of  token expiry duration
            this.updateAnalyticsTimer = new Heuristix.PeriodicActionTimer({
                periodicAction: this.updateLiveAnalytics,
                scope: this,
                actionInterval: intervalTime
            });
            this.updateAnalyticsTimer.start();
        }
    },
    updateLiveAnalytics:function () {
        var sessionId =  this.state.moduleWithActivities?.lessonId;
        if(this.props.gameinarSessionId){
            sessionId = this.props.gameinarSessionId;
        }
        else if(this.props.moduleId){
            sessionId = this.props.moduleId;
        }
        else if(!sessionId){
            sessionId = "test"; //this is dummy to make sure api not failed
        }
        var dummyAjaxCallRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/updateLiveModuleAnalytics?sessionId={0}".format(sessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true, // Ignore errors when this server-side call does not succeed
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            failSilentlyOffline: true
        });
        dummyAjaxCallRequest.submitRequest();
    }
}