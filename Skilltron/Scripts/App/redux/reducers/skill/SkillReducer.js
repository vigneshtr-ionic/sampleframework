import {
    ADD_SKILLS,
    RESET_SKILL_DATA,
    SET_REFRESH_SKILLS,
    TOGGLE_DELETE_CONFIRMATION,
} from "../../actions/skill/SkillActionTypes";
import {LoadingState} from "../../../model/enum/LoadingState";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";

const initialState = {
    loadingState: LoadingState.FETCHING,
    skills: [],
    offset: 0,
    searchText: '',
    skillToDelete: null,
    showDeleteConfirmation: false,
    programIds: "",
    skillFacets: [],
    initialLoading: false,
    isFilterTriggered: false,
    refreshSkill: true
};

const SkillReducer = (state = initialState, action) => {
    const resetState = {
        loadingState: LoadingState.FETCHING,
        skills: [],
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
        refreshSkill: true,
        skillFacets: [],
    }

    switch (action.type) {
        case ADD_SKILLS: {
            const {skillResponse, fromSearch} = action.payload;
            const {skills, totalCount, onlyMeCount, relevantSkillsCount, othersCount, searchCount, skillFacets} = skillResponse;
            const newSkills = [...state.skills, ...skills];
            return {
                ...state,
                skills: newSkills,
                isSearchExpanded: false,
                isSearchSubmit: false,
                isSearchClear: false,
                totalCount: totalCount,
                onlyMeCount: onlyMeCount,
                relevantCount: relevantSkillsCount,
                othersCount: othersCount,
                searchCount: searchCount,
                searchText: state.searchText,
                searchedText: state.searchText,
                fetchingNewData: false,
                refreshSkill: false,
                loadingState: ListWithFilterHelper.getLoadingState(newSkills, fromSearch),
                skillFacets: skillFacets,
                initialLoading: false,
                offset: state.offset + state.limit
            }
        }
        case SET_REFRESH_SKILLS: {
            const {refreshSkill} = action.payload;
            let newState = {
                ...state
            }
            if (refreshSkill) {
                newState = {...newState, ...resetState}
            }
            return {
                ...newState,
                refreshSkill
            }
        }
        case TOGGLE_DELETE_CONFIRMATION: {
            const {showDeleteConfirmation, skillToDelete} = action.payload;
            return {
                ...state,
                showDeleteConfirmation,
                skillToDelete
            }
        }
        case RESET_SKILL_DATA: {
            return {
                ...state,
                ...resetState,
                ...action.payload
            }
        }
        default:
            return state;
    }
}

export default SkillReducer;

