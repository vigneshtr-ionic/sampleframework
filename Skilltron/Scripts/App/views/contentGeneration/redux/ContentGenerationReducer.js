import { SET_SHOW_CONTENT_GENERATION_OPTIONS, TOGGLE_BUTTON_RESOLUTION } from "./ContentGenerationActionTypes";
const initialState = {
    isFullContentGenerationButton: false,
    toShowContentGenerationOptions: true
}
const ContentGenerationReducer = (state = initialState, action) => {
    const {type, payload} = action
    switch (type) {
        case TOGGLE_BUTTON_RESOLUTION:
            return {...state, isFullContentGenerationButton:payload };
        case SET_SHOW_CONTENT_GENERATION_OPTIONS:
            return {...state, toShowContentGenerationOptions:payload };
        default:
            return state;
    }
};
export default ContentGenerationReducer;

