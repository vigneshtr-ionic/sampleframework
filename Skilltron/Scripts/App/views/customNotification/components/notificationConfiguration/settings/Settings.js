import React, { Component, PropTypes} from "react";
import DisprzRadioButton from "../../../../../components/disprz-components/RadioButton/DisprzRadioButton";
import DisprzDropdown from "../../../../../components/disprz-components/Dropdown/DisprzDropdown";
import PanelWrapper from "../configurationPanel/PanelWrapper";
import EmailNotificationFrequencySettings from "./EmailNotificationFrequencySettings";
import EmailNotificationIntervalSettings from "./EmailNotificationIntervalSettings";
import { ClassroomNotificationTrigger, NotificationInterval } from "../../../enum/EmailSettingsType";
import { getStartedOnEventErrorText, parseAndSetFrequencyAndValue } from "../../../helper/UtilsHelper";
import {
    getDefaultBody,
    getDefaultSettings,
    getDefaultSubject,
    getEmailFrequencyOptions,
    getILTEventOptions,
    getIntervalCounterValue
} from "../../../helper/ConstantsHelper";

class Settings extends Component {
    constructor(props) {
        super(props);
        this.state = this.getDefaultState();
    }

    getDefaultState = () => {
        const { notificationData } = this.props;
        return {
            isCounterSelected: getIntervalCounterValue(notificationData.settings)
        };
    };

    setCounterValue = (value) => {
        this.setState({
            isCounterSelected: value
        });
    }

    handleFrequencySelector = (e, option) => {
        e.stopPropagation();
        const { notificationData, onNotificationChange, moduleData} = this.props;
        const settings = getDefaultSettings(option.id, moduleData.moduleType, notificationData?.settings?.startedOn);
        const frequencySetting = parseAndSetFrequencyAndValue(settings);
        this.setCounterValue(getIntervalCounterValue(settings));
        onNotificationChange({ ...notificationData, settings, frequencySetting });
    };

    handleCounterOnChange = (value) => {
        const { notificationData, onNotificationChange} = this.props;
        const settings = { ...notificationData.settings };
        settings.days = value.toString() === "0" ? "0" : value.toString().replace(/^0+/, '');// remove leading zeros
        const dataToUpdate = { ...notificationData, settings };
        onNotificationChange(dataToUpdate);
    }

    handleDropdownChange = (option) => {
        const { notificationData, onNotificationChange} = this.props;
        const settings = { ...notificationData.settings };
        settings.startedOn = option.value;
        onNotificationChange({ ...notificationData, settings });
    };

    handleOptionChange = (e, option) => {
        e.stopPropagation();
        const { notificationData, onNotificationChange} = this.props;
        const settings = { ...notificationData.settings };
        settings.days = option.days;
        settings.startedOn = option.startedOn;
        this.setCounterValue(option.isCounter);
        onNotificationChange({ ...notificationData, settings });
    };

    handleEventSelectorChange = (option) => {
        const { notificationData, onNotificationChange, moduleData } = this.props;
        const interval = this.DefaultFrequency.get(option.value);
        const settings = { ...notificationData.settings, startedOn: option.value, interval };
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        if(isClassroom) {
            const subject = getDefaultSubject(moduleData.moduleType, option.value);
            const body = getDefaultBody(moduleData.moduleType, option.value);
            onNotificationChange({ ...notificationData, settings, subject, body });
        } else {
            onNotificationChange({ ...notificationData, settings });
        }
    }

    renderFrequencySetting = () => {
        const { notificationData, onNotificationChange, moduleData } = this.props;
        const { isCounterSelected = false } = this.state;
        const { interval } = notificationData.settings || {};
        switch (interval) {
            case NotificationInterval.ONCE:
                return (
                    <EmailNotificationIntervalSettings
                        key="interval-settings"
                        isCounterSelected={isCounterSelected}
                        notificationData={notificationData}
                        onNotificationChange={onNotificationChange}
                        handleDropdownChange={this.handleDropdownChange}
                        handleOptionChange={this.handleOptionChange}
                        handleCounterOnChange={this.handleCounterOnChange}
                        moduleType={moduleData.moduleType}
                    />
                );
            case NotificationInterval.RECURRING:
                return (
                    <EmailNotificationFrequencySettings
                        key="frequency-settings"
                        isCounterSelected={isCounterSelected}
                        notificationData={notificationData}
                        onNotificationChange={onNotificationChange}
                        updateCounterValue={this.setCounterValue}
                        handleDropdownChange={this.handleDropdownChange}
                        handleCounterOnChange={this.handleCounterOnChange}
                        handleOptionChange={this.handleOptionChange}
                        moduleType={moduleData.moduleType}
                    />
                );
        }
    };

