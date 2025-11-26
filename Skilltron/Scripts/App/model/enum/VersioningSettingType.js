/**
 * ASSIGN_ONLY_ENROLLED - Learners will be assigned to the enrolled version only
 * ASSIGN_ENROLLED_AND_UPCOMING - Learners will be assigned to enrolled and the future versions
 */

const VersioningSettingType = {
    ASSIGN_ONLY_ENROLLED: 1,
    ASSIGN_ENROLLED_AND_UPCOMING: 2
}

Object.freeze(VersioningSettingType);

export default VersioningSettingType;