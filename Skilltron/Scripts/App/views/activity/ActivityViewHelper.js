import { isJSON } from "../../helpers/JsonHelper";
import QuizLearnerConsumption from "./quizV2/QuizLearnerConsumption";
import QuizTrainerAuthoring from './quizV2/QuizTrainerAuthoring';
import ModuleDueDateChecker from "../../components/widgets/ModuleDueDateChecker";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ActivityViewHelper = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        userContext: React.PropTypes.number,
        activityData: React.PropTypes.object,
        isHostedModule:React.PropTypes.bool,
        user: React.PropTypes.object,
        liveSessionId: React.PropTypes.number,
        onDone: React.PropTypes.func,
        saveAnalytics: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        forceActivityTracking: React.PropTypes.bool,
        onAttachmentSelection: React.PropTypes.func,
        onAttachmentCancel: React.PropTypes.func,
        defaultToAnalyticsMode: React.PropTypes.bool,
        subjectId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        moduleStatus: React.PropTypes.number,
        moduleAuthorUserId: React.PropTypes.number,
        isGoOneModule: React.PropTypes.bool,
        moduleType: React.PropTypes.number,
        isFirstActivity: React.PropTypes.bool,
        isEditable: React.PropTypes.bool,
        onAnalyticsClose: React.PropTypes.func,
        activityGroupFileType: React.PropTypes.string,
        activities: React.PropTypes.array,
        isReopened: React.PropTypes.bool,
        updateActivityData: React.PropTypes.func,
        setIsInFlashcardEditTheme: React.PropTypes.func,
        setShowVideoDragAlertIcon: React.PropTypes.func,
        batchNames: React.PropTypes.array,
        inValidateQuiz: React.PropTypes.func,
        showMandatoryActivityPopup: React.PropTypes.func,
        isValidQuizStructure: React.PropTypes.bool,
        moduleData: React.PropTypes.object, 
        isDueLockNeeded: React.PropTypes.bool,
        onQuizParticipantViewUnMount: React.PropTypes.func, 
        openSelectedActivity: React.PropTypes.func,
        showPopup:React.PropTypes.bool,
        selectedActivityToOpen: React.PropTypes.object, 
    },
    userActivePingTimer :null,

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isHostedModule:false,
            onDone: Utils.emptyFn,
            saveAnalytics: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            forceActivityTracking: false,
            onAttachmentCancel: Utils.emptyFn,
            onAttachmentSelection: Utils.emptyFn,
            onAnalyticsClose: Utils.emptyFn,
            isGoOneModule: false,
            moduleType: null,
            isFirstActivity: false,
            isEditable: false,
            activityGroupFileType: "",
            isReopened: false,
            updateActivityData: Utils.emptyFn,
            setIsInFlashcardEditTheme: Utils.emptyFn,
            setShowVideoDragAlertIcon: Utils.emptyFn,
            inValidateQuiz: Utils.emptyFn,
            isValidQuizStructure: true,
            batchNames: [],
            showMandatoryActivityPopup: Utils.emptyFn,
            moduleData: {},
            activities: [],
            completionDueDate: null,
            isDueLockNeeded: false,
        };
    },

    getInitialState: function () {
        return {
        isDuePassed: false
        }
    },

    canCloseActivity: function () {
        var canClose = true;
        var activityView = this.refs.activityComponent;
        if (this.props.activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ && activityView) {
            canClose = activityView.canProceedClosing();
        }
        return canClose;
    },

    componentDidMount : function (){
        if(this.props.userContext == Skilltron.app.AppHelper.UserContexts.SKILLMASTER || this.props.userContext && Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR){
            var userActivePingTimer = new Heuristix.PeriodicActionTimer({
                periodicAction: this.updateAdminState,
                scope: this,
                actionInterval: 120 // every 2 mins
            });
            userActivePingTimer.start();
            this.userActivePingTimer = userActivePingTimer;
        }
    },
    componentWillUnmount :function(){
        if(this.userActivePingTimer){
            this.userActivePingTimer.kill();
        }
    },
    updateAdminState : function (){
        var apiUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/users/ping");
        if(apiUrl){
            new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                headers: [{name: "access-token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            }).submitRequest();
        }
    },
    
    goToLandingPage: function () {
        window.history.go(-2);
    },

    checkDueDate: function () {
        this.setState({
            isDuePassed: true
        })  
    },

    render: function () {
        let due = moment(this.props.completionDueDate);
        var confirmationMessage = S.getLocaleText("skillDetailedView.activitiesView.dueLockMessage").format(due.format("MMM Do, YYYY [at] hh:mm A"));
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        const isILTModule = (this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM);
        var view;
        var isNew = this.props.activityData.isNew();
        var isDueLockNeededForModule = !this.props.moduleData?.isComplete && this.props.isDueLockNeeded && isLearner;
        var dueDateChecker =  isDueLockNeededForModule && <ModuleDueDateChecker
                                                            completionDueDate = {this.props.completionDueDate}
                                                            onDueDatePassed = {this.checkDueDate}
                                                            />
        var dueLockError = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                <SkilltronUI.util.CorporateUserConfirmationAlert
                                    messageText={confirmationMessage}
                                    yesButtonText={"common.okayButton"}
                                    displayNoButton={false}
                                    onSubmit={this.goToLandingPage}>
                                </SkilltronUI.util.CorporateUserConfirmationAlert>
                            </SkilltronUI.util.LocalizedOverlay>
        switch (this.props.activityData.activityType) {
            case Skilltron.model.Activity.ActivityTypes.QUIZ:
                view = isLearner ?
                (<div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>
                    {dueDateChecker}
                    <SkilltronUI.view.quiz.QuizParticipantView ctrCls={this.props.ctrCls}
                                                               user={this.props.user}
                                                               liveSessionId={this.props.liveSessionId}
                                                               onDone={this.props.onDone}
                                                               moduleId={this.props.moduleId}
                                                               isHostedModule={this.props.isHostedModule}
                                                               key={this.props.activityData.activityId}
                                                               quizId={this.props.activityData.activityId}
                                                               activityData={this.props.activityData}
                                                               onCancel={this.props.onCancel}
                                                               openSelectedActivity={this.props.openSelectedActivity}
                                                               showPopup={this.props.showPopup}
                                                               selectedActivityToOpen = {this.props.selectedActivityToOpen}
                                                               /> 
                                                               </div>)
                                                                :
                    <SkilltronUI.view.quiz.QuizView ctrCls={this.props.ctrCls}
                                                    user={this.props.user}
                                                    isFirstActivity={this.props.isFirstActivity}
                                                    ref={"activityComponent"}
                                                    onDone={this.props.onDone}
                                                    onCancel={this.props.onCancel}
                                                    onAnalyticsClose={this.props.onAnalyticsClose}
                                                    defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                                                    quizId={this.props.activityData.activityId}
                                                    key={this.props.activityData.activityId}
                                                    isPersonalized={this.props.activityData.isPersonalized}
                                                    isNew={isNew}
                                                    quizData={this.props.activityData}
                                                    isLearner={isLearner}
                                                    inValidateQuiz={this.props.inValidateQuiz}
                                                    isValidQuizStructure={this.props.isValidQuizStructure}
                                                    moduleId={this.props.moduleId}
                                                    activities={this.props.activities}
                                                    moduleType={this.props?.moduleType}
                                                    moduleStatus={this.props.moduleStatus}
                                                    showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}
                                                    getModuleActivities = {this.props?.getModuleActivities}
                    />;
                break;
            case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                view = (
                    <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                        {dueDateChecker}
                        <SkilltronUI.view.document.DocumentActivityView ctrCls={this.props.ctrCls}
                                                                       ref={"activityComponent"}
                                                                       isEditable={this.props.isEditable}
                                                                       forceActivityTracking={this.props.forceActivityTracking}
                                                                       user={this.props.user} isLearner={isLearner}
                                                                       onDone={this.props.onDone}
                                                                       isHostedModule={this.props.isHostedModule}
                                                                       moduleId={this.props.moduleId}
                                                                       onCancel={this.props.onCancel}
                                                                       defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                                                                       activity={this.props.activityData}
                                                                       documentActivityId={this.props.activityData.activityId}
                                                                       key={this.props.activityData.activityId}
                                                                       subjectId={this.props.subjectId}
                                                                       isPersonalized={this.props.activityData.isPersonalized}
                                                                       isNew={isNew}
                                                                       activityGroupFileType={this.props.activityGroupFileType}
                                                                       activities={this.props.activities}
                                                                       isReopened={this.props.isReopened|| isILTModule}
                                                                       moduleType={this.props?.moduleType}
                                                                       showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/></div>)
                break;
            case Skilltron.model.Activity.ActivityTypes.VIDEO:
                view =(
                    <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}> 
                         {dueDateChecker} 
                         <SkilltronUI.view.video.VideoActivityView ctrCls={this.props.ctrCls}
                                                                 ref={"activityComponent"}
                                                                 isEditable={this.props.isEditable}
                                                                 forceActivityTracking={this.props.forceActivityTracking}
                                                                 user={this.props.user} isLearner={isLearner}
                                                                 activity={this.props.activityData}
                                                                 onDone={this.props.onDone}
                                                                 defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                                                                 onCancel={this.props.onCancel}
                                                                 videoActivityId={this.props.activityData.activityId}
                                                                 key={this.props.activityData.activityId}
                                                                 isPersonalized={this.props.activityData.isPersonalized}
                                                                 duration={this.props.activityData.volume}
                                                                 subjectId={this.props.subjectId}
                                                                 moduleId={this.props.moduleId}
                                                                 isHostedModule={this.props.isHostedModule}
                                                                 isNew={isNew}
                                                                 activities={this.props.activities}
                                                                 isReopened={this.props.isReopened|| isILTModule}
                                                                 setShowVideoDragAlertIcon={this.props.setShowVideoDragAlertIcon}
                                                                 moduleType={this.props?.moduleType}
                                                                 showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/></div>);
                break;
            case Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO:
                view =(
                    <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                        {dueDateChecker}
                         <SkilltronUI.view.youtube.YoutubeActivityView
                    ctrCls={this.props.ctrCls}
                    isEditable={this.props.isEditable}
                    forceActivityTracking={this.props.forceActivityTracking}
                    user={this.props.user} isLearner={isLearner}
                    onDone={this.props.onDone}
                    moduleId={this.props.moduleId}
                    isHostedModule={this.props.isHostedModule}
                    onCancel={this.props.onCancel}
                    youtubeActivityId={this.props.activityData.activityId}
                    key={this.props.activityData.activityId}
                    isPersonalized={this.props.activityData.isPersonalized}
                    isNew={isNew}
                    activity={this.props.activityData}
                    moduleType={this.props?.moduleType}
                    showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/></div>)
                break;
            case Skilltron.model.Activity.ActivityTypes.WEBLINK:
                view = (
                    <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                        {dueDateChecker}
                        <SkilltronUI.view.weblink.WeblinkActivityView
                    ctrCls={this.props.ctrCls}
                    forceActivityTracking={this.props.forceActivityTracking}
                    user={this.props.user} isLearner={isLearner}
                    onDone={this.props.onDone}
                    moduleId={this.props.moduleId}
                    isHostedModule={this.props.isHostedModule}
                    onCancel={this.props.onCancel}
                    activity={this.props.activityData}
                    weblinkActivityId={this.props.activityData.activityId}
                    key={this.props.activityData.activityId}
                    isPersonalized={this.props.activityData.isPersonalized}
                    isNew={isNew}
                    moduleType={this.props?.moduleType}
                    showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/></div>)
                break;
            case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
                view =
                (
                    <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                        {dueDateChecker}
                        <SkilltronUI.view.interactive.InteractiveActivityView ctrCls={this.props.ctrCls}
                                                                          ref={"activityComponent"}
                                                                          isEditable={this.props.isEditable}
                                                                          isGoOneModule={this.props.isGoOneModule}
                                                                          forceActivityTracking={this.props.forceActivityTracking}
                                                                          user={this.props.user} isLearner={isLearner}
                                                                          onDone={this.props.onDone}
                                                                          saveAnalytics={this.props.saveAnalytics}
                                                                          onCancel={this.props.onCancel}
                                                                          batchNames={this.props.batchNames}
                                                                          moduleType={this.props.moduleType}
                                                                          activity={this.props.activityData}
                                                                          defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                                                                          interactiveActivityId={this.props.activityData.activityId}
                                                                          isPersonalized={this.props.activityData.isPersonalized}
                                                                          key={this.props.activityData.activityId}
                                                                          moduleId={this.props.moduleId}
                                                                          isHostedModule={this.props.isHostedModule}
                                                                          isNew={isNew}
                                                                          activities={this.props.activities}
                                                                          isReopened={this.props.isReopened || isILTModule}
                                                                          showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/></div>);
                break;
            case Skilltron.model.Activity.ActivityTypes.ASSIGNMENT:
                view = !isLearner ? 
                    <SkilltronUI.view.assignment.AssignmentActivityView
                        ctrCls={this.props.ctrCls}
                        moduleId={this.props.moduleId}
                        activity={this.props.activityData}
                        moduleStatus={this.props.moduleStatus}
                        moduleType={this.props.moduleType}
                        ref={"activityComponent"}
                        forceActivityTracking={this.props.forceActivityTracking}
                        user={this.props.user} isLearner={isLearner}
                        onDone={this.props.onDone}
                        onAttachmentSelection={this.props.onAttachmentSelection}
                        onAttachmentCancel={this.props.onAttachmentCancel}
                        assignmentId={this.props.activityData.activityId}
                        activityTitle={this.props.activityData.name}
                        defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                        key={this.props.activityData.activityId}
                        moduleAuthorUserId={this.props.moduleAuthorUserId}
                        subjectId={this.props.subjectId}
                        isPersonalized={this.props.activityData.isPersonalized}
                        isNew={isNew}
                        isEditable={this.props.isEditable}/> :
                        (
                            <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                                {dueDateChecker}
                                <SkilltronUI.view.assignment.LearnerAssignmentActivityView
                        ctrCls={this.props.ctrCls}
                        forceActivityTracking={this.props.forceActivityTracking}
                        onAttachmentSelection={this.props.onAttachmentSelection}
                        activityData={this.props.activityData}
                        onAttachmentCancel={this.props.onAttachmentCancel}
                        user={this.props.user}
                        isLearner={isLearner}
                        onDone={this.props.onDone} 
                        liveSessionId={this.props.liveSessionId}
                        assignmentId={this.props.activityData.activityId}
                        activityTitle={this.props.activityData.name}
                        key={this.props.activityData.activityId}
                        isNew={isNew}
                        moduleType={this.props?.moduleType}/> </div>);
                break;
            case Skilltron.model.Activity.ActivityTypes.FLASHCARD:
                var component = this.props.user.isFlashcardTemplateAvailable() ? SkilltronUI.view.FlashcardActivityCreationViewV2 : SkilltronUI.view.FlashcardActivityCreationView;
                view =( <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                              {dueDateChecker}
                              <SkilltronUI.view.FlashcardActivityCreationViewV2
                    ctrCls={this.props.ctrCls}
                    isEditable={this.props.isEditable}
                    forceActivityTracking={this.props.forceActivityTracking}
                    user={this.props.user}
                    isLearner={isLearner}
                    onDone={this.props.onDone}
                    onCancel={this.props.onCancel}
                    defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                    isPersonalized={this.props.activityData.isPersonalized}
                    key={this.props.activityData.activityId}
                    activity={this.props.activityData}
                    moduleId={this.props.moduleId}
                    isHostedModule={this.props.isHostedModule}
                    activityId={this.props.activityData.activityId}
                    updateActivityData={this.props.updateActivityData}
                    setIsInFlashcardEditTheme={this.props.setIsInFlashcardEditTheme}
                    activities={this.props.activities}
                    isNew={isNew}
                    moduleType={this.props?.moduleType}
                    showMandatoryActivityPopup={this.props.showMandatoryActivityPopup}/> </div>);
                break;
            case Skilltron.model.Activity.ActivityTypes.QUIZ_V2:

                if(isLearner){
                    let moduleInfo = {
                        moduleId: this.props.moduleId,
                        moduleType: this.props.moduleType,
                        selectedActivityId: this.props.activityData.activityId
                    }
                    view =( <div className={"module-activity-view " + this.props.ctrCls || "v-span-viewport-below-top-bar"}>  
                                {dueDateChecker} <QuizLearnerConsumption user={this.props.user} 
                            userContex={this.props.userContext}
                            isHostedModule={this.props.isHostedModule}
                            moduleId={this.props.moduleId}
                            activityId={this.props.activityData.activityId}
                            onDone={this.props.onDone}
                            moduleInfo={moduleInfo}
                            /> </div>)
                }
                    
                else {

                    const { 
                        name: moduleName = "", 
                        description = "", 
                        moduleImageUrl = "",
                        moduleType,
                        moduleId 
                    } = this.props.moduleData;
    
                    const { name: activityName = "", activityId } = this.props.activityData;

                    var moduleInfo = {
                        moduleName: moduleName,
                        moduleDescription: description,
                        moduleImage: moduleImageUrl,
                        quizName: activityName,
                        moduleType: moduleType,
                        moduleId: moduleId,
                        selectedActivityId: activityId
                    }

                    const validActivitesForGenAI = this.props.activities
                        .filter(activity => {
                            let activityParsingStatus = isJSON(activity.metaInformation) ? JSON.parse(activity.metaInformation)?.activityParsingStatus : null;
                            let isVideoActivityWithLimt = activity.activityType == Skilltron.model.Activity.ActivityTypes.VIDEO && activity.volume <= Skilltron.model.FileProcessing.VideoLimitForParserInMts;
                            let isDocumentActivityWithLimit = activity.activityType == Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD && activity.volume <= Skilltron.model.FileProcessing.DocumentLimitForParserInCount
                                return activity.isValid 
                                    && Skilltron.model.Activity.GenAiSupportedActivities.contains(activity.activityType)
                                    && Skilltron.model.FileProcessing.SupportedParserFileExtension.contains(activity.documentFileExtension.replace('.','')) 
                                    && (isVideoActivityWithLimt || isDocumentActivityWithLimit)
                            }
                        )
                        .groupBy(activity => activity.groupId)
                        .map(groupedActivity => groupedActivity.values.find(activity => activity.contentLanguage == "en") || groupedActivity.values[0])
                        .sort((first, second) => first.activityOrder - second.activityOrder);

                    const isModulePublished = !this.props.moduleData?.isClassRoomModule() && !this.props.moduleData?.isDraft();
                    view = <QuizTrainerAuthoring user={this.props.user}
                            userContext={this.props.userContext}
                            quizData={this.props.activityData}
                            onClose={this.props.onCancel}
                            onDone={this.props.onDone}
                            moduleInfo={moduleInfo}
                            activitiesListForGenAI={validActivitesForGenAI}
                            isModulePublished={isModulePublished}
                            defaultToAnalyticsMode={this.props.defaultToAnalyticsMode}
                            />
                        } 
                break;
            default:
                view =
                    <div>{S.getLocaleText("lessonPlanningView.lessonCreation.invalidViewActivityType").format(this.props.activityData.activityType)}</div>;
                break;

        }
        if(this.state.isDuePassed){
            return dueLockError;
        }
        else{
            return view;
        }
    }
});
