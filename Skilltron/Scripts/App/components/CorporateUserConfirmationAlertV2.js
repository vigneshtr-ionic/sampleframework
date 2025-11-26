import React from 'react';

class CorporateUserConfirmationAlertV2 extends React.Component {
    render() {
        const {
            displayYesButton,
            onSubmit,
            yesButtonText,
            displayNoButton,
            onCancel,
            noButtonText,
            displayIllustrationUrl,
            toIncludeCloseButton,
            ctrCls,
            onExcelExport,
            canDownloadReport,
            downloadReportText,
            messageText,
            headerText,
            hideHeaderText,
            onClose,
            swapButtons,
            children
        } = this.props;

        const yesButton = displayYesButton ? (
            <AppButton
                key="yes-button"
                buttonCls="new-btn submit-btn"
                clickHandler={onSubmit}
                buttonLabel={yesButtonText}
            />
        ) : '';

        const noButton = displayNoButton ? (
            <AppButton
                key="no-button"
                buttonCls="new-btn cancel-btn secondary-button"
                clickHandler={onCancel}
                buttonLabel={noButtonText}
            />
        ) : '';

        const illustration = displayIllustrationUrl ? (
            <div className="illustration-container">
                <SkilltronUI.util.SlickImage
                    ctrCls="highlight-image"
                    imageUrl={displayIllustrationUrl}
                />
            </div>
        ) : '';

        const closeButton = toIncludeCloseButton ? (
            <AppButton
                buttonIconCls="corp-close-icon"
                buttonCls="close-button"
                clickHandler={onClose || onCancel}
                isNewIcon={true}
            />
        ) : '';

        const headerLabel = S.getLocaleText(headerText, true) || headerText;
        const actionButtons = [yesButton, noButton];

        return (
            <div className={`corp-user-confirm-box alert-popup ${ctrCls}`}>
                <div className="box-content">
                    {closeButton}
                    {illustration}
                    <div className="message">
                        <div className="user-list-msg">
                            {!hideHeaderText && (
                                <div className="popup-header">
                                    {headerLabel}
                                </div>
                            )}
                            <div className="popup-content">
                                {messageText}
                                {children}
                            </div>
                            {canDownloadReport && (
                                <div className="download-link" onClick={onExcelExport}>
                                    {downloadReportText}
                                </div>
                            )}
                        </div>
                    </div>
                    <div className="buttons-container">
                        {swapButtons ? actionButtons.reverse() : actionButtons}
                    </div>
                </div>
            </div>
        );
    }
}

CorporateUserConfirmationAlertV2.propTypes = {
    iconCls: React.PropTypes.string,
    ctrCls: React.PropTypes.string,
    onCancel: React.PropTypes.func,
    onSubmit: React.PropTypes.func,
    onExcelExport: React.PropTypes.func,
    messageText: React.PropTypes.string,
    downloadLinkText: React.PropTypes.string,
    displayIcon: React.PropTypes.bool,
    displayYesButton: React.PropTypes.bool,
    displayNoButton: React.PropTypes.bool,
    canDownloadReport: React.PropTypes.bool,
    yesButtonText: React.PropTypes.string,
    noButtonText: React.PropTypes.string,
    displayIllustrationUrl: React.PropTypes.string,
    toIncludeCloseButton: React.PropTypes.bool,
    hideHeaderText: React.PropTypes.bool,
    swapButtons: React.PropTypes.bool,
    onClose: React.PropTypes.func
};

CorporateUserConfirmationAlertV2.defaultProps = {
    messageText: 'Are you Sure?',
    iconCls: 'icon-questions',
    displayIcon: true,
    displayNoButton: true,
    displayYesButton: true,
    yesButtonText: 'common.yesButton',
    noButtonText: 'common.noButton',
    headerText: "common.confirmButton",
    ctrCls: '',
    displayIllustrationUrl: '',
    toIncludeCloseButton: false,
    canDownloadReport: false,
    downloadReportText: '',
    onExcelExport: Utils.emptyFn,
    hideHeaderText: false,
    swapButtons: false
};

export default CorporateUserConfirmationAlertV2;