import {
    ADD_PROGRAMS,
    RESET_PROGRAM_DATA,
    SET_REFRESH_PROGRAM,
    TOGGLE_PARSED_PROGRAMS,
    TOGGLE_TEMPLATE_OPTIONS
} from "./ProgramActionTypes";

const addPrograms = (payload) => dispatch => {
    dispatch({
        type: ADD_PROGRAMS,
        payload: payload
    })
    return Promise.resolve();
}

const resetAll = (payload) => dispatch => {
    dispatch({
        type: RESET_PROGRAM_DATA,
        payload: payload
    })
    return Promise.resolve();
}

const toggleParsedPrograms = (payload) => dispatch => {
    dispatch({
        type: TOGGLE_PARSED_PROGRAMS,
        payload: payload
    });
    return Promise.resolve();
}

const toggleTemplateOptions = (payload) => dispatch => {
    dispatch({
        type: TOGGLE_TEMPLATE_OPTIONS,
        payload: payload
    });
    return Promise.resolve();
}

const setRefreshProgram = (payload) => {
    return {
        type: SET_REFRESH_PROGRAM,
        payload: payload
    }
}

export {
    addPrograms,
    resetAll,
    toggleParsedPrograms,
    toggleTemplateOptions,
    setRefreshProgram
}
