import {
    CHANGE_LIST_TYPE,
    CHANGE_SEARCH_TEXT,
    CHANGE_SORT,
    RESET_SEARCH,
    SET_DEFAULT_FILTER,
    SET_SCROLL_TOP,
    TOGGLE_SEARCH_EXPAND,
    SET_FILTER_OPTIONS,
    TOGGLE_SEARCH_SUBMIT,
    CHANGE_LIST_TYPE_AND_PROGRAM_ID,
    SET_LIST_PARAMS,
    SET_FETCHING_NEW_DATA,
    SET_REFRESH_SCREEN,
    SET_MODULE_SEARCH_DATA,
    TOGGLE_SHOW_IFRAME,
    TOGGLE_SHOW_BULK_CREATE
} from "./SearchAndFilterActionsTypes";

const setDefaultFilter = (payload, screen) => dispatch => {
    dispatch({
        type: `${SET_DEFAULT_FILTER}_${screen}`,
        payload: payload
    })
    return Promise.resolve();
}

const changeSort = (payload, screen) => dispatch => {
    dispatch({
        type: `${CHANGE_SORT}_${screen}`,
        payload: payload
    })
    return Promise.resolve();
}

const changeListType = (payload, screen) => {
    return {
        type: `${CHANGE_LIST_TYPE}_${screen}`,
        payload: payload
    }
}

const resetSearch = (payload, screen) => dispatch => {
    dispatch({
        type: `${RESET_SEARCH}_${screen}`,
        payload: payload
    })
    return Promise.resolve();
}

const changeSearchText = (payload, screen) => {
    return {
        type: `${CHANGE_SEARCH_TEXT}_${screen}`,
        payload: payload
    }
}

const toggleSearchExpand = (payload, screen) => {
    return {
        type: `${TOGGLE_SEARCH_EXPAND}_${screen}`,
        payload: payload
    }
}

const toggleSearchSubmit = (payload, screen) => dispatch => {
    dispatch({
        type: `${TOGGLE_SEARCH_SUBMIT}_${screen}`,
        payload: payload
    })
    return Promise.resolve();
}

const setScrollTop = (payload, screen) => {
    return {
        type: `${SET_SCROLL_TOP}_${screen}`,
        payload: payload
    }
}

const setFilterOptions = (payload, screen) => {
    return {
        type: `${SET_FILTER_OPTIONS}_${screen}`,
        payload: payload
    }
}

const setListParams = (payload, screen) => {
    return {
        type: `${SET_LIST_PARAMS}_${screen}`,
        payload: payload
    }
}

const setFetchingNewData = (payload, screen) => {
    return {
        type: `${SET_FETCHING_NEW_DATA}_${screen}`,
        payload: payload
    }
}

const setRefreshScreen = (payload, screen) => {
    return {
        type: `${SET_REFRESH_SCREEN}_${screen}`,
        payload: payload
    }
}

const setModuleSearchData = (payload) => {
    return {
        type: SET_MODULE_SEARCH_DATA,
        payload: payload
    }
}

const changeListTypeAndIds = (payload, screen) => {
    return {
        type: `${CHANGE_LIST_TYPE_AND_PROGRAM_ID}_${screen}`,
        payload: payload
    }
}

const toggleShowIframe = (payload, screen) => {
    return {
        type: `${TOGGLE_SHOW_IFRAME}_${screen}`,
        payload: payload
    }
}

const toggleShowBulkCreate = (payload, screen) => {
    return {
        type: `${TOGGLE_SHOW_BULK_CREATE}_${screen}`,
        payload: payload
    }
}

export {
    setDefaultFilter,
    changeSort,
    changeListType,
    resetSearch,
    changeSearchText,
    toggleSearchExpand,
    setScrollTop,
    setFilterOptions,
    toggleSearchSubmit,
    setListParams,
    setFetchingNewData,
    setRefreshScreen,
    setModuleSearchData,
    changeListTypeAndIds,
    toggleShowIframe,
    toggleShowBulkCreate
}
