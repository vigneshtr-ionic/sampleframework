
import { UniversalFeedbackWeb } from "../components/inputcontrols/UniversalFeedbackWeb";
const openFeatureFeedback = function (appUser, userContext, eventName, canHideLoadingMask = true) {
    let featureFeedbackRef=null;
    let event;
    const setAppRef = function (appRef)
    {
        featureFeedbackRef = appRef;
        featureFeedbackRef?.open();
    }
    let events = JSON.parse(sessionStorage.getItem("user-events"));
    if(events)
    {
        const currentEvent = events?.find(event => event.eventName === eventName);
        event = currentEvent !== undefined ? currentEvent : null;
    }
    let featureFeedbackConfigs = {
        eventName,
        userEvents: event || null,
        isFeatureFeedback: true
    };
    Skilltron.app.AppHelper.showUserAlert({
        messageText: ( 
            <UniversalFeedbackWeb 
                      user={appUser} 
                      userContext={userContext}
                      featureFeedbackConfigs = {featureFeedbackConfigs}
                      isCustomTrigger={true}
                      setUniversalFeedbackRef = {setAppRef}
                      onClose={Skilltron.app.AppHelper.hideUserAlert}
            />
       ),
       canHideLoadingMask
    })
};

export {openFeatureFeedback}