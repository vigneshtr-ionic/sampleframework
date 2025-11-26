import {
    SET_DEFAULT_FILTER,
    ADD_PROGRAMS,
    CHANGE_SORT,
    CHANGE_PROGRAM_LIST_TYPE,
    SET_FETCHING_NEW_PROGRAMS,
    RESET_SEARCH,
    CHANGE_SEARCH_TEXT,
    RESET_PROGRAM_DATA,
    TOGGLE_SEARCH_EXPAND,
    SET_PROGRAMS,
    TOGGLE_PARSED_PROGRAMS,
    TOGGLE_TEMPLATE_OPTIONS,
    SET_REFRESH_PROGRAM,
    SET_PROGRAM_SCROLL_TOP
} from "../../actions/ProgramActions/ProgramActionTypes";

const initialState = {
    programs: [],
    programFacets: [],
    isFilterTriggered: false,
    sortByOptions: [],
    programIds: '',
    programListingType: null,
    sortBy: null,
    orderBy: null,
    searchText: '',
    searchTriggered: false,
    othersCount: 0,
    searchCount: 0,
    relevantProgramsCount: 0,
    totalCount: 0,
    offset: 0,
    initialLoading: false,
    isAllDataLoaded: false,
    isSearchExpanded: false,
    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
    localFileSelector: null,
    showParsedPrograms: false,
    showTemplateOptions: false,
    programsToImport: [],
    refreshProgram: true,
    scrollTop: 0
}

const ProgramReducer = (state = initialState, action) => {
    const resetState = {
        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
        programs: [],
        offset: 0,
        searchTriggered: false,
        isAllDataLoaded: false,
        scrollTop: 0
    }
    switch (action.type) {
        case SET_DEFAULT_FILTER: {
            const {
                user,
                includeFiltersInResponse,
                programSearchText = '',
                programListingType,
                defaultSortOptions
            } = action.payload;
            const sortBy = getDefaultSortValue(user, defaultSortOptions);
            const orderBy = getOrderByBasedOnSort(sortBy.value);
            return {
                ...initialState,
                sortBy,
                orderBy,
                programListingType,
                searchText: programSearchText,
                initialLoading: includeFiltersInResponse
            };
        }
        case SET_PROGRAMS: {
            const {programs} = action.payload;
            return {
                ...state,
                programs
            }
        }
        case ADD_PROGRAMS: {
            const {programResponse, fromSearch, limit, defaultSortOptions} = action.payload;
            const {programs, totalCount, relevantProgramsCount, othersCount, programFacets} = programResponse;
            let programList = mapProgramListWithModel(programs);
            return {
                ...state,
                programs: [...state.programs, ...programList],
                loadingState: getLoadingState(programList, fromSearch),
                isSearchExpanded: false,
                totalCount,
                relevantProgramsCount,
                othersCount,
                fetchingNewPrograms: false,
                sortByOptions: getSortOptions(defaultSortOptions, state.sortBy.value),
                searchCount: programResponse.searchCount,
                searchTriggered: fromSearch,
                programFacets: state.isFilterTriggered ? state.programFacets : programFacets,
                initialLoading: false,
                offset: state.offset + limit
            };
        }
        case CHANGE_SORT: {
            const {sortBy, searchText, searchTriggered} = action.payload;
            return {
                ...state,
                ...resetState,
                sortBy,
                orderBy: getOrderByBasedOnSort(sortBy.value),
                searchText,
                searchTriggered
            }
        }
        case CHANGE_PROGRAM_LIST_TYPE: {
            const {programListingType, isFilterTriggered, searchText, searchTriggered} = action.payload;
            return {
                ...state,
                ...resetState,
                programListingType,
                isFilterTriggered,
                searchText,
                searchTriggered
            }
        }
        case SET_FETCHING_NEW_PROGRAMS: {
            const {fetchingNewPrograms} = action.payload;
            return {
                ...state,
                fetchingNewPrograms
            }
        }
        case RESET_SEARCH: {
            return {
                ...state,
                ...resetState,
                searchTriggered: false,
                isSearchExpanded: false,
                searchText: ''
            }
        }
        case TOGGLE_SEARCH_EXPAND: {
            const {isSearchExpanded} = action.payload;
            return {
                ...state,
                isSearchExpanded
            }
        }
        case CHANGE_SEARCH_TEXT: {
            const {searchText, isSearchExpanded} = action.payload;
            return {
                ...state,
                searchText,
                isSearchExpanded
            }
        }
        case RESET_PROGRAM_DATA: {
            return {
                ...state,
                ...resetState,
                ...action.payload
            }
        }
        case TOGGLE_PARSED_PROGRAMS: {
            return {
                ...state,
                ...action.payload
            }
        }
        case TOGGLE_TEMPLATE_OPTIONS: {
            return {
                ...state,
                ...action.payload
            }
        }
        case SET_REFRESH_PROGRAM: {
            const {refreshProgram} = action.payload;
            let newState = {
                ...state
            }
            if (refreshProgram) {
                newState = {
                    ...newState,
                    ...resetState
                }
            }
            return {
                ...newState,
                refreshProgram
            }
        }
        case SET_PROGRAM_SCROLL_TOP: {
            const {scrollTop} = action.payload;
            return {
                ...state,
                scrollTop
            }
        }
        default:
            return state;
    }
};

ProgramReducer.LIST_TYPE = {
    ME: 'me',
    OTHERS: 'others',
    ALL: 'all'
}

ProgramReducer.SORT_TYPES = {
    RECENT: 'recent',
    NAME_ASCENDING_ORDER: 'nameAscendingOrder',
    NAME_DESCENDING_ORDER: 'nameDescendingOrder'
}

ProgramReducer.ORDER_TYPES = {
    ASCENDING_ORDER: 'asc',
    DESCENDING_ORDER: 'desc'
}

const getLoadingState = (programs, fromSearch) => {
    if (programs.length === 0) {
        return fromSearch ?
            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
    }
    return SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
}

const getOrderByBasedOnSort = (sortByValue) => {
    if (sortByValue === ProgramReducer.SORT_TYPES.NAME_ASCENDING_ORDER) {
        return ProgramReducer.ORDER_TYPES.ASCENDING_ORDER;
    }
    return ProgramReducer.ORDER_TYPES.DESCENDING_ORDER;
}

const getSortOptions = (defaultSortOptions, toExclude = '') => {
    if (toExclude) {
        return defaultSortOptions.filter(option => option.value !== toExclude)
    }
    return defaultSortOptions;
}

const getDefaultSortValue = (user, defaultSortOptions) => {
    const sortByValue = user.localUserPreference.getTrainerProgramsSortBy();
    if (sortByValue) {
        return getSortOptions(defaultSortOptions).find(option => option.value === sortByValue)
    }
    return defaultSortOptions[0];
}

const mapProgramListWithModel = (programs) => {
    const programList = []
    programs.forEach(function (programData) {
        programList.push(new Skilltron.model.Program({
            programId: programData.programId,
            name: programData.name,
            description: programData.description,
            imageUrl: programData.imageUrl,
            skillCount: programData.skillCount,
            deliveryModel: programData.deliveryModel,
            programCategoryName: programData.programCategoryName,
            authorUserId: programData.authorUserId,
            isAccessible: programData.isAccessible,
            updatedOn: programData.updatedOn
        }));
    });
    return programList;
}

export default ProgramReducer;
