import {
    CHANGE_LIST_TYPE,
    CHANGE_SORT,
    SET_DEFAULT_FILTER,
    CHANGE_SEARCH_TEXT,
    RESET_SEARCH,
    SET_SCROLL_TOP,
    TOGGLE_SEARCH_EXPAND,
    SET_FILTER_OPTIONS,
    TOGGLE_SEARCH_SUBMIT,
    SET_LIST_PARAMS,
    SET_FETCHING_NEW_DATA,
    SET_REFRESH_SCREEN,
    SET_MODULE_SEARCH_DATA,
    CHANGE_LIST_TYPE_AND_PROGRAM_ID,
    TOGGLE_SHOW_IFRAME, TOGGLE_SHOW_BULK_CREATE
} from "../../../actions/searchAndFilter/SearchAndFilterActionsTypes";
import LIST_TYPE from "../../../../model/searchAndFilter/ListType";
import TRAINER_LIST_SCREEN_TYPE from "../../../../model/searchAndFilter/TrainerListScreenType";
import SORT_TYPE from "../../../../model/searchAndFilter/SortType";
import ORDER_TYPE from "../../../../model/searchAndFilter/OrderType";
import {LoadingState} from "../../../../model/enum/LoadingState";
import ListWithFilterHelper from "../../../../helpers/ListWithFilterHelper";

const initialState = {
    filterOptions: [],
    sortByOptions: [],
    listType: null,
    listTypeText: '',
    sortBy: null,
    orderBy: null,
    searchText: '',
    searchedText: '',
    othersCount: 0,
    searchCount: 0,
    relevantCount: 0,
    totalCount: 0,
    onlyMeCount: 0,
    isSearchExpanded: false,
    scrollTop: 0,
    isSearchSubmit: false,
    isSearchClear: false,
    horizontalPadding: 32,
    itemsPerRow: 5,
    itemsPerColumn: 2,
    limit: 10,
    loadingState: LoadingState.FETCHING,
    fetchingNewData: false,
    skillSearchCount: 0,
    programSearchCount: 0,
    offset: 0,
    openIframe: false,
    showBulkCreate: false,
    isBeta: false,
}

