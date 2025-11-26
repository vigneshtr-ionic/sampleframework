import {
    JOIN_SESSION,
    END_SESSION,
    MINIMIZE_SESSION,
    MAXIMIZE_SESSION,
    LAUNCH_ACTIVITY,
    CONTINUE_TO_GAMEINAR,
    COMMON_DATA,
    GAMEINAR_MESSAGE_ACTIONS,
    STORE_ACTIVITY_ID, GAMENAR_MIC_MUTEANDUNMUTE
} from "./GameinarActionTypes";


const initialState = {
    gameinarSessionId: "",
    isInstructor: false,
    mode: "",
    userContext: 0,
    isJoined: false,
    entityId: 0,
    entityType: 0,
    moduleId: 0,
    batchId: 0,
    isGuest: false,
    isMinimized: false,
    activityId: "",
    isActivityLaunched: false,
    moduleSessionRecordId: "",
    mic: false,
    isJoinWithoutAv: false,
    changesHappendinGameinar: false,
    isTranslationEnabled:false,
}
const GameinarReducer = (state = initialState, action) => {
    const {type, payload} = action

    switch (type) {
        case JOIN_SESSION:
            return {...state, ...payload}
        case MINIMIZE_SESSION:
            return {
                ...state,
                isMinimized: true,
                ...payload
            }
        case MAXIMIZE_SESSION:
            return {
                ...state,
                isMinimized: false,
                ...payload

            }
        case END_SESSION:
            const {isInstructor, ...others} = initialState
            return {...state, ...others}
        case LAUNCH_ACTIVITY:
            return {...state, ...payload};
        case CONTINUE_TO_GAMEINAR:
            return {
                ...state, activityId: "",
                isActivityLaunched: false
            };
        case COMMON_DATA:
            return {...state, ...payload};
        case STORE_ACTIVITY_ID:
            return {...state, ...payload};
        case GAMEINAR_MESSAGE_ACTIONS:
            return {...state, ...payload};
        case GAMENAR_MIC_MUTEANDUNMUTE:
            return {...state, ...payload};
        default:
            return {...state};
    }
};

export default GameinarReducer;
