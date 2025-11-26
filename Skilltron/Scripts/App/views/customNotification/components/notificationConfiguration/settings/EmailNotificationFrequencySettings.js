import React, { Component, PropTypes } from "react";
import DisprzRadioButton from "../../../../../components/disprz-components/RadioButton/DisprzRadioButton";
import DisprzCheckbox from "../../../../../components/disprz-components/Checkbox/DisprzCheckbox";
import DisprzDropdown from "../../../../../components/disprz-components/Dropdown/DisprzDropdown";
import EmailNotificationIntervalSettings from "./EmailNotificationIntervalSettings";
import {
    NotificationTrigger,
    RecurringFrequencyType,
    RecurringIntervalType,
} from "../../../enum/EmailSettingsType";
import {
    getRadioOptionsForRecurringIntervalSetting,
    getRecurringIntervalSetting,
    getOptionsForRecurringFrequencySetting,
    getOptionValuesForFrequencySetting,
    MIN_DURATION_DAYS,
    MAX_DURATION_DAYS,
} from "../../../helper/ConstantsHelper";
import { formCronExpression, getFrequencyValueErrorText } from "../../../helper/UtilsHelper";
import DisprzCounter from "../../../../../components/disprz-components/Counter/DisprzCounter";

class EmailNotificationFrequencySettings extends Component {
    constructor(props) {
        super(props);
        this.state = this.getDefaultState();
    }

    getDefaultState = () => {
        const { notificationData } = this.props;
        return {
            selectedIntervalSetting: getRecurringIntervalSetting(notificationData.settings)
        };
    };

    handleIntervalSetting = (e, option) => {
        const {
            notificationData,
            onNotificationChange,
            updateCounterValue,
        } = this.props;
        const settings = {...notificationData.settings};
        settings.days = "0";
        if (option.id === RecurringIntervalType.DUE_DATE) {
            settings.startedOn = NotificationTrigger.ON_DUE_DATE;
        } else {
            settings.startedOn = NotificationTrigger.ON_MODULE_ENROLMENT;
        }
        this.setState({
            selectedIntervalSetting: option.id,
        }, () => {
            updateCounterValue(false);
            onNotificationChange({...notificationData, settings});
        });
    };

    handleFrequencySetting = (option) => {
        const {
            notificationData,
            onNotificationChange,
        } = this.props;
        const frequencySetting = { ...notificationData.frequencySetting };
        const settings = { ...notificationData.settings};
        frequencySetting.frequencyType = option.value;
        frequencySetting.frequencyValue = [];
        if (option.value === RecurringFrequencyType.EVERY_DAY) {
            frequencySetting.frequencyType = RecurringFrequencyType.EVERY_WEEKDAY;
        }
        settings.timerConfig = formCronExpression(frequencySetting);
        onNotificationChange({...notificationData, frequencySetting, settings});
    };

    handleFrequencyValue = (option) => {
        const {
            notificationData,
            onNotificationChange,
        } = this.props;
        const frequencySetting = {...notificationData.frequencySetting};
        const settings = { ...notificationData.settings};
        const values = option?.map((item) => item.value) || [];
        frequencySetting.frequencyValue = [...values];
        settings.timerConfig = formCronExpression(frequencySetting);
        onNotificationChange({...notificationData, frequencySetting, settings});
    };

    handleWeekdayFrequency = (e) => {
        e.stopPropagation();
        const { notificationData, onNotificationChange } = this.props;
        const frequencySetting = {...notificationData.frequencySetting};
        const settings = { ...notificationData.settings};
        frequencySetting.frequencyType = RecurringFrequencyType.EVERY_DAY;
        frequencySetting.frequencyValue = [];
        if (e.target.checked) {
            frequencySetting.frequencyType = RecurringFrequencyType.EVERY_WEEKDAY;
        }
        settings.timerConfig = formCronExpression(frequencySetting);
        onNotificationChange({...notificationData, frequencySetting, settings});
    };

    handleIntervalDays = (value) => {
        const { notificationData, onNotificationChange } = this.props;
        const settings = { ...notificationData.settings };
        settings.intervalDays = value;
        onNotificationChange({...notificationData, settings});
    }

