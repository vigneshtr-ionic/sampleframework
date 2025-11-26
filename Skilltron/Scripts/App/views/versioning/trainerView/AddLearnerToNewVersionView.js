import React, { PropTypes } from "react";
import { navigateToVersion, getVersionDetailToAddLearners } from "../helper/VersioningHelper";
import { versionAutomationId } from "../enum/VersionAutomationId";

const AddLearnerToNewVersionView = ({
    metaData, 
    onModalClose, 
    moduleData
}) => {
    
    const versionDetail = getVersionDetailToAddLearners(moduleData);

    const navigateToLatestVersion = (moduleId) => {
        onModalClose(null);
        navigateToVersion(moduleId, metaData, true);
    }

    const renderCloseButton = () => {
        return (
            <AppButton
                buttonCls="goto-latest-version-close-btn"
                buttonIconCls="icon-popup-close"
                isNewIcon={true}
                clickHandler={() => onModalClose(null)}
            />
        )
    }

    const renderGoToLatestVersionText = () => {
        const goToLatestVersionText = S.getLocaleText("versioning.trainerView.addLearnersToLatestVersion")
                                            .format(versionDetail.versionNumber)
        const sanitizedText = goToLatestVersionText.sanitizeForXSS();
        return (
            <div className="goto-newversion-text" dangerouslySetInnerHTML={{ __html: sanitizedText }}>
            </div>
        )
    }

    const renderActionButton = () => {
        return (
            <div className="modal-footer">
                <AppButton
                    buttonCls="app-goto-button"
                    buttonLabel={S.getLocaleText("versioning.trainerView.gotoLatestVersionLabel")}
                    clickHandler={() => navigateToLatestVersion(versionDetail.moduleId)}
                />
            </div>
        )
    }

    return (
        <div id={versionAutomationId.GOTOLATESTVERSION} className="goto-latest-version-overlay-ctr" >
            {renderCloseButton()}
            <div className="goto-latest-version-ctr">
                {renderGoToLatestVersionText()}
                {renderActionButton()}
            </div>
        </div>
    )
}

AddLearnerToNewVersionView.propTypes = {
    onModalClose: PropTypes.func,
    metaData : PropTypes.object,
    moduleData: PropTypes.object
};

AddLearnerToNewVersionView.defaultProps = {
    onModalClose: Utils.emptyFn,
    metaData : {},
    moduleData: {}
}

export default AddLearnerToNewVersionView;