export const withSearchAndFilterReducer = (screen, reducer) => (state = initialState, action) => {
    const listKey = `${screen}s`;
    const resetState = {
        loadingState: LoadingState.FETCHING,
        [listKey]: [],
        offset: 0,
        isSearchSubmit: false,
        isAllDataLoaded: false,
        scrollTop: 0
    }
    switch (action.type) {
        case `${SET_DEFAULT_FILTER}_${screen}`: {
            const {
                user,
                includeFiltersInResponse,
                searchText,
            } = action.payload;
            const {
                sortBy,
                listType,
                orderBy,
                filterOptions,
                sortByOptions
            } = getDefaultFilter(screen, user, includeFiltersInResponse);
            const refreshState = ListWithFilterHelper.getRefreshState(screen)
            return {
                ...state,
                ...resetState,
                ...refreshState,
                sortBy,
                orderBy,
                listType,
                filterOptions,
                searchText,
                sortByOptions,
                searchedText: searchText,
                initialLoading: includeFiltersInResponse,
            };
        }
        case `${SET_FILTER_OPTIONS}_${screen}` : {
            const {user} = action.payload;
            const {totalCount, onlyMeCount, relevantCount, othersCount, searchText} = state;
            const filterOptions = getFilterOptions(screen, user, totalCount, onlyMeCount, relevantCount, othersCount)
            const listType = getListTypeTextIfCurrenListTypeIsEmpty(screen, user, state)
            let resetScreenState = {};
            if (listType.value !== state.listType.value) {
                resetScreenState = resetState;
            }
            return {
                ...state,
                ...resetScreenState,
                filterOptions,
                listType,
                listTypeText: getListTypeText(screen, listType.value)
            }
        }
        case `${CHANGE_SORT}_${screen}` : {
            const {sortBy, isSearchSubmit} = action.payload;
            if (sortBy.value !== state.sortBy.value) {
                const sortByOptions = ListWithFilterHelper.getSortByOptions(screen, sortBy.value)
                return {
                    ...state,
                    ...resetState,
                    sortByOptions,
                    sortBy,
                    searchText: state.searchedText,
                    searchedText: state.searchedText,
                    orderBy: getOrderBy(screen, sortBy.value),
                    isSearchSubmit
                }
            }
            return {
                ...this.state
            }
        }
        case `${CHANGE_LIST_TYPE}_${screen}` : {
            const {listType, isFilterTriggered = false, searchText = state.searchedText} = action.payload;
            if (listType?.value !== state.listType?.value || state.searchedText !== searchText) {
                return {
                    ...state,
                    ...resetState,
                    listType,
                    isFilterTriggered,
                    searchText,
                    searchedText: searchText,
                    isSearchClear: searchText === '',
                    listTypeText: getListTypeText(screen, listType.value)
                }
            }
            return state;
        }
        case `${CHANGE_LIST_TYPE_AND_PROGRAM_ID}_${screen}` : {
            const {listType, isFilterTriggered = false, programIds, searchText = state.searchedText} = action.payload;
            return {
                ...state,
                ...resetState,
                listType,
                programIds,
                isFilterTriggered,
                searchText,
                searchedText: searchText,
                isSearchClear: searchText === '',
                listTypeText: getListTypeText(screen, listType.value)
            }
        }
        case  `${RESET_SEARCH}_${screen}` : {
            return {
                ...state,
                ...resetState,
                isSearchClear: true,
                isSearchExpanded: false,
                searchText: '',
                searchedText: ''
            }
        }
        case `${TOGGLE_SEARCH_EXPAND}_${screen}` : {
            const {isSearchExpanded} = action.payload;
            return {
                ...state,
                isSearchExpanded
            }
        }
        case `${TOGGLE_SEARCH_SUBMIT}_${screen}` : {
            const {isSearchSubmit} = action.payload;
            if (isSearchSubmit) {
                state.loadingState = LoadingState.FETCHING;
            }
            return {
                ...state,
                ...resetState,
                searchedText: state.searchText,
                offset: 0,
                isSearchExpanded: false,
                isSearchSubmit,
                listTypeText: getListTypeText(screen, state.listType.value)
            }
        }
        case `${CHANGE_SEARCH_TEXT}_${screen}` : {
            const {searchText, isSearchExpanded} = action.payload;
            return {
                ...state,
                searchText,
                isSearchExpanded
            }
        }
        case `${SET_SCROLL_TOP}_${screen}`: {
            const {scrollTop} = action.payload;
            return {
                ...state,
                scrollTop
            }
        }
        case `${SET_LIST_PARAMS}_${screen}`: {
            const {horizontalPadding, itemsPerRow, itemsPerColumn} = action.payload;
            return {
                ...state,
                horizontalPadding,
                itemsPerRow,
                itemsPerColumn,
                limit: itemsPerRow * itemsPerColumn
            }
        }
        case `${SET_FETCHING_NEW_DATA}_${screen}` :
            const {fetchingNewData} = action.payload;
            return {
                ...state,
                fetchingNewData
            }
        case `${SET_REFRESH_SCREEN}_${screen}`: {
            const {user, refreshState, includeFiltersInResponse = false,} = action.payload
            const defaultSearchAndFilterState = getDefaultFilter(screen, user, includeFiltersInResponse);
            return {
                ...state,
                ...resetState,
                ...defaultSearchAndFilterState,
                ...refreshState
            }
        }
        case SET_MODULE_SEARCH_DATA: {
            const {skillSearchCount, programSearchCount} = action.payload;
            return {
                ...state,
                skillSearchCount,
                programSearchCount
            }
        }
        case `${TOGGLE_SHOW_IFRAME}_${screen}`:
            const {isOpen} = action.payload;
            return {
                ...state,
                openIframe: isOpen
            }
        case `${TOGGLE_SHOW_BULK_CREATE}_${screen}`:
            const {isEnable, isBeta} = action.payload;
            return {
                ...state,
                showBulkCreate: isEnable,
                isBeta
            }
        default:
            return reducer(state, action);
    }
}

