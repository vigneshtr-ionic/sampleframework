import VersioningSettingType from "../../../model/enum/VersioningSettingType";
import VersionTrainerOptionType from "../../../model/enum/VersionTrainerOptionType";
import Toast from "../../../components/Toast";


/**
 * Triggers a toast notification for successful version creation/deletion.
 *
 * @param {string} toastMessage - The message to be displayed in the toast (default is an empty string).
 * @param {Toast.Type} toastType - The type of toast (default is Toast.Type.SUCCESS).
 */
export const showToast = (toastMessage = "", toastType = Toast.Type.SUCCESS) => {
    Skilltron.app.AppHelper.showToast({
        toastText: toastMessage,
        toastType: toastType,
        position: Toast.Position.BOTTOM_LEFT,
        autoDismiss: true,
        autoDismissTime: 3000,
        showTitle: true,
        ctrCls: "versioning-ctr module-versioning-toast"
    });
}


/**
 * Navigates the user to a different module version based on user context.
 * @param {number} toModuleId - The ID of the module to navigate to (default is 0).
 * @param {object} metaData - Additional metadata for the module navigation (default is an empty object).
 * @param {boolean} isTrainer - Indicates whether the user is a trainer (default is false).
 */
export const navigateToVersion = (toModuleId = 0, metaData = {}, isTrainer = false) => {
    if(toModuleId){
        Skilltron.app.AppHelper.removeModuleTabView();
        let route = "/module/{0}".format(toModuleId);
        if (isTrainer) {
            const encodeMeta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
            route = "/selfpaced/create/{0}/{1}/1/{2}".format(metaData.skillId, toModuleId, encodeMeta)
        }
        Skilltron.app.AppHelper.replaceUrl(route);
    }
}


/**
 * Returns options for versioning settings.
 * ASSIGN_ENROLLED_AND_UPCOMING - Will be enabled once backend changes are done
 * @returns {Array} - An array of objects representing versioning settings options.
 */
export const getOptionsForVersionSetting = () => {
    // return [
    //     {
    //         value: VersioningSettingType.ASSIGN_ONLY_ENROLLED,
    //         label: S.getLocaleText("versioning.trainerView.versionSetting.assignOnlyEnrolledVersion")
    //     },
    //     {
    //         value: VersioningSettingType.ASSIGN_ENROLLED_AND_UPCOMING,
    //         label: S.getLocaleText("versioning.trainerView.versionSetting.assignEnrolledAndUpcomingVersion")
    //     }
    // ];

    return [
        {
            value: VersioningSettingType.ASSIGN_ONLY_ENROLLED,
            label: S.getLocaleText("versioning.trainerView.versionSetting.assignOnlyEnrolledVersion")
        }
    ];
}


/**
 * Returns a boolean indicating whether to disable the versioning setting.
 * Disabled if the module has more than one version.
 *
 * @param {object} moduleData - The module data object.
 * @returns {boolean} - True if versioning setting should be disabled, otherwise false.
 */
export const isVersionSettingDisabled = (moduleData = {}) => {
    const hasMultipleVersion = moduleData.getVersionListCount() > 1;
    return moduleData.isVersionedModule() && hasMultipleVersion
}


/**
 * Returns details for the new version creation modal based on the selected version setting.
 *
 * @param {number} enrollmentSetting - The selected versioning setting (default is 1).
 * @param {Array} versionList - The list of module versions (default is an empty array).
 * @returns {Object} - An object containing modal details based on the selected setting.
 */
export const getCreateModalDetailBasedOnSetting = (enrollmentSetting = 1, versionList = []) => {
    let content = {}
    switch (enrollmentSetting) {
        case VersioningSettingType.ASSIGN_ONLY_ENROLLED:
            content.settingImg = "Images/versioning/createVersionWithoutLearner.svg";
            content.settingChoosen = S.getLocaleText("versioning.trainerView.creation.assignLearnerToCurrent");
            content.settingDetail = _getSettingDetail(enrollmentSetting, versionList);
            break;
        case VersioningSettingType.ASSIGN_ENROLLED_AND_UPCOMING:
            content.settingImg = "Images/versioning/createVersionWithLearner.svg";
            content.settingChoosen = S.getLocaleText("versioning.trainerView.creation.assignLearnerToUpcoming");
            content.settingDetail = _getSettingDetail(enrollmentSetting, versionList);
            break;
    }
    return content;
}


