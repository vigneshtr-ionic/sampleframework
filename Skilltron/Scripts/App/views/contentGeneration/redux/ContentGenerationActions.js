import { SET_SHOW_CONTENT_GENERATION_OPTIONS, TOGGLE_BUTTON_RESOLUTION } from "./ContentGenerationActionTypes"

/**
 * Dispatches an action to update the state with the button resolution.
 * @param {Boolean} data - A boolean value representing the button resolution.
 * @returns {Function} A function that dispatches an action to update the state.
 */
export const toggleButtonResolution = (data) => {
    return (dispatch) => dispatch({type: TOGGLE_BUTTON_RESOLUTION, payload: data});
}

/**
 * Dispatches an action to update the state with the content generation options.
 * @param {Boolean} data - A boolean value representing the content generation options.
 * @returns {Function} A function that dispatches an action to update the state.
 */
export const setShowContentGenerationOptions = (data) => {
    return (dispatch) => dispatch({type: SET_SHOW_CONTENT_GENERATION_OPTIONS, payload: data});
}
