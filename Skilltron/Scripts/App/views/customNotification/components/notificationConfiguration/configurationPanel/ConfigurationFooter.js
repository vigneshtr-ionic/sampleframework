import React, { PropTypes } from "react";

const ConfigurationFooter = ({
    onNextStep,
    onModalClose,
    resetNotificationData,
    isSubmitBtnDisabled,
    isLastStep
}) => {
    const handleCancel = () => {
        resetNotificationData();
        onModalClose(null)
    }

    const renderNextButton = () => {
        const disabledCtrCls = isSubmitBtnDisabled ? "cta-disabled" : "proceed-next-button"
        const buttonLabel = isLastStep ? "common.saveButton" : "common.nextButton";
        return (
            <AppButton
                buttonCls={`app-footer-button ${disabledCtrCls} `}
                buttonLabel={S.getLocaleText(buttonLabel)}
                clickHandler={()=>onNextStep()}
                disabled={isSubmitBtnDisabled}
            />
        );
    };

    const renderCancelButton = () => {
        return (
            <AppButton
                buttonCls="app-footer-button cancel-button"
                buttonLabel={S.getLocaleText("common.cancelButton")}
                clickHandler={handleCancel}
            />
        );
    };

    const renderActionButtons = () => {
        return (
            <div className="notification-footer-button">
                {renderCancelButton()}
                {renderNextButton()}
            </div>
        );
    };

    const renderInfoIcon = () => {
        return <AppIcon iconCls="wavy-info-icon" isNewIcon={true} />;
    };

    const renderNotificationInfo = () => {
        return (
            <div className="notification-footer-info">
                <div className="info-icon">{renderInfoIcon()}</div>
                <div className="info-text">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.notificationFooterInfo")}
                </div>
            </div>
        );
    };

    return (
        <div className="notification-footer">
            {renderNotificationInfo()}
            {renderActionButtons()}
        </div>
    );
};

ConfigurationFooter.propTypes = {
    selectedConfigId: PropTypes.number.isRequired,
    resetNotificationData: PropTypes.func,
    onModalClose: PropTypes.func,
    handleConfig: PropTypes.func,
    isSubmitBtnDisabled: PropTypes.bool
};

ConfigurationFooter.defaultProps = {
    selectedConfigId: 0,
    onModalClose: ()=>{},
    handleConfig: ()=>{},
    resetNotificationData: ()=>{},
    isSubmitBtnDisabled :  false
};

export default ConfigurationFooter;
