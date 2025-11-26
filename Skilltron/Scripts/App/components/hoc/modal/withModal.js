const withModal = (WrapperComponent, classes) => {

    return (props) => {

        const {
            modalTitle,
            onCloseButtonClick,
            hideDefaultButtons = false, 
            okButtonLabel = S.getLocaleText("common.okay"),
            onOkButtonClick,
            closeButtonLabel = S.getLocaleText("common.cancelButton"),
            renderAdditionalButtons,
            hideOkButton, 
            hideCancelButton,
            onModalClose = onCloseButtonClick,
            okButtonCls = "",
            closeButtonCls = "",
            header = () => {},
            disableOkButton = false
        } = props;

        const renderHeader = () => {
            if(header()){
                return header();
            }
            return <div className="progress-popup-header">
                <p>{modalTitle}</p>
                <AppButton 
                    buttonCls={"progress-popup-close"}
                    buttonIconCls={"corp-close-icon"}
                    isNewIcon={true}
                    clickHandler={onModalClose}
                />
            </div>
        }

        const renderOkButton = () => {
            return <AppButton 
                buttonCls={okButtonCls}
                buttonLabel={okButtonLabel}
                clickHandler={onOkButtonClick}
                disabled={disableOkButton}
            />
        }

        const renderCancelButton = () => {
            return <AppButton 
                buttonCls={closeButtonCls}
                buttonLabel={closeButtonLabel}
                clickHandler={onCloseButtonClick}
            />
        }

        const renderFooter = () => {
            return <div className="progress-popup-footer">
                {renderAdditionalButtons && renderAdditionalButtons()} 
                {!hideDefaultButtons && !hideCancelButton && renderCancelButton()}
                {!hideDefaultButtons && !hideOkButton && renderOkButton()}
            </div>
        }

        return <div className={classes}>
            {renderHeader()}
            <WrapperComponent {...props} />
            {renderFooter()}
        </div>
    
    }
}

export default withModal;