    isFrequencyRequired = () => {
        const { notificationData, moduleData } = this.props;
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        const interval = notificationData?.settings?.interval;

        if(isClassroom && (interval === NotificationInterval.INSTANT || interval === null)){
            return false;
        }
        return true;
    }

    renderFrequencyConfigurations = () => {
        const { moduleData } = this.props;
        const isClassroom = moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        if(!this.isFrequencyRequired()){
            return null;
        } else if(isClassroom){
            return this.renderFrequencySetting();
        }
        return (
            <div key="frequency-configurations" className="settings-config-ctr flex-column">
                <div className="settings-config-header">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.emailFrequencyEventStartLabel")}
                </div>
                {this.renderFrequencySetting()}
            </div>
        );
    };

    renderFrequencySelector = () => {
        const { notificationData } = this.props;
        if(!this.isFrequencyRequired()){
            return null;
        }
        return (
            <div key="frequency-selector" className="email-frequency-selector flex-column">
                <div className="email-frequency-selector-header">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.triggerFrequencyHeaderLabel")}
                </div>
                <DisprzRadioButton
                    uniqueId={1716814698874}
                    groups={getEmailFrequencyOptions()}
                    onChange={this.handleFrequencySelector}
                    selectedGroupId={notificationData.settings?.interval ?? ""}
                    ctrCls={"email-frequency-selector-radio-button"}
                    orientation={"horizontal"}
                    isDisabled={false}
                />
            </div>
        );
    };

    renderEventSelector = () => {
        const { notificationData, availableNotificationTypes } = this.props;
        const errorText = getStartedOnEventErrorText(notificationData);
        const options = [...getILTEventOptions()]
            .filter(({value}) => availableNotificationTypes.has(value));
        return (
            <div key="event-selector" className="email-frequency-selector flex-column event-selector-ctr">
                <div className="email-frequency-selector-header">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.selectEventToTriggerEmail")}
                </div>
                <DisprzDropdown
                    key= {1717061746817}
                    uniqueId={1717061746817}
                    ctrCls={'event-selector-dropdown'}
                    placeholder={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.selectEventLabel")}
                    items={options}
                    value={notificationData.settings?.startedOn}
                    onChange={this.handleEventSelectorChange}
                    canShowTickIcon={true}
                    isDisabled={false}
                    menuPlacement={"bottom"}
                />
                {errorText && <div className="error-text">
                    {errorText}
                </div>}
            </div>
        )
    };

    renderHeaderText = () => {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.emailSettingsHeaderLabel");
    };

    renderContent = () => {
        const { moduleData } = this.props;
        return (
            <div className="frequency-settings-ctr flex-column">
                {moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM
                ? [
                    this.renderEventSelector(),
                    this.renderFrequencySelector(),
                    this.renderFrequencyConfigurations()
                ] : [
                    this.renderFrequencySelector(),
                    this.renderFrequencyConfigurations()
                ]}
            </div>
        );
    };

    render() {
        return (
            <PanelWrapper
                renderHeader={this.renderHeaderText}
                renderContent={this.renderContent}
            />
        );
    }

    DefaultFrequency = new Map([
        [ClassroomNotificationTrigger.ON_ATTENDANCE_PRESENT, NotificationInterval.INSTANT],
        [ClassroomNotificationTrigger.ON_ATTENDANCE_ABSENT, NotificationInterval.INSTANT],
        [ClassroomNotificationTrigger.BEFORE_BATCH_START, NotificationInterval.ONCE],
        [ClassroomNotificationTrigger.BEFORE_SESSION_START, NotificationInterval.ONCE],
        [ClassroomNotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER, NotificationInterval.ONCE],
    ]);
}

Settings.propTypes = {
    notificationData: PropTypes.object.isRequired,
    onNotificationChange: PropTypes.func.isRequired
};

export default Settings;
