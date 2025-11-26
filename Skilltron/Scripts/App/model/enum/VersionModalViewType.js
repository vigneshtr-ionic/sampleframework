/**
 * VERSION_CREATION - Display create version modal
 * VERSION_DELETION - Display delete version modal
 * ADD_LEARNER_TO_NEW_VERSION - Display Navigate to latest version modal 
 */

const VersionModalViewType = {
    VERSION_CREATION: 1,
    VERSION_DELETION: 2,
    ADD_LEARNER_TO_NEW_VERSION: 3
}

Object.freeze(VersionModalViewType);

export default VersionModalViewType;