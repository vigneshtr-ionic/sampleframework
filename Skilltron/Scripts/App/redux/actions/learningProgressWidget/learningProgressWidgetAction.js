import { SET_LEARNINGPROGRESS_WIDGET_DATA } from "./learningProgressWidgetActionTypes";

const setLearningProgressWidgetData = (payload) => {
    
    return {
        type: SET_LEARNINGPROGRESS_WIDGET_DATA,
        payload
    }
}
export {
    setLearningProgressWidgetData
}
