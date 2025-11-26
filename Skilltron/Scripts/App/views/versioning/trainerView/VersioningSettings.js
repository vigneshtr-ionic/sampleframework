import React, { PropTypes } from "react";
import BetaTag from "../../../components/BetaTag";
import ToggleSwitch from "../../../components/ToggleSwitch";
import { getOptionsForVersionSetting, isVersionSettingDisabled } from "../helper/VersioningHelper";
import Banner from "../../../components/Banner";
import { versionAutomationId } from "../enum/VersionAutomationId";

const VersioningSettings = ({
    moduleData,
    onModuleChange,
    isBeta
}) => {

    const isSettingDisabled = isVersionSettingDisabled(moduleData);

    const enableOrDisableVersioning = (isVersionEnabled) => {
        if (isVersionEnabled !== moduleData.isVersionEnabled) {
            moduleData.enableOrDisableVersionSetting(isVersionEnabled);
            onModuleChange(moduleData);
        }
    }

    const updateVersionAssignmentSetting = (selectedOption) => {
        if (selectedOption.value !== moduleData.versionAssignmentType) {
            moduleData.updateVersionAssignmentSetting(selectedOption.value);
            onModuleChange(moduleData);
        }
    }

    const renderAppIcon = (iconCls, ctrCls) => {
        return (
            <AppIcon iconCls={iconCls} ctrCls={ctrCls} isNewIcon={true} />
        )
    }

    const renderToggleSwitch = () => {
        const isDisabled = isVersionSettingDisabled(moduleData)
        return (
            <ToggleSwitch
                ctrCls={"toggle-version-setting"}
                onChange={enableOrDisableVersioning}
                isChecked={moduleData.isVersionEnabled}
                isDisabled={isDisabled}
            />
        )
    }

    const renderSettingDesc = () => {
        return (
            <div className="version-settings-header-desc">
                {S.getLocaleText("versioning.trainerView.versionSetting.versionSettingDescription")}
            </div>
        )
    }


    const renderSettingInfo = () => {
        const bannerMsg = S.getLocaleText("versioning.trainerView.versionSetting.versionSettingInfo");
        return moduleData.isVersionEnabled && (
            <Banner
                bannerMsg={bannerMsg}
                ctrCls={"versioning-ctr version-setting-info"}
            />
        )
    }

    const renderSettingOptions = () => {
        const disabledCls = isSettingDisabled ? "disable-enrollment-setting" : "";
        const value = moduleData.versionAssignmentType // Default it should be ASSIGN_CURRENT_ONLY - 1

        return moduleData.isVersionEnabled && (
            <div className={`settings-rows ${disabledCls}`}>
                <SkilltronUI.util.RadioGroup
                    options={getOptionsForVersionSetting()}
                    onChange={updateVersionAssignmentSetting}
                    value={value}
                />
            </div>
        )
    }

    const renderSettingName = () => {
        return (
            <div className="version-settings-name-ctr">
                <div className="version-settings-name">
                    {S.getLocaleText("versioning.trainerView.versionSetting.versionSettingLabel")}
                </div>
                {isBeta && <BetaTag tagCls={"version-beta-tag"} />}
            </div>
        )
    }

    const renderSettingHeader = () => {
        return (
            <div className="version-setting-header-ctr">
                <div className="version-setting-header">
                    {renderSettingName()}
                    {renderSettingDesc()}
                </div>
                {renderToggleSwitch()}
            </div>
        )
    }

    return (
        <div id={versionAutomationId.VERSIONSETTING} className="versioning-ctr settings-group version-setting-container">
            {renderSettingHeader()}
            {renderSettingOptions()}
            {renderSettingInfo()}
        </div>
    );
}

VersioningSettings.propTypes = {
    moduleData: PropTypes.object,
    onModuleChange: PropTypes.func,
    isBeta: PropTypes.bool
}

VersioningSettings.defaultProps = {
    moduleData: {},
    onModuleChange: Utils.emptyFn,
    isBeta: false
}

export default VersioningSettings;