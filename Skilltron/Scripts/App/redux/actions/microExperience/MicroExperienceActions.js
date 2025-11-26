import {
    ADD_MICRO_EXPERIENCES,
    SET_REFRESH_MICRO_EXPERIENCES
} from "./MicroExperienceActionTypes";

const addMicroExperiences = (payload) => dispatch => {
    dispatch({type: ADD_MICRO_EXPERIENCES, payload})
    return Promise.resolve();
}

const setRefreshMicroExperiences = (payload) => {
    return {
        type: SET_REFRESH_MICRO_EXPERIENCES,
        payload
    }
}

export {
    addMicroExperiences,
    setRefreshMicroExperiences
}