const getDefaultFilter = (screen, user, includeFiltersInResponse = false) => {
    const sortByOptions = ListWithFilterHelper.getSortByOptions(screen, SORT_TYPE.RECENT);
    const sortBy = getDefaultSortValue(screen, user, sortByOptions);
    const orderBy = getOrderBy(screen, sortBy?.value);
    const listType = getDefaultListBy(includeFiltersInResponse);
    const filterOptions = getFilterOptions(screen, user);
    return {
        sortByOptions,
        sortBy,
        orderBy,
        listType,
        filterOptions
    }
}

const getDefaultListBy = (includeFiltersInResponse) => {
    return includeFiltersInResponse ? {
        value: LIST_TYPE.ALL,
        label: S.getLocaleText("common.all")
    } : {
        value: LIST_TYPE.ONLY_ME,
        label: S.getLocaleText("trainerView.sortOptions.createdByMe")
    };
}

const getSortOptions = (defaultSortOptions, toExclude = '') => {
    if (toExclude) {
        return defaultSortOptions.filter(option => option.value !== toExclude)
    }
    return defaultSortOptions;
}

const getDefaultSortValue = (screen, user, defaultSortOptions) => {
    const sortByValue = ListWithFilterHelper.getDefaultSortByPreference(screen, user.localUserPreference)
    if (sortByValue) {
        return getSortOptions(defaultSortOptions).find(option => option.value === sortByValue) || defaultSortOptions[0];
    }
    return defaultSortOptions[0];
}

const getProgramOrderByBasedOnSortBy = (sortBy) => {
    if (sortBy === SORT_TYPE.NAME_ASCENDING_ORDER) {
        return ORDER_TYPE.ASCENDING_ORDER;
    }
    return ORDER_TYPE.DESCENDING_ORDER;
}

const getOrderByBasedOnSortBy = (sortBy) => {
    return sortBy?.split("_")[1] || ORDER_TYPE.DESCENDING_ORDER;
}

const getOrderBy = (screen, sortBy) => {
    switch (screen) {
        case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
            return getProgramOrderByBasedOnSortBy(sortBy);
        case TRAINER_LIST_SCREEN_TYPE.SKILL:
        case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
        case TRAINER_LIST_SCREEN_TYPE.MODULE:
            return getOrderByBasedOnSortBy(sortBy);
    }
}

const getProgramListTypeText = (listType) => {
    switch (listType) {
        case LIST_TYPE.RELEVANT_TO_ME:
            return S.getLocaleText("programsView.listing.searchResult.programRelevantToYou");
        case LIST_TYPE.ONLY_ME:
            return S.getLocaleText("programsView.listing.searchResult.programCreatedByMe");
        case LIST_TYPE.ALL:
            return `${S.getLocaleText("common.all")} ${S.getLocaleText("common.programs")}`;
        case LIST_TYPE.OTHERS:
            return S.getLocaleText("programsView.listing.searchResult.programCreatedByOthers");
    }
}

const getSkillListTypeText = (listType) => {
    switch (listType) {
        case LIST_TYPE.RELEVANT_TO_ME:
            return S.getLocaleText("skillsView.listing.searchResult.skillRelevantToYou");
        case LIST_TYPE.ONLY_ME:
            return S.getLocaleText("skillsView.listing.searchResult.skillCreatedByMe");
        case LIST_TYPE.ALL:
            return `${S.getLocaleText("common.all")} ${S.getLocaleText("common.skills")}`;
        case LIST_TYPE.OTHERS:
            return S.getLocaleText("skillsView.listing.searchResult.skillCreatedByOthers");
    }
}

const getModuleListTypeText = (listType) => {
    switch (listType) {
        case LIST_TYPE.RELEVANT_TO_ME:
            return S.getLocaleText("skillDetailedView.listing.searchResult.moduleRelevantToYou");
        case LIST_TYPE.ONLY_ME:
            return S.getLocaleText("skillDetailedView.listing.searchResult.moduleCreatedByMe");
        case LIST_TYPE.ALL:
            return `${S.getLocaleText("common.all")} ${S.getLocaleText("common.modules")}`;
        case LIST_TYPE.OTHERS:
            return S.getLocaleText("skillDetailedView.listing.searchResult.moduleCreatedByOthers");
    }
}

