import { COMMON_DATA, END_SESSION, GAMEINAR_MESSAGE_ACTIONS, GAMENAR_MIC_MUTEANDUNMUTE, JOIN_SESSION, MAXIMIZE_SESSION, MINIMIZE_SESSION, SPEECH_TRANSLATION, STORE_ACTIVITY_ID } from "./GameinarActionTypes"

export const commonDataload = (payload) => {
    return (dispatch)=> dispatch({type: COMMON_DATA, payload})
}
export const muteAndunmutegamenar = (payload) => {
    return (dispatch)=> dispatch({type: GAMENAR_MIC_MUTEANDUNMUTE, payload})
}
export const loadAllData = (payload) => {
    return (dispatch)=> dispatch({type: JOIN_SESSION, payload})
}
export const maximizeGaminarsession = (data) => {
    return (dispatch) => dispatch({type: MAXIMIZE_SESSION, payload: {isLearner: data}})
}
export const minimizeSession = (data) => {
    return (dispatch) => dispatch({type: MINIMIZE_SESSION, payload: data})
}
export const endSession = (data) => {
    return (dispatch) => dispatch({type: END_SESSION})
}
export const storeLaunchedActivityId = (payload) => {
    return (dispatch)=> dispatch({type: STORE_ACTIVITY_ID, payload})
}
export const gameinarReceiveActions = (payload) => {
    return (dispatch)=> dispatch({type: GAMEINAR_MESSAGE_ACTIONS, payload})
}
export const translationReceived = (payload) => {
    return (dispatch)=> dispatch({type: SPEECH_TRANSLATION, payload})
}
