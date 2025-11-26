import BetaTag from "../../../components/BetaTag";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.LearnerActivityItemDisplay = React.createClass({
    propTypes: {
        canAccess: React.PropTypes.bool,
        activityData: React.PropTypes.object.isRequired,
        onActivitySelection: React.PropTypes.func,
        isConciseView: React.PropTypes.bool,
        isSelected: React.PropTypes.bool,
        showStartingProgress: React.PropTypes.bool,
        isActivitySelected: React.PropTypes.bool,
        isSelectable: React.PropTypes.bool,
        availableLangCount: React.PropTypes.number,
        canShowMandatoryTag: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            canAccess: true,
            isConciseView: false,
            isSelected: false,
            onActivitySelection: Utils.emptyFn,
            showStartingProgress: false,
            isActivitySelected: false,
            isSelectable: false,
            availableLangCount: 1,
            canShowMandatoryTag: false
        };
    },

    render: function () {
        var activityDisplayMeta = this.props.activityData.getActivityTypeDisplayMeta();

        var learnerProgressIndicator, extraCls = "",isResultViewDisabled = false;
        if (!this.props.isConciseView) {
            if (this.props.activityData.isCompleted) {
                var buttonText = S.getLocaleText("common.view");
                var reAttemptsctr = "";
                
                if (this.props.activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
                    var canHideQuizResults = this.props.activityData.metaInformation && JSON.parse(this.props.activityData.metaInformation).canHideResults
                    buttonText = S.getLocaleText("moduleDetailedView.listing.viewResultButton");
                    if (this.props.activityData.isReattemptAllowed && this.props.activityData.reattemptsPending !== 0) {
                        var msg = this.props.activityData.reattemptsPending === -1 ? S.getLocaleText("moduleDetailedView.listing.reattempt") : S.getLocaleText("moduleDetailedView.listing.attemptsRemaing").format(this.props.activityData.reattemptsPending);
                        reAttemptsctr = <div className={"reattempt-cnt-ctr"}>
                            {msg}
                        </div>
                    }
                    else if(canHideQuizResults){
                        if(this.props.activityData.isRevealed){
                            buttonText = S.getLocaleText("common.viewAnswers")
                        }
                        else{
                            isResultViewDisabled = true;
                            buttonText = S.getLocaleText("assignmentView.gradeListing.user.submitted")
                        }
                    }
                }

                if(this.props.activityData.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && this.props.activityData.isGraded){
                    
                    buttonText = this.props.activityData.userStatus === this.participantStatus.INPROGRESS ? S.getLocaleText("moduleDetailedView.listing.continueButton") : S.getLocaleText("moduleDetailedView.listing.viewResultButton");
  
                }
                learnerProgressIndicator =
                    <div className="activity-learner-progress text-center">
                        {this.props.activityData.completionDate!==null &&
                            <div className="progress-text">{"{0} {1}".format(S.getLocaleText("moduleDetailedView.listing.activityCompletedOn"),
                                moment(this.props.activityData.completionDate).format("DD MMM'YYYY"))}
                            </div>
                        }
                        <div className="activity-learner-buttons-ctr">
                            <AppButton buttonLabel={buttonText}
                                       disabled={!this.props.canAccess || isResultViewDisabled}
                                       buttonCls="action view-again-button text-uppercase"
                                       buttonIconCls="icon-correct"/>
                            {reAttemptsctr}
                        </div>
                    </div>;
            }
            else if(this.props.activityData.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && this.props.activityData.isConsumed){
                var buttonText ="";
                if(this.props.activityData.userStatus === this.participantStatus.SUBMITTED && this.props.activityData.isGraded){
                    buttonText = S.getLocaleText("moduleDetailedView.listing.viewResultButton");
                }
                else if(this.props.activityData.isInProgress && this.props.activityData.userStatus === this.participantStatus.INPROGRESS){
                    buttonText = S.getLocaleText("moduleDetailedView.listing.continueButton");
                }
                else{
                    buttonText =  S.getLocaleText("common.view");
                }
                learnerProgressIndicator =
                    <div className="activity-learner-progress text-center">
                        <div className="activity-learner-buttons-ctr">
                            <AppButton buttonLabel={buttonText}
                                       disabled={!this.props.canAccess}
                                       buttonCls="action view-again-button text-uppercase"
                                       buttonIconCls="icon-correct"/>
                        </div>
                    </div>;
            }
            else if (this.props.activityData.isInProgress) {
                learnerProgressIndicator =
                    <div className="activity-learner-progress text-center">
                        <div className="activity-learner-buttons-ctr">
                            <AppButton buttonLabel="moduleDetailedView.listing.continueButton"
                                       disabled={!this.props.canAccess}
                                       buttonCls="action continue-button text-uppercase" buttonIconCls="icon-continue"/>
                        </div>
                    </div>;
            } else {
                var startIcon = this.props.canAccess ? "icon-start" : "icon-password";
                learnerProgressIndicator =
                    <div className="activity-learner-progress text-center">
                        <div className="activity-learner-buttons-ctr">
                            <AppButton buttonLabel="moduleDetailedView.listing.startNowButton"
                                       disabled={!this.props.canAccess}
                                       buttonCls="action start-now-button text-uppercase" buttonIconCls={startIcon}/>
                        </div>
                    </div>;
            }
        } else {
            extraCls += " concise-view";
            if (this.props.activityData.isCompleted) {
                learnerProgressIndicator = <AppIcon ctrCls="concise-complete-indicator" iconCls="icon-correct"/>;
            }
        }

        var onActivitySelection = this.navigateToActivity;
        if ((!this.props.canAccess && !this.props.isSelectable) || isResultViewDisabled) {
            extraCls += " not-clickable";
            if(!isResultViewDisabled){
                extraCls += " list-item-disabled"
            }
            onActivitySelection = Utils.emptyFn;
        }

        extraCls += this.props.isSelected ? " selected" : "";
        var startingProgressLine = this.props.showStartingProgress ? <div className={"start-progress"}/> : "";
        var extraButton = "";
        if (this.props.isSelectable) {
            if (this.props.isActivitySelected) {
                extraButton = (
                    <div>
                        <AppIcon iconCls="icon-correct" ctrCls="selection-indicator selected add-journey"/>
                    </div>
                );
            } else {
                extraButton = (
                    <div className="selection-indicator blank-selection"/>
                );
            }
        }

        var availableLanguagesText = this.props.availableLangCount > 1 ? <div
            className={"available-lang-txt"}>{S.getLocaleText("skillDetailedView.activitiesListingView.activityLangCount").format(this.props.availableLangCount)}</div> : "";
        
        var betaTag = this.props.activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2 
                        ? <BetaTag tagCls="activity-beta-tag"/> 
                        : "";

        return (
            <li className={"activity-details activity-list-item list-item show-loading-placeholder " + extraCls}
                onClick={onActivitySelection}>
                <div className="activity-type-info activity-type-image text-center">
                    <AppIcon ctrCls="activity-type-icon" iconCls={activityDisplayMeta.iconCls}/>
                </div>
                <div className={"activity-name-container"}>
                    <div className="activity-info activity-description-detail learner-view ">
                        {this.props.activityData.name}
                        {betaTag}
                    </div>
                    {availableLanguagesText}
                    {this.getActivityVolumeInformation()}
                </div>
                {learnerProgressIndicator}
                {startingProgressLine}
                {extraButton}
            </li>);
    },

    getActivityEstimatedTimeInformation: function () {
        var activityDisplayMeta = this.props.activityData.getActivityTypeDisplayMeta(), toRender = "";
        if (!activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0) {

        } else if (this.props.isConciseView) {
            toRender = (
                <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")} isLinear={true}
                                                displayValue={activityDisplayMeta.estimatedTime}
                                                ctrCls=""
                                                clsName="icon-timer"/>);
        } else {
            toRender = (
                <div>
                    <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")} isLinear={true}
                                                    displayValue={activityDisplayMeta.estimatedTime}
                                                    ctrCls="hidden-sm hidden-md hidden-lg" clsName="icon-timer"/>
                    <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")}
                                                    displayValue={activityDisplayMeta.estimatedTime}
                                                    ctrCls="hidden-xs" clsName="icon-timer"/>
                </div>);
        }

        return toRender;
    },

    getActivityVolumeInformation: function () {
        var activityDisplayMeta = this.props.activityData.getActivityTypeDisplayMeta(),
            activityTimeData = this.props.activityData.getActivityTypeDisplayMeta(), toRender = "",
            {isMandatory, activityType} = this.props.activityData,
            {canShowMandatoryTag} = this.props;
        if (activityDisplayMeta.status) {
            toRender = <div className={"activity-status activity-information"}>
                {activityDisplayMeta.status}
            </div>
        } else {
            var isUntimedActivity = activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO || 
                        activityType === Skilltron.model.Activity.ActivityTypes.VIDEO;
            var isUntimed = !activityDisplayMeta.estimatedTime || activityDisplayMeta.estimatedTime < 0 || isUntimedActivity;
            toRender = <div className={"activity-information volume-duration-information"}>
                    {isMandatory && canShowMandatoryTag && this.getMandatoryTag()}
                <div className={"info-text volume-display {0}".format(isUntimed ? "unbordered" : "")}>
                    <span className={"volume-text"}>{activityDisplayMeta.volumeDisplay}</span>
                    {activityDisplayMeta.unit}
                </div>
                {!isUntimed ? <div className={"info-text duration-display"}>
                    <span className={"duration-text"}>{activityTimeData.estimatedTime}</span>
                    {S.getLocaleText("common.minutes")}
                </div> : ""}
            </div>
        }
        return toRender;
    },

    getMandatoryTag: function(){
        return <SkilltronUI.util.AppTag ctrCls={"mandatory-tag"} title={S.getLocaleText("common.required")} iconCls={"icon-mandatory-star"} isNewIcon={true}/>
    },

    navigateToActivity: function () {
        this.props.onActivitySelection(this.props.activityData);
    },

    participantStatus:{
        NOTSTARTED : 0,
        INPROGRESS : 1,
        SUBMITTED : 2
    }
});
