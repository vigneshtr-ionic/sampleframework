import React, {Component} from "react";
import {connect} from "react-redux";
import TRAINER_LIST_SCREEN_TYPE from "../../../model/searchAndFilter/TrainerListScreenType";
import { setModuleIdToRemove } from "../../../redux/actions/module/ModuleActions"
const ModuleDeleteConfirmationModal = (props) =>{

    const {
        isDownloading,
        moduleToRemove,
        errorCode
    } = props

    const moduleDeleteErrorCode = {
        MODULE_MAPPED_IN_STANDARD_JOURNEY: "MODULE_MAPPED_IN_STANDARD_JOURNEY",
        MODULE_MAPPED_IN_ADAPTIVE_JOURNEY: "MODULE_MAPPED_IN_ADAPTIVE_JOURNEY"
    }

    const downloadModuleMapedToJourneyList = () =>{
        let request = Utils.extend({});
        request.workSheetName = S.getLocaleText("skillDetailedView.journey.analyticsView.journeyModuleWorksheetName");
        request.moduleId = moduleToRemove;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = "{0}-{1}.xlsx".format("Module-associated-with-Journeys", moment().format('YYYY-MM-DD'));
        props.downloadExcelReport("exportModuleMappedToJourneysList", request);
    }
    
    const closePopup=()=>{
        const moduleDeleteError = {moduleToRemove: null , errorCode: null};
        props.setModuleIdToRemove(moduleDeleteError);
    }

    const getPopupMsg = () =>{
        switch(errorCode){
            case moduleDeleteErrorCode.MODULE_MAPPED_IN_ADAPTIVE_JOURNEY:
                return <div className="popup-content">
                        {S.getLocaleText("skillDetailedView.journey.deleteModuleAlertPersonalised")}
                    </div>;
            case moduleDeleteErrorCode.MODULE_MAPPED_IN_STANDARD_JOURNEY:
                return <div className="popup-content">
                        {S.getLocaleText("skillDetailedView.journey.deleteModuleMapedToJourneyAlertWithLink")}
                        <span className={"download-link {0}".format(isDownloading?"disabled":"")} 
                            onClick={isDownloading 
                                ? Utils.emptyFn 
                                : downloadModuleMapedToJourneyList}>
                            {S.getLocaleText("skillDetailedView.journey.downloadLink")}
                        </span>
                    </div>;
            default:
                return "";
        }
    }

    const getMessageTest =() =>{
        return <div className="journey-list-msg">
                <div className="popup-header">
                    {S.getLocaleText("common.confirmButton")}
                </div>
                {getPopupMsg()}
            </div>
    }
    
    return <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                                                                yesButtonText={"common.okay"}
                                                                displayNoButton={false}
                                                                onSubmit={closePopup}
                                                                messageText={getMessageTest()}
                                                                />
                </SkilltronUI.util.LocalizedOverlay>
}

const mapStateToProps = state => {
    return state.module;
}

const mapDispatchToProps = (dispatch, componentProps) => {
    return {
        setModuleIdToRemove: data => dispatch(setModuleIdToRemove(data))
    }
}

export default connect(mapStateToProps, mapDispatchToProps)(ModuleDeleteConfirmationModal, TRAINER_LIST_SCREEN_TYPE.MODULE);