const getMicroExperiencesListTypeText = (listType) => {
    switch (listType) {
        case LIST_TYPE.RELEVANT_TO_ME:
            return S.getLocaleText("microExperiences.searchResult.relevantToYou");
        case LIST_TYPE.ONLY_ME:
            return S.getLocaleText("microExperiences.searchResult.CreatedByYou");
        case LIST_TYPE.ALL:
            return `${S.getLocaleText("common.all")} ${S.getLocaleText("microExperiences.title")}`;
        case LIST_TYPE.OTHERS:
            return S.getLocaleText("microExperiences.searchResult.createdByOthers");
    }
}

const getListTypeText = (screenType, listType) => {
    switch (screenType) {
        case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
            return getProgramListTypeText(listType);
        case TRAINER_LIST_SCREEN_TYPE.SKILL:
            return getSkillListTypeText(listType);
        case TRAINER_LIST_SCREEN_TYPE.MODULE:
            return getModuleListTypeText(listType);
        case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
            return getMicroExperiencesListTypeText(listType)
        default:
            return "";
    }
}

const getScreenNameText = (screenType) => {
    switch (screenType) {
        case TRAINER_LIST_SCREEN_TYPE.PROGRAM:
            return S.getLocaleText("common.programs")
        case TRAINER_LIST_SCREEN_TYPE.SKILL:
            return S.getLocaleText("common.skills")
        case TRAINER_LIST_SCREEN_TYPE.MODULE:
            return S.getLocaleText("common.modules")
        case TRAINER_LIST_SCREEN_TYPE.ARTEFACT:
            return S.getLocaleText("common.artefacts")
        case TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES:
            return S.getLocaleText("microExperiences.title")
    }
}

const getFilterOptions = (screenType, user, totalCount = 0, onlyMeCount = 0, relevantCount = 0, othersCount = 0) => {
    let defaultListingTypes = [
        {
            value: LIST_TYPE.ONLY_ME,
            label: `${S.getLocaleText("trainerView.sortOptions.createdByMe")} (${onlyMeCount})`,
            count: onlyMeCount,
            disabled: onlyMeCount === 0
        }
    ];
    const otherListingTypes = [
        {
            value: LIST_TYPE.RELEVANT_TO_ME,
            label: `${S.getLocaleText("trainerView.sortOptions.relevantToMeLabel")} (${relevantCount})`,
            count: relevantCount,
            disabled: relevantCount === 0
        },
        {
            value: LIST_TYPE.ALL,
            label: `${S.getLocaleText("common.all")} ${getScreenNameText(screenType)} (${totalCount})`,
            count: totalCount,
            disabled: totalCount === 0
        },
        {
            value: LIST_TYPE.OTHERS,
            label: `${S.getLocaleText("trainerView.sortOptions.createdByOthersLabel")} (${othersCount})`,
            count: othersCount,
            disabled: othersCount === 0
        }
    ];
    if (onlyMeCount === totalCount || othersCount === totalCount) {
        otherListingTypes.splice(1, 1)
    }
    if (user.toIncludeOthersContent()) {
        defaultListingTypes = defaultListingTypes.concat(otherListingTypes);
    }
    if (screenType === TRAINER_LIST_SCREEN_TYPE.MICRO_EXPERIENCES) {
        defaultListingTypes = defaultListingTypes.filter(listType => listType.value !== LIST_TYPE.RELEVANT_TO_ME);
    }
    return defaultListingTypes;
}

const getListTypeTextIfCurrenListTypeIsEmpty = (screenType, user, state) => {
    const {totalCount, onlyMeCount, relevantCount, othersCount, listType} = state;
    const filterOptions = getFilterOptions(screenType, user, totalCount, onlyMeCount, relevantCount, othersCount);
    const currentListTypeIndex = filterOptions.findIndex(option => option.value === listType.value)
    if (filterOptions[currentListTypeIndex]?.count > 0) {
        return listType
    } else {
        let nextListType = listType;
        for (let index = currentListTypeIndex; index < filterOptions.length; index++) {
            if (filterOptions[index].count > 0) {
                nextListType = filterOptions[index];
                break;
            }
        }
        return nextListType;
    }
}
