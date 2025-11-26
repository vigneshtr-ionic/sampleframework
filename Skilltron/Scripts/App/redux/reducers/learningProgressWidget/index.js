import { SET_LEARNINGPROGRESS_WIDGET_DATA } from "../../actions/learningProgressWidget/learningProgressWidgetActionTypes";


const initialState = {
    fromTimePeriod:null,
    toTimePeriod: null,
    selectedFilterValue:null
}

const learningProgressWidgetReducer = (state = initialState, action) => {
    
    const { type, payload } = action
    
    switch (type) {
        case SET_LEARNINGPROGRESS_WIDGET_DATA:
            return { ...state, ...payload }
        default:
            return { ...state };
    }
};

export default learningProgressWidgetReducer;
