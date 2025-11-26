import React, { Component } from "react";
import PropTypes from "prop-types";
import DisprzSnackbar from "../../../components/disprz-components/SnackBar/DisprzSnackbar";
import NotificationModalView from "./NotificationModalView";
import NotificationModalViewType from "../enum/NotificationModalViewType";
import {
    fetchNotificationsData,
    createCustomNotificationData,
    updateCustomNotificationData,
    deleteCustomNotificationData
} from "../helper/ApiActions";
import InfoIconTooltip from "../../../components/InfoIconTooltip";
import BetaTag from "../../../components/BetaTag";
import NotificationReminderCard from "../components/notificationSettings/NotificationReminderCard";
import CustomNotification from "../model/CustomNotification";
import { ClassroomNotificationTrigger } from "../enum/EmailSettingsType";

class CustomNotificationView extends Component {
    constructor(props) {
        super(props);
        this.snackbarRef = null;
        this.state = this.getInitialState();
    }

    getInitialState = () => {
        return {
            isLoading: true,
            toastMessage: "",
            modalViewType: 0,
            notifications: [],
            notificationsMirror: [],
            selectedNotificationId: null
        };
    };

    componentDidMount() {
        const { moduleData = {}, user = {} } = this.props;
        this.hideSnackbar();
        fetchNotificationsData(moduleData, this.setStateValue, this.showSnackbar, user);
    }

    componentDidUpdate(prevProps, prevState) {
        const { canShowLockModuleWarning, updateCanShowWarning } = this.props;

        if(canShowLockModuleWarning) {
            const { modalViewType = null, notifications } = this.state;
            const notification = notifications.length > 0 ? notifications[0] : {};
            if (notification.isEnabled !== prevState.notification.isEnabled) {
                updateCanShowWarning(false);
            } else if (!modalViewType && notification.isEnabled) {
                this.handleNotificationModal(NotificationModalViewType.LOCK_MODULE_WARNING);
            }
        }
    }

    handleCreateCustomNotification = (data) => {
        data = {
            ...data,
            body: data.body.trim(),
            subject: data.subject.trim()
        };
        createCustomNotificationData(data, this.setStateValue, this.showSnackbar);
    };

    handleUpdateCustomNotification = (data, isEdit = false) => {
        this.hideSnackbar();
        data = {
            ...data,
            body: data.body.trim(),
            subject: data.subject.trim()
        };
        updateCustomNotificationData(data, isEdit, this.setStateValue, this.showSnackbar);
    };

    handleDeleteCustomNotification = (notification) => {
        const { moduleData, user } = this.props;
        this.hideSnackbar();
        deleteCustomNotificationData(notification, this.setStateValue, this.showSnackbar, user, moduleData.moduleType);
    };

    showSnackbar = (toastMessage) => {
        if (toastMessage) {
            this.setState({
                toastMessage: toastMessage
            }, () => {
                if (this.snackbarRef) {
                    this.snackbarRef.show();
                }
            });
        }
    };

    hideSnackbar = async () => {
        if (this.snackbarRef) {
            await this.snackbarRef.hide();
        }
    };

    handleNotificationModal = (viewType = null, id = null) => {
        const { canShowLockModuleWarning, updateCanShowWarning, moduleData, user } = this.props;

        const isAddView = viewType === NotificationModalViewType.ADD_NOTIFICATION;
        const newNotification = new CustomNotification({}, moduleData.moduleId, moduleData.parentModuleId, user, moduleData.moduleType);
        this.setState({
            modalViewType: viewType,
            selectedNotificationId: id,
            ...(isAddView && {
                notifications: [...this.state.notifications, newNotification],
                selectedNotificationId: newNotification.id
            })
        }, () => {
            this.hideSnackbar();
            if (canShowLockModuleWarning) {
                updateCanShowWarning(false);
            }
        });
    };

    onNotificationChange = (notification) => {
        this.setState(prevState => ({
            notifications: prevState.notifications.map(n => n.id === notification.id ? { ...notification } : n)
        }));
    };

    resetNotificationData = () => {
        this.setState((prevState) => ({
            notifications: prevState.notificationsMirror.map(n => ({...n}))
        }));
    };

    updateLoader = (value) => {
        this.setState({
            isLoading: value
        });
    };

    setStateValue = (obj) => {
        this.setState(obj);
    };

    getAvailableNotificationTypes = () => {
        const { moduleData } = this.props;
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        const types = isClassroom ? Object.values(ClassroomNotificationTrigger) : [];
        const usedTypes = new Set(this.state.notifications.map(n => n?.settings?.startedOn));
        return new Set(types.filter(type => !usedTypes.has(type)));
    };

