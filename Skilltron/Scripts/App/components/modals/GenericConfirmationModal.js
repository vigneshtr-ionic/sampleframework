import React, { PropTypes } from "react";

const GenericConfirmationModal = ({
  actionType,
  headerText,
  description,
  primaryBtnText,
  secondaryBtnText,
  modalCtrCls,
  primaryAction,
  secondaryAction,
  children,
}) => {
  const modalDetailsByActions = () => {
    let modalDetails = {};
    switch (actionType) {
      case ActionTypeEnum.WARNING:
        modalDetails = {
          title: S.getLocaleText("common.warning"),
          appIcon: "wavy-info-icon",
          colorcls: "warning-cls",
        };
        break;
    }
    if (headerText) {
      modalDetails.title = headerText;
    }
    return modalDetails;
  };

  const modalDetails = modalDetailsByActions();

  const renderHeader = () => {
    return (
      <div className="header-ctr">
        <AppIcon iconCls={modalDetails.appIcon} isNewIcon={true} ctrCls={modalDetails.colorcls} />
        <span className="header-txt">{modalDetails.title}</span>
      </div>
    );
  };

  const renderBody = () => {
    return (
      <div className="modal-body-ctr">
        <div className="modal-body-desc">{description}</div>
        <div>{children}</div>
      </div>
    );
  };

  const renderPrimaryBtn = () => {
    if (!primaryBtnText) {
      return null;
    }
    return (
      <AppButton
        buttonCls={`app-footer-button proceed-btn ${modalDetails.colorcls}`}
        buttonLabel={primaryBtnText}
        clickHandler={primaryAction}
      />
    );
  };

  const renderSecondaryBtn = () => {
    if (!secondaryBtnText) {
      return null;
    }
    return (
      <AppButton
        buttonCls={`app-footer-button cancel-btn ${modalDetails.colorcls}`}
        buttonLabel={secondaryBtnText}
        clickHandler={secondaryAction}
      />
    );
  };

  const renderFooter = () => {
    return (
      <div className="modal-footer-ctr">
        {renderSecondaryBtn()}
        {renderPrimaryBtn()}
      </div>
    );
  };

  const renderModal = () => {
    return (
      <div className={`generic-action-modal-ctr ${modalCtrCls}`}>
        {renderHeader()}
        {renderBody()}
        {renderFooter()}
      </div>
    );
  };

  return (
    <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay generic-modal-ctr">
      {renderModal()}
    </SkilltronUI.util.LocalizedOverlay>
  );
};

export default GenericConfirmationModal;

export const ActionTypeEnum = Object.freeze({
  WARNING: 1,
  ERROR: 2,
  INFO: 3,
  SUCCESS: 4,
  NOTE: 5,
});

GenericConfirmationModal.propTypes = {
  actionType: PropTypes.string.isRequired,
  headerText: PropTypes.string,
  description: PropTypes.string,
  primaryBtnText: PropTypes.string,
  secondaryBtnText: PropTypes.string,
  modalCtrCls: PropTypes.string,
  primaryAction: PropTypes.func,
  secondaryAction: PropTypes.func,
  children: PropTypes.node,
};

GenericConfirmationModal.defaultProps = {
  actionType: ActionTypeEnum.WARNING,
  description: "",
  secondaryBtnText: "",
  modalCtrCls: "",
  primaryAction: Utils.emptyFn,
  secondaryAction: Utils.emptyFn,
};
