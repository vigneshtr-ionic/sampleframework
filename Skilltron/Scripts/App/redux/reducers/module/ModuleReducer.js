import {
    ADD_MODULES,
    SET_REFRESH_MODULES,
    SET_MODERATE_AND_PRESENTER_MODULES,
    TOGGLE_LIVE_CLASS_DASHBOARD,
    SET_ACTIVE_MODULE,
    SET_ON_MODULE_DELETE_ERROR,
    SET_IS_MODULE_DELETED
} from "../../actions/module/ModuleActionTypes";
import {LoadingState} from "../../../model/enum/LoadingState";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";

const initialState = {
    loadingState: LoadingState.FETCHING,
    modules: [],
    moderatableModules: [],
    presentableModules: [],
    offset: 0,
    searchText: '',
    moduleToDelete: null,
    showDeleteConfirmation: false,
    skillFacets: [],
    initialLoading: false,
    refreshModule: true,
    activeModule: null,
    activeModuleIndex: 0,
    isLiveV1Enabled: false,
    showLiveClassDashboard: false,
    moduleToRemove: null,
    errorCode: null
};

const ModuleReducer = (state = initialState, action) => {
    const resetState = {
        loadingState: LoadingState.FETCHING,
        modules: [],
        offset: 0,
        isSearchSubmit: false,
        isAllDataLoaded: false,
        scrollTop: 0,
        searchText: '',
        searchedText: '',
        listType: null,
        listTypeText: '',
        sortBy: null,
        orderBy: null,
        refreshModule: true
    }

    switch (action.type) {
        case ADD_MODULES: {
            const {moduleResponse, fromSearch} = action.payload;
            const {modules, totalCount, onlyMeCount, relevantCount, othersCount, searchCount} = moduleResponse;
            return {
                ...state,
                modules: [...state.modules, ...modules],
                isSearchExpanded: false,
                isSearchSubmit: false,
                isSearchClear: false,
                totalCount,
                onlyMeCount,
                relevantCount,
                othersCount,
                searchCount,
                fetchingNewData: false,
                refreshModule: false,
                searchText: state.searchText,
                searchedText: state.searchText,
                loadingState: ListWithFilterHelper.getLoadingState(modules, fromSearch),
                initialLoading: false,
                offset: state.offset + state.limit
            }
        }
        case SET_MODERATE_AND_PRESENTER_MODULES:
            const {moderatableModules, presentableModules} = action.payload;
            return {
                ...state,
                moderatableModules,
                presentableModules
            }
        case SET_REFRESH_MODULES: {
            const {refreshModule} = action.payload;
            let newState = {
                ...state
            }
            if (refreshModule) {
                newState = {...newState, ...resetState}
            }
            return {
                ...newState,
                refreshModule
            }
        }
        case TOGGLE_LIVE_CLASS_DASHBOARD: {
            const {showLiveClassDashBoard} = action.payload;
            return {
                ...state,
                showLiveClassDashBoard
            }
        }
        case SET_ACTIVE_MODULE: {
            const {activeModule, activeModuleIndex} = action.payload;
            return {
                ...state,
                activeModule,
                activeModuleIndex
            }
        }
        case SET_ON_MODULE_DELETE_ERROR: {
            const {moduleToRemove , errorCode} = action.payload;
            return {
                ...state,
                moduleToRemove,
                errorCode
            }
        }
        case SET_IS_MODULE_DELETED: {
            const { deletedModuleId } = action.payload
            const modules = state.modules.map(module => {
                return module.moduleId == deletedModuleId ? {...module, isDeleted: true} : module
            });
            return {
                ...state,
                modules : [...modules]
            }
        }
        default:
            return state;
    }
}

export default ModuleReducer;

