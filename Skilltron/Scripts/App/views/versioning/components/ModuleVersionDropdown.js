import React, { Component, PropTypes } from "react";
import VersionTrainerOptionType from "../../../model/enum/VersionTrainerOptionType";
import SelectDropDown from "../../../components/inputcontrols/SelectDropDown";
import { getVersionOptionsList, navigateToVersion, getCreateVersionRestrictionTooltip } from "../helper/VersioningHelper";
import VersionModalViewType from "../../../model/enum/VersionModalViewType";
import { versionAutomationId } from "../enum/VersionAutomationId";

const ModuleVersionDropdown = ({
    moduleData,
    isTrainerMenu,
    ctrCls,
    toggleVersionModal,
    updateVersionToDelete,
    metaData = {},
    user
}) => {

    let dropdownRef = null;

    const hasSingleVersion = moduleData.getVersionListCount() === 1;
    const isDraftModule = moduleData.isDraft() && moduleData.isReopened === false;
    const isDropdownDisabled = isTrainerMenu && hasSingleVersion && isDraftModule;

    const closeDropdownMenu = () => {
        if (dropdownRef) {
            dropdownRef.closeMenuOnClickOptionItem();
        }
    }

    const handleVersionChange = (e, selectedVersion) => {
        if (selectedVersion.moduleId !== moduleData.moduleId) {
            navigateToVersion(selectedVersion.moduleId, metaData, isTrainerMenu)
        }
    }

    const handleVersionDelete = (e, selectedVersion) => {
        e.stopPropagation()
        if (selectedVersion.isDeleteEnabled) {
            closeDropdownMenu();
            updateVersionToDelete(selectedVersion);
            toggleVersionModal(VersionModalViewType.VERSION_DELETION);
        }
    }

    const handleCreateVersion = (e, createOption) => {
        e.stopPropagation();
        if (!createOption.isDisabled) {
            closeDropdownMenu();
            toggleVersionModal(VersionModalViewType.VERSION_CREATION)
        }
    }

    const optionRenderer = (option = {}) => {
        const isCreateOption = option.value === VersionTrainerOptionType.CREATE_NEW_VERSION;
        const canShowCreateOption = isTrainerMenu && isCreateOption;
        const isDeleteEnabled = isTrainerMenu && option?.isDeleteEnabled;

        return (
            canShowCreateOption ? renderCreateOption(option) : renderVersionOption(option, isDeleteEnabled)
        )
    }

    const renderCreateOption = (option = {}) => {
        const tooltipMessage = getCreateVersionRestrictionTooltip(option, user, moduleData);
        return (
            <SkilltronUI.util.Tooltip
                message={tooltipMessage}
                position={Skilltron.model.PositionTypes.LEFT}
                ctrCls={`create-version-tooltip`}
                hideTooltip={false}
                >
                <div className={`create-item-ctr `} onClick={(e) => handleCreateVersion(e, option)}>
                    <div className={`select-label-ctr`}>
                        {option.label}
                    </div>
                </div>
            </SkilltronUI.util.Tooltip>
        )
    }

    const renderVersionOption = (option = {}, isDeleteEnabled = false) => {
        return (
            <div className={`select-item`}>
                <div className={`select-label-ctr`}>
                    {option.label}
                </div>
                <div className="select-option-icons">
                    {renderTickIcon()}
                    {isDeleteEnabled && renderDeleteIcon(option)}
                </div>
            </div>
        )
    }

    const renderAppIcon = (iconCls) => {
        return (
            <AppIcon iconCls={iconCls} isNewIcon={true} />
        )
    }

    const renderDeleteIcon = (option) => {
        return (
            <div className="version-icon version-delete-icon" onClick={(e) => handleVersionDelete(e, option)}>
                {renderAppIcon("delete-icon")}
            </div>
        )
    }

    const renderTickIcon = () => {
        return (
            <div className="version-icon version-tick-icon">
                {renderAppIcon("tick-mark-icon")}
            </div>
        )
    }

    const renderDropDown = () => {
        const optionsList = getVersionOptionsList(moduleData, isTrainerMenu, true, user);
        const isDisabled = isDropdownDisabled;
        const selectedValue = moduleData.versionDetail?.versionNumber || 1;
        const dropdownDisabledInfo = S.getLocaleText("versioning.trainerView.versionSetting.versionSettingTooltip");
        return (
            <SkilltronUI.util.Tooltip
                position={Skilltron.model.PositionTypes.BOTTOM}
                ctrCls={"version-dropdown-disabled-tooltip"}
                message={dropdownDisabledInfo}
                hideTooltip={!isDropdownDisabled}
            >
                <div id={versionAutomationId.MODULEVERSIONDROPDOWN} className={`dropdown-ctr`}>
                    <SelectDropDown
                        ref={(element) => dropdownRef = element}
                        options={optionsList}
                        onSelect={handleVersionChange}
                        optionRenderer={optionRenderer}
                        value={selectedValue}
                        isDisabled={isDisabled}
                    />
                </div>
            </SkilltronUI.util.Tooltip>
        )
    }

    const renderSelectVersionLabel = () => {
        return (
            <div className="select-version-label">
                {S.getLocaleText("versioning.common.selectVersionLabel")}
            </div>
        )
    }

    return (
        <div className={`versioning-ctr select-version-dropdown-ctr ${ctrCls}`}>
            {renderSelectVersionLabel()}
            {renderDropDown()}
        </div>
    );
}


ModuleVersionDropdown.propTypes = {
    ctrCls: PropTypes.string,
    isTrainerMenu: PropTypes.bool,
    toggleVersionModal: PropTypes.func,
    updateVersionToDelete: PropTypes.func,
    metaData: PropTypes.object,
    user: PropTypes.object
}

ModuleVersionDropdown.defaultProps = {
    ctrCls: "",
    isTrainerMenu: false,
    toggleVersionModal: Utils.emptyFn,
    updateVersionToDelete: Utils.emptyFn,
    metaData: {},
    user: {}
}

export default ModuleVersionDropdown;