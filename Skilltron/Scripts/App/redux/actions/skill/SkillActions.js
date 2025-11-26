import {
    ADD_SKILLS,
    RESET_SKILL_DATA,
    SET_REFRESH_SKILLS,
    TOGGLE_TEMPLATE_OPTIONS,
    TOGGLE_DELETE_CONFIRMATION
} from "./SkillActionTypes";

const addSkills = (payload) => dispatch => {
    dispatch({
        type: ADD_SKILLS,
        payload: payload
    })
    return Promise.resolve();
}

const resetSkills = (payload) => dispatch => {
    dispatch({
        type: RESET_SKILL_DATA,
        payload: payload
    })
    return Promise.resolve();
}

const toggleTemplateOptions = (payload) => dispatch => {
    dispatch({
        type: TOGGLE_TEMPLATE_OPTIONS,
        payload: payload
    });
    return Promise.resolve();
}

const setRefreshSkill = (payload) => {
    return {
        type: SET_REFRESH_SKILLS,
        payload: payload
    }
}

const toggleDeleteConfirmation = (payload) => dispatch => {
    dispatch({
        type: TOGGLE_DELETE_CONFIRMATION,
        payload: payload
    })
    return Promise.resolve();
}

export {
    addSkills,
    resetSkills,
    toggleTemplateOptions,
    setRefreshSkill,
    toggleDeleteConfirmation
}
