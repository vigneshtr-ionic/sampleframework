import React, { PropTypes } from "react";

const PanelWrapper = ({ renderHeader, renderContent }) => (
    <div className="configuration-panel-wrapper">
        <div className="config-header">{renderHeader()}</div>
        <div className="config-content">{renderContent()}</div>
    </div>
);

PanelWrapper.propTypes = {
    renderHeader: PropTypes.func.isRequired,
    renderContent: PropTypes.func.isRequired,
};

PanelWrapper.defaultProps = {
    renderHeader: Utils.emptyFn,
    renderContent: Utils.emptyFn,
};

export default PanelWrapper;
