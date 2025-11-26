import {
    ADD_PROGRAMS,
    CHANGE_PROGRAM_LIST_TYPE,
    CHANGE_SEARCH_TEXT,
    CHANGE_SORT,
    RESET_PROGRAM_DATA,
    RESET_SEARCH,
    SET_DEFAULT_FILTER,
    SET_FETCHING_NEW_PROGRAMS,
    SET_PROGRAM_SCROLL_TOP,
    SET_PROGRAMS,
    SET_REFRESH_PROGRAM,
    TOGGLE_PARSED_PROGRAMS,
    TOGGLE_SEARCH_EXPAND,
    TOGGLE_TEMPLATE_OPTIONS
} from "./ProgramActionTypes";

const addPrograms = (payload) => {
    return {
        type: ADD_PROGRAMS,
        payload: payload
    }
}

const setDefaultFilter = (payload) => dispatch => {
    dispatch({
        type: SET_DEFAULT_FILTER,
        payload: payload
    })
    return Promise.resolve();
}

const changeSort = (payload) => dispatch => {
    dispatch({
        type: CHANGE_SORT,
        payload: payload
    })
    return Promise.resolve();
}

const changeProgramListType = (payload) => dispatch => {
    dispatch({
        type: CHANGE_PROGRAM_LIST_TYPE,
        payload: payload
    })
    return Promise.resolve();
}

const setFetchingNewPrograms = (payload) => dispatch => {
    dispatch({
        type: SET_FETCHING_NEW_PROGRAMS,
        payload: payload
    })
    return Promise.resolve();
}

const resetSearch = (payload) => dispatch => {
    dispatch({
        type: RESET_SEARCH,
        payload: payload
    })
    return Promise.resolve();
}

const changeSearchText = (payload) => {
    return {
        type: CHANGE_SEARCH_TEXT,
        payload: payload
    }
}

const toggleSearchExpand = (payload) => {
    return {
        type: TOGGLE_SEARCH_EXPAND,
        payload: payload
    }
}

const resetAll = (payload) => dispatch => {
    dispatch({
        type: RESET_PROGRAM_DATA,
        payload: payload
    })
    return Promise.resolve();
}

const setPrograms = (payload) => {
    return {
        type: SET_PROGRAMS,
        payload: payload
    }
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

const setProgramScrollTop = (payload) => {
    return {
        type: SET_PROGRAM_SCROLL_TOP,
        payload: payload
    }
}

export {
    addPrograms,
    setDefaultFilter,
    changeSort,
    changeProgramListType,
    setFetchingNewPrograms,
    resetSearch,
    changeSearchText,
    resetAll,
    toggleSearchExpand,
    setPrograms,
    toggleParsedPrograms,
    toggleTemplateOptions,
    setRefreshProgram,
    setProgramScrollTop
}
