import React, { PropTypes } from "react";
import { ConfigurationPanelViewType } from "../../../enum/ConfigurationMenuType";
import Recipients from "../recipients/Recipients";
import EmailMessage from "../emailMessage/EmailMessage";
import Settings from "../settings/Settings";

const ConfigurationPanel = (props) => {

    const renderConfigurationPanel = () => {
        switch (props.selectedConfigId) {
            case ConfigurationPanelViewType.RECIPIENTS:
                return <Recipients {...props} />;
            case ConfigurationPanelViewType.EMAIL_MESSAGE:
                return <EmailMessage {...props} />;
            case ConfigurationPanelViewType.SETTINGS:
                return <Settings {...props} />;
        }
        return null;
    };

    return renderConfigurationPanel();
};

ConfigurationPanel.propTypes = {
    selectedConfigId: PropTypes.number,
};

ConfigurationPanel.defaultProps = {
    selectedConfigId: 0,
};

export default ConfigurationPanel;
