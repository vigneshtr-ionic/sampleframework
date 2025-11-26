import React, { PropTypes } from "react";
import NotificationModalViewType from "../enum/NotificationModalViewType";
import NotificationConfigurationModal from "../components/notifcationModal/NotificationConfigurationModal";
import NotificationWarningModal from "../components/notifcationModal/NotificationWarningModal";

const NotificationModalView = (props) => {
    const { viewType = "" } = props;

    const renderModal = () => {
        switch (viewType) {
            case NotificationModalViewType.ADD_NOTIFICATION:
            case NotificationModalViewType.EDIT_NOTIFICATION:
                return (
                    <NotificationConfigurationModal
                        {...props}
                        modalViewType={viewType}
                    />
                );
            case NotificationModalViewType.DELETE_NOTIFICATION:
            case NotificationModalViewType.LOCK_MODULE_WARNING:
                return (
                    <NotificationWarningModal
                        {...props}
                        modalViewType={viewType}
                    />
                );
        }
    };

    if (!!viewType == false) {
        return null;
    }

    return (
        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay custom-notification-ctr custom-notification-overlay-ctr">
            {renderModal()}
        </SkilltronUI.util.LocalizedOverlay>
    );
};

NotificationModalView.propTypes = {
    viewType: PropTypes.string,
};

NotificationModalView.defaultProps = {
    viewType: "",
};

export default NotificationModalView;
