class LearnerNavigationHelper{
    static getPartnerRedirectUrl(moduleId){
        return new Promise((resolve) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/mooc/url/{0}").format(moduleId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (response) => resolve(JSON.parse(response))
            }).submitRequest();
        });
    }

    static getMoocModuleUrlForJourney(moduleData){
        const { moduleId } = moduleData;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetail")});
        return new Promise((resolve)=> {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (resp)=> {
                    const response = JSON.parse(resp);
                    if (response && response.moduleData) {
                        if (response.moduleData.isHostedModule){
                            Skilltron.app.AppHelper.hideLoadingMask();
                            const redirectObj = {
                                partnerRedirectUrl : "/module/mooc/{0}".format(moduleId),
                                isHostedModule: response.moduleData.isHostedModule
                            };
                            resolve(redirectObj);
                        }
                        else {
                            this.getPartnerRedirectUrl(moduleId).then(mooc =>{
                                if (mooc?.partnerRedirectUrl) {
                                    const redirectObj = {
                                        partnerRedirectUrl : mooc.partnerRedirectUrl,
                                        isHostedModule: response.moduleData.isHostedModule
                                    };
                                    resolve(redirectObj);
                                } else {
                                    throw new Error(`PartnerRedirectUrl is not found for this module(${moduleId})`)
                                }
                                Skilltron.app.AppHelper.hideLoadingMask();
                            });
                        }
                    }
                    else {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        throw new Error(`PartnerRedirectUrl is not found for this module(${moduleId})`)
                    }
                }
            }).submitRequest();
        });
    }

}

export default LearnerNavigationHelper;