    renderErrorText = (notificationData) => {
        const errorText = getFrequencyValueErrorText(notificationData);
        return <div className="error-text">{errorText}</div>;
    };

    renderDropdown = (
        notificationData,
        frequencySetting,
        selectedFrequencyType,
        canShowWeekDays
    ) => {
        const dropdownConfigs = [
            {
                key: "periodDropdown",
                uniqueId: 1717061768573,
                ctrCls: "period-dropdown",
                isMulti: false,
                items: getOptionsForRecurringFrequencySetting(),
                menuCtrCls: "",
                value: selectedFrequencyType,
                onChange: this.handleFrequencySetting,
                errorMessage: "",
            },
        ];
        if (!canShowWeekDays) {
            const frequencyOptionValues = getOptionValuesForFrequencySetting()[selectedFrequencyType];
            const isValidDropDown = !getFrequencyValueErrorText(notificationData);
            const dropdownCtrCls = !isValidDropDown ? "not-filled" : "";
            dropdownConfigs.push({
                key: `1717061768574 - periodDropdown - ${selectedFrequencyType}`,
                name: selectedFrequencyType,
                uniqueId: 1717061768574,
                ctrCls: `period-value-dropdown ${dropdownCtrCls}`,
                isMulti: true,
                items: [...frequencyOptionValues.options],
                menuCtrCls: "period-value-menu",
                value: [...frequencySetting.frequencyValue],
                placeholder: frequencyOptionValues.placeholder,
                onChange: this.handleFrequencyValue,
                errorMessage: "",
            });
        }
        return dropdownConfigs.map((config) => {
            return (
                <DisprzDropdown
                    {...config}
                    menuPlacement={"bottom"}
                    position={"bottom"}
                />
            );
        });
    };

    renderIntervalSettings = () => {
        const { selectedIntervalSetting } = this.state;
        return (
            <div className="recurring-interval-setting-ctr">
                <DisprzRadioButton
                    uniqueId={1717061761451}
                    groups={getRadioOptionsForRecurringIntervalSetting()}
                    onChange={this.handleIntervalSetting}
                    selectedGroupId={selectedIntervalSetting}
                    ctrCls="recurring-interval-radio-header"
                    orientation="horizontal"
                    isDisabled={false}
                />
                <EmailNotificationIntervalSettings
                    {...this.props}
                    recurringInterval={selectedIntervalSetting}
                    hideDropdown={selectedIntervalSetting === RecurringIntervalType.MODULE_ENROLMENT}
                />
            </div>
        );
    };

