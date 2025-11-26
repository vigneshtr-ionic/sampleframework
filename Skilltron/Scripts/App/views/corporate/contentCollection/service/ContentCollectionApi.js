class ContentCollectionApi {

  constructor(user) {
    this.user = user
  }

  getArtifactData (moduleId,callback){
    var getArtifactDataOperation = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        callback: function (data) {
           callback(data)
        }
    });
    getArtifactDataOperation.submitRequest();
 }

 getModuleData (moduleId,callback) {
    var getModuleDetailOperation = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(moduleId)),
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
        isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
        userName: this.user.userName,
        callback: function (data) {
           callback(data)
        }
    });
    getModuleDetailOperation.submitRequest();
}

}

export default ContentCollectionApi;
