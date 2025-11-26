
// Get Artufact detail by Id
const getArtifactDetail = (id, callback = Utils.emptyFn) =>{
    var getArtifactDataOperation = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(id)),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        callback: function (data) {
            var responseData = JSON.parse(data);
            var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
            moduleData.shareLink = null;
            callback(moduleData)
        }
    });
    getArtifactDataOperation.submitRequest();
}

const getArtifactsAISummary = (id, userContext, callback = Utils.emptyFn) => {
    const getUsercontext = () => {
        let context = 'learner';
        if(userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) return 'trainer';
        return context;
    }
    var getAiSummaryDetails = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getSearchServiceUrl("v1/artifact/{0}/{1}".format(id, getUsercontext())),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        headers: [{
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }],
        callback: function (data) {
            callback(JSON.parse(data))
        }
    });
    getAiSummaryDetails.submitRequest();
}

export {getArtifactDetail, getArtifactsAISummary};