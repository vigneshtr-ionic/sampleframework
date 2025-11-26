import { CAPTION_HANDLER, SPEECH_TRANSLATION } from "./GameinarActionTypes";


const initialState = {
    isConversationDisplay:false,
    conversation:[]
}
const GameinarTranslationReducer = (state = initialState, action) => {
    const {type, payload} = action
    switch (type) {
        case SPEECH_TRANSLATION:
            return {...state,conversation:[...payload]};
        case CAPTION_HANDLER:
            return {...state,isConversationDisplay:payload};
        default:
            return state;
    }
};

export default GameinarTranslationReducer;
