import React, { PropTypes } from "react";

const SendEmailModal = ({ toggleSendEmailZipView, sendCertificateZipEmail }) => {

    const renderExternalCertificateInfo = () => {
        return (
            <div className="external-certificate-info">
                <AppIcon iconCls="wavy-info-icon" isNewIcon={true} />
                <div className="info-msg">
                    {S.getLocaleText("admin.certificatesView.externalCertificatetAttachmentMsg")}
                </div>
            </div>
        )
    }

    const renderSendEmailViewModalBody = () => {
        return (
            <div className="modal-body">
                <img className="sendemail-zip-img" src="Images/illustrations/sendEmailCertificateZipView.svg" alt="" />
                <div className="sendemail-zip-msg">
                    {S.getLocaleText("admin.certificatesView.certificateSendEmailZipMsg")}
                </div>
                {renderExternalCertificateInfo()}
            </div>
        )
    }

    const renderSendEmailView = () => {
        return (
            <div className="sendemail-zip-overlay-ctr">
                <AppButton buttonCls="zip-view-close-btn"
                    buttonIconCls="icon-popup-close"
                    isNewIcon={true}
                    iconCls="wavy-info-icon"
                    clickHandler={toggleSendEmailZipView}
                />
                <div className="sendemail-zip-modal">
                    {renderSendEmailViewModalBody()}
                    <div className="modal-footer">
                        <AppButton buttonCls="app-confirm-button"
                            buttonLabel="common.confirmButton"
                            clickHandler={sendCertificateZipEmail} />
                    </div>
                </div>
            </div>
        )
    }

    return (
        <SkilltronUI.util.LocalizedOverlay ctrCls='full-app-overlay sendemail-certificate-zip-modal'>
            {renderSendEmailView()}
        </SkilltronUI.util.LocalizedOverlay>
    );
}

SendEmailModal.propTypes = {
    toggleSendEmailZipView: PropTypes.func,
    sendCertificateZipEmail: PropTypes.func
}

SendEmailModal.defaultProps = {
    toggleSendEmailZipView: Utils.emptyFn,
    sendCertificateZipEmail: Utils.emptyFn
}

export default SendEmailModal;
