import React, { Component } from "react";
import PropTypes from "prop-types";

class UserBadge extends Component {
    constructor(props) {
        super(props);
    }

    getInitials = () => {
        const { user } = this.props;
        if (!user) return null;
        const { firstName, lastName } = user;
        return `${firstName?.charAt(0) ?? ""}${lastName?.charAt(0) ?? ""}`.toUpperCase();
    };

    renderIcon = (icon, index) => {
        if (!icon || !icon.element) return null;

        const positionClass = icon.position || 'bottom-right';
        const typeClass = icon.type || 'success';
        if (!icon.tooltip) {
            return <div key={index} className={`status-badge ${positionClass} ${typeClass}`}>
                {icon.element}
            </div>;
        }
        return (
            <div className={`status-badge ${positionClass} ${typeClass}`} key={index}>
                <SkilltronUI.util.Tooltip
                    message={icon.tooltip}
                    position={icon.tooltipPosition || Skilltron.model.PositionTypes.TOP}
                    ctrCls={`tooltip-dark `}
                    withoutWrapper={false}
                >
                    {icon.element}
                </SkilltronUI.util.Tooltip>
            </div>
        );
    };

    render() {
        const { ctrCls, tooltip, onClick, icons, user, tooltipPosition, uniqueId } = this.props;
        const initials = this.getInitials();
        let message = tooltip;
        let rawHtml = null;
        if(initials) {
            message = null;
            const fullName = `${user.firstName} ${user.lastName}`;
            rawHtml = <div className="user-badge-tooltip">
                <div className="user-badge-tooltip-title">
                    {user.profilePic ? <img className="user-pic-circle" src={user.profilePic} alt="profile" />
                    : <div className="badge-circle badge-circle-small" >
                        {initials}
                    </div>}
                    <div className="user-name" title={fullName}>
                        {fullName}
                    </div>
                </div>
                <div className="user-badge-tooltip-description">
                    <div className="description-item">
                        <div className="user-label">{S.getLocaleText("common.email")} :</div>
                        <div className="user-value">{user.email}</div>
                    </div>
                    <div className="description-item">
                        <div className="user-label">{S.getLocaleText("common.userFullName")} :</div>
                        <div className="user-value">{user.userName}</div>
                    </div>
                </div>
            </div>;
        }

        return (
            <div className={`user-badge ${ctrCls}`} onClick={onClick} data-dz-unique-id={uniqueId}>
                <SkilltronUI.util.Tooltip
                    ctrCls="tooltip-dark profile-tooltip"
                    message={message}
                    position={tooltipPosition || Skilltron.model.PositionTypes.TOP}
                    hideTooltip={!(tooltip || rawHtml)}
                    rawHtml={rawHtml}
                >
                    {initials ? (
                        <div className="badge-circle" >
                            {initials}
                        </div>
                    ) : (
                        <div className="empty">
                            <AppIcon
                                iconCls={"empty-user-badge"}
                                isNewIcon={true}
                            />
                        </div>
                    )}
                </SkilltronUI.util.Tooltip>
                {icons.map(this.renderIcon)}
            </div>
        );
    }
}

UserBadge.propTypes = {
    uniqueId: PropTypes.string.isRequired,
    user: PropTypes.shape({
        firstName: PropTypes.string,
        lastName: PropTypes.string,
        email: PropTypes.string,
        userName: PropTypes.string,
        profilePic: PropTypes.string,
    }),
    ctrCls: PropTypes.string,
    onClick: PropTypes.func,
    tooltipPosition: PropTypes.string,
    tooltip: PropTypes.string,
    icons: PropTypes.arrayOf(PropTypes.shape({
        element: PropTypes.node,
        tooltipPosition: PropTypes.string,
        type: PropTypes.oneOf(['success', 'failure', 'warning', 'info', 'alert', 'neutral']),
        tooltip: PropTypes.string
    })),
};

UserBadge.defaultProps = {
    user: null,
    ctrCls: "",
    onClick: () => {},
    tooltip: "",
    icons: [],
};

export default UserBadge;