    renderNotificationModalView = () => {
        const { modalViewType = "", notifications, selectedNotificationId } = this.state;
        const { managerTypes = [], moduleData } = this.props;

        if (modalViewType) {
            const availableNotificationTypes = this.getAvailableNotificationTypes();
            const isAddView = modalViewType === NotificationModalViewType.ADD_NOTIFICATION;
            const notificationData = isAddView
                ? notifications[notifications.length - 1]
                : notifications.find(n => n.id === selectedNotificationId);
            if (notificationData?.settings?.startedOn) {
                availableNotificationTypes.add(notificationData.settings.startedOn);
            }
            return (
                <NotificationModalView
                    moduleData={moduleData}
                    viewType={modalViewType}
                    managerTypes={managerTypes}
                    notificationData={notificationData}
                    availableNotificationTypes={availableNotificationTypes}
                    onModalClose={this.handleNotificationModal}
                    resetNotificationData={this.resetNotificationData}
                    onNotificationChange={this.onNotificationChange}
                    createCustomNotification={this.handleCreateCustomNotification}
                    updateCustomNotification={this.handleUpdateCustomNotification}
                    deleteCustomNotification={() => this.handleDeleteCustomNotification(notificationData)}
                />
            );
        }
        return null;
    };

    renderSnackbar() {
        const { toastMessage = false } = this.state;
        return (
            <DisprzSnackbar
                snackbarRef={(element) => this.snackbarRef = element}
                uniqueId={1670233497792}
                message={toastMessage}
                canShowDismiss={true}
                ctrCls={"custom-notification-snackbar"}
            />
        );
    }

    renderSettingHeader() {
        const { moduleData = {} } = this.props;
        const { notifications } = this.state;
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        const availableNotificationTypes = this.getAvailableNotificationTypes();
        return (
            <div className="settings-heading notification-settings-header-ctr">
                <span className="notification-settings-name">
                    {S.getLocaleText("customizedNotification.moduleSettings.notificationSettingName")}
                </span>
                <InfoIconTooltip
                    tooltipCls={"notification-header-tooltip"}
                    position={Skilltron.model.PositionTypes.RIGHT}
                    tooltipMessage={S.getLocaleText("customizedNotification.moduleSettings.lockModuleTooltip")}
                />
                <BetaTag/>
                {isClassroom && notifications.length > 0 && availableNotificationTypes.size > 0
                && <AppButton
                    buttonCls="add-btn filled-button add-notification-btn"
                    buttonLabel={"+ {0}".format(S.getLocaleText("common.add"))}
                    clickHandler={() => this.handleNotificationModal(NotificationModalViewType.ADD_NOTIFICATION)}
                />}
            </div>
        );
    }

    renderNotificationCard() {
        const { notifications } = this.state;
        return (
            notifications.map(notification => (
                <NotificationReminderCard
                    key={notification.id}
                    notification={notification}
                    moduleData={this.props.moduleData}
                    handleNotificationModal={(viewType) => this.handleNotificationModal(viewType, notification.id)}
                    updateCustomNotification={this.handleUpdateCustomNotification}
                />
            ))
        );
    }

    renderAddNotification() {
        return (
            <div key="add-notification" className="add-notification-ctr">
                <span className="add-notification-desc">
                    {S.getLocaleText("customizedNotification.moduleSettings.addNotificationText")}
                </span>
                <AppButton
                    buttonCls="add-btn filled-button"
                    buttonLabel={"+ {0}".format(S.getLocaleText("common.add"))}
                    clickHandler={() => this.handleNotificationModal(NotificationModalViewType.ADD_NOTIFICATION)}
                />
            </div>
        );
    }

    renderNotificationSettings() {
        const { notifications } = this.state;
        return (
            <div className="settings-group custom-notification-setting">
                <div className="notification-settings">
                    {this.renderSettingHeader()}
                    {notifications.length === 0
                        ? this.renderAddNotification()
                        : this.renderNotificationCard()}
                </div>
            </div>
        );
    }

    renderLoader() {
        return <div className="loading-spinner" />;
    }

    renderContent() {
        const { isLoading = false } = this.state;

        if (isLoading) {
            return this.renderLoader();
        } else {
            return this.renderNotificationSettings();
        }
    }

    render() {
        const { ctrCls = "" } = this.props;
        return (
            <div className={`custom-notification-ctr ${ctrCls}`}>
                {this.renderContent()}
                {this.renderSnackbar()}
                {this.renderNotificationModalView()}
            </div>
        );
    }
}

CustomNotificationView.propTypes = {
    ctrCls: PropTypes.string,
    user: PropTypes.object.isRequired,
    moduleData: PropTypes.object.isRequired,
    managerTypes: PropTypes.array.isRequired
};

CustomNotificationView.defaultProps = {
    ctrCls: "",
    user: {},
    moduleData: {},
    managerTypes: []
};

export default CustomNotificationView;