/**
 * Returns a version list of type SelectDropdown object structure.
 *
 * @param {object} moduleData - The module data object.
 * @param {boolean} isTrainerMenu - Indicates whether it is a trainer menu (default is false).
 * @param {boolean} showTruncatedVersionLabel - Indicates whether the version label should be truncated or not (default is true).
 * @returns {Array} - An array of SelectDropdown objects representing version options.
 */
export const getVersionOptionsList = (moduleData = {}, isTrainerMenu = false, showTruncatedVersionLabel = true, user={}) => {
    const sortedList = moduleData.getSortedVersionList();
    let versionDropdownOptions = _getVersionList(sortedList, showTruncatedVersionLabel) || [];

    //Trainer Menu should Include Create Version and Delete
    if (isTrainerMenu) {
        return _getTrainerDropdownList(moduleData, versionDropdownOptions, sortedList, user)
    }
    return versionDropdownOptions;
}


/**
 * Gets the tooltip for create version restriction based on the provided createOption object.
 * Allowed count can be configurable
 * Upgrade more tooltip will be shown only for LMSLite User tp upgrade their license.
 * @param {object} createOption - Create Version Option Object containing information about publication status and disabled state.
 * @returns {string} - Tooltip text to be displayed.
 */
export const getCreateVersionRestrictionTooltip = (createOption={}, user={}, moduleData ={}) => {
    const allowedCount = user.getPlatformModuleConfiguration().getAllowedVersionCount();
    const canShowUpgradeTooltip = (user.isLmsLiteClient() && !user.isUserHasOtherLicense()) || user.isUserHasNoLicense(); 
    
    if(createOption.isNotPublished && createOption.isDisabled){
        return S.getLocaleText("versioning.trainerView.publishToCreateVersionTooltip")
    }else{
        if(canShowUpgradeTooltip){
            return S.getLocaleText("versioning.trainerView.upgradeToCreateMoreTooltip").format(allowedCount);
        }else{
            return S.getLocaleText("versioning.trainerView.maxVersionAllowedTooltip").format(allowedCount);
        }
    }
}


/**
 * Returns bool to add learners in expected version
 * @param {object} moduleData 
 */
export const isLearnerAdditionAllowed = (moduleData ={}) => {
    if(moduleData?.isVersionedModule() && moduleData?.getVersionListCount() > 1){      
        const {versionModuleState = 0, isVersionReopened = false} = moduleData.getLatestVersion()
        const isLatestVersionInDraft = versionModuleState === Skilltron.model.skill.SkillModule.States.DRAFT && isVersionReopened === false; 
        const canAddLearnerInSecondLatest = isLatestVersionInDraft ? moduleData.isSecondLatestVersionModule() : false;

        return (canAddLearnerInSecondLatest || moduleData.isLatestVersionModule())
    }
    return true;
}


/**
 * Returns version detail to allow learner addition and navigate
 * @param {object} moduleData
 */
export const getVersionDetailToAddLearners = (moduleData = {}) => {
    if(moduleData?.getVersionListCount()>1){
        const latestVersionDetail = moduleData.getLatestVersion();
        const isLatestVersionInDraft = latestVersionDetail.versionModuleState === Skilltron.model.skill.SkillModule.States.DRAFT 
                                            && latestVersionDetail.isVersionReopened === false;
        const versionDetail = isLatestVersionInDraft ? moduleData.getSecondLatestVersion() : latestVersionDetail;
    
        return versionDetail;
    }
}

/**
 * Navigate to different version for learner
 * @param {object} moduleData 
 */
export const navigateToVersionModule = (moduleData = {}, moduleIdToDelete = 0) => {
    const versionListToUpdate = moduleData.versionList?.filter((version)=>{
        return version.moduleId !== moduleIdToDelete
    })
    moduleData.setVersionList(versionListToUpdate);
    const versionToNavigate = moduleData.getLatestVersion();
    navigateToVersion(versionToNavigate.moduleId);
}

/**
 * Returns true if version is max version for versioned module
 * By default it should be true for non-versioned modules
 * @param {object} moduleData 
 */
export const canShowEnrollMyReportee = (moduleData = {})=>{
    if(moduleData.isVersionedModule() && moduleData.getVersionListCount()>0){
        const selectedVersion = moduleData.getSortedVersionList().find(v=>{
            return v.moduleId === moduleData.moduleId
        });
        return selectedVersion?.isLatestVersion;
    }

    return true;
}

/**
 * Check is version enabled or not
 * @param {Object} user - The corp user object with current user and config details.
 * @returns {Boolean} - A boolean value saying is version enabled for this instance or not.
 */

export const isVersionEnabled = ( user = {} ) => {
    const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
    return versionConfig?.isVersionEnabled;
}

