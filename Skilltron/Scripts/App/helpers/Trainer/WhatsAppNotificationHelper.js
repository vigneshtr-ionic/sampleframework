import WhatsAppNotificationCode from "../../model/enum/WhatsAppNotificationCode";

class WhatsAppNotificationHelper {
    static getWhatsAppNotificationConfig(){
        return new Promise((resolve) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getNotificationMicroServiceAPIUrl("notifications/whatsapp-notifications"),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (data)=> resolve(JSON.parse(data))
            }).submitRequest();
        })
    }

    static getSelfPacedModuleWhatsAppReminderConfig(){
        return new Promise((resolve)=>{
            this.getWhatsAppNotificationConfig().then((configs)=>{
                const spModuleConfig = configs.find(config => config?.notificationCode === WhatsAppNotificationCode.WA_MODULE_REMINDER);
                resolve(Boolean(spModuleConfig?.isEnabled))
            })
        })
    }

    static sendRemainderToLearnerForAModule(moduleId, moduleType, userIds){
        const learnerText = userIds.length === 1 ? S.getLocaleText("common.learner") : S.getLocaleText("common.learners");
        const loadingLext = S.getLocaleText("moduleDetailedView.moduleAnalytics.triggeringWhatsAppNotification").format(learnerText);
        Skilltron.app.AppHelper.showLoadingMask({text: loadingLext});
        const remainderPayload = {
            moduleId,
            moduleType,
            userIds
        };

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sendReminderWhatsAppNotificationToUnCompletedLearners"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(remainderPayload),
            callback: () => Skilltron.app.AppHelper.hideLoadingMask()
        }).submitRequest();
    }
}

export default WhatsAppNotificationHelper;
