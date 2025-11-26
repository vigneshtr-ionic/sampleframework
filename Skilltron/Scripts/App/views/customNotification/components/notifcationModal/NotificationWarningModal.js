import React, { PropTypes } from "react";
import NotificationModalViewType from "../../enum/NotificationModalViewType";

const NotificationWarningModal = ({ onModalClose, deleteCustomNotification, modalViewType }) => {

    const isDeletionView = modalViewType === NotificationModalViewType.DELETE_NOTIFICATION;

    const handleOkay = () =>{
        onModalClose();
        if( isDeletionView ){
            deleteCustomNotification()
        }
    }

    const renderHeader = () => {
        return (
            <div className="warning-notification-header-ctr">
                <AppIcon iconCls="wavy-info-icon" isNewIcon={true} />
                <span className="header-txt">
                    {S.getLocaleText(
                        "common.warning"
                    )}
                </span>
            </div>
        );
    };

    const renderProceedButton = () => {
        const label = isDeletionView ? "common.yesProceedLabel" : "common.okay"
        const ctrlCls = isDeletionView ? "" : "btn-size"
        return (
            <AppButton
                buttonCls={`app-footer-button proceed-btn ${ctrlCls}`}
                buttonLabel={S.getLocaleText(label)}
                clickHandler={handleOkay}
            />
        );
    };

    const renderCancelButton = () => {
        if(!isDeletionView) {
            return null;
        }
        return (
            <AppButton
                buttonCls="app-footer-button cancel-btn"
                buttonLabel={S.getLocaleText("common.cancelButton")}
                clickHandler={() => onModalClose(null)}
            />
        );
    };

    const renderActionButtons = () => {
        return (
            <div className="warning-notification-footer">
                {renderCancelButton()}
                {renderProceedButton()}
            </div>
        );
    };

    const renderConfirmationText = () => {
        const warningText = isDeletionView ? "customizedNotification.deleteNotificationModalText" : "customizedNotification.lockModuleWarning";
        const boldTextToRender = isDeletionView ? null : <b>{S.getLocaleText("customizedNotification.lockModuleWarningBoltText")}</b>
        return (
            <div className="warning-notification-alert-text">
                <span>
                    {S.getLocaleText(warningText)}
                    {boldTextToRender}
                </span>
            </div>
        );
    };

    return (
        <div className="warning-notification-overlay-ctr">
            {renderHeader()}
            {renderConfirmationText()}
            {renderActionButtons()}
        </div>
    );
};

NotificationWarningModal.propTypes = {
    onModalClose: PropTypes.func,
    deleteCustomNotification: PropTypes.func,
    modalViewType: PropTypes.string
};

NotificationWarningModal.defaultProps = {
    onModalClose: () => {},
    deleteCustomNotification: () => {},
    modalViewType: ""
};

export default NotificationWarningModal;
