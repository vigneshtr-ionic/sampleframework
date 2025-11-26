Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

module.exports = SkilltronUI.view.ActivityAssetReuploadHelper = (()=> {

    const _ALERT_STATE = {
        HIDE:0,
        SUCCESS:1,
        FAIL:2
    }

    const _reUploadAlert=(isConsumed, activityType)=>{
        let alertMessage;
        switch(activityType){
            case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                alertMessage = S.getLocaleText("documentActivityView.documentReUploadAlert");
                break;
            case Skilltron.model.Activity.ActivityTypes.VIDEO:
                alertMessage = S.getLocaleText("documentActivityView.videoReUploadAlert");
                break;
            case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
                alertMessage = S.getLocaleText("documentActivityView.interactiveReUploadAlert");
                break;
        }
        return isConsumed ?(<div className="reupload-alert">
                <div className="icon-alert">
                    <AppIcon iconCls="icon-alert" isNewIcon={true}/>
                </div>
                <div className="alert-text">
                    {alertMessage}
                </div>
            </div>):null;
    }

    const _activityStatusAlert =(isSuccess = _ALERT_STATE.HIDE, onClose, asset, activityType)=>{
        let popup = null;
        if(isSuccess !== _ALERT_STATE.HIDE){
            isSuccess = (isSuccess === _ALERT_STATE.SUCCESS);
            let alertMessage;
            if(!isSuccess){
                switch(activityType){
                    case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                        alertMessage = S.getLocaleText("documentActivityView.uploadErrorMessage").format(S.getLocaleText("common.document").toLowerCase());
                        break;
                    case Skilltron.model.Activity.ActivityTypes.VIDEO:
                        alertMessage = S.getLocaleText("documentActivityView.uploadErrorMessage").format(S.getLocaleText("common.video").toLowerCase());;
                        break;
                    case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
                        alertMessage = S.getLocaleText("documentActivityView.interactiveUploadError");
                        break;
                }
            }
            popup=(<div className={"activity-setting-overlay document-setting setting-overlay reupload-popup"}>
                    <div className={"col-xs-4 advance-setting-alert user-alert activity-settings-container popup-small"}>
                        <div className={"popup-heading"}>
                            <AppButton buttonCls="close-alert-button"
                                buttonIconCls="icon-close-delete"
                                clickHandler={onClose}/>
                            <div className={"heading-text"}>
                                <AppIcon ctrCls={isSuccess?"":"alert-icon"} iconCls={isSuccess?"icon-success-tick":"icon-alert"} isNewIcon={true}/>
                                <div className={"text-bold "+(isSuccess?"text-success":"text-fail")}>
                                    {isSuccess?S.getLocaleText("common.uploadSuccess"):S.getLocaleText("documentActivityView.uploadError")}
                                </div>
                            </div>
                        </div>
                        <div className={"setting-container"}>
                            <div className={"popup-text-small text-bold "+(isSuccess? "text-center":"")}>
                                {isSuccess ?
                                    S.getLocaleText("documentActivityView.successMessage").format(asset? asset.toLowerCase() : S.getLocaleText("common.document").toLowerCase())
                                    : alertMessage}
                            </div>
                        </div>
                        <div className={"button-container"}>
                            <AppButton buttonCls={"close-icon"} buttonLabel={isSuccess?"common.closeButton":"common.tryAgain"}
                                clickHandler={onClose}/>
                        </div>
                    </div>
                </div>);
            }
        return popup;
    }

    const _renderReuploadConfirmation =(showReuploadConfirmation ,onClose ,onDone)=>{
        let popup= null;
        if(showReuploadConfirmation)
        {
            popup = (
            <div className={"activity-setting-overlay document-setting setting-overlay reupload-popup popup-alert"}>
                <div className={"col-xs-6 advance-setting-alert user-alert activity-settings-container"}>
                    <div className={"popup-heading"}>
                        <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={onClose}/>
                        <div className={"heading-text"}>
                            {S.getLocaleText("documentActivityView.minorUpdate")}
                        </div>
                    </div>
                    <div className={"setting-container"}>
                        <div className={"popup-text-small"} dangerouslySetInnerHTML={{__html:S.getLocaleText("documentActivityView.minorUpdateDescription")}}>
                        </div>
                        <div className={"sub-heading"}>{S.getLocaleText("documentActivityView.minorUpdateHeading")}</div>
                        <div className={"popup-text"}>{S.getLocaleText("documentActivityView.resetLeanerAnalytics")}<br/>{S.getLocaleText("documentActivityView.resetLeanerAnalyticsDescription")}</div>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon"} buttonLabel={"documentActivityView.proceedMinorUpdate"}
                            clickHandler={onDone}/>
                    </div>
                </div>
            </div>
            );
        }
        return popup;
    }

    const _getRequiredVideoDurationRange = (videoDuration)=>{
        let minValue,maxValue;
        if(videoDuration > 60){
            const second = videoDuration % 60;
            minValue = videoDuration - (second ? second : 60) + 1 ;
            maxValue = minValue + 59;
        }else{
            minValue = videoDuration;
            maxValue = 60;
        }
        return {minValue, maxValue}
    }

    return {
        ALERT_STATE: _ALERT_STATE,
        reUploadAlert: _reUploadAlert,
        activityStatusAlert: _activityStatusAlert,
        renderReuploadConfirmation: _renderReuploadConfirmation,
        getRequiredVideoDurationRange: _getRequiredVideoDurationRange
    }
})();