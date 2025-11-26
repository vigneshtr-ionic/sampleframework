import { SET_IS_IMPERSONATED_USER, SET_IMPERSONATED_TIMER_VALUE, SET_CAN_SHOW_TIMER, SET_IMPERSONATED_USER_DETAILS, RESET_IMPERSONATED_STATE } from "../../actions/impersonatedUser/impersonatedUserActionTypes";

const initialState = {
    isImpersonatedUser: false,
    impersonatedTimerValue: null,
    impersonatedUsername:null,
    accessTokenGeneratedOn:null,
    accessTokenExpiry:null,
    canShowTimer:false
}

const impersonatedUserReducer = (state = initialState, action) => {
    const { type, payload } = action

    switch (type) {
        case SET_IS_IMPERSONATED_USER:
        case SET_IMPERSONATED_TIMER_VALUE:
        case SET_IMPERSONATED_USER_DETAILS:
        case SET_CAN_SHOW_TIMER:
            return { ...state, ...payload }
        case RESET_IMPERSONATED_STATE:
            return { ...initialState }
        default:
            return { ...state };
    }
};

export default impersonatedUserReducer;