/**
 * Check is version column available to show in reports
 * @param {string} versionNumber - The nth version created inside a module
 * @param {number} moduleType = Specify the type of the module
 */

export const isVersionColumnAvailable = (versionNumber , moduleTypeId) => {
    return versionNumber && moduleTypeId === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
}

/**
 * Gets details for the version creation modal based on the selected version setting.
 *
 * @param {number} enrollmentSetting - The selected versioning setting (default is 1).
 * @param {Array} versionList - The list of module versions (default is an empty array).
 * @returns {Array} - An array of objects containing details for the version creation modal.
 */
const _getSettingDetail = (enrollmentSetting = 1, versionList = []) => {
    const currentVersionNumber = versionList.length;
    const newVersionNumber = versionList.length + 1

    const settingDetail = [{
        settingImg: "Images/versioning/versionWithActivitiesAndSettings.svg",
        settingText: S.getLocaleText("versioning.trainerView.creation.versionWithActivitiesAndSettings")
            .format(currentVersionNumber, newVersionNumber)
    }]

    switch (enrollmentSetting) {
        case VersioningSettingType.ASSIGN_ONLY_ENROLLED:
            settingDetail.push({
                settingImg: "Images/versioning/versionWithoutLearner.svg",
                settingText: S.getLocaleText("versioning.trainerView.creation.versionWithoutLearner")
                    .format(currentVersionNumber, newVersionNumber)
            })
            break;
        case VersioningSettingType.ASSIGN_ENROLLED_AND_UPCOMING:
            settingDetail.push({
                settingImg: "Images/versioning/versionWithLearner.svg",
                settingText: S.getLocaleText("versioning.trainerView.creation.versionWithLearner")
                    .format(currentVersionNumber, newVersionNumber)
            })
            break;
    }

    return settingDetail;
}

/**
 * Gets the dropdown list for the trainer menu, including options for creating and deleting versions.
 *
 * @param {object} moduleData - The module data object.
 * @param {Array} versionDropdownOptions - The initial version dropdown options (default is an empty array).
 * @param {Array} sortedList - The sorted list of module versions (default is an empty array).
 * @returns {Array} - An array of objects representing the trainer dropdown list.
 */
const _getTrainerDropdownList = (moduleData = {}, versionDropdownOptions = [], sortedList = [], user = {}) => {
    const { versionModuleState = 0 } = sortedList.pop() || {};
    const createOption = _getCreateVersionOption();
    const isVersionLimitReached = moduleData.isVersionLimitReached(user);

    if (versionDropdownOptions?.length === 1) {
        const isNotPublished = moduleData.isDraft() && moduleData.isReopened === true;
        createOption.isDisabled = isNotPublished || isVersionLimitReached;
        createOption.isNotPublished = isNotPublished;
    }
    else if (versionDropdownOptions?.length > 1) {
        const isNotPublished = versionModuleState === Skilltron.model.skill.SkillModule.States.DRAFT
            || versionModuleState === Skilltron.model.skill.SkillModule.States.REOPENED;
        versionDropdownOptions[versionDropdownOptions.length - 1].isDeleteEnabled = !isNotPublished
        createOption.isDisabled = isNotPublished || isVersionLimitReached;
        createOption.isNotPublished = isNotPublished;
    }
    versionDropdownOptions = [createOption, ...versionDropdownOptions];
    return versionDropdownOptions;
}


/**
 * Gets the option object for creating a new version in the trainer dropdown.
 *
 * @returns {object} - An object representing the "Create Version" option.
 */
const _getCreateVersionOption = () => {
    const createOption = {
        value: VersionTrainerOptionType.CREATE_NEW_VERSION,
        label: S.getLocaleText("versioning.trainerView.CreateNewVersionOption"),
        isDisabled: false,
        isNotPublished: false,
        ctrCls: " dropdown-create-option "
    }
    return createOption;
}


/**_
 * Gets the version list in a format suitable for a dropdown menu.
 *
 * @param {Array} versionList - The list of module versions (default is an empty array).
 * @param {boolean} showTruncatedVersionLabel - Indicates whether the version label should be truncated or not (default is true).
 * @returns {Array} - An array of objects representing the version list for the dropdown menu.
 */
const _getVersionList = (versionList = [], showTruncatedVersionLabel = true) => {
    return versionList?.map((item) => {
        const versionLabel = showTruncatedVersionLabel ? item.versionName : S.getLocaleText("versioning.common.versionTagLabel").format(item.versionNumber);
        return {
            label: versionLabel,
            value: item.versionNumber,
            moduleId: item.moduleId,
            isDeletable: false
        }
    });
}
