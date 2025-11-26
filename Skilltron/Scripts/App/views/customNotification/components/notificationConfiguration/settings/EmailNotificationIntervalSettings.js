import React from "react";
import PropTypes from "prop-types";
import DisprzRadioButton from "../../../../../components/disprz-components/RadioButton/DisprzRadioButton";
import DisprzCounter from "../../../../../components/disprz-components/Counter/DisprzCounter";
import DisprzDropdown from "../../../../../components/disprz-components/Dropdown/DisprzDropdown";
import {
    MIN_DURATION_DAYS,
    MAX_DURATION_DAYS,
    getDropdownOptionsForIntervalSetting,
    getRadioOptionsForIntervalSetting,
    getCounterRadioOptionForIntervalSetting,
} from "../../../helper/ConstantsHelper";
import { getIntervalDaysErrorText, getStartedOnEventErrorText } from "../../../helper/UtilsHelper";
import { NotificationTrigger } from "../../../enum/EmailSettingsType";

const EmailNotificationIntervalSettings = (props) => {
    const {
        notificationData,
        handleDropdownChange,
        hideDropdown,
        handleOptionChange,
        isCounterSelected,
        recurringInterval,
        handleCounterOnChange,
        moduleType,
    } = props;

    const { startedOn, interval, days } = notificationData.settings || {};

    const counterConfig = getCounterRadioOptionForIntervalSetting(
        isCounterSelected,
        hideDropdown
    );
    const radioButtonConfig = getRadioOptionsForIntervalSetting(
        interval,
        startedOn,
        recurringInterval
    );

    const renderRadioButton = (config) => (
        <DisprzRadioButton
            uniqueId={config.uniqueId}
            groups={config.groups}
            onChange={handleOptionChange}
            selectedGroupId={config.selectedGroupId}
            ctrCls={config.ctrCls}
            orientation={"horizontal"}
        />
    );

    const renderCounter = () => {
        const value = isCounterSelected ? days : "1";
        const counterKey = isCounterSelected ? "counterKey" : "";
        const counterCtrCls = getIntervalDaysErrorText(notificationData)  ? "days-error" : ""
        return (
            <div className={`interval-counter-ctr flex-center ${counterCtrCls} ${isCounterSelected ? "":"counter-disabled"}`}>
                {renderRadioButton(counterConfig)}
                <DisprzCounter
                    key={`1717061740095 ${counterKey}`}
                    uniqueId={1717061740095}
                    min={MIN_DURATION_DAYS}
                    max={MAX_DURATION_DAYS}
                    value={value}
                    isDisabled={!isCounterSelected}
                    onIncrease={(value) => handleCounterOnChange(value)}
                    onDecrease={(value) => handleCounterOnChange(value)}
                    onInvalidInput={(e, value) => handleCounterOnChange(value)}
                    onChange={(e, value) => handleCounterOnChange(value)}
                />
                {hideDropdown && (
                    <span className="interval-counter-days-label">
                        {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.daysAfterLabel")}
                    </span>
                )}
            </div>
        );
    };

    const renderDropdown = () => {
        const items = getDropdownOptionsForIntervalSetting(interval);
        const value = isCounterSelected ? startedOn : null;
        const dropdownCtrCls = !!getStartedOnEventErrorText(notificationData) ? "not-filled" :"";
        return (
            <DisprzDropdown
                key={`1717061746817 - key-${value}`}
                uniqueId={1717061746817}
                ctrCls={`email-interval-dropdown ${dropdownCtrCls}`}
                placeholder={S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.selectEventLabel")}
                items={items}
                value={value}
                onChange={(option) => handleDropdownChange(option)}
                canShowTickIcon={true}
                isDisabled={!isCounterSelected}
                menuPlacement={"bottom"}
            />
        );
    };

    const renderErrorText = () => {
        let errorText = getIntervalDaysErrorText(notificationData)
        const startedOnErrorText = getStartedOnEventErrorText(notificationData);
        errorText = errorText ? `${errorText} ${S.getLocaleText("common.and")} ${startedOnErrorText}` : startedOnErrorText
        return (
            <div className="error-text">
                {errorText}
            </div>
        )
    }

    const renderStartOn = () => {
        const labelMap = {
                    [NotificationTrigger.BEFORE_SESSION_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysBeforeSessionStart",
                    [NotificationTrigger.BEFORE_BATCH_START]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysBeforeBatchStart",
                    [NotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER]: "customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.daysAfterBatchCompletion",
                }
        return (
            <div className="start-on-ctr flex-column">
                <div className="flex-center">
                    <DisprzCounter
                        key={`1717061740095`}
                        uniqueId={1717061740095}
                        min={0}
                        max={MAX_DURATION_DAYS}
                        value={days}
                        onIncrease={(value) => handleCounterOnChange(value)}
                        onDecrease={(value) => handleCounterOnChange(value)}
                        onInvalidInput={(e, value) => handleCounterOnChange(value)}
                        onChange={(e, value) => handleCounterOnChange(value)}
                        isDisabled={false}
                    />
                    <span className="interval-counter-label">
                        {S.getLocaleText(labelMap[startedOn])}
                    </span>
                </div>
            </div>
        )
    }

    if(moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM){
        return (
            <div key="frequency-configurations" className="settings-config-ctr flex-column">
                <div className="settings-config-header">
                    {S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.whenStart")}
                </div>
                <div className="interval-settings-ctr flex-column">
                    <div className="settings-ctr">
                        {renderStartOn()}
                    </div>
                </div>
            </div>
        )
    }

    return (
        <div className="interval-settings-ctr flex-column">
            <div className="settings-ctr">
                {renderRadioButton(radioButtonConfig)}
                {renderCounter()}
                {!hideDropdown && renderDropdown()}
            </div>
            {renderErrorText()}
        </div>
    );
};

EmailNotificationIntervalSettings.propTypes = {
    hideDropdown: PropTypes.bool,
    handleDropdownChange: PropTypes.func,
    notificationData: PropTypes.object,
    handleOptionChange: PropTypes.func,
    isCounterSelected: PropTypes.bool,
    recurringInterval: PropTypes.string,
    handleCounterOnChange: PropTypes.func,
    moduleType: PropTypes.number,
};

EmailNotificationIntervalSettings.defaultProps = {
    hideDropdown: false,
    handleDropdownChange: () => {},
    notificationData: {},
    handleOptionChange: () => {},
    isCounterSelected: false,
    recurringInterval: "",
    handleCounterOnChange: () => {},
    moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
};

export default EmailNotificationIntervalSettings;
