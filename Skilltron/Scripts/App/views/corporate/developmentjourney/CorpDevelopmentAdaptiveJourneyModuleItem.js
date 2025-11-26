import { isEqual } from 'lodash';
import { downloadCertificate } from "../../../helpers/CertificateHelper";
import { checkIsEvaluationInProgress } from "../../../helpers/JourneyHelper";
import LearnerNavigationHelper from "../../../helpers/Learner/LearnerNavigationHelper";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../../model/microExperience/MicroExperiencePostMessageType";
import OJT_TYPE from "../../../model/microExperience/OjtType";
import MicroExperienceExternalPageView from "../microExperience/MicroExperienceExternalPageView";
import StandardJourneyElementCard from './StandardJourneyElementCard';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentAdaptiveJourneyModuleItem = React.createClass({

    propTypes: {
        journeyData: React.PropTypes.object.isRequired,
        liveConfig: React.PropTypes.object,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onTriggerUpdate: React.PropTypes.func,
        onElementUpdate: React.PropTypes.func,
        isExpandedView: React.PropTypes.bool,
        onExpansionChange: React.PropTypes.func,
        isViewAllScreen: React.PropTypes.bool,
        canLockAllModules: React.PropTypes.bool,
        onUpdateEvaluationRunForJourney: React.PropTypes.func,
        currentOpenJourney: React.PropTypes.number,
        isLearningItemsLoaded: React.PropTypes.bool,
        isDashboardView: React.PropTypes.bool
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);

        this.getCurvePath(false);
        $("#corp-journey-curve").children(":first").animate({
            scrollLeft: 0
        });
        if(!this.props.isLearningItemsLoaded && !this.props.journeyData.isDataFetched && (!this.props.isViewAllScreen || this.props.currentOpenJourney === this.props.journeyData.journeyId)){
            
            this.props.onTriggerUpdate(this.props.journeyData.journeyId);
        }
        this.setState({
            isJourneyDateFetched: this.props.journeyData.isDataFetched
        })
        if(this.props.journeyData.journeyUserMetaData)
        {
            var journeyUserMetaObject = JSON.parse(this.props.journeyData.journeyUserMetaData);
            if(journeyUserMetaObject.webhookResponse === "Submitted"){
                 var surveyArray = sessionStorage.getItem('submittedSurveys');
                 var updatedSurveyArray = surveyArray ? JSON.parse(surveyArray) : [];
                 updatedSurveyArray = updatedSurveyArray?.filter((item)=> item !== this.props.journeyData.surveyId);
                 sessionStorage.setItem('submittedSurveys',JSON.stringify(updatedSurveyArray));
            }
        }

    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);
    },

    componentWillReceiveProps: function(nextProps){
        var isDataFetched = nextProps.journeyData.isDataFetched !== this.state.isJourneyDateFetched;
        var isPersonlisedJourney = nextProps?.journeyData?.isAdaptiveJourney();
        var skillDataFetched = nextProps?.journeyData?.personalizedLearningItems?.skills;
        var currentSkills = this.state.skills;
        var isSkillModified = isPersonlisedJourney && skillDataFetched && !(isEqual(skillDataFetched, currentSkills));
        if(isDataFetched || isSkillModified){
            this.getCurvePath(false);
            this.setState({
                isJourneyDateFetched: this.props.journeyData.isDataFetched,
                skills: skillDataFetched || []
            })
        }
        if(!this.props.isLearningItemsLoaded && this.props.isViewAllScreen && !this.props.journeyData.isDataFetched && nextProps.currentOpenJourney === this.props.journeyData.journeyId){            
            this.props.onTriggerUpdate(this.props.journeyData.journeyId);
        }
    },

    getDefaultProps: function () {
        return {
            user: {},
            onElementUpdate: Utils.emptyFn,
            isExpandedView: false,
            onTriggerUpdate: Utils.emptyFn,
            isViewAllScreen: false,
            canLockAllModules: false,
            checkUserCompletionForEvaluation:Utils.emptyFn,
            onUpdateEvaluationRunForJourney: Utils.emptyFnf,
            isLearningItemsLoaded: false,
            isDashboardView: false
        }
    },

    getInitialState: function () {
        return {
            curveParams: {},
            assignmentConfirmation: false,
            currentJourneyElement: null,
            showSkillDetails: false,
            selectedModules: [],
            isExpandedView: false,
            currentTargetPosition: {},
            isJourneyDateFetched: false,
            openIframe: false,
            skills: [],
            selectedSkill: {}
        }
    },

    getCurvePath: function (isExpanded) {
        if (this.props.journeyData) {
            var pathDirections = [];
            var circlePoints = [];
            var datePoints = [];
            var j = 0;
            var circlePointsClassName = [];
            var itemsToShow = this.getPersonalizedItemsToShow(isExpanded);
            var curveWidth = itemsToShow.length * 300;
            var dripDateTopPosition = this.props.isDashboardView ? 95 :75;
            var circlePosistioninDashboardFullScreen = this.props.isDashboardView && this.props.isViewAllScreen ? 70 : 0;
            var tickSvgPath = (
                <path
                    d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z"
                    transform="translate(0.2 0)"
                    fill={"#fff"}/>
            );
            for (var i = 0; i < itemsToShow.length * 2; i++) {
                var cx = 0;
                var cy = 0;
                var sub = this.props.isViewAllScreen ? 70 : 0;// for view all screen to place status circles at left edge
                if (i === 0) {
                    cx = 130;
                    cy = this.props.isViewAllScreen ? 50 : 160;
                } else if (i % 2 === 0) {
                    cx = (i * 130) + 130;  // points are placed with a horizontal-gap of 130px (130 = half the width of a module item + paddding)
                    cy = this.props.isViewAllScreen ? 50 : Math.floor(Math.random() * (180 - 140 + 1) + 140); // 180,140 - max and min for y coordinate
                } else {
                    var xmax = i * 130 + 130
                    var xmin = pathDirections[i - 1].x + 30;
                    var ymax = 180;
                    var ymin = 140;
                    cx = Math.floor((Math.random() * (xmax - xmin)) + xmin);
                    cy = this.props.isViewAllScreen ? 50 : Math.floor((Math.random() * (ymax - ymin)) + ymin);
                }
                /*                cx = (i) * 120 + 120;  // points are placed with a horizontal-gap of 120px (120 = half the width of a module item + paddding)
                                cy = Math.floor(Math.random()*(140-130+1)+130); // 140,130 - max and min for y coordinate*/
                var currJourneyElement = itemsToShow[j];

                var isLocked = false;
                // if (this.props.journeyData.isDripJourney()) {
                //     isLocked = this.checkIfModuleIsLocked(currJourneyElement)
                // }

                if (i % 2 === 0) {
                    if (currJourneyElement.itemType && currJourneyElement.itemType === 7) {
                        // circlePoints.push(<circle cx={cx-sub} cy={cy} r={"10"} key={i} className={"not-started"}
                        //                           strokeWidth="2"/>);
                        var fill = "#c92434";
                        var instyle1 = {
                            transform: "translate({0},{1}) {2}".format((cx - sub - 15) + "px", cy - 15 + "px", Skilltron.app.AppHelper.isRtl() ? "scaleX(-1)" : "")
                        };
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        };
                        circlePoints.push(
                            <g style={instyle1} key={i}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)" fill={fill}/>
                                    {tickSvgPath}
                                </g>

                            </g>
                        );
                        circlePointsClassName.push("not-started");
                    } else if (currJourneyElement.itemType === 1 && currJourneyElement.isComplete || (currJourneyElement.itemType === 5 && currJourneyElement.isCompleted) || (currJourneyElement.itemType === 2 && currJourneyElement.isCompleted)) {
                        var xPosition = cx - 13 - sub;
                        if (Skilltron.app.AppHelper.isRtl()) {
                            xPosition += 29; // Since we are flipping, adding back icon's width
                        }
                        var instyle1 = {
                            transform: "translate({0},{1}) {2}".format((xPosition + circlePosistioninDashboardFullScreen) + "px", (cy - 16) + "px", Skilltron.app.AppHelper.isRtl() ? "scaleX(-1)" : "")  //13,16 - values to be reduced from x and y, inorder toplace the circle in the path
                        }
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        }
                        
                        var instyle3 = { // Added for CalendarView of Drip Flow
                            left: this.props.isViewAllScreen ? (xPosition + 40 + circlePosistioninDashboardFullScreen) : (xPosition - 20) + "px",
                            top: (this.props.isViewAllScreen ? cy - 18 : cy - dripDateTopPosition) + "px"
                        }
                        circlePoints.push(
                            <g style={instyle1} key={i}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)" fill={"#00b37d"}/>
                                    <path
                                        d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z"
                                        transform="translate(0.2 0)" fill={"#fff"}/>
                                </g>

                            </g>
                        )

                        if (this.props.journeyData.isDripJourney() && currJourneyElement.itemType !== 2) {
                            datePoints.push(
                                <CalendarDay isFullScreen={this.props.isViewAllScreen}
                                             day={this.props.journeyData.publishedOn}
                                            //  daysToCalculate={currJourneyElement.launchDay} instyle={instyle3} key={i}/>
                                             daysToCalculate={this.props.journeyData.personalizedLearningItems.learningItems[j].launchDay} instyle={instyle3} key={i}/>
                            )
                        }

                        circlePointsClassName.push("completed");
                        // <circle cx={cx} cy={cy} r={"15"} className={"completed"} strokeWidth="2"></circle>
                    } else if (currJourneyElement.itemType === 1||currJourneyElement.itemType === 5) {
                        var cls = isLocked ? "locked plane" : "plane";
                        if(this.props.journeyData.isDripJourney()){
                            //if launchdate is greater than today date show red tick
                            var dateToShow = moment(this.props.journeyData.publishedOn).add(this.props.journeyData.personalizedLearningItems.learningItems[j].launchDay-1, "days");
                            if(moment().isAfter(dateToShow, 'day')){
                                cls="not-started plane";
                            }
                        }
                        else if(!isLocked){
                            cls = "not-started";
                        }
                        if (this.isInProgress(currJourneyElement) || (currJourneyElement?.eSignatureMapped && currJourneyElement?.pendingWithESign && currJourneyElement.completionPercentage === 100)) {
                            cls = "in-progress";
                        }

                        var instyle1 = {
                            transform: "translate({0},{1}) {2}".format((cx - 13 - sub + circlePosistioninDashboardFullScreen) + "px", (cy - 16) + "px", Skilltron.app.AppHelper.isRtl() ? "scaleX(-1)" : "")  //13,16 - values to be reduced from x and y, inorder toplace the circle in the path
                        }
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        }

                        var instyle3 = { // Added for CalendarView of Drip Flow
                            left: this.props.isViewAllScreen ? (cx - 13 - sub + 40 + circlePosistioninDashboardFullScreen) : (cx - 13 - sub - 20) + "px",
                            top: (this.props.isViewAllScreen ? cy - 18 : cy - dripDateTopPosition) + "px"
                        }
                        circlePoints.push(
                            <g style={instyle1} key={i} className={cls}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)"/>
                                    <path
                                        d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z"
                                        transform="translate(0.2 0)" fill={"#fff"}/>
                                </g>

                            </g>
                        )

                        if (this.props.journeyData.isDripJourney() && currJourneyElement.itemType !== 2) {
                            datePoints.push(
                                <CalendarDay isFullScreen={this.props.isViewAllScreen}
                                             day={this.props.journeyData.publishedOn}
                                            //  daysToCalculate={currJourneyElement.launchDay} instyle={instyle3} key={i}/>
                                            daysToCalculate={this.props.journeyData.personalizedLearningItems.learningItems[j].launchDay} instyle={instyle3} key={i}/>
                            )
                        }
                        circlePointsClassName.push(cls);
                    } else {
                        var placeCircleAtCentre = this.props.isViewAllScreen && currJourneyElement.itemType === 3 ? 65 : 0;
                        var cls = "plane";
                        var instyle1 = {
                            transform: "translate({0},{1}) {2}".format((cx - 13 - sub + placeCircleAtCentre + circlePosistioninDashboardFullScreen) + "px", (cy - 16) + "px", Skilltron.app.AppHelper.isRtl() ? "scaleX(-1)" : "")  //13,16 - values to be reduced from x and y, inorder toplace the circle in the path
                        }
                        var instyle2 = {
                            transform: "scale(1.5,1.5)"
                        }

                        var instyle3 = { // Added for CalendarView of Drip Flow
                            left: this.props.isViewAllScreen ? (cx - 13 - sub + placeCircleAtCentre + 40 + circlePosistioninDashboardFullScreen) : (cx - 13 - sub + placeCircleAtCentre - 20) + "px",
                            top: (this.props.isViewAllScreen ? cy - 18 : cy - dripDateTopPosition) + "px"
                        }
                        circlePoints.push(
                            <g style={instyle1} key={i} className={cls}>
                                <g style={instyle2}>
                                    <path d="M9.5,0A9.6,9.6,0,1,0,19,9.7V9.5A9.6,9.6,0,0,0,9.5,0Z"
                                          transform="translate(0.2 0)"/>
                                    <path
                                        d="M15.9,6.7,8.8,13.8a1.2,1.2,0,0,1-1.4,0L3.1,9.5a1.1,1.1,0,0,1,.2-1.4.9.9,0,0,1,1.2,0l3.6,3.6,6.4-6.4C15.4,4.4,16.7,5.8,15.9,6.7Z"
                                        transform="translate(0.2 0)" fill={"#fff"}/>
                                </g>

                            </g>
                        )
                        // Survey
                        if (this.props.journeyData.isDripJourney() && currJourneyElement.itemType !== 2) {
                            datePoints.push(
                                <CalendarDay isFullScreen={this.props.isViewAllScreen}
                                             day={this.props.journeyData.publishedOn}
                                             daysToCalculate={this.props.journeyData.personalizedLearningItems.learningItems[j].launchDay} instyle={instyle3} key={i}/>
                            )
                        }
                        circlePointsClassName.push(cls);
                    }
                    j++;
                }

                pathDirections.push({
                    x: cx,
                    y: cy
                });
            }
            ;
            var curveParams = {
                pathDirections: pathDirections,
                circlePoints: circlePoints,
                datePoints: datePoints,
                curveWidth: curveWidth
            }
            this.setState({
                curveParams: curveParams,
                circlePointsClassName: circlePointsClassName,
                showSkillDetails: false,
                triggerUpdate: false
            })
        }
    },

    render: function () {
        if(!this.state.isJourneyDateFetched){
            var loadingMsg = S.getLocaleText("skillDetailedView.journey.loadingJourney")
            return <div className="loading-journey text-center center-message">
                        <div className="loading-spinner"/>
                        {loadingMsg}
                    </div>
        }
        if ((!this.props.journeyData.isAdaptiveJourney() && this.state.curveParams.pathDirections) || (this.state.curveParams.pathDirections?.length > 0 && this.props.journeyData.isAdaptiveJourney())) {
            var items = [];
            var curvePath = "M20,130"; // starting point of curve
            var lastPointOfCyclist = 0;
            var flag = true;
            //itemsToShow - modules in a journey
            var itemsToShow = this.getPersonalizedItemsToShow(this.state.isExpandedView);
            var me = this;
            var skillCount = 1;
            var isIntialLockforRigid = false;
            var topHeightAdjust = this.props.isDashboardView ? 30 : 68;
            itemsToShow.forEach(function (item, i) {
                //Assign Top,Left Positions Based on itemType
                var left = this.state.curveParams.pathDirections[i * 2]?.x - 105; //absolute positioning of module items near the path points;
                var top = this.props.isViewAllScreen ? 90 : this.state.curveParams.pathDirections[i * 2]?.y + topHeightAdjust;
                if (item.itemType === 3) {
                    top = this.props.isViewAllScreen ? 120 : top + 29;
                    left = left + 15;
                } else if (item.itemType === 2) {
                    top = top + 15;
                } else if (item.itemType === 4) {
                    top = this.props.isViewAllScreen ? 90 : top - 125;
                    left = left + 20;
                }
                else if (item.itemType === 7) {
                    top = this.props.isViewAllScreen ? 90 : top;
                }
                var inStyle = Object.assign({}, {top: top});
                if (Skilltron.app.AppHelper.isRtl()){
                    inStyle.right = left;
                }
                else{
                    inStyle.left = left;
                }

                var isLocked = false;
                if (this.props.journeyData.isDripJourney()) {
                    // isLocked = this.checkIfModuleIsLocked(item)
                    isLocked = this.checkIfModuleIsLocked(this.props.journeyData.personalizedLearningItems.learningItems[i]);
                }else if(this.props.journeyData.isRigidJourney()){
                    //Check if Rigid Journey Modules need to be locked
                    //learningItems.length
                    if ( i > 0) {
                        if(isIntialLockforRigid){
                            isLocked = true;
                        }
                        else{
                            //Find id of the current module based on the learningItems array
                            var id = this.props.journeyData.personalizedLearningItems.learningItems[i-1].id;
                            var previousModule;
                            // Find the previous module based on artefact array
                            if(this.props.journeyData.personalizedLearningItems.learningItems[i-1].learningItemType===Skilltron.model.Journey.LearningItemType.ARTIFACTS){
                                previousModule=this.props.journeyData.personalizedLearningItems.artifacts.find(function(art){ return art.moduleId === id});
                            }else if(this.props.journeyData.personalizedLearningItems.learningItems[i-1].learningItemType===Skilltron.model.Journey.LearningItemType.EVALUATION){
                                var metaData = this.props.journeyData.personalizedLearningItems.learningItems[i-1].metaData;
                                var evaluationRunId = metaData != "" ? JSON.parse(metaData)?.evaluationRunId : null;
                                previousModule=this.props.journeyData.personalizedLearningItems.evaluations.find(function(evl){return evl.evaluationId === parseInt(id) && evl.evaluationRunId === evaluationRunId})
                            }
                            else if(this.props.journeyData.personalizedLearningItems.learningItems[i-1].learningItemType === Skilltron.model.Journey.LearningItemType.OJT){
                                previousModule = this.props.journeyData.personalizedLearningItems.ojts.find(function(ojt){return ojt.ojtId == id});
                            }
                            else{
                            // Find the previous module based on modules array
                                previousModule=this.props.journeyData.personalizedLearningItems.modules.find(function(mod){return mod.moduleId===parseInt(id)})
                            }
                           // Based on previous module isComplete we set the next module isLocked
                           if(this.props.journeyData.personalizedLearningItems.learningItems[i-1].learningItemType === Skilltron.model.Journey.LearningItemType.EVALUATION){
                                if(!previousModule){
                                    isLocked = true;
									isIntialLockforRigid = true;
                                }
                               else if(previousModule?.is360DegreeFeedback() || previousModule?.isStandaloneFeedback()){
                                   isLocked = !previousModule.isCompleted;
                                   isIntialLockforRigid = !previousModule.isCompleted;
                                }
                            }
                            else if (previousModule) {
                                isLocked = !previousModule.isComplete;
                                isIntialLockforRigid = !previousModule.isComplete;
                            }
                        }
                    }

                    if(!isLocked && this.props.journeyData.personalizedLearningItems.learningItems?.[i]?.learningItemType === Skilltron.model.Journey.LearningItemType.OJT){
                        var currentElementId = this.props.journeyData.personalizedLearningItems.learningItems[i].id;
                        var currentOJT = this.props.journeyData.personalizedLearningItems.ojts.find(function(ojt){return ojt.ojtId == currentElementId});
                        if(currentOJT && !currentOJT.isEnrolled && currentOJT.mentorId !== 0){
                            var param = {
                                journeyId: this.props.journeyData.journeyId,
                                ojtId: currentOJT.ojtId,
                                evaluationId: currentOJT.evaluationId,
                                evaluationType: 5,
                                isAssigned: false,
                                evaluationRunId: currentOJT.evaluationRunId
                            }
                            this.pushOjtToMentor(param);
                        }
                    }

                }
                // update cyclist position for evaluations based on evaluation completion
                if(this.props.journeyData.personalizedLearningItems.evaluations[i]){
                    var evaluationStatus=this.props.checkUserCompletionForEvaluation(this.props.journeyData.personalizedLearningItems.evaluations[i]);
                    if(evaluationStatus===true){
                        lastPointOfCyclist++;
                    }
                }
                if (item.itemType === 1) {
                    if (flag && item.isComplete) {
                        lastPointOfCyclist++;
                    } else if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }

                    var isReopened = false;
                    if (item.moduleState === Skilltron.model.skill.SkillModule.States.REOPENED || (item.moduleMeta && item.moduleMeta.isReopened)) {
                        isReopened = true;
                    }
                    var msg = "";
                    //Item Not Completed
                    if (!item.isComplete) {
                        if (this.isInProgress(item)) {
                            if (item.isArtifact()) {
                                msg = S.getLocaleText("skillDetailedView.journey.continueLearning");
                            } else if (item.isMOOCMOdule() && item.completionPercentage === 1) {
                                msg = S.getLocaleText("skillDetailedView.journey.awaitingStatusMsg")
                            } else if (item.completionPercentage > 0) {
                                msg = S.getLocaleText("skillDetailedView.journey.continueLearning");
                            } else {
                                msg = S.getLocaleText("skillDetailedView.journey.start");
                            }
                        } else {
                            msg = S.getLocaleText("skillDetailedView.journey.start")
                        }
                    }

                    if (item.learningItemType !== Skilltron.model.Journey.LearningItemType.EVALUATION) {
                        const ModuleComponent = this.props.isDashboardView && !this.props.journeyData.isAdaptiveJourney() ? StandardJourneyElementCard : SkilltronUI.view.corporate.developmentjourney.JourneyModuleCard;
                        items.push(
                            <ModuleComponent
                                key={"{0}-{1}".format(item.moduleId || item?.ojtId, item.moduleType)}
                                module={item} 
                                element={item}
                                onClickModule={this.onClickModule.bind(null, item)}
                                isStandardJourney={!this.props.journeyData.isAdaptiveJourney()}
                                isDripJourney={this.props.journeyData.isDripJourney()}
                                isViewAllScreen={this.props.isViewAllScreen}
                                isLocked={isLocked || this.props.canLockAllModules}
                                inStyle={inStyle}
                                user={this.props.user}
                                />
                        );
                    } else {
                        items.push(this.renderEvaluationCard(inStyle, item, isLocked))
                    }
                } else if (item.itemType === 2) {
                    if (flag) {
                        var cycleListCountToAdd = item.isCompleted ? 2 : 1;
                        lastPointOfCyclist = lastPointOfCyclist + cycleListCountToAdd;
                        flag = false;
                    }
                    var morModulesCls = !this.props.journeyData.isAdaptiveJourney() ? "standard-journey" : "adaptive-journey"
                    items.push(<div className={"more-modules-count {0}".format(morModulesCls)} style={inStyle}
                                    onClick={this.getExpandedView.bind(null, true)}>
                        <div className={"mod-1"}></div>
                        <div className={"mod-2"}></div>
                        <div
                            className={"mod-3"}>{S.getLocaleText("skillDetailedView.journey.moreLearning").format(item.count)}</div>
                    </div>)
                } else if (item.itemType === 4) {
                    if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }
                    items.push(this.renderRecommendedSkills(inStyle))
                }
                //Feedback
                else if (item.itemType === 5) {
                    if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }
                    items.push(this.renderEvaluationCard(inStyle, item, isLocked))
                }
                else if (item.itemType === 7) {
                    if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }
                    items.push(this.renderTakeSurveyBtn(inStyle));
                }
                else {
                    if (flag) {
                        lastPointOfCyclist++;
                        flag = false;
                    }
                    var bgStyle = {};
                    bgStyle["background-image"] = "url('{0}')".format(item.skillImageUrl);
                    items.push(<div className={"recommended-skill-ctr"} style={inStyle}>
                        <div className={"recommended-skill-count-ctr"}>
                            <div className={"recommended-skill-name"}>
                                {S.getLocaleText("skillDetailedView.journey.recommendedSkill").format(skillCount)}
                            </div>
                            <div className={"info-ctr"} onMouseEnter={this.setCurrentDivPosition}>
                                <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                                <div className={"permission-ctr"} style={this.props.isViewAllScreen ? {
                                    position: 'fixed',
                                    top: this.state.currentTargetPosition.top || 0,
                                    left: this.state.currentTargetPosition.left || 0,
                                    right: this.state.currentTargetPosition.right || 0
                                } : {}}>
                                    {S.getLocaleText("skillDetailedView.journey.recommendedInfo")}
                                </div>
                            </div>
                        </div>
                        <div className={"skill-balloon"} style={bgStyle}>
                            <div className={"overlay-ctr"}></div>
                            <div className={"content-container"}>
                                <div className={"skill-name"}>{item.skillName}</div>
                                <div className={"skill-action-ctr"}
                                     onClick={me.setSelectedSkillAndGetSkillDetails.bind(null, item)}>{S.getLocaleText("skillDetailedView.journey.start")}</div>
                            </div>
                        </div>
                    </div>);
                    skillCount = skillCount + 1;
                }
            }, this);
            var cyclePath = "";
            var duration = lastPointOfCyclist;
            var j = 0;
            var path = [];
            var moduleStatus = [];
            let renderCurvePath = "";
            if (this.props.isViewAllScreen) {
                // creating straight points for view all screen
                var startPoint = 20;
                var nextPoint = 70;
                path.push(<path d={"M{0} 50 {1} 50".format(startPoint, nextPoint)} className={"curve-path"} fill="none"
                                fillOpacity="1" strokeWidth="2"
                                strokeDasharray="0"></path>);

                this.state.circlePointsClassName.forEach(function (className, i) {
                    startPoint = nextPoint;
                    nextPoint = startPoint + 260; // 260 is card width
                    var inStyles = Object.assign({},{top: 112});
                    if (Skilltron.app.AppHelper.isRtl()){
                        inStyles.right = startPoint - 20;
                    }
                    else{
                        inStyles.left = startPoint - 20;
                    }
                    if (className === "not-started" || className === "plane"|| className==="locked plane" ||className==="not-started plane") {
                        curvePath = "M{0} 50 {1} 50".format(startPoint, nextPoint);
                        path.push(<path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1"
                                        strokeWidth="2"
                                        strokeDasharray="2"></path>);
                        if (className === "not-started") {
                            moduleStatus.push(<div style={inStyles}
                                                   className="module-status not-started">{S.getLocaleText("skillDetailedView.journey.notStarted")}</div>);
                        }
                    }
                    else if (className === "in-progress") {
                        var curvePath1 = "M{0} 50 {1} 50".format(startPoint, nextPoint - 130);
                        var curvePath2 = "M{0} 50 {1} 50".format(nextPoint - 130, nextPoint);
                        path.push(<path d={curvePath1} className={"curve-path"} fill="none" fillOpacity="1"
                                        strokeWidth="2"
                                        strokeDasharray="0"></path>);
                        path.push(<path d={curvePath2} className={"curve-path"} fill="none" fillOpacity="1"
                                        strokeWidth="2"
                                        strokeDasharray="2"></path>);
                        moduleStatus.push(<div style={inStyles}
                                               className="module-status in-progress">{S.getLocaleText("skillDetailedView.journey.inProgress")}</div>);
                    }
                    else {
                        curvePath = "M{0} 50 {1} 50".format(startPoint, nextPoint);
                        path.push(<path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1"
                                        strokeWidth="2"
                                        strokeDasharray="0"></path>);
                        moduleStatus.push(<div style={inStyles}
                                               className="module-status completed">{S.getLocaleText("skillDetailedView.journey.completed")}</div>);
                    }
                }, this);

                renderCurvePath = (
                    <svg key={1} width={this.state.curveParams.curveWidth} height={"300"} className="chart">
                        <g>
                            {path}
                            {this.state.curveParams.circlePoints}
                        </g>
                    </svg>
                );

            }
            else {
                this.state.curveParams.pathDirections.forEach(function (item, i) {
                    if (i < this.state.curveParams.pathDirections.length - 1) {
                        if (i == 0) {
                            curvePath = curvePath + " S{0},{1}".format(item.x, item.y);
                        }
                        curvePath = curvePath + " {0},{1}".format(item.x, item.y);
                        if (i % 2 == 0) {
                            j++;
                        }
                        if (lastPointOfCyclist >= j) {
                            cyclePath = curvePath;
                        }
                    }
                }, this);
                renderCurvePath = (
                    <svg key={1} width={this.state.curveParams.curveWidth} height={"350"} className="chart">
                        <g>
                            <path d={curvePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2"
                                  strokeDasharray="5"></path>
                            <path d={cyclePath} className={"curve-path"} fill="none" fillOpacity="1" strokeWidth="2"
                                  id={"theMotionPath"}
                                  strokeDasharray="5"></path>
                            {this.getStartingFlag()}
                            {this.state.curveParams.circlePoints}
                            {this.getCyclist(duration)}
                        </g>
                    </svg>
                );
            }
            var journeyInfoText = this.getJourneyInfo();
            var journeyDurationInfoText = "";
            var journeyDuration = this.props.journeyData.durationDays || 0;
            if (journeyDuration) {
                journeyDurationInfoText = <div className={"journey-duration-info"}>
                    {"( "}
                    {S.getLocaleText("skillDetailedView.journey.journeyDurationInfo")}
                    {" : "}
                    {Date.formatToHumanizedText(journeyDuration * 60 * 60 * 24)}
                    {")"}
                </div>;
            }
            return (
                <div
                    className={"new-Listing-ctr personalized-journey-view {0}".format(this.props.isViewAllScreen ? "mini-view" : "")}>
                        {!this.props.isDashboardView 
                            && <div className={"journey-info-container"}>
                          {/* Journey Description */}
                          <div className="journey-info">
                          {journeyInfoText}
                          </div>
                          {/* Journey Duration Info */}
                          <div className="journey-duration-container">{journeyDurationInfoText}</div>
                          {!this.props.journeyData.isAdaptiveJourney() && <SkilltronUI.util.CopyToClipBoard sharableLinkUrl = {Skilltron.app.AppHelper.getServerUrl("api/myJourney/getSharableLinkForJourney/{0}".format(this.props.journeyData.journeyId))}/>}
                          </div>}
                    {this.props.journeyData.isDripJourney() ? this.state.curveParams.datePoints : ""}
                    {renderCurvePath}
                    {moduleStatus}
                    {this.getJourneyTooltip()}
                    {items}
                    {this.props.journeyData.completedPercentage === 100 ? this.getCompletionTrophy() : ""}
                    {this.renderAssignPopConfirmation()}
                    {this.renderSkillDetailedView()}
                    {this.renderTypeFormEmbedWidget()}
                </div>);
        } else {
            if (this.props.journeyData.isAdaptiveJourney() && this.props.journeyData.targetLearningHours == 0) {
                return (<div className={"new-Listing-ctr personalized-journey-view mini-view"} style={{height:"100%",width:"100%"}}>
                    <div className="completion-container" style={{width:"100%",display:"flex","align-items":"center","justify-content":"center",height:"100%"}}>
                        <div className="journey-completion-container">
                            <img src='Images/journey_widget/journeyCompleted.gif' alt='Journey Completed' />
                            <div className="journey-completion-text-container">
                                <div className={"journey-completion-heading"}>{S.getLocaleText("skillDetailedView.journey.journeyCompleted").format(this.props.user.getFullName())}</div>
                                <div className={"journey-completion-description"}>{S.getLocaleText("skillDetailedView.journey.journeyCompletedDescription")}</div>
                                <AppButton
                                    clickHandler={() => Skilltron.app.AppHelper.navigateToUrl("/l/allPersonalizedSkillsListingView", false)}
                                    buttonCls="discover-btn"
                                    buttonLabel={S.getLocaleText("skillDetailedView.journey.discoverMoreSkills")}
                                />
                            </div>
                        </div>
                    </div>
                </div>)
            }
            return null;
        }
    },

    getJourneyInfo: function () {
        if (this.props.journeyData.isAdaptiveJourney()) {
            return S.getLocaleText("skillDetailedView.journey.adaptiveJourney")
        } else {
            var isAssignedAllAtOnce = this.props.journeyData.toAssignModulesAtOnce();
            var isRigidJourney = this.props.journeyData.isRigidJourney();
            var isDripJourney = this.props.journeyData.isDripJourney();
            if (isAssignedAllAtOnce) {
                return S.getLocaleText("skillDetailedView.journey.assignAllInfo");
            } else if (isRigidJourney) {
                return S.getLocaleText("skillDetailedView.journey.rigidInfo");
            } else if (isDripJourney) {
                return S.getLocaleText("skillDetailedView.journey.dripInfo");
            }
            else {
                return S.getLocaleText("skillDetailedView.journey.flexibleInfo");
            }
            return "";
        }
    },

    renderEvaluationCard: function (inStyle, item, isLocked) {
        return <SkilltronUI.view.corporate.developmentjourney.JourneyEvaluationCard
            ref={"journeyEvaluationCard-{0}-{1}".format(item.evaluationId, item.mandatoryId)}
            key={item.evaluationId + "-" + item.launchDay + "-" + item.mandatoryId}
            currentEvaluation={item}
            isLocked={isLocked || this.props.canLockAllModules}
            user={this.props.user}
            onTriggerUpdate={this.triggerUpdate}
            journeyData={this.props.journeyData}
            onEnrollEvaluation={this.onEvaluationClick.bind(null, item)}
            onUpdateEvaluationRunForJourney={this.props.onUpdateEvaluationRunForJourney}
            inStyle={inStyle}
            isDashboardView={this.props.isDashboardView}/>
    },

    checkIfModuleIsLocked: function (module) {
        if (module) {
            var today = moment();
            var moduleLaunchDate = moment(this.props.journeyData.publishedOn).add(module.launchDay, 'days')
            if (!today.isSameOrAfter(moduleLaunchDate, 'day')) {
                /*if (module.itemType !== 5) {
                    return true;
                } else {
                    return module.userCompletion != null;
                }*/
                return true;

            }
        }
        return false;
    },

    getExpandedView: function () {
        this.getCurvePath(true);
        this.props.onExpansionChange(true);
    },

    getJourneyTooltip: function () {
        if (this.props.journeyData.isAdaptiveJourney()) {
            var isStarted = this.props.journeyData?.personalizedLearningItems?.learningItems?.length > 0;
            if (!isStarted) {
                var skillMsg = this.props.journeyData.personalizedLearningItems.skills && this.props.journeyData.personalizedLearningItems.skills.length == 1 ? S.getLocaleText("skillDetailedView.journey.handpickedSKill") : S.getLocaleText("skillDetailedView.journey.handpickedSKills")
                return (
                    <div className={"journey-status-view"}>
                        <div
                            className={"journey-status"}>{S.getLocaleText("skillDetailedView.journey.journeyStart")}</div>
                        <div
                            className={"journey-status"}>{skillMsg.format(this.props.journeyData.personalizedLearningItems.skills.length)}</div>
                    </div>);
            } else {
                var learnerHoursCompletedSecs = this.props.journeyData.completedHours * 60 * 60;
                var msg = this.props.journeyData.completedPercentage === 0 ? S.getLocaleText("skillDetailedView.journey.finishModuleMsg") : S.getLocaleText("skillDetailedView.journey.comppletedPercent").format(this.props.journeyData.completedPercentage);
                return (
                    <div className={"journey-status-view"}>
                        <div className={"journey-status"}>
                            {msg}
                        </div>
                        {learnerHoursCompletedSecs === 0 || this.props.journeyData.completedPercentage === 0 ? "" :
                            <div className={"journey-status"}>
                                {Date.formatToHumanizedText(learnerHoursCompletedSecs, false, true) /*seconds, getOnlyText, roundoffToNearestMinute*/ }{S.getLocaleText("skillDetailedView.journey.ofLearning")}
                            </div>
                        }
                    </div>);
            }
        } else {
            var isStarted = this.props.journeyData.completedPercentage > 0 || this.props.journeyData.isDripJourney();
            if (!isStarted) {
                return (
                    <div className={"journey-status-view"}>
                        <div
                            className={"journey-status"}>{S.getLocaleText("skillDetailedView.journey.journeyStart")}</div>
                    </div>);
            } else {
                var msg = this.props.journeyData.completedPercentage === 0 ? S.getLocaleText("skillDetailedView.journey.finishModuleMsg") : S.getLocaleText("skillDetailedView.journey.comppletedPercent").format(this.props.journeyData.completedPercentage);
                return (
                    <div className={"journey-status-view"}>
                        <div className={"journey-status"}>
                            {msg}
                        </div>
                    </div>);
            }
        }
    },

    collapseView: function () {
        this.setState({
            isExpandedView: false
        }, this.getCurvePath)
    },

    renderSkillDetailedView: function () {
        if (this.state.showSkillDetails) {

            // Below logic is for stripping out the seconds from "5 hrs 30 mins 30 secs"
            var learnerHoursCompletedSecs = this.state.skillDetails.completedLearningHours * 60 * 60 - (this.state.skillDetails.completedLearningHours * 60 * 60 % 60),
                targetLearningHoursSecs = this.state.skillDetails.targetLearningHours * 60 * 60 - (this.state.skillDetails.targetLearningHours * 60 * 60 % 60);

            return (<SkilltronUI.util.LocalizedOverlay key={6} ctrCls={"full-app-overlay"}>
                <div className={"skill-details-view"}>
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideSkillDetailedView}/>
                    <div className={"skill-header"}>
                        {this.state.skillDetails.skillName}
                    </div>
                    <div className={"skill-details--ctr"}>
                        <Scrollbars ref={"skill-detail-scroll"}>
                            <div className={"skill-details-ctr"}>
                                <div className={"skill-user-stat"}>
                                    <div className={"skill-user-progress"}>
                                        <div
                                            className={"progress-header"}>{S.getLocaleText("skillDetailedView.journey.yourProgress")}</div>
                                        <div
                                            className={"progress-msg"}>{S.getLocaleText("skillDetailedView.journey.whereYouStand")}</div>
                                    </div>
                                    <div className={"user-skill-details"}>
                                        <div className={"user-skill-score skill-detail-box"}>
                                            <div className={"header"}>
                                                {S.getLocaleText("skillDetailedView.journey.skillScore")}
                                            </div>
                                            <div className={"content"}>
                                                <div
                                                    className={"content-values"}> {Math.round(this.state.skillDetails.currentSkillScore)}
                                                    <div className={"content-present"}>/ 100</div>
                                                    <br/></div>
                                                <div
                                                    className={"content-beginning"}>{S.getLocaleText("skillDetailedView.journey.scoreBeginning").format(this.state.skillDetails.initialSkillScore)}</div>
                                            </div>
                                        </div>
                                        <div className={"user-skill-completion skill-detail-box"}>
                                            <div className={"header"}>
                                                {S.getLocaleText("skillDetailedView.journey.completion")}
                                            </div>
                                            <div className={"completion-content content"}>
                                                {this.state.skillDetails.completionPercentage > 0 ? "{0}%".format(this.state.skillDetails.completionPercentage > 100 ? "100+" : this.state.skillDetails.completionPercentage) : "-"}
                                            </div>
                                        </div>
                                        {targetLearningHoursSecs === 0 ? "" :
                                            <div className={"user-skill-learning skill-detail-box"}>
                                                <div className={"header"}>
                                                    {S.getLocaleText("skillDetailedView.journey.learningHours")}
                                                </div>
                                                <div className={"learning-content content"}>
                                                    {learnerHoursCompletedSecs > 0 ? Skilltron.app.DateHelper.getFormatedToHrsMinsString(learnerHoursCompletedSecs) : "0"}
                                                    <div
                                                        className={"content-present"}>/ {Skilltron.app.DateHelper.getFormatedToHrsMinsString(targetLearningHoursSecs)}</div>
                                                </div>
                                            </div>
                                        }
                                    </div>
                                </div>
                                {this.state.skillDetails.mandatoryLearning.length > 0 || this.state.skillDetails.recommendedLearning.length > 0 ?
                                    <div className={"detail-view"}>
                                        <div className={"detail-content"}>
                                            {this.state.skillDetails.mandatoryLearning.length > 0 ?
                                                <div className={"mandatory-modules-ctr"}>
                                                    <div className={"mandatory-header"}>
                                                        {S.getLocaleText("skillDetailedView.journey.pureMandatorySkill")}
                                                    </div>
                                                    <div className={"mandatory-modules"}>
                                                        <SkilltronUI.util.HorizontalScroller ref={"mandatory-scroll"}>
                                                            <div className={"mandatory-mod new-journey-module"}>
                                                                {this.getMandatoryItems()}
                                                            </div>
                                                        </SkilltronUI.util.HorizontalScroller>
                                                    </div>
                                                </div> : ""}
                                            {this.state.skillDetails.recommendedLearning.length > 0 ?
                                                <div className={"recommended-modules-ctr "}>
                                                    <div className={"recommended-header detail-header"}>
                                                        <div className={"detail-msg"}>
                                                            <div
                                                                className={"detail-header-msg"}>{this.state.skillDetails.recommendedLearning.length === 1 ? S.getLocaleText("skillDetailedView.journey.recommendation_1").format(this.state.skillDetails.recommendedLearning.length) : S.getLocaleText("skillDetailedView.journey.recommendations").format(this.state.skillDetails.recommendedLearning.length)}</div>
                                                            <div className={"detail-header-content"}>
                                                                {S.getLocaleText("skillDetailedView.journey.closerToTarget")}
                                                            </div>
                                                        </div>
                                                        <div className={"info-ctr"}>
                                                            <AppIcon isNewIcon={true} iconCls={"corp-info-icon"}
                                                                     ctrCls={"info-icon"}/>
                                                            <div className={"permission-ctr"}>
                                                                {S.getLocaleText("skillDetailedView.journey.recommendedInfo")}
                                                            </div>
                                                        </div>
                                                        <AppButton clickHandler={this.jumpToDisCover}
                                                                   buttonCls="discover-btn"
                                                                   buttonLabel={S.getLocaleText("skillDetailedView.journey.discoverMore")}/>
                                                    </div>
                                                    <div className={"recommended-modules"}>
                                                        <SkilltronUI.util.HorizontalScroller
                                                            ctrCls="recommended-module-scroller">
                                                            <div className={'recommended-module new-journey-module'}>
                                                                {this.getRecommendedItems()}
                                                            </div>
                                                        </SkilltronUI.util.HorizontalScroller>
                                                    </div>
                                                </div> : ""}
                                        </div>
                                    </div> : ""}
                            </div>
                        </Scrollbars>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    jumpToDisCover: function () {
        if(this.props.user.isCerebroSearchEnabled()) {
            var metaData = {
                "skill_ids": [`cs-${this.state.skillDetails.skillId}`],
                "filtersToBeDisabled": ["Skills"]
            };
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
            Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/*/{0}".format(meta), false);
        } else {
            var metaData = {
                "mapArtifactsToSkillId": true
            };
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(metaData);
            Skilltron.app.AppHelper.navigateToUrl("/l/search/{0}/*/{1}".format(this.state.skillDetails.skillId, meta), false);
            }
    },

    getMandatoryItems: function () {
        var itemsToRender = [];
        if (this.state.skillDetails.mandatoryLearning.length > 0) {
            this.state.skillDetails.mandatoryLearning.forEach(function (item, i) {
                itemsToRender.push(<SkilltronUI.view.exploration.ModuleExplorationItemView
                    key={"{0}-{1}-1".format(item.moduleId, i)}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    moduleData={item}
                    onModuleItemClick={this.assignModule}/>)
            }, this);

        }
        return itemsToRender;
    },

    getRecommendedItems: function () {
        var itemsToRender = [];
        if (this.state.skillDetails.recommendedLearning.length > 0) {
            this.state.skillDetails.recommendedLearning.forEach(function (item, i) {
                itemsToRender.push(
                    <SkilltronUI.view.exploration.ModuleExplorationItemView
                        key={"{0}-{1}-1".format(item.moduleId, i)}
                        user={this.props.user}
                        userContext={this.props.userContext}
                        moduleData={item}
                        onModuleItemClick={this.assignModule}/>)
            }, this);


        }
        return itemsToRender;
    },

    hideSkillDetailedView: function () {

        if (this.state.triggerUpdate) {
            this.triggerUpdate()
        } else {
            this.setState({
                showSkillDetails: false,
                triggerUpdate: false
            })
        }
    },

    triggerUpdate: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.updatingJourney")});        
        this.props.onTriggerUpdate(this.props.journeyData.journeyId, function () {
            me.initiateJourneyRender();
            Skilltron.app.AppHelper.hideLoadingMask();
            me.props.onElementUpdate();
        })
    },

    pushOjtToMentor: function(param){
        var enrollToOJTOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/pushEvaluationsToLearners"),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(param),
            callback: function (responseText) {

            }
        });
        enrollToOJTOperation.submitRequest();
    },

    onNSFWContentReport: function () {
        if(!this.state.showSkillDetails) {
            return;
        }
        this.setState({
            showSkillDetails: false,
        }, function() {
            this.getSkillDetails();
        });
    },

    setSelectedSkillAndGetSkillDetails: function (skill) {
        this.setState({
            selectedSkill: skill
        }, function() {
            this.getSkillDetails();
        });
    },

    getSkillDetails: function () {
        var me = this;
        var skill = this.state.selectedSkill;
        var skillDetails = JSON.parse(JSON.stringify(skill));
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingSKill")});
        var promisesList = [];

        promisesList.push(new Promise(function (resolve, reject) {
            var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/nextLearning?skillId={1}&trackingKey={2}".format(me.props.journeyData.journeyId, skill.skillId, me.props.journeyData.personalizedLearningItems.trackingKey))
            var getSkillDetails = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                excludeCredentials: true,
                callback: function (responseText) {
                    resolve(JSON.parse(responseText));
                }
            });
            getSkillDetails.submitRequest();
        }));

        promisesList.push(new Promise(function (resolve, reject) {
            var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/skillProgress?skillId={1}".format(me.props.journeyData.journeyId, skill.skillId))
            var getSkillCompletionDetails = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                excludeCredentials: true,
                callback: function (responseText) {
                    resolve(JSON.parse(responseText));
                }
            });
            getSkillCompletionDetails.submitRequest();
        }));

        Promise.all(promisesList).then(this.updateSkillDetails.bind(this, skillDetails));
    },

    updateSkillDetails: function (skillDetails, results) {
        var skillDetail = results[0];
        var skillCOmpletionDetails = results[1];
        skillCOmpletionDetails.completionPercentage = skillCOmpletionDetails.completionPercentage < 1 ? skillCOmpletionDetails.completionPercentage.toFixed(1) : Math.round(skillCOmpletionDetails.completionPercentage);
        Object.assign(skillDetails, skillDetails, skillCOmpletionDetails);
        this.manipulateModuleData(skillDetails, skillDetail);
    },

    manipulateModuleData: function (skillDetails, skillDetail) {
        var me = this;
        var artifacts = skillDetail.artifacts;
        var modules = skillDetail.modules;
        var mandatoryItemOrder = skillDetail.mandatoryLearning;
        var recommendedItemOrder = skillDetail.recommendations;
        var mandatoryLearning = [];
        var recommendedLearning = [];
        mandatoryItemOrder.forEach(function (item) {
            var currModule = null;
            var moduleToPush = null;
            if (item.learningItemType === Skilltron.model.Journey.LearningItemType.MODULE) {
                currModule = modules.find(function (data) {
                    return data.moduleId === parseInt(item.id);
                });
                if (currModule) {
                    moduleToPush = new Skilltron.model.skill.LearnerSkillModule(currModule);
                }
            } else if (item.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
                currModule = artifacts.find(function (data) {
                    return data.id == item.id;
                });
                if (currModule) {
                    currModule.clientSkillId = skillDetails.skillId;
                    moduleToPush = Skilltron.model.ArtifactModule.getArtifactModuleData(currModule);
                }
            }
            if (moduleToPush) {
                mandatoryLearning.push(moduleToPush);
            }
        })

        recommendedItemOrder.forEach(function (item) {
            var currModule = null;
            var moduleToPush = null;
            if (item.learningItemType === Skilltron.model.Journey.LearningItemType.MODULE) {
                currModule = modules.find(function (data) {
                    return data.moduleId === parseInt(item.id);
                });
                if (currModule) {
                    moduleToPush = new Skilltron.model.skill.LearnerSkillModule(currModule);
                }
            } else if (item.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
                currModule = artifacts.find(function (data) {
                    return data.id == item.id;
                });
                if (currModule) {
                    currModule.clientSkillId = skillDetails.skillId;
                    moduleToPush = Skilltron.model.ArtifactModule.getArtifactModuleData(currModule);
                }
            }
            if (moduleToPush) {
                recommendedLearning.push(moduleToPush);
            }
        })
        skillDetails.mandatoryLearning = mandatoryLearning;
        skillDetails.recommendedLearning = recommendedLearning;
        Skilltron.app.AppHelper.hideLoadingMask();
        me.setState({
            skillDetails: skillDetails,
            selectedModules: [],
            showSkillDetails: true
        })
    },

    getArtifactDetails: function (skillDetails, skillDetail) {
        var me = this;

        var mandatoryModules = skillDetail.mandatoryLearning;
        var recommendedModules = skillDetail.recommendedLearning;

        var mandatoryModuleIds = mandatoryModules.map(function (item) {
            return parseInt(item.id)
        });
        var recommenddeModuleIds = recommendedModules.map(function (item) {
            return item.providerContentId
        });


        Skilltron.app.SearchHelper.search({
            user: this.props.user,
            skillId: skillDetails.skillId,
            searchText: "",
            pageSize: 2000,
            skipCount: 0,
            filters: [],
            searchType: Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS,
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
            filtersForTrainer: []
        }, true).then(function (datas) {
            var moduless = datas.searchResults;
            var mandatoryLearning = [].concat(skillDetails.mandatoryLearning);
            var x = moduless.filter(function (mod) {
                return mandatoryModuleIds.includes(mod.moduleId);
            })
            skillDetails.mandatoryLearning = mandatoryLearning.concat(x);
            var recommendedLearning = [].concat(skillDetails.recommendedLearning);
            var y = moduless.filter(function (mod) {
                return recommenddeModuleIds.includes(mod.moduleId);
            })
            skillDetails.recommendedLearning = recommendedLearning.concat(y);
            Skilltron.app.AppHelper.hideLoadingMask();
            me.setState({
                skillDetails: skillDetails,
                showSkillDetails: true
            })
        });
    },

    getCurrItemDetail: function (orderItem, items) {
        var moduleItems = this.props.journeyData.personalizedLearningItems.modules ? this.props.journeyData.personalizedLearningItems.modules : [];
        var evaluations = this.props.journeyData.personalizedLearningItems.evaluations ? this.props.journeyData.personalizedLearningItems.evaluations : [];
        var artifacts = this.props.journeyData.personalizedLearningItems.artifacts ? this.props.journeyData.personalizedLearningItems.artifacts : [];
        var ojts = this.props.journeyData.personalizedLearningItems.ojts ? this.props.journeyData.personalizedLearningItems.ojts : [];
        var currItem = null;
        if (orderItem.learningItemType === Skilltron.model.Journey.LearningItemType.MODULE) {
            currItem = moduleItems.find(function (module) {
                return module.moduleId == orderItem.id
            })
        } else if (orderItem.learningItemType === Skilltron.model.Journey.LearningItemType.ARTIFACTS) {
            var index = items.findIndex(function (module) {
                return module.moduleId == orderItem.id
            })
            if (index < 0) {
                currItem = artifacts.find(function (module) {
                    return module.moduleId == orderItem.id
                });
                if(currItem){
                    currItem.skillName = orderItem.skillName;
                }
            }
        } else if (orderItem.learningItemType === Skilltron.model.Journey.LearningItemType.EVALUATION) {
            var index = items.findIndex(function (evl) {
                return evl.evaluationId == parseInt(orderItem.id) && evl.mandatoryId == orderItem.mandatoryId
            })
            if (index < 0) {
                currItem = evaluations.find(function (module) {
                    return module.evaluationId == orderItem.id && module.launchDay == orderItem.launchDay && module.mandatoryId == orderItem.mandatoryId
                });
            }
        } else if(orderItem.learningItemType === Skilltron.model.Journey.LearningItemType.OJT) {
            currItem = ojts.find(function(ojt){
                return ojt.ojtId == orderItem.id
            })
        }
        return currItem;
    },

    getPersonalizedItemsToShow: function (isExpanded) {
        var isExpanded = isExpanded || this.props.isExpandedView;
        var moduleItems = this.props.journeyData.personalizedLearningItems.modules ? this.props.journeyData.personalizedLearningItems.modules : [];
        var evaluations = this.props.journeyData.personalizedLearningItems.evaluations ? this.props.journeyData.personalizedLearningItems.evaluations : [];
        var artifacts = this.props.journeyData.personalizedLearningItems.artifacts ? this.props.journeyData.personalizedLearningItems.artifacts : [];
        var ojts = this.props.journeyData.personalizedLearningItems.ojts ? this.props.journeyData.personalizedLearningItems.ojts : [];
        var skillItems = this.props.journeyData.personalizedLearningItems.skills ? this.props.journeyData.personalizedLearningItems.skills : [];
        var orderedItems = this.props.journeyData.personalizedLearningItems.learningItems ? this.props.journeyData.personalizedLearningItems.learningItems : [];
        // Drip Journeys - sort the orderedItems based on launchDay
        if(this.props.journeyData.isDripJourney()){
            orderedItems.sort(function(a,b){
                return parseInt(a.launchDay) - parseInt(b.launchDay);
            })
        }
        var groupedArtifacts = orderedItems.groupBy(function (item) {
            return item.id;
        });
        var duplicateCount = groupedArtifacts.length === artifacts.length ? 0 : orderedItems.length - groupedArtifacts.length;
        var items = [];
        if (orderedItems.length > 0) {

            var element = this.props.isViewAllScreen ? $("#all-corp-journey") : $("#corp-journey-curve");
            var containrWidth = element.width();
            var itemsInScreen = Math.floor(containrWidth / 260); //260 is the gap between two points
            var skillItemsToShow = [];
            var countToShow = 0;
            var recommendedLearningView = [];
            if (skillItems.length > 0) {
                var count = skillItems.length > 2 ? 2 : skillItems.length;
                for (var i = 0; i < count; i++) {
                    var skill = skillItems[i];
                    skill.itemType = 3;
                    skillItemsToShow.push(skill);
                }
                itemsInScreen = itemsInScreen - count;
            } else if (this.props.journeyData.completedPercentage < 100 && this.props.journeyData.isAdaptiveJourney()) {
                recommendedLearningView.push({
                    itemType: 4
                })
                itemsInScreen = itemsInScreen - 1;
            }

            var _updateCurrItems = (i) => {
                var orderItem = orderedItems[i];
                var currItem = this.getCurrItemDetail(orderItem, items);
                if (currItem) {
                    currItem.itemType = orderItem.learningItemType === Skilltron.model.Journey.LearningItemType.EVALUATION ? 5 : 1;
                    items.push(currItem);
                }
            }

            if (!isExpanded && orderedItems.length > itemsInScreen) {
                itemsInScreen = itemsInScreen - 1;
                countToShow = orderedItems.length - itemsInScreen;
                for (var i = 0; i < itemsInScreen + duplicateCount; i++) {
                    _updateCurrItems(i);
                }
                countToShow = countToShow - duplicateCount;
            } else {
                for (var i = 0; i < orderedItems.length; i++) {
                    _updateCurrItems(i);
                }
            }


            if (countToShow > 0) {
                var groupedItems = [];
                for (var i = 0; i < orderedItems.length; i++) {
                    var orderItem = orderedItems[i];
                    var currItem = this.getCurrItemDetail(orderItem, groupedItems);
                    if (currItem) {
                        groupedItems.push(currItem);
                    }
                }
                items.push({
                    itemType: 2,
                    count: countToShow,
                    isCompleted: groupedItems?.every(i => i.isComplete)
                });
            }
            if (recommendedLearningView.length > 0) {
                items.push(recommendedLearningView[0]);
            }
            if (this.props.journeyData.isAdaptiveJourney()) {
                items = items.concat(skillItemsToShow);
            }
        } else if (this.props.journeyData.isAdaptiveJourney()) {
            skillItems.forEach(function (skill) {
                skill.itemType = 3;
                items.push(skill);
            });
        }
        if (this.props.journeyData.canRenderSurvey()) {
            var surveyElement = items.find(function (element) {
                return element.itemType === 7;
            });
            if (typeof surveyElement === "undefined") {
                items.push({itemType: 7});
            }
        } else {
            // Remove survey element if exists
            this.props.journeyData.journeyElements.findAndRemove(function (element) {
                return element.itemType === 7;
            });
        }
        return items;
    },

    setCurrentDivPosition: function (e) {
        var div = e.currentTarget.getBoundingClientRect(), left = 0, right = 0;
        if (Skilltron.app.AppHelper.isRtl()) {
            right = 910 - div.x;
        }
        else {
            left = div.x - 265;
        }
        this.setState({
            currentTargetPosition: {right: right, left: left, top: div.y - 130}
        });
    },

    getCyclist: function (duration) {
        return this.props.journeyData.getCycleForJourney(duration).svg
    },


    getStartingFlag: function () {
        return (
            <g id={"flag"} key={new Date().valueOf()} transform={"scale(0.2,0.2) translate(60,420)"}>
                <path d="M45.8,244.7c4.9,0,8.9-.9,8.9-1.9s-4-1.9-8.9-1.9-9,.9-9,1.9S40.8,244.7,45.8,244.7Z"
                      transform="translate(-14.6 -14.3)" fill="#888" fillRule="evenodd"/>
                <path d="M35.7,252c11.7,0,21.1-4.5,21.1-10s-9.4-10-21.1-10-21.1,4.5-21.1,10S24.1,252,35.7,252Z"
                      transform="translate(-14.6 -14.3)" fill="#3e3639" fillRule="evenodd"/>
                <polygon
                    points="15.9 23.7 32.2 23.7 32.2 228.9 32.2 231.5 32.1 231.6 32.1 231.6 32 231.7 32 231.7 31.9 231.8 31.9 231.8 31.9 231.8 31.8 231.9 31.6 232 31.5 232.1 31.5 232.1 31.4 232.2 31.3 232.2 31.3 232.2 31.2 232.3 31.1 232.3 31 232.4 31 232.4 30.9 232.4 30.8 232.5 30.8 232.5 30.7 232.6 30.7 232.6 30.6 232.6 30.5 232.7 30.4 232.7 30.3 232.8 30.3 232.8 30.2 232.8 30.1 232.8 30.1 232.9 29.9 232.9 29.9 232.9 29.8 233 29.8 233 29.7 233 29.6 233.1 29.5 233.1 29.4 233.1 29.4 233.2 29.3 233.2 29.2 233.2 29.1 233.2 29 233.3 28.9 233.3 28.8 233.3 28.7 233.4 28.7 233.4 28.5 233.4 28.5 233.4 28.4 233.5 28.3 233.5 28.2 233.5 28.1 233.6 28.1 233.6 27.9 233.6 27.9 233.6 27.8 233.6 27.6 233.7 27.6 233.7 27.4 233.7 27.4 233.7 27.3 233.8 27.2 233.8 27.1 233.8 26.9 233.8 26.9 233.8 26.8 233.9 26.7 233.9 26.6 233.9 26.5 233.9 26.4 233.9 26.3 234 26.2 234 26.1 234 26 234 25.9 234 25.8 234 25.7 234 25.6 234.1 25.5 234.1 25.4 234.1 25.2 234.1 25.2 234.1 25 234.1 24.9 234.1 24.9 234.1 24.7 234.1 24.7 234.1 24.5 234.2 24.4 234.2 24.3 234.2 24.2 234.2 24.1 234.2 23.9 234.2 23.9 234.2 23.6 234.2 23.6 234.2 23.4 234.2 23.4 234.2 23.2 234.2 23.1 234.2 23 234.2 22.8 234.2 22.7 234.2 22.6 234.2 22.5 234.2 22.4 234.2 22.3 234.2 22.3 234.2 22.2 234.2 22.1 234.2 22 234.2 22 234.2 21.8 234.2 21.7 234.2 21.7 234.2 21.6 234.2 21.5 234.2 21.5 234.2 21.4 234.2 21.2 234.2 21.2 234.2 21.1 234.2 21 234.1 20.9 234.1 20.9 234.1 20.8 234.1 20.7 234.1 20.7 234.1 20.5 234.1 20.4 234.1 20.4 234.1 20.3 234.1 20.2 234.1 20.1 234.1 20 234 19.9 234 19.9 234 19.7 234 19.7 234 19.6 234 19.5 234 19.4 234 19.4 234 19.3 233.9 19.2 233.9 19.2 233.9 19.1 233.9 19 233.9 18.9 233.9 18.9 233.9 18.8 233.8 18.7 233.8 18.6 233.8 18.5 233.8 18.4 233.8 18.3 233.8 18.2 233.7 18.1 233.7 18 233.7 18 233.7 17.9 233.7 17.8 233.6 17.8 233.6 17.7 233.6 17.6 233.6 17.5 233.6 17.4 233.5 17.3 233.5 17.3 233.5 17.2 233.5 17.1 233.4 17 233.4 16.9 233.4 16.5 233.3 16.5 233.2 16.5 233.2 16.4 233.2 16.3 233.2 16.2 233.1 16.1 233.1 16 233.1 15.9 233 15.9 228.8 15.9 23.7"
                    fill="#a37d73" fillRule="evenodd"/>
                <path d="M30.5,37.9H46.8v1.5a13.3,13.3,0,0,1-16.3,0Z" transform="translate(-14.6 -14.3)" fill="#170603"
                      fillRule="evenodd"/>
                <polygon
                    points="24.1 23.7 15.9 23.7 15.9 228.9 15.9 231.5 16 231.6 16 231.6 16.1 231.7 16.1 231.7 16.2 231.7 16.2 231.8 16.3 231.8 16.3 231.9 16.4 231.9 16.5 232 16.6 232.1 16.7 232.1 16.7 232.1 16.8 232.2 16.8 232.2 16.9 232.2 17 232.3 17 232.3 17.1 232.4 17.1 232.4 17.2 232.4 17.3 232.5 17.3 232.5 17.4 232.5 17.5 232.6 17.5 232.6 17.6 232.6 17.6 232.7 17.7 232.7 17.8 232.7 17.8 232.8 17.9 232.8 18 232.8 18 232.8 18.1 232.9 18.2 232.9 18.3 233 18.4 233 18.4 233 18.5 233.1 18.6 233.1 18.6 233.1 18.7 233.1 18.8 233.2 18.9 233.2 19 233.2 19 233.2 19.1 233.3 19.2 233.3 19.3 233.3 19.4 233.4 19.4 233.4 19.5 233.4 19.6 233.4 19.7 233.4 19.8 233.5 19.8 233.5 19.9 233.5 20 233.6 20.1 233.6 20.2 233.6 20.3 233.6 20.4 233.6 20.5 233.7 20.5 233.7 20.6 233.7 20.7 233.7 20.8 233.7 20.9 233.8 21 233.8 21.1 233.8 21.2 233.8 21.2 233.8 21.4 233.9 21.4 233.9 21.5 233.9 21.7 233.9 21.8 233.9 21.9 234 22 234 22.1 234 22.2 234 22.3 234 22.4 234 22.4 234 22.6 234.1 22.8 234.1 22.9 234.1 22.9 234.1 23.1 234.1 23.2 234.1 23.4 234.1 23.4 234.1 23.6 234.2 23.7 234.2 23.7 234.2 23.9 234.2 24 234.2 24.1 234.2 24.1 228.9 24.1 23.7"
                    fill="#bd9585" fillRule="evenodd"/>
                <path d="M38.7,37.9H30.5v1.5a13.7,13.7,0,0,0,8.2,2.8Z" transform="translate(-14.6 -14.3)" fill="#53362b"
                      fillRule="evenodd"/>
                <path d="M38.7,14.3A13.3,13.3,0,1,1,25.3,27.6,13.3,13.3,0,0,1,38.7,14.3Z"
                      transform="translate(-14.6 -14.3)" fill="#a37d73" fillRule="evenodd"/>
                <path d="M32,39.1a13.3,13.3,0,1,1,13.3-23Z" transform="translate(-14.6 -14.3)" fill="#bd9585"
                      fillRule="evenodd"/>
                <path d="M52,27.6a13.4,13.4,0,0,1-26.7,0c0,9.5,12.2,10.3,13.3,10.3C43.1,37.9,52,36.2,52,27.6Z"
                      transform="translate(-14.6 -14.3)" fill="#53362b" fillRule="evenodd"/>
                <path d="M25.3,27.6A13.4,13.4,0,0,0,38.7,40.9v-3C34.2,37.9,25.3,35.2,25.3,27.6Z"
                      transform="translate(-14.6 -14.3)" fill="#6f3e31" fillRule="evenodd"/>
                <path
                    d="M30.5,40.9A19.2,19.2,0,0,0,38.7,43a14.7,14.7,0,0,0,8.1-2.1h92.7L127.2,79.8l12.3,38.8H46.8a18.1,18.1,0,0,1-8.1,2.1,20.3,20.3,0,0,1-8.2-2.1Z"
                    transform="translate(-14.6 -14.3)" fill="#009844" fillRule="evenodd"/>
                <path d="M38.7,43h0a14.7,14.7,0,0,0,8.1-2.1v77.7h0a18.1,18.1,0,0,1-8.1,2.1Z"
                      transform="translate(-14.6 -14.3)" fill="#007a3c" fillRule="evenodd"/>
                <polygon points="96.5 26.6 124.9 26.6 112.6 65.5 124.9 104.4 59.9 104.4 96.5 26.6" fill="#007a3c"
                         fillRule="evenodd"/>
            </g>
        )
    },


    isLockedForEnrollment: function (journeyElement) {
        return !journeyElement.isAssigned;
    },

    getStatusForOJT: function(ojtStatus){
        switch(ojtStatus){
            case Skilltron.model.Ojt.OjtStatus.NOT_STARTED:
                return [S.getLocaleText("microExperiences.ojtStatus.notstarted"), "not-started"];
            case Skilltron.model.Ojt.OjtStatus.IN_PROGRESS:
                return [S.getLocaleText("microExperiences.ojtStatus.inProgress"), "in-progress"];
            case Skilltron.model.Ojt.OjtStatus.OBSERVATION:
                return [S.getLocaleText("microExperiences.ojtStatus.observation"), "observation"];
            case Skilltron.model.Ojt.OjtStatus.CONCLUDED:
                return [S.getLocaleText("microExperiences.ojtStatus.concluded"), "concluded"];
            case Skilltron.model.Ojt.OjtStatus.READY_REATTEMPT:
                return [S.getLocaleText("microExperiences.ojtStatus.readyReattemt"), "ready-reattempt"];
            case Skilltron.model.Ojt.OjtStatus.AWAIT_REATTEMPT:
                return [S.getLocaleText("microExperiences.ojtStatus.awaitReattempt"), "await-reattempt"];
            case Skilltron.model.Ojt.OjtStatus.COMPLETED:
                return [S.getLocaleText("microExperiences.ojtStatus.completed"), "completed"];
            default:
                return [S.getLocaleText("microExperiences.ojtStatus.notstarted"), "not-started"];
        }
    },
    closeMicroExperience: function(){
        this.setState({
            openIframe: !this.state.openIframe,
        })
    },
    renderOjtListingView: function() {
        if(this.state.openIframe)
        {
            return (
                <MicroExperienceExternalPageView
                    user={this.props.user}
                    userContext={this.props.userContext}
                    initialPostMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_LIST_LEARNER}
                    postMessage={{ojtType: OJT_TYPE.TAKE}}
                    onCloseIframe={this.closeMicroExperience}
                    ctrCls='journey-ojt-listing'
                />
            )
        }
        return;
    },
    renderOjtStatus: function(isEnrolled){
        var ojtTypeMessage = S.getLocaleText("microExperiences.ojtStatus.mentorsNotAssigned");
        var infoMessage = S.getLocaleText("microExperiences.contactForMentor");
        var ojtStatusMessage = (<div className="ojt-status-contect">
                                    {S.getLocaleText("microExperiences.ojtStatusLabel")}:
                                    <div className="ojt-status">
                                        {isEnrolled
                                            ? <span className={"status-indicator not-started"}></span>
                                            : <AppIcon isNewIcon={true} iconCls={"icon-warning-toast"} ctrCls={"info-icon"}/>
                                        }
                                        {ojtTypeMessage}
                                    </div>
                            </div>)

        var messageContent = (<div className="journey-list-msg">
                                <div className="popup-header">
                                    {S.getLocaleText("personalisedSkillsView.informationLabel")}
                                </div>
                                <div className="popup-content">
                                    {infoMessage}
                                    {ojtStatusMessage}
                                </div>
                            </div>)

        return <SkilltronUI.util.LocalizedOverlay ctrCls={"module-journey-map-overlay"}>
        <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"module-journey-map-popup"}
                                                         yesButtonText={"common.okay"}
                                                         displayNoButton={false}
                                                         onSubmit={this.hideAssignConfirmation}
                                                         messageText={messageContent}
                                                         />
        </SkilltronUI.util.LocalizedOverlay>
    },
    showOjtStatus: function(journeyElement){
        var {mentorId, isEnrolled} = journeyElement;
        var toReturn = mentorId > 0 ? this.renderOjtListingView() : this.renderOjtStatus(isEnrolled);
        return toReturn;
    },

    onClickModule: function (journeyElement) {
        if (!journeyElement.isOJT() && journeyElement.completionPercentage > 0 || journeyElement.isEnrolledAlready || journeyElement.enrolledOn || journeyElement.isAssigned ||
            (journeyElement.isArtifact() && this.props.journeyData.toAssignModulesAtOnce() || (this.props.journeyData.isDripJourney() && journeyElement.isEnrolledAlready))) {
            if (journeyElement.isArtifact()) {
                this.showArtifact(journeyElement, Skilltron.model.Artifact.ViewSource.JOURNEY);
            } else {
                this.openModule(journeyElement);
            }
        } else {
            this.setState({
                assignmentConfirmation: true,
                currentJourneyElement: journeyElement,
                openIframe: true
            })
        }
    },

    onEvaluationClick: function(journeyElement){
        this.setState({
            assignmentConfirmation: true,
            currentJourneyElement: journeyElement
        })
    },

    renderAssignPopConfirmation: function () {
        var toRender = "";
        if (this.state.assignmentConfirmation) {
            if(this.state.currentJourneyElement.itemType !== 5 && this.state.currentJourneyElement.isOJT()){
                toRender = this.showOjtStatus(this.state.currentJourneyElement);
            }
            else{
                var msg = S.getLocaleText("skillDetailedView.journey.assignmentconfirmation")
                if(this.state.currentJourneyElement.itemType === 5){
                    msg = S.getLocaleText("skillDetailedView.journey.evaluationAssignment")
                }
                else if (this.state.currentJourneyElement.isClassRoomModule()) {
                    msg = S.getLocaleText("skillDetailedView.journey.selectBatchConfirmation")
                }else if(this.state.currentJourneyElement.isArtifact()){
                    msg = S.getLocaleText("skillDetailedView.journey.artefactAssignmentonfirmation")
                }
                toRender = (
                    <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"assignment-confirmation"}
                                                                     messageText={msg}
                                                                     displayNoButton={true}
                                                                     onCancel={this.hideAssignConfirmation}
                                                                     onSubmit={this.assignModule.bind(null, this.state.currentJourneyElement)}/>
                </SkilltronUI.util.LocalizedOverlay>)
            }
        }
        return toRender;
    },

    hideAssignConfirmation: function () {
        this.setState({
            assignmentConfirmation: false,
            currentJourneyElement: null
        })
    },

    assignModule: function (journeyElement) {
        this.setState({
            assignmentConfirmation: false,
            currentJourneyElement: null
        });
        // Adaptive Journey Flow
        if(this.props.journeyData.isAdaptiveJourney()){
            if (journeyElement.isArtifact()) {
                if (!journeyElement.isEnrolledAlready) {
                    var me = this;
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay full-app-overlay"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={journeyElement}
                                                                                            onModuleOpen={function(module, moduleType) { me.showArtifact (module, moduleType, true) }}
                                                                                            user={this.props.user}
                                                                                            viewSource={Skilltron.model.Artifact.ViewSource.JOURNEY}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                } else {
                    this.showArtifact(journeyElement, Skilltron.model.Artifact.ViewSource.JOURNEY);
                }
            } else {
                this.getModuleDetails(journeyElement.moduleId)
            }
        }else{
            // Standard Journey Flow
            if(journeyElement.itemType === 5){
                let journeyEvaluationCardRef = "journeyEvaluationCard-{0}-{1}".format(journeyElement.evaluationId, journeyElement.mandatoryId);
                this.refs[journeyEvaluationCardRef].enrollToEvaluation();
            }
            else if (journeyElement.isClassRoomModule()) {
                this.getModuleDetails(journeyElement.moduleId)
            }
            else {
                var publishConfig = {
                    moduleId: journeyElement.moduleId,
                    userIds: [this.props.user.userId],
                    isJourneyMode: true,
                    assignUserToSkillIfNotMapped: true,
                    enrollmentType: this.props.journeyData.enrollmentType,
                };
                if (journeyElement.isLiveModule()) {
                    publishConfig.logoIdentifier = LogoLoader.getLogoIdentifier();
                }
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("skillDetailedView.journey.assignmentloading")
                });
                if(journeyElement.isArtifact()){
                    this.showArtifact(journeyElement, Skilltron.model.Artifact.ViewSource.JOURNEY);
                    setTimeout(function(){
                        //hide the loading image
                        Skilltron.app.AppHelper.hideLoadingMask();
                    },500)
                }
                else{
                    var me = this;
                    var moduleTypeInfo = this.getModuleTypeInfo();
                    var publishModuleOperation = new Heuristix.AjaxCaller({
                        serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleTypeInfo.reporteeEnrollingUrl),
                        parameterString: JSON.stringify(publishConfig),
                        callback: function () {
                            journeyElement.isAssigned = true;
                            Skilltron.app.AppHelper.hideLoadingMask();
                            me.openModule(journeyElement);
                        }
                    });
                    publishModuleOperation.submitRequest();
                }
            }
        }

    },

    showArtifact: function (module, viewSource, canUseClientSkillToEnroll) {
        var url = module.getShareUrl(viewSource, false, canUseClientSkillToEnroll);
        Skilltron.app.AppHelper.navigateToUrl(url);
    },


    checkAndSetProgressForMOOCModule: function (journeyElement) {
        if (journeyElement.completionPercentage === 0) {
            var me = this;
            var moduleId = journeyElement.moduleId;
            var updateCompletionPercentage = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/updateCompletionProgress?moduleId={0}".format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (resp) {
                    var response = JSON.parse(resp);
                    if (response) {
                        journeyElement.completionPercentage = 1;
                        me.props.onElementUpdate();
                    }
                }
            });
            updateCompletionPercentage.submitRequest();
        }
    },

    openModule: function (journeyElement) {
        // Adaptive Journey
        if(this.props.journeyData.isAdaptiveJourney()){
            if (journeyElement.isMOOCMOdule()) {
                LearnerNavigationHelper.getMoocModuleUrlForJourney(journeyElement).then(({partnerRedirectUrl, isHostedModule})=>{
                    journeyElement.partnerRedirectUrl = partnerRedirectUrl;
                    this.checkAndSetProgressForMOOCModule(journeyElement);
                    if(isHostedModule){
                        Skilltron.app.AppHelper.navigateToUrl(partnerRedirectUrl);
                    } else {
                        window.open(partnerRedirectUrl);
                    }
                }).catch(error=> console.error(error));
            } else if (journeyElement.isLiveModule()) {
                this.viewClass(journeyElement, this.props.liveConfig);
            } else if (journeyElement.isArtifact()) {
                Skilltron.app.AppHelper.navigateToUrl(journeyElement.getShareUrl(Skilltron.model.Artifact.ViewSource.JOURNEY, false));
            }
            else {
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(journeyElement.moduleId));
            }
        }else{
            // standard journey
            if (journeyElement.isMOOCMOdule()) {
                LearnerNavigationHelper.getMoocModuleUrlForJourney(journeyElement).then(({partnerRedirectUrl, isHostedModule})=>{
                    journeyElement.partnerRedirectUrl = partnerRedirectUrl;
                    this.checkAndSetProgressForMOOCModule(journeyElement);
                    if(isHostedModule){
                        Skilltron.app.AppHelper.navigateToUrl(partnerRedirectUrl);
                    } else {
                        window.open(partnerRedirectUrl);
                    }
                }).catch(error=> console.error(error));
            } else if (journeyElement.isLiveModule()) {
                this.renderModuleDetails(journeyElement);
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(journeyElement.moduleId));
            }
        }

    },

    viewClass: function (journeyElement, liveClassConfig) {
        if (journeyElement.isLiveV2()) {
            Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/join/{0}".format(journeyElement.moduleId));
        }
        else {
            var isExternalProvider = journeyElement.isExternalProvider();
            var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
                journeyElement.moduleId, this.props.user, liveClassConfig, null, isExternalProvider);
            return learntronWindow;
        }

    },
    renderModuleDetails: function (journeyModule) {
        var moduleToRenderInDetail = journeyModule;
        if (journeyModule.isAssigned) {
            moduleToRenderInDetail.isEnrolledAlready = true;
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleToRenderInDetail}
                                                                                onEnrolled={this.onEnrolled}
                                                                                isJourneyMode={true}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    onEnrolled: function (updatedModuleData) {
        var isEnrolled = updatedModuleData.isEnrolledAlready;
        if (isEnrolled) {
            updatedModuleData.isAssigned = true;
        }
        else if(updatedModuleData.isClassRoomModule()){
            var iltModule = this.props.journeyData.personalizedLearningItems?.modules?.find(m => m.moduleId === updatedModuleData.moduleId);
            if(iltModule){
                iltModule.isEnrolledAlready = true;
            }
        }
    },

    getModuleTypeInfo: function () {
        return {
            reporteeEnrollingUrl: "api/module/pushModulesToLearner"
        };
    },

    getDetailByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if (item.moduleType === type) {
                typeName = item.typeName
            }
        });
        return typeName;
    },

    getIconByModuleType: function (type) {
        var types = Skilltron.model.skill.SkillModule.getModuleTypesAndNames(type)
        var typeName = "";
        types.forEach(function (item) {
            if (item.moduleType === type) {
                typeName = item.corpModuleTypeIcon
            }
        });
        return typeName;
    },

    moveToPoint: function (duration, x) {
        var element = $("#corp-journey-curve");
        x = x - 200;
        if (x < 0) {
            x = 0;
        }
        if (element && x > 0) {
            duration = (duration) * 800;
            $("#corp-journey-curve").children(":first").animate({
                scrollLeft: x
            }, duration, "linear");
        }
    },

    getCompletionTrophy: function () {
        var instyleLeft = this.props.isViewAllScreen ? 120 : 100;
        var instyle = Object.assign({},{top: "{0}px".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 1].y)});
        if (Skilltron.app.AppHelper.isRtl()){
            instyle.right = "{0}px".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 1].x + instyleLeft);
        }
        else{
            instyle.left = "{0}px".format(this.state.curveParams.pathDirections[this.state.curveParams.pathDirections.length - 1].x + instyleLeft);
        }
        if (this.props.isViewAllScreen) {
            instyle.top = 90;
        }
        var cardHeightCls = this.canShowCertificateBtn() ? " with-download-btn" : "";
        return (
            <div className={"completed-status-ctr {0}".format(cardHeightCls)} style={instyle}>
                <div className={"trophy-ctr"}>
                    <img src={"Images/illustrations/CompletionBadge.svg"}/>
                </div>
                <div className={"message-ctr"}>
                    <div className={"header"}>{S.getLocaleText("skillDetailedView.journey.congratulations")}</div>
                    <div className={"content"}>{S.getLocaleText("skillDetailedView.journey.successCompletion")}</div>
                </div>
                {this.getDownloadCertificateButton()}
            </div>
        )
    },

    canShowCertificateBtn: function () {
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        var journeyCertificate = certificatePreference.find(function (certificate) {
            return certificate.moduleType === Skilltron.model.skill.SkillModule.CertificateContextTypes.JOURNEY;
        });
        var isTemplatesConfigured = journeyCertificate && journeyCertificate.preferredCertificateDesignIds.length > 0;
        return this.props.journeyData.isCertificateAvailable && isTemplatesConfigured;
    },

    getDownloadCertificateButton: function () {
        var downloadCertificateBtn = "";
        if (this.canShowCertificateBtn()) {
            downloadCertificateBtn = <AppButton key={5} buttonCls="close-alert-button"
                                                buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                                clickHandler={downloadCertificate.bind(this, Skilltron.model.UserCertificate.CertificateTypes.JOURNEY, this.props.journeyData.journeyId)}/>;
        }
        return downloadCertificateBtn;
    },

    getModuleDate: function (item) {
        var scheduledDate = "";
        var isCompleted = item.isComplete;
        if (item.isClassRoomModule()) {
            if (item.batchMeta && !item.batchMeta.isNominationBatch) {
                if (item.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED && item.participantBatchStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT) {
                    scheduledDate = S.getLocaleText("skillDetailedView.journey.absentDateLabel").format(item.batchStartDate.format("D MMM"), item.batchEndDate.format("D MMM, YYYY"));
                    return <div className="classroom-absent">{scheduledDate}</div>
                }
            }
        }
        return "";
    },

    getModuleDetails: function (moduleId) {
        var journeyEnrollmentType = this.props.journeyData.enrollmentType;
        // Adaptive Journey
        if(this.props.journeyData.isAdaptiveJourney()){
            var me = this;
            this.setState({
                triggerUpdate: false
            })
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            var getSharedModule = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var moduleResponse = JSON.parse(response);
                    if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                            okButtonClickHandler: Utils.emptyFn
                        });
                    } else {
                        var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: (
                                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                                onModuleOpen={me.openModule.bind(null, moduleData)}
                                                                                                onEnrolled={me.setUpdate}
                                                                                                isJourneyMode={true}
                                                                                                user={me.props.user}
                                                                                                journeyEnrollmentType = {journeyEnrollmentType}/>
                                </SkilltronUI.util.LocalizedOverlay>
                            )
                        });
                    }

                }
            });
            getSharedModule.submitRequest();
        }else{
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
            var getSharedModule = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var moduleResponse = JSON.parse(response);
                    if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                            okButtonClickHandler: Utils.emptyFn
                        });
                    } else {
                        var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: (
                                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                                onPopupclose={Utils.emptyFn}
                                                                                                onEnrolled={me.onEnrolled}
                                                                                                onModuleOpen={Utils.emptyFn}
                                                                                                isJourneyMode={true}
                                                                                                user={me.props.user}
                                                                                                journeyEnrollmentType = {journeyEnrollmentType}/>
                                </SkilltronUI.util.LocalizedOverlay>
                            )
                        });
                    }

                }
            });
            getSharedModule.submitRequest();
        }

    },

    setUpdate: function (moduleData) {
        this.setState({
            triggerUpdate: true
        })
        var me = this;
        var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/moduleEnrollmentTracking?skillId={1}&moduleId={2}&moduleType={3}&trackingKey={4}".format(me.props.journeyData.journeyId, moduleData.skillId, moduleData.moduleId, moduleData.moduleType, me.props.journeyData.personalizedLearningItems.trackingKey))
        var moduleEnrollmentTracking = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var resp = JSON.parse(responseText);
            }
        })
        moduleEnrollmentTracking.submitRequest();
    },

    renderRecommendedSkills: function (inStyle) {
        return (<div className={"recommended-skills-ctr"} style={inStyle}>
            <svg width="209" height="208" viewBox="0 0 209 208" fill="none" xmlns="http://www.w3.org/2000/svg">
                <path
                    d="M68.533 45.179C39.1494 53.6145 28.8972 83.9789 27.444 98.1067C28.3332 109.329 23.02 126.256 40.8794 145.362C63.2036 169.244 61.6291 163.832 87.4678 177.358C108.139 188.178 130.287 176.819 138.777 169.786C145.984 162.478 163.15 142.028 174.157 118.692C187.916 89.5211 172.927 64.4781 154.463 49.2362C135.998 33.9944 105.262 34.6347 68.533 45.179Z"
                    fill="url(#paint0_linear)" fill-opacity="0.8"/>
                <path
                    d="M74.497 53.3124C51.536 74.5135 42.7683 102.067 41.2546 113.194C39.1867 120.059 38.9985 138.595 54.7891 157.82C70.5797 177.045 104.606 174.918 119.646 171.452C129.153 169.892 152.248 160.785 168.569 136.831C184.891 112.878 168.762 83.7395 158.657 72.1646C142.543 53.7061 97.4581 32.1114 74.497 53.3124Z"
                    fill="url(#paint1_linear)" fill-opacity="0.8"/>
                <g className={"floating-girl"}>
                    <path
                        d="M98.7105 53.2157C99.7315 53.5927 101.151 54.2759 102.446 55.5503C105.771 58.8197 105.674 63.6111 105.56 67.225C105.308 75.2329 101.989 81.6269 99.4888 85.4386C93.0026 93.8969 86.5164 102.355 80.0302 110.813C79.3707 111.184 73.963 114.113 67.888 111.591C63.8122 109.899 61.8716 106.467 60.2602 103.652C59.0756 101.582 57.7042 99.1146 57.7696 95.7128C57.7847 94.9253 57.8697 92.2169 59.5339 89.4858C61.5715 86.1414 63.9621 86.0697 67.5248 82.1179C68.9343 80.5544 69.8769 79.105 70.4307 78.1742C70.9209 76.4332 71.6296 73.7395 72.2986 70.391C73.3132 65.313 73.2664 63.5859 74.3743 60.5314C75.1581 58.3702 76.1783 55.5568 78.6291 53.0593C82.0575 49.5659 88.5874 46.3967 94.0423 48.8941C96.4587 50.0008 97.9177 51.9177 98.7105 53.2157Z"
                        fill="#1F2E45"/>
                    <path
                        d="M98.7625 55.8611C99.2974 56.2408 100.188 56.9796 100.89 58.1964C101.72 59.6348 101.855 60.9938 101.876 61.6729C102.873 61.8703 103.683 62.5388 103.92 63.4016C104.251 64.6131 103.421 66.1007 101.876 66.5506C101.613 67.803 100.983 69.9416 99.3333 72.0508C98.3539 73.3031 97.3074 74.1713 96.4793 74.7491C96.4626 75.5363 96.5208 77.6727 97.9322 79.834C99.2982 81.9258 101.147 82.8401 101.876 83.1555C104.842 83.8497 107.809 84.5447 110.774 85.2397C113.266 88.9589 116.64 94.9937 118.481 103.081C119.868 109.175 119.941 114.487 119.687 118.361C113.685 120.038 105.418 121.684 95.5193 121.709C84.2138 121.738 74.9219 119.642 68.5108 117.662C68.2679 114.771 68.2481 111.375 68.7443 107.621C70.0857 97.4727 74.5016 89.9843 77.5353 85.7494C80.5982 84.764 83.661 83.7779 86.7241 82.7917C87.2782 82.4779 88.6603 81.5961 89.5261 79.834C90.6103 77.6273 90.1379 75.5598 89.9931 75.0085C89.162 74.4912 87.4244 73.2517 86.2571 70.961C85.4265 69.3313 85.2197 67.8279 85.1673 66.9136C83.3335 66.1097 82.7898 64.1496 83.455 63.0999C83.9331 62.3452 85.0839 61.9837 86.2571 62.2438C87.5021 60.3283 88.8393 59.355 89.8374 58.8188C91.3906 57.9847 92.5075 58.0051 95.7528 56.9509C97.0462 56.5304 98.0868 56.1319 98.7625 55.8611Z"
                        fill="#FFB987"/>
                    <path
                        d="M77.5353 85.7495L86.7242 82.7921C87.4196 83.4096 90.0946 85.6382 94.1963 85.7495C98.3445 85.8624 101.158 83.7331 101.876 83.1547C104.842 83.8496 107.809 84.5446 110.774 85.2396C109.08 89.7938 109.35 92.9746 109.971 95.0896C110.454 96.7375 111.503 98.4486 111.112 100.798C110.844 102.409 110.033 103.635 109.374 104.43C110.567 109.609 111.76 114.789 112.954 119.968C107.996 120.954 101.779 121.76 94.6105 121.706C86.7427 121.647 80.0035 120.571 74.7629 119.352C75.9133 114.516 77.0638 109.68 78.2142 104.845C77.4546 104.042 76.5115 102.785 76.2424 101.109C75.8744 98.8164 76.9966 97.173 77.663 95.2964C78.3801 93.2769 78.8458 90.2074 77.5353 85.7495Z"
                        fill="url(#paint2_linear)" fill-opacity="0.85"/>
                    <path
                        d="M115.191 130.375H73.824C73.3255 130.375 72.9214 129.971 72.9214 129.472V102.323C72.9214 101.824 73.3255 101.42 73.824 101.42H115.191C115.689 101.42 116.093 101.824 116.093 102.323V129.472C116.093 129.971 115.689 130.375 115.191 130.375Z"
                        fill="#EDEDEF"/>
                    <path
                        d="M83.2993 137.328C86.7978 133.36 90.2294 131.231 92.5357 130.063C93.69 129.479 96.1389 128.337 106.442 126.12C111.599 125.01 114.176 124.455 116.508 124.148C119.998 123.688 137.698 121.355 140.274 127.261C141.308 129.63 139.546 132.496 139.444 132.658C138.636 133.935 137.267 135.042 132.387 136.498C127.047 138.091 123.877 138.366 123.877 138.366C117.61 138.909 104.703 140.242 87.5543 141.894C86.136 140.372 84.7177 138.85 83.2993 137.328Z"
                        fill="#111033"/>
                    <path
                        d="M69.4967 145.111C68.8383 145.466 68.1377 146.239 68.1476 146.979C68.16 147.917 69.3115 148.975 70.9496 148.952C71.495 149.924 72.6312 151.592 74.3743 151.857C76.054 152.112 77.4541 150.934 79.8746 148.744C82.006 146.815 84.5766 144.418 87.4505 141.583C86.2052 140.372 84.9598 139.161 83.7145 137.951C74.684 142.766 70.8081 144.692 70.0156 144.904C69.9774 144.914 69.7577 144.97 69.4967 145.111Z"
                        fill="#FFB987"/>
                    <path
                        d="M108.622 140.479C110.394 141.752 112.916 143.268 116.141 144.366C120.233 145.758 123.816 145.917 126.22 145.811C127.128 145.252 128.505 144.354 130.104 143.101C133.626 140.338 133.538 139.523 133.491 139.305C133.432 139.029 133.151 138.351 131.178 137.948C130.448 137.938 129.359 137.929 128.038 137.948C124.331 138.004 121.631 138.243 120.767 138.31C118.271 138.505 114.495 138.566 108.952 137.948C108.842 138.792 108.731 139.636 108.622 140.479Z"
                        fill="#FFB987"/>
                    <path
                        d="M50.194 127.054C49.3794 129.261 51.1848 132.435 54.5787 135.096C60.5581 137.493 68.0902 139.943 76.9691 141.583C86.9857 143.432 95.8249 143.717 102.81 143.451C110.014 142.796 114.993 140.901 115.056 138.988C115.114 137.212 110.941 135.254 105.509 134.007C94.4427 130.836 86.1535 128.323 81.0164 126.742C75.3076 124.985 67.4033 122.506 57.6661 123.732C52.4884 124.385 50.7344 125.589 50.194 127.054Z"
                        fill="#232240"/>
                    <path
                        d="M97.3703 115.422C97.3703 116.884 96.1856 118.068 94.724 118.068C93.2625 118.068 92.0776 116.884 92.0776 115.422C92.0776 113.96 93.2625 112.775 94.724 112.775C96.1856 112.775 97.3703 113.96 97.3703 115.422Z"
                        fill="#7F8FAF"/>
                    <path
                        d="M153.387 152.721C153.452 150.732 153.519 148.743 153.584 146.754C155.215 146.8 156.525 147.896 156.749 149.167C157.033 150.778 155.574 152.675 153.387 152.721ZM158.176 149.245C157.927 147.288 156.067 145.552 153.661 145.353V143.952H138.562C138.77 147.429 138.977 150.905 139.184 154.382C139.963 157.545 142.798 159.795 146.035 159.83C149.326 159.866 152.246 157.601 153.039 154.382C156.226 154.406 158.49 151.711 158.176 149.245Z"
                        fill="#CBDBF9"/>
                </g>
                <defs>
                    <linearGradient id="paint0_linear" x1="160.736" y1="54.6878" x2="47.5378" y2="153.086"
                                    gradientUnits="userSpaceOnUse">
                        <stop stopColor="#E3F9FB"/>
                        <stop offset="1" stopColor="#E8FCFD"/>
                    </linearGradient>
                    <linearGradient id="paint1_linear" x1="156.572" y1="69.481" x2="51.4312" y2="153.635"
                                    gradientUnits="userSpaceOnUse">
                        <stop stopColor="#CDE7FC"/>
                        <stop offset="1" stopColor="#DEE7F9"/>
                    </linearGradient>
                    <linearGradient id="paint2_linear" x1="75.9564" y1="103.93" x2="112.963" y2="104.337"
                                    gradientUnits="userSpaceOnUse">
                        <stop stopColor="#3224B0"/>
                        <stop offset="1" stopColor="#5C68EB"/>
                    </linearGradient>
                </defs>
            </svg>
            <div className={"recommended-skills-msg"}>
                <div className={"msg"}>{S.getLocaleText("skillDetailedView.journey.skillsRecommended")}</div>
                <div className={"action-ctr"} onClick={this.getRecommendedSKills}>Click to view</div>
            </div>
        </div>)

    },

    isInProgress: function (item) {
        const isEvaluationInProgress = checkIsEvaluationInProgress(item);
        return (this.props.journeyData.isAdaptiveJourney() && item.isArtifact())
                || (item.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.OJT && item.ojtStatus !== Skilltron.model.Ojt.OjtStatus.NOT_STARTED)
                || (item.completionPercentage > 0 && item.completionPercentage !== 100)
                || isEvaluationInProgress;
    },

    getRecommendedSKills: function () {
        var journey = this.props.journeyData;
        var me = this;
        var trackingKey = Skilltron.app.AppHelper.getGuid();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingSkills")});
        var apiMethod = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/nextSkills?trackingKey={1}".format(journey.journeyId, trackingKey))
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiMethod,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var skills = JSON.parse(responseText);
                journey.personalizedLearningItems.skills = skills;
                journey.personalizedLearningItems.trackingKey = trackingKey;
                me.setState({
                  skills: skills
                });
                me.getCurvePath(false);
                me.props.onElementUpdate();
            }
        })
        getJourneyDetailsOperation.submitRequest();
    },

    renderTakeSurveyBtn: function (inStyle) {
        var journeyBgClr = !this.props.journeyData.isAdaptiveJourney() ? "standard-journey-bg-clr" : "adaptive-journey-bg-clr";
        if (this.props.journeyData.canRenderSurvey()) {
            if(this.props.isDashboardView && !this.props.journeyData.isAdaptiveJourney()) {
                const element = {
                    name: S.getLocaleText("skillDetailedView.journey.endOfJourneySurvey"),
                    moduleType: "endOfSurvey",
                    estimatedTime: 0, 
                    moduleImageUrl: "Images/journeySurvey/endOfJourneySurvey.png", 
                    completionPercentage: -1,
                    mandatoryId: "end-of-survey"
                }
                return <StandardJourneyElementCard user={this.props.user}
                            inStyle={inStyle}
                            onClickModule={this.showSurveyForm}
                            isLocked={this.props.journeyData.completedPercentage < 100}
                            element={element}
                            isStandardJourney={!this.props.journeyData.isAdaptiveJourney()}
                            isDripJourney={this.props.journeyData.isDripJourney()}
                            isViewAllScreen={this.props.isViewAllScreen}
                            />
            }

            return (
                <div
                    key="end-of-journey-survey"
                    className={`corp-new-journey-item standard-journey-ctr ${
                        this.props.isViewAllScreen ? "card-mini-view" : ""
                    }`}
                    style={inStyle}
                >
                    <div className={`module-details ${journeyBgClr}`}>
                        <div className="desc">
                            {S.getLocaleText("skillDetailedView.journey.endOfJourneySurvey")}
                        </div>
                    </div>

                    {this.props.journeyData.completedPercentage === 100 && (
                        <div className="module-action-ctr" onClick={this.showSurveyForm}>
                            <div className="module-action-msg">
                                {S.getLocaleText("moduleDetailedView.listing.takeSurveyLabel")}
                            </div>
                        </div>
                    )}
                </div>
            );
        }
    },

    showSurveyForm: function () {
        const {journeyData} = this.props;
        if (journeyData?.isUnSyncedTypeFormSurvey()){
            var typeFormRef = this.refs.typeformEmbed;
            typeFormRef.typeform.open();
        }
        else{
            if (journeyData.evaluationId > 0){
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay
                            ctrCls={"module-detail-overlay module-survey-answer-overlay evaluations-survey-overlay"}>
                            <SkilltronUI.view.survey.SurveyAnsweringWidget
                                evaluationId={journeyData.evaluationId}
                                evaluationRunId={journeyData.evaluationRunId}
                                onSubmit={this.closeSurveyForm}
                                user={this.props.user}
                                onClose={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }

        }
    },

    closeSurveyForm: function () {
        const {journeyData} = this.props;
        if (journeyData?.isUnSyncedTypeFormSurvey()){
            var typeFormRef = this.refs.typeformEmbed;
            if (typeFormRef) {
                typeFormRef.typeform.close();
                this.initiateJourneyRender();
            }
        }
        else{
            journeyData.evaluationId = 0;
            journeyData.evaluationRunId = 0;
            this.initiateJourneyRender();
            Skilltron.app.AppHelper.hideUserAlert();
            this.props.onElementUpdate();
        }
    },
    
    initiateJourneyRender: function () {
        this.getCurvePath();
        $("#corp-journey-curve").children(":first").animate({
            scrollLeft: 0
        });
    },
    renderTypeFormEmbedWidget: function () {
        var toRender = "";
        //TODO(typeform): needs to removed in tech-debt
        if (this.props.journeyData.canRenderSurvey()) {
            toRender = <TypeformEmbed
                popup
                autoOpen={false}
                autoClose={1}
                url={this.props.journeyData.userSurveyUrl}
                hideHeaders
                hideFooter
                ref={"typeformEmbed"}
                style={{top: 100}}
                onSubmit={this.onTypeFormSubmit}
            />
        }
        return toRender;
    },

    updateSubmittedSurveys : function () {
        var surveyArray = sessionStorage.getItem('submittedSurveys');
        var newSurveyArray=  surveyArray = surveyArray ? JSON.parse(surveyArray) : [];
        newSurveyArray.push(this.props.journeyData.surveyId)
        sessionStorage.setItem('submittedSurveys',JSON.stringify(newSurveyArray));
    },

    onTypeFormSubmit: function () {
        this.updateSubmittedSurveys();
        this.closeSurveyForm();
    }

});
