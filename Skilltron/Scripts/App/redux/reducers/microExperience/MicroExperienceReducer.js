import {LoadingState} from "../../../model/enum/LoadingState";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";
import {
    ADD_MICRO_EXPERIENCES,
    SET_REFRESH_MICRO_EXPERIENCES
} from "../../actions/microExperience/MicroExperienceActionTypes";

const initialState = {
    loadingState: LoadingState.FETCHING,
    microExperiences: [],
    offset: 0,
    searchText: '',
    initialLoading: false,
    refreshMicroExperience: true
};

const MicroExperienceReducer = (state = initialState, action) => {
    const resetState = {
        loadingState: LoadingState.FETCHING,
        microExperiences: [],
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
        refreshMicroExperience: true
    }

    switch (action.type) {
        case ADD_MICRO_EXPERIENCES: {
            const {microExperienceResponse, fromSearch} = action.payload;
            const {
                microExperiences,
                totalCount,
                onlyMeCount,
                relevantCount,
                othersCount,
                searchCount
            } = microExperienceResponse;
            return {
                ...state,
                microExperiences: [...state?.microExperiences || [], ...microExperiences],
                isSearchExpanded: false,
                isSearchSubmit: false,
                isSearchClear: false,
                totalCount,
                onlyMeCount,
                relevantCount,
                othersCount,
                searchCount,
                fetchingNewData: false,
                refreshMicroExperience: false,
                searchText: state.searchText,
                searchedText: state.searchText,
                loadingState: ListWithFilterHelper.getLoadingState(microExperiences, fromSearch),
                initialLoading: false,
                offset: state.offset + state.limit
            }
        }
        case SET_REFRESH_MICRO_EXPERIENCES: {
            const {refreshMicroExperience} = action.payload;
            let newState = {
                ...state
            }
            if (refreshMicroExperience) {
                newState = {...newState, ...resetState}
            }
            return {
                ...newState,
                refreshMicroExperience
            }
        }
        default:
            return state;
    }
}

export default MicroExperienceReducer;

