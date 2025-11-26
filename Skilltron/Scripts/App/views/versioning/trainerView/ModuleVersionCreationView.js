import React, { PropTypes } from "react";
import { getCreateModalDetailBasedOnSetting } from "../helper/VersioningHelper";
import { versionAutomationId } from "../enum/VersionAutomationId";

const ModuleVersionCreationView = ({
    onModalClose,
    handleCreateVersion,
    moduleData
}) => {

    const closeCreationView = () =>{
        onModalClose(null);
    }

    const renderCloseButton = () => {
        return (
            <AppButton
                buttonCls="create-newversion-close-btn"
                buttonIconCls="icon-popup-close"
                isNewIcon={true}
                clickHandler={closeCreationView}
            />
        )
    }

    const renderCreateButton = () => {
        return (
            <AppButton buttonCls="app-footer-button create-button"
                buttonLabel={S.getLocaleText("common.createButton")}
                clickHandler={handleCreateVersion}
            />
        )
    }

    const renderCancelButton = () => {
        return (
            <AppButton buttonCls="app-footer-button cancel-button"
                buttonLabel={S.getLocaleText("common.cancelButton")}
                clickHandler={closeCreationView}
            />
        )
    }

    const renderActionButtons = () => {
        return (
            <div className="create-version-footer">
                {renderCancelButton()}
                {renderCreateButton()}
            </div>
        )
    }

    const renderHeader = () => {
        const newVersionNumber = moduleData.getNewVersionNumber();
        const headerTxt = S.getLocaleText("versioning.trainerView.creation.createNewVersionLabel")
                                .format(newVersionNumber);
        return (
            <div className="create-version-header">
                <span className="header-txt">
                    {headerTxt}
                </span>
            </div>
        )
    }

    const renderSettingDetail = (settingDetail=[]) => {
        return settingDetail?.map((item, index) => {
            return (
                <div className="setting-info-item" key={index}>
                    <div className="setting-info-img">
                        <img src={item.settingImg} alt="Version Setting Image" className="info-img"/>
                    </div>
                    <div className="setting-info-text">
                        {item.settingText}
                    </div>
                </div>
            )
        })
    }

    const renderVersionNotUpdatedInfo = () => {
        const sanitizedText = S.getLocaleText("versioning.trainerView.creation.versionNotUpdatedNote")
        return (
            <div className="version-not-updated-note" dangerouslySetInnerHTML={{ "__html": sanitizedText }}>
            </div>
        )
    }

    const renderVersionCreationContent = () => {
        const { versionList = [], versionAssignmentType = 1} = moduleData;
        const { settingImg ="", settingChoosen="", settingDetail=[] } = getCreateModalDetailBasedOnSetting(versionAssignmentType, versionList);
        const sanitizedText = settingChoosen.sanitizeForXSS()
        return (
            <div className="selected-setting-ctr">
                <div className="setting-img-ctr">
                    <img className="setting-img" src={settingImg} alt="Version Setting Image" />
                </div>
                <div className="setting-choosen" dangerouslySetInnerHTML={{ "__html": sanitizedText }}></div>
                <div className="selected-setting-info">
                    {renderSettingDetail(settingDetail)}
                </div>
                {renderVersionNotUpdatedInfo()}
            </div>
        )
    }

    return (
        <div id ={versionAutomationId.CREATEVERSIONMODAL} className="create-version-overlay-ctr" >
            {renderCloseButton()}
            <div className="create-version-ctr">
                {renderHeader()}
                {renderVersionCreationContent()}
                {renderActionButtons()}
            </div>
        </div>
    )
}

ModuleVersionCreationView.propTypes = {
    onModalClose: PropTypes.func,
    handleCreateVersion: PropTypes.func,
    moduleData: PropTypes.object
}

ModuleVersionCreationView.defaultProps = {
    onModalClose: Utils.emptyFn,
    handleCreateVersion: Utils.emptyFn,
    moduleData: PropTypes.object
}

export default ModuleVersionCreationView;