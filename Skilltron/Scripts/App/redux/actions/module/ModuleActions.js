import {
    ADD_MODULES,
    SET_REFRESH_MODULES,
    TOGGLE_IS_LIVE_V1_ENABLE,
    SET_MODERATE_AND_PRESENTER_MODULES,
    SET_MODULES,
    TOGGLE_LIVE_CLASS_DASHBOARD,
    SET_ACTIVE_MODULE,
    SET_ON_MODULE_DELETE_ERROR,
    SET_IS_MODULE_DELETED
} from "./ModuleActionTypes";

const addModules = (payload) => dispatch => {
    dispatch({type: ADD_MODULES, payload})
    return Promise.resolve();
}

const setModules = (payload) => {
    return {type: SET_MODULES, payload}
}

const setRefreshModule = (payload) => {
    return {
        type: SET_REFRESH_MODULES,
        payload
    }
}

const toggleIsLiveModuleV1Enabled = (payload) => {
    return {
        type: TOGGLE_IS_LIVE_V1_ENABLE,
        payload
    }
}

const setModerateAndPresentedModules = (payload) => {
    return {
        type: SET_MODERATE_AND_PRESENTER_MODULES,
        payload
    }
}

const toggleLiveClassDashboard = (payload) => {
    return {
        type: TOGGLE_LIVE_CLASS_DASHBOARD,
        payload
    }
}

const setActiveModule = (payload) => {
    return {
        type: SET_ACTIVE_MODULE,
        payload
    }
}

const setModuleIdToRemove = (payload) =>{
    return {
        type: SET_ON_MODULE_DELETE_ERROR,
        payload
    }
}

const setIsModuleDeleted = (payload) =>{
    return {
        type: SET_IS_MODULE_DELETED,
        payload
    }
}

export {
    addModules,
    setModules,
    setRefreshModule,
    toggleIsLiveModuleV1Enabled,
    setModerateAndPresentedModules,
    toggleLiveClassDashboard,
    setActiveModule,
    setModuleIdToRemove,
    setIsModuleDeleted
}
