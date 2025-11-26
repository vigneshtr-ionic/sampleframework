class TrainerAccessibilityValidationHelper{
    static canTrainerAccessThisModule(moduleId, skillId){
        return new Promise(resolve => {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")
            });
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/canTrainerAccessThisModule?moduleId={0}&skillId={1}".format(moduleId, skillId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback:  (response) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    return resolve(JSON.parse(response))
                }
            }).submitRequest();
        })
    }
}

export default TrainerAccessibilityValidationHelper;
