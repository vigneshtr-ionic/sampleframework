import React, { PropTypes } from "react";

const InfoIconTooltip = ({ tooltipCls, tooltipMessage, position,rawHtml }) => {

    return (
        <SkilltronUI.util.Tooltip
            message={tooltipMessage}
            position={position}
            ctrCls={`infoicon-tooltip ${tooltipCls}`}
            rawHtml={rawHtml}
        >
            <AppIcon
                iconCls={"icon-info-circle"}
                ctrCls={"infoicon-tooltip-icon"}
                isNewIcon={true}
            />
        </SkilltronUI.util.Tooltip>
    )
}

InfoIconTooltip.propTypes = {
    tooltipCls: PropTypes.string,
    tooltipMessage: PropTypes.string,
    position: PropTypes.string
}
InfoIconTooltip.defaultProps = {
    tooltipCls: "",
    tooltipMessage: "",
    position: Skilltron.model.PositionTypes.BOTTOM
};

export default InfoIconTooltip;
