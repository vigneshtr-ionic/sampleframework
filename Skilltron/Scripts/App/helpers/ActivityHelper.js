const isActivityBeta = (activityType,user) =>{  

    switch(activityType){
        case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
            return user.getPlatformModuleConfiguration().isInteractivePPTFeatureBeta();
        case Skilltron.model.Activity.ActivityTypes.QUIZ_V2:
            return true;
        default:
            return false;
    }
}

//Trainer can change the activity order, either its not mandatory for the learners to follow the order (or) mandatory to follow the order but not consumed any activity
const canChangeActivityOrder = moduleData => !moduleData.maintainSequence || (moduleData.maintainSequence && !moduleData.isAnyModuleActivityConsumed());


export {isActivityBeta,canChangeActivityOrder};