    renderRepeatSettings = () => {
        const { notificationData } = this.props;
        const frequencySetting = {...notificationData.frequencySetting};
        const canShowWeekDays = frequencySetting.frequencyType === RecurringFrequencyType.EVERY_DAY || frequencySetting.frequencyType === RecurringFrequencyType.EVERY_WEEKDAY;
        const isWeekdayChecked = frequencySetting.frequencyType === RecurringFrequencyType.EVERY_WEEKDAY;
        const selectedFrequencyType = isWeekdayChecked? RecurringFrequencyType.EVERY_DAY : frequencySetting.frequencyType;

        return (
            <div className="repeat-settings-ctr flex-column">
                <div className="repeat-settings-header">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.repeatsHeaderLabel")}
                </div>
                <div className="repeat-settings">
                    {this.renderDropdown(notificationData, frequencySetting, selectedFrequencyType, canShowWeekDays)}
                    {canShowWeekDays && (
                        <DisprzCheckbox
                            uniqueId={1717061783161}
                            key={171700292323}
                            ctrCls="checkbox-label flex-center"
                            isChecked={isWeekdayChecked}
                            onChange={(e) => this.handleWeekdayFrequency(e)}
                            label={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.onlyWeekdaysLabel")}
                        />
                    )}
                </div>
                {this.renderErrorText(notificationData)}
            </div>
        );
    };

    renderEndsOnNote = () => (
        <div className="ends-on-note">
            {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.emailFrequencyNote")}
        </div>
    );

    renderStartOn = () => {
        const labelMap = {
            [NotificationTrigger.BEFORE_SESSION_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysBeforeSessionStart",
            [NotificationTrigger.BEFORE_BATCH_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysBeforeBatchStart",
            [NotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysAfterBatchCompletion",
        }
        const { notificationData, handleCounterOnChange } = this.props;
        const { days } = notificationData.settings;
        const isSessionStart = notificationData.settings.startedOn === NotificationTrigger.BEFORE_SESSION_START;
        return (
            <div className="settings-ctr flex-column">
                <div className="flex-center">
                    <DisprzCounter
                        key={`1717061740095`}
                        uniqueId={1717061740095}
                        min={MIN_DURATION_DAYS}
                        max={MAX_DURATION_DAYS}
                        value={days}
                        onIncrease={(value) => handleCounterOnChange(value)}
                        onDecrease={(value) => handleCounterOnChange(value)}
                        onInvalidInput={(e, value) => handleCounterOnChange(value)}
                        onChange={(e, value) => handleCounterOnChange(value)}
                        isDisabled={false}
                    />
                    <span className="interval-counter-label">
                        {S.getLocaleText(labelMap[notificationData.settings.startedOn])}
                    </span>
                </div>
            </div>
        )
    }

    renderRecurringSettings = () => {
        const { notificationData } = this.props;
        const { settings } = notificationData;

        return (
            <div className="settings-ctr flex-column">
                <div className="flex-center">
                    <span className="interval-counter-label">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.every")}
                    </span>
                    <DisprzCounter
                        key={`1717061740095`}
                        uniqueId={1717061740095}
                        min={MIN_DURATION_DAYS}
                        max={MAX_DURATION_DAYS}
                        value={settings.intervalDays}
                        onIncrease={(value) => this.handleIntervalDays(value)}
                        onDecrease={(value) => this.handleIntervalDays(value)}
                        onInvalidInput={(e, value) => this.handleIntervalDays(value)}
                        onChange={(e, value) => this.handleIntervalDays(value)}
                        isDisabled={false}
                    />
                    <span className="interval-counter-label">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.days")}
                    </span>
                </div>
            </div>
        )
    }

    renderEndsOn = () => {
        const labelMap = {
            [NotificationTrigger.BEFORE_SESSION_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.endsOnSessionStart",
            [NotificationTrigger.BEFORE_BATCH_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.endsOnBatchStart",
            [NotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.endsOnSurveyCompletion",
        }
        const { notificationData } = this.props;
        const isSessionStart = notificationData.settings.startedOn === NotificationTrigger.BEFORE_SESSION_START;
        return (
            <div className="settings-ctr flex-column">
                <DisprzCheckbox
                    uniqueId={1717061783161}
                    key={171700292323}
                    ctrCls="checkbox-label flex-center"
                    isChecked={true}
                    isDisabled={true}
                    label={S.getLocaleText(labelMap[notificationData.settings.startedOn])}
                />
            </div>
        )
    }

    render() {
        const isClassroom = this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        if(isClassroom){
            return <div>
                <div className="settings-config-ctr flex-column">
                    <div className="settings-config-header">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.whenStart")}
                    </div>
                    <div className="interval-settings-ctr flex-column">
                        {this.renderStartOn()}
                    </div>
                </div>
                <div className="settings-config-ctr flex-column">
                    <div className="settings-config-header">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.repeats")}
                    </div>
                    <div className="interval-settings-ctr flex-column">
                        {this.renderRecurringSettings()}
                    </div>
                </div>
                <div className="settings-config-ctr flex-column">
                    <div className="settings-config-header">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.endsOn")}
                    </div>
                    <div className="interval-settings-ctr flex-column">
                        {this.renderEndsOn()}
                    </div>
                </div>
            </div>;
        }
        return (
            <div className="recurring-settings-ctr">
                <div className="recurring-settings">
                    {this.renderIntervalSettings()}
                    {this.renderRepeatSettings()}
                </div>
                {this.renderEndsOnNote()}
            </div>
        );
    }
}

EmailNotificationFrequencySettings.propTypes = {
    notificationData: PropTypes.object.isRequired,
    onNotificationChange: PropTypes.func.isRequired,
    updateCounterValue: PropTypes.func.isRequired,
};

export default EmailNotificationFrequencySettings;
