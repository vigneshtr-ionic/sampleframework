import React, { Component, PropTypes } from "react";
import ToggleSwitch from "../../../../components/ToggleSwitch";
import { getNotificationTitle, REMINDER_CARD_OPTIONS } from "../../helper/ConstantsHelper";

class NotificationReminderCard extends Component {
    constructor(props) {
        super(props);
        this.state = {
            showOptions: false,
            disableToggle: false
        };
    }

    componentWillReceiveProps(){
        const { disableToggle } = this.state;
        if(disableToggle){
            this.enableOrDisableToggle(false);
        }
    }

    toggleOptions = () => {
        this.setState((prevState) => ({
            showOptions: !prevState.showOptions,
        }));
    };

    closeOptions = () => {
        this.setState({
            showOptions: false,
        });
    };

    handleOptionClick = (e, viewType) => {
        e.stopPropagation();
        this.closeOptions()
        this.props.handleNotificationModal(viewType);
    };

    enableOrDisableToggle = (value) => {
        this.setState({
            disableToggle: value
        })
    }

    updateNotification = (isEnabled) => {
        const { notification, updateCustomNotification } = this.props;
        const payload = {...notification, isEnabled: isEnabled};
        this.enableOrDisableToggle(true);
        updateCustomNotification(payload, false);
    };

    renderNotificationOptions = () => {
        return (
            <ul className="notification-rule-option">
                {REMINDER_CARD_OPTIONS.map((option) => (
                    <li
                        key={option.id}
                        className="rule-option-card"
                        onClick={(e) => this.handleOptionClick(e, option.value)}
                    >
                        {option.label}
                    </li>
                ))}
            </ul>
        );
    };

    renderEllipsisWithOptions = () => {
        const { showOptions } = this.state;

        return (
            <div className="reminder-more-options" onBlur={this.closeOptions} tabIndex={0}>
                <span className="card-ellipsis-icon" onClick={this.toggleOptions}>
                    <AppIcon
                        iconCls="icon-ellipsis-more"
                        isNewIcon={true}
                        tabIndex={0}
                    />
                </span>
                {showOptions && this.renderNotificationOptions()}
            </div>
        );
    };

    renderToggleSwitch = () => {
        const { notification = {} } = this.props;
        const { disableToggle } = this.state;
        return (
            <ToggleSwitch
                onChange={this.updateNotification}
                isChecked={notification.isEnabled}
                isDisabled={disableToggle}
            />
        );
    };

    renderCardName = () => {
        const { notification, moduleData } = this.props;
        const title = getNotificationTitle(notification, moduleData.moduleType);
        return (
            <span className="reminder-item-name">
                {title}
            </span>
        );
    };

    renderNotificationCard = () => {
        const { notification } = this.props;
        return (
            <div className={`notification-reminder-card ${notification.isEnabled ? "" : "disabled"}`}>
                {this.renderCardName()}
                <div className="reminder-card-options">
                    {this.renderToggleSwitch()}
                    {this.renderEllipsisWithOptions()}
                </div>
            </div>
        );
    };

    render() {
        return (
            <div className="notification-reminder-card-ctr">
                {this.renderNotificationCard()}
            </div>
        );
    }
}

NotificationReminderCard.propTypes = {
    notification: PropTypes.object,
    handleNotificationModal: PropTypes.func,
    updateCustomNotification: PropTypes.func
};

NotificationReminderCard.defaultProps = {
    notification: {},
    handleNotificationModal: () => {},
    updateCustomNotification: () => {}
};

export default NotificationReminderCard;
