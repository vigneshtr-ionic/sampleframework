import { SET_IS_IMPERSONATED_USER,SET_IMPERSONATED_TIMER_VALUE, SET_CAN_SHOW_TIMER, SET_IMPERSONATED_USER_DETAILS, RESET_IMPERSONATED_STATE } from "./impersonatedUserActionTypes";

const setImpersonatedTimerValue = (payload) => {
    return {
        type: SET_IMPERSONATED_TIMER_VALUE,
        payload
    }
}

const setIsImpersonatedUser = (payload) => {
    return {
        type: SET_IS_IMPERSONATED_USER,
        payload
    }
}

const setImpersonatedUserDetails = (payload) => {
    return {
        type: SET_IMPERSONATED_USER_DETAILS,
        payload
    }
}

const setCanShowTimer = (payload) => {
    return {
        type: SET_CAN_SHOW_TIMER,
        payload
    }
}
const resetImpersonatedState = () => {
    return {
        type: RESET_IMPERSONATED_STATE
    }
}

export {
    setIsImpersonatedUser,
    setImpersonatedTimerValue,
    setCanShowTimer,
    setImpersonatedUserDetails,
    resetImpersonatedState
}
