import {
    ADD_PROGRAMS,
    RESET_PROGRAM_DATA,
    TOGGLE_PARSED_PROGRAMS,
    TOGGLE_TEMPLATE_OPTIONS,
    SET_REFRESH_PROGRAM
} from "../../actions/program/ProgramActionTypes";
import {LoadingState} from "../../../model/enum/LoadingState";
import ListWithFilterHelper from "../../../helpers/ListWithFilterHelper";

const initialState = {
    programs: [],
    programFacets: [],
    isFilterTriggered: false,
    programIds: '',
    offset: 0,
    initialLoading: true,
    isAllDataLoaded: false,
    localFileSelector: null,
    showParsedPrograms: false,
    showTemplateOptions: false,
    programsToImport: [],
    refreshProgram: true
}

const ProgramReducer = (state = initialState, action) => {
    const resetState = {
        loadingState: LoadingState.FETCHING,
        programs: [],
        offset: 0,
        isAllDataLoaded: false,
        scrollTop: 0,
        searchText: '',
        searchedText: '',
        listType: null,
        listTypeText: '',
        sortBy: null,
        orderBy: null,
        refreshProgram: true,
        programFacets: [],
        isFilterTriggered: false
    }
    switch (action.type) {
        case ADD_PROGRAMS: {
            const {programResponse, fromSearch} = action.payload;
            const {
                programs,
                totalCount,
                onlyMeCount,
                relevantProgramsCount,
                othersCount,
                searchCount,
                programFacets
            } = programResponse;
            const programList = programs.map(program => new Skilltron.model.Program(program));
            const newProgramList = [...state.programs, ...programList];
            return {
                ...state,
                programs: newProgramList,
                loadingState: ListWithFilterHelper.getLoadingState(newProgramList, fromSearch),
                isSearchExpanded: false,
                isSearchSubmit: false,
                isSearchClear: false,
                refreshProgram: false,
                searchText:  state.searchText,
                searchedText: state.searchText,
                totalCount,
                onlyMeCount,
                relevantCount: relevantProgramsCount,
                othersCount,
                fetchingNewData: false,
                searchCount: searchCount,
                programFacets: programFacets,
                initialLoading: false,
                offset: state.offset + state.limit
            };
        }
        case RESET_PROGRAM_DATA: {
            return {
                ...state,
                ...resetState,
                ...action.payload
            }
        }
        case TOGGLE_PARSED_PROGRAMS: {
            const {programsToImport, showParsedPrograms} = action.payload;
            return {
                ...state,
                programsToImport,
                showParsedPrograms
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
        default:
            return state;
    }
};

export default ProgramReducer;
