import { downloadCertificate } from "../../../helpers/CertificateHelper";
import { isUnenrollRestrictedFromBatch } from "../../../helpers/ClassroomHelper";
import VersionNumberTag from "../../versioning/components/VersionNumberTag";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");
import StarRating from "../../../components/StarRating";
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { isNilOrEmpty } from "../../../helpers/CommonHelper";

SkilltronUI.view.corporate.ModuleListItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        moduleRatingCount: React.PropTypes.number,
        onRatingChange: React.PropTypes.func,
        isTypeDurationNeeded: React.PropTypes.bool,
        isDueDateNeeded: React.PropTypes.bool,
        isStatusInfoNeeded: React.PropTypes.bool,
        isProgressBarNeeded: React.PropTypes.bool,
        showUnEnrolledButton: React.PropTypes.bool,
        showModuleImage: React.PropTypes.bool,
        canAccessModule: React.PropTypes.bool,
        ctrCls: React.PropTypes.string,
        renderLoadingItem: React.PropTypes.bool,
        onModuleItemClick: React.PropTypes.func,
        onUnEnrolling: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        showAsToCompleteItem: React.PropTypes.bool,
        isHostedModule: React.PropTypes.bool,
        isExternalProvider: React.PropTypes.bool,
        onleaderboardPointClick: React.PropTypes.func,
        isActivityAsPopup: React.PropTypes.bool,
        showLockModuleMsg: React.PropTypes.bool,
        canShowVersionTag: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isHostedModule:false,
            isTypeDurationNeeded: false,
            isDueDateNeeded: false,
            isStatusInfoNeeded: false,
            showUnEnrolledButton: false,
            isProgressBarNeeded: false,
            renderLoadingItem: false,
            showModuleImage: true,
            canAccessModule: true,
            onUnEnrolling: Utils.emptyFn,
            onRatingChange: Utils.emptyFn,
            isFullScreen: false,
            showAsToCompleteItem: false,
            isExternalProvider: false,
            onleaderboardPointClick: Utils.emptyFn,
            isActivityAsPopup: false,
            showLockModuleMsg: false,
            canShowVersionTag: false
        };
    },

    getInitialState: function () {
        return {
            progressBar: null,
            showPreRequisitesMessage: false,
            showDueLockMessage: false,
            showUnEnroll: false,
            currentTargetPosition: {
                left: 0,
                top: 0
            },
            showActivity: false,
            preRequisites: [],
            activities: [],
            loadingActivities: false,
            loadingPreRequisites: false,
            isCertificateAlertOpen: false
        }
    },

    componentWillMount: function () {
        if (this.props.moduleData.isLiveModule() && this.props.moduleData.metaInformation && this.props.moduleData.metaInformation.length > 0) {
            var meta = JSON.parse(this.props.moduleData.metaInformation);
            this.setState({
                scheduledDate: meta.scheduledDate,
                sessionDuration: meta.sessionDuration,
                learnerCount: meta.learnerCount || 0,
                sessionPresenterId: meta.sessionPresenterId,
                sessionPresenterUserName: meta.sessionPresenterUserName,
                sessionPresenterName: meta.sessionPresenterName
            });
        }
    },

    componentDidMount: function () {
        if (this.props.isProgressBarNeeded) {
            var module = this.props.moduleData;
            if (module.activityCount !== 0 && (module.isSelfPaced() || module.isMOOCMOdule())) {
                var completionPercentage = module.completionPercentage;
                if (module.moduleId !== 0) {
                    var progressColor = "#F6A609";

                    if (completionPercentage == 100) {
                        progressColor = "#33a457";
                    }

                    var progressBar = new ProgressBar.Line("#module-progress-{0}".format(module.moduleId), {
                        trailColor: '#d9d9d9',
                        color: progressColor,
                        strokeWidth: 1,
                        trailWidth: 1,
                        duration: 500
                    });

                    progressBar.animate(completionPercentage / 100);
                    this.setState({
                        progressBar: progressBar
                    });
                }
            }
        }
    },

    getOtherParticipantStatus: function () {
        var completionText = "";
        if (this.props.moduleData.isLiveModule()) {
            if (this.props.moduleData.completedLearnersCount > 0) {
                completionText = S.getLocaleText("moduleListItem.peopleAttended").format(this.props.moduleData.completedLearnersCount);
            } else {
                completionText = S.getLocaleText("moduleListItem.noOneAttended");
            }
            return completionText;
        }
        if (this.props.moduleData.completedLearnersCount > 0) {
            completionText = S.getLocaleText("moduleListItem.peopleCompleted").format(this.props.moduleData.completedLearnersCount)
        }
        return completionText;
    },

    renderOtherParticipantStatus: function () {
        var completionText = this.getOtherParticipantStatus();
        if (completionText) {
            return (
                <div className={"module-type module-completed-peers noleft-padding"}>
                    <AppIcon ctrCls="module-type-icon" iconCls={"icon-learner-completed"}/>
                    <div className="module-type-label">
                        {completionText}
                    </div>
                </div>
            );
        }
        return "";

    },

    renderEarnedLeaderBoardPoints: function () {
        var toRender = "";
        var moduleData = this.props.moduleData;
        var leaderBoardPoints = 0;
        if (this.props.moduleData.isComplete && moduleData.moduleCompletionPoints !== null) {
            var completionPointsObject = moduleData.moduleCompletionPoints;
            leaderBoardPoints = completionPointsObject.modulePoints + completionPointsObject.earlyCompletionPoints + completionPointsObject.assessmentPoints;
        }
        if (leaderBoardPoints) {
            toRender = <div
                className={"leaderboard-earned-points"}
                onClick={this.onPointsClick}>
                {S.getLocaleText("corpLandPageView.learnerProgressWidget.learnerAnalyticsView.leaderBoardPoint")}
                <span className={"points"}>{" - {0}".format(leaderBoardPoints)}</span>
            </div>
        }
        return toRender;
    },

    onPointsClick: function () {
        this.props.onleaderboardPointClick(true);
    },

    getActivitiesText: function () {
        var moduleData = this.props.moduleData;
        var activitiesToRender = [];
        var activities = moduleData.activities.map(function (activity) {
           return new Skilltron.model.Activity(activity);
        });
        activities.forEach(function (activity) {
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToRender.push(activity);
            }
        });
        if (activitiesToRender.length === 1) {
            return activitiesToRender[0].getActivityTypeDisplayMeta().typeName;
        } else {
            return "{0} {1}".format(activitiesToRender.length, S.getLocaleText("common.activities"));
        }
    },

    renderActivitiesCount: function () {
        var activityCountText = "";
        if (this.props.moduleData.isSelfPaced() || this.props.moduleData.isClassRoomModule()) {
            activityCountText = (
                <div className={"module-type module-activities noleft-padding"}>
                    <AppIcon ctrCls="module-type-icon" iconCls={"icon-activity2"}/>
                    <div className="module-type-label">
                        {this.getActivitiesText()}
                    </div>
                </div>);
        }
        return activityCountText;
    },

    renderPointsLabel: function (ctrCls="") {
        if(this.props.moduleData.isSelfPaced()){
            var leaderboardPointsSettingValue = this.props.user.getLeaderboardConfiguration();
            var learderBoardPoint = leaderboardPointsSettingValue.pointsTable.selfPacedModuleCompletion;
            if (this.props.moduleData.moduleLeaderboardPoints && this.props.moduleData.moduleLeaderboardPoints.points > learderBoardPoint){
                return (
                    <div className={`premium-points-indicator ${ctrCls}`}>
                        <img className="premium-points-icon" src="Images/merit_point.svg" />
                        <div className="premium-points-box above-normal-points">
                            <div className="premium-points-text">
                                {S.getLocaleText("moduleExploration.itemView.meritPoints")}
                            </div>
                        </div>
                    </div>
                )
            } else if (this.props.moduleData.moduleLeaderboardPoints && this.props.moduleData.moduleLeaderboardPoints.points < learderBoardPoint) {
                return (
                    <div className={`premium-points-indicator ${ctrCls}`}>
                        <img className="premium-points-icon" src="Images/merit_point.svg" />
                        <div className="premium-points-box below-normal-points">
                            <div className="premium-points-text">
                                {S.getLocaleText("moduleExploration.itemView.belowNormalPoints")}
                            </div>
                        </div>
                    </div>
                )
            }
        }
    },

    renderTypeAndOtherDetail: function () {
        return (<div className={"type-volume-other-info"}>
            {this.renderActivitiesCount()}
            {this.renderModuleType()}
            {this.renderOtherParticipantStatus()}
        </div>)
    },

    renderModuleTypeImage: function (imageUrl, wrapperClass) {

        return (
            <SkilltronUI.util.Tooltip message={this.props.moduleData.moocCourseProviderName} position={"top"}
                        ctrCls={"module-type {0} noleft-padding".format(wrapperClass)}>
                <div className="module-type-name mooc-provider-logo"
                     style={{backgroundImage: "url({0})".format(imageUrl)}}/>
            </SkilltronUI.util.Tooltip>
        )
    },

    renderModuleType: function () {
        var moduleTypeInfo = this.getModuleTypeInfo();
        var toRender;
        var type = this.props.moduleData.isMOOCMOdule() ? "mooc-type" : "self-type";
        if (this.props.moduleData.moduleTypeImageUrl) {
            toRender = this.renderModuleTypeImage(this.props.moduleData.moduleTypeImageUrl, type);
        } else {
            toRender = (
                <div className={"module-type noleft-padding"}>
                    <AppIcon ctrCls={"module-type-icon " + moduleTypeInfo.moduleTypeIconCls}
                             iconCls={moduleTypeInfo.moduleTypeIconCls}/>
                    <div className="module-type-label">
                        {moduleTypeInfo.moduleTypeText}
                    </div>
                </div>);
        }
        return toRender;
    },

    getModuleTypeInfo: function () {
        var moduleTypeText = "", moduleTypeIconCls = "", moduleData = this.props.moduleData;
        switch (moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                moduleTypeIconCls = "icon-self-paced3";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                moduleTypeIconCls = "icon-class-room2";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.moocModule");
                moduleTypeIconCls = "icon-mooc2";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.live");
                moduleTypeIconCls = "icon-live-module2";
                break;
        }
        return {
            moduleTypeText: moduleTypeText,
            moduleTypeIconCls: moduleTypeIconCls
        };
    },

    getModuleImage: function () {
        var details = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();

        var detail = details.find(function (item) {
            return item.moduleType === this.props.moduleData.moduleType
        }, this);

        return detail.defaultImagePlaceHolder;

    },

    getOptionItems: function () {
        var optionItems = [];
        var option = {
            value: "unEnroll",
            displayValue: S.getLocaleText("moduleListItem.menuOptions.unenroll"),
            iconCls: "icon-module-enrolled"
        };

        if (this.props.moduleData.isClassRoomModule()) {
            var batchInfo = new Skilltron.model.skill.ModuleBatch(this.props.moduleData.batchInfo);
            if (batchInfo.isNominationBatch) {
                option.displayValue = S.getLocaleText("moduleListItem.menuOptions.withdrawNomination");
            }
        }
        optionItems.push(option);
        return optionItems;
    },

    canShowUnEnroll: function () {
        const {moduleData={}, showUnEnrolledButton=false} = this.props;
        let isPresent = false;
        let isUnenrollEnabled = true;
        if (moduleData.isLiveModule()) {
            isPresent = moduleData.liveModuleAttendanceStatus === Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED;
        }
        if(moduleData.isClassRoomModule() && !isNilOrEmpty(moduleData.batchInfo)){
            const batchInfo = new Skilltron.model.skill.ModuleBatch(moduleData.batchInfo);
            const batchMeta = JSON.parse(batchInfo.batchMetaData);
            const isUserSelfEnrolled = moduleData.isUserSelfEnrolledToBatch(batchInfo.batchId) || false

            //For waitlisted learner alone unenroll is enabled irrespective of batch registration + unenroll restriction setting
            isUnenrollEnabled = moduleData.isInWaitlist || (!isUnenrollRestrictedFromBatch(batchMeta) && isUserSelfEnrolled);
        }
        return showUnEnrolledButton && !moduleData.autoPublish && !isPresent && !moduleData.isComplete && isUnenrollEnabled;
    },

    getUnEnrollOption: function () {
        var unEnrollOption = "";
        if (this.canShowUnEnroll()) {
            var optionsItems = this.getOptionItems();
            var optionRenderer = function (dropdownItem) {
                return (
                    <div className="user-context-item">
                        {/*<AppIcon iconCls={dropdownItem.iconCls}/>*/}
                        <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                    </div>);
            };

            var displayRenderer = function () {
                return (
                    <div className="user-context-item">
                        <AppIcon iconCls="icon-more"/>
                    </div>
                );
            };
            unEnrollOption = (
                <div className={"module-item-option"} onClick={function (e) {
                    e.stopPropagation();
                }}>
                    <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="module-list-options-dropdown"
                                               valueRenderFunction={optionRenderer}
                                               displayTriggerRenderer={displayRenderer}
                                               onSelect={this.triggerModuleManipulationOption}
                                               items={optionsItems}/>
                </div>);
        }
        return unEnrollOption;
    },

    render: function () {
        if (this.props.renderLoadingItem) {
            var isListView = !this.props.isFullScreen;
            return this.renderLoadingItem(isListView);
        } else {
            if (this.props.isFullScreen) {
                return this.renderFullScreenTypeModule();
            }
            var moduleData = this.props.moduleData, unEnrollOption = this.getUnEnrollOption();
            var readOnlyCls = this.props.moduleData.isNotAllowedToOpenModule() ? "read-only" : "";
            const versionTagCls =  this.props.moduleData.moduleTypeImageUrl ? "fullscreen-version-tag" : ""
            const versionTag  = this.props.canShowVersionTag ? this.renderVersionTag() : "";  // for rendering version tag in user skill details page below module info
            const tagNameCtrCls = this.isVersionEnabled() ? " version-name-ctr " : " ";
            return (
                <div className={"pending-course-item {0} {1} {2}".format(moduleData.isMandatory ? "mandatory" : "", this.props.ctrCls, readOnlyCls)}
                    key={moduleData.moduleId} onClick={this.state.isCertificateAlertOpen ? ()=>{} : this.openModule}
                    data-dz-unique-id={`${this.getUniqueId()}`}>
                    {this.renderModuleImage()}
                    <div className={"course-details"}>
                        <span className={"name"} title={moduleData.name}>{moduleData.name}
                        </span>
                        <div className={"tags-container full-width"}>
                            <SkilltronUI.util.AppTag title={moduleData.skillName} titles={moduleData.allSkills.map(i=> i.skillName)}
                                                     ctrCls={`skill-name ${tagNameCtrCls}`}/>
                            {
                                moduleData.isMandatory && (
                                    <SkilltronUI.util.AppTag title={S.getLocaleText("moduleListItem.compulsoryText")}
                                                             ctrCls={"mandatory"}/>
                                )
                            }
                            {this.renderVersionTag()}
                            {this.renderPointsLabel(tagNameCtrCls)}
                        </div>
                        <div className="module-info">
                            <div className={"module-description "}
                                dangerouslySetInnerHTML={{__html: moduleData.description.sanitizeForXSS()}}/>
                            {this.renderPointsLabel()}
                        </div>
                        {versionTag}
                        {this.renderTypeAndOtherDetail()}
                        {/*{this.renderLearnerstatusAndRemainingTime()}*/}
                    </div>
                    {this.renderRetirementTag()}
                    {this.renderDueDateInfo()}
                    {this.renderProgressBar()}
                    {(this.props.isDueDateNeeded) ?
                        <AppIcon ctrCls={"icon-right-arrow"} iconCls={"icon-right-arrow"}/> : ""}
                    {unEnrollOption}
                    {this.renderPrerequisiteMessage()}
                    {this.renderDueLockMessage()}
                    {this.renderActivityPopupIcon()}
                    {this.renderCertificateAlert()}
                </div>
            );
        }
    },

    onOptionClick: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            showUnEnroll: !this.state.showUnEnroll
        });
    },

    renderNewUnEnrollOption: function () {
        return (
            <div className="un-enroll-option" onClick={this.showConfirmationUnenrollFromModule}>
                {S.getLocaleText("moduleListItem.menuOptions.unenroll")}
            </div>
        );
    },
    renderCompulsoryBadge: function () {
        if (this.props.moduleData.isMandatory) {
            return <div className="compulsory-badge">{S.getLocaleText("moduleListItem.compulsoryText")}</div>;
        } else {
            return "";
        }
    },
    handleNonMobileCompatible: function(e){
        e.preventDefault();
        e.stopPropagation();
    },
    renderFullScreenTypeModule: function () {
        var moduleData = this.props.moduleData,
            moduleType = this.getModuleTypeInfo(),
            lockedCls = moduleData.isDueLockNeeded && (!this.props.moduleData.isAccessible) ? "locked" : "",
            moduleImageUrl = this.props.moduleData.moduleImageUrl || this.getModuleImage();
        var { moduleId } = this.props.moduleData;

        var isMoocModule = this.props.moduleData.isMOOCMOdule();
        var lockMessage = ((!this.props.moduleData.isAccessible) && this.props.moduleData.isSelfPaced())  || this.props.showLockModuleMsg?
            <div className={"lock-message"}>
                {S.getLocaleText("moduleListItem.lockedText")}
            </div> : "";

        var nonMobileCompatibleTag = "";
        if(this.props.moduleData.isGoOneModule() && !this.props.moduleData.isMobileCompatible()){
            nonMobileCompatibleTag = (<div className="non-mobile-compatible-block" onClick={this.handleNonMobileCompatible}>
                                        <SkilltronUI.util.Tooltip message={S.getLocaleText("moduleExploration.nonMobileCompatible")} position={"bottom"}>
                                            <AppIcon iconCls="icon-non-mobile-compatible" isNewIcon={true}/>
                                        </SkilltronUI.util.Tooltip>
                                      </div>)
        }
        var classroomStatusTag = "", dueInformation = this.getDueDateInfo();
        if (moduleData.isClassRoomModule()) {
            // comparison made using text
            var batchInfo = new Skilltron.model.skill.ModuleBatch(moduleData.batchInfo);
            if (batchInfo.isNominationBatch || moduleData.isInWaitlist) {
                classroomStatusTag = (<div className="started-module">
                        <div className={"status full-column {0}".format(dueInformation.colorCls)}>
                            <SkilltronUI.util.AppTag ctrCls="nominated-tag" title={dueInformation.dueDate}/>
                        </div>
                    </div>)
            }
        }

        const versionTagCls = (this.props.haveTabs || this.props.moduleData.moduleTypeImageUrl) ? "fullscreen-version-tag" : ""

        return (
            <div className={"full-screen-module-list-item-container {0} {1}".format(lockedCls, this.props.ctrCls)}
                 onClick={this.openModule} onBlur={this.onModuleBlur} tabIndex={0} data-dz-unique-id={`${this.getUniqueId()}`}>
                <div className="module-image-container">
                    <div className={"image-and-lock"}>
                        <SkilltronUI.util.SlickImage ctrCls={"image "} imageUrl={moduleImageUrl} uniqueId={`module-list-image-1743698663326-${moduleId}`}/>
                        {lockMessage}
                        {nonMobileCompatibleTag}
                    </div>
                    {this.renderPointsLabel()}
                    {this.renderRetirementTag()}
                </div>
                <div className="module-details">
                    <div className="module-name-options">
                        <div className="module-name" title={moduleData.name} data-dz-unique-id={`${this.getUniqueId()}-module-name`}>
                            {moduleData.name}
                        </div>
                        {
                            this.canShowUnEnroll() ? (<div className="module-options" onClick={this.onOptionClick}>
                                <AppIcon ctrCls="options-icon" iconCls="icon-more"/>
                                {this.state.showUnEnroll ? this.renderNewUnEnrollOption() : ""}
                            </div>) : ""
                        }

                    </div>
                    <div className="module-mooc-ctr">
                        <div className="module-tags">
                            <SkilltronUI.util.AppTag title={moduleData.skillName} ctrCls={" "} uniqueId={`module-item-skillname-1743699772133-${moduleId}`}/>
                        </div>
                        {this.props.moduleData.moduleTypeImageUrl ?
                        <SkilltronUI.util.Tooltip message={this.props.moduleData.moocCourseProviderName} position={"top"}
                                                  ctrCls={"mooc-image-ctr"}>
                            <SkilltronUI.util.SlickImage ctrCls="mooc-image"
                                                         imageUrl={this.props.moduleData.moduleTypeImageUrl}
                                                         uniqueId={`module-item-image-1743699772134-${moduleId}`}/>
                        </SkilltronUI.util.Tooltip> : <SkilltronUI.util.AppTag title={moduleType.moduleTypeText} ctrCls={" "} uniqueId={`module-item-type-1743699772135-${moduleId}`}/> }
                        {classroomStatusTag}
                        {this.renderVersionTag(versionTagCls)}
                    </div>
                </div>
                <div className={"bottom-content {0}".format(isMoocModule ? "mooc-bottom-content" : "")}>
                    {this.getBottomContentForFullScreen()}
                    {this.renderEarnedLeaderBoardPoints()}
                    {this.props.user.isCreatorEconomyEnabled() &&
                            this.props.moduleData.canShowStarRating() &&
                                this.renderStarRatings()}
                </div>
                {this.renderProgressBar()}
                {this.renderPrerequisiteMessage()}
            </div>
        )
    },

    renderStarRatings: function () {
        return <div className={"star-rating-container"} data-dz-unique-id={`${this.getUniqueId()}-module-item-star`}>
            <div className="rate-module" data-dz-unique-id={`${this.getUniqueId()}-module-item-star-rating-text`}>
                {S.getLocaleText("moduleDetailedView.listing.rateThisModule")}
            </div>
            <StarRating
                total={5}
                rating={this.props.moduleRatingCount}
                onChange={this.props.onRatingChange} />
        </div>
    },

    onModuleBlur: function (e) {
        e.preventDefault();
        this.setState({
            showUnEnroll: false
        });
    },

    renderRetirementTag: function () {
        if(!this.props.moduleData.isRetired || !this.props.user.isContentRetirementEnabled()){
            return;
        }

        const isRetired = moment(this.props.moduleData.removedOn).isBefore(moment());
        const retiringText = Skilltron.model.skill.SkillModule.getRemainingDaysTextForRetirement(this.props.moduleData);
        return (
            <div className={`retiring-tag ${isRetired ? 'retired' : ''}`}>
                <AppIcon isNewIcon={true} iconCls={isRetired ? "forbidden-icon" : "hour-glass-icon"} ctrCls={"retired-icon"} />
                <span>{retiringText}</span>
            </div>
        );
    },

    getBottomContentForFullScreen: function () {
        var moduleData = this.props.moduleData;
        var dueInformation = "", colorClass = "", iconCls = "";
        if (moduleData.isLiveModule()) {
            dueInformation = this.getSessionScheduleInfo();
            if (dueInformation.dueDate && dueInformation.dueDateText) {
                return (
                    <div className="started-module">
                        <div className="status" data-dz-unique-id={`${this.getUniqueId()}-module-item-progress`}>{dueInformation.dueDateText}</div>
                        <div className="date-info">
                            <div className="date" data-dz-unique-id={`${this.getUniqueId()}-module-item-due-date`}>{dueInformation.dueDate}</div>
                        </div>

                    </div>
                );
            } else {
                return (
                    <div className={"started-module with-icon {0}".format(dueInformation.cssAnimationText)}>
                        {dueInformation.iconCls === "icon-circle" ? <div className="icon-circle"/> :
                            <AppIcon ctrCls={dueInformation.iconCls} iconCls={dueInformation.iconCls}/>}
                        <div data-dz-unique-id={`${this.getUniqueId()}-module-item-due-date`}
                            className={"status full-column text-center {0}".format(dueInformation.colorCls)}>{dueInformation.dueDateText}</div>
                    </div>
                );
            }
        } else {
            dueInformation = this.getDueDateInfo();
            var batchInfo = new Skilltron.model.skill.ModuleBatch(moduleData.batchInfo);
            if (!batchInfo.isNominationBatch && !moduleData.isInWaitlist) {
                if (dueInformation.dueDate) {
                    return (
                        <div className={"started-module {0}".format(dueInformation.showRemainingText ? "show-survey" : "")}>
                            <div className="status" data-dz-unique-id={`${this.getUniqueId()}-module-item-progress`}>{dueInformation.dueDateText}</div>
                            <div className="date-info">
                                <div className="date" data-dz-unique-id={`${this.getUniqueId()}-module-item-due-date`}>{dueInformation.dueDate}</div>
                            </div>
                        </div>
                    );
                } else {
                    if (dueInformation.iconCls) {
                        return (
                            <div className={"started-module with-icon {0}".format(dueInformation.cssAnimationText)}>
                                <AppIcon ctrCls={dueInformation.iconCls} iconCls={dueInformation.iconCls}/>
                                <div data-dz-unique-id={`${this.getUniqueId()}-module-item-due-date`}
                                    className={"status full-column text-center {0}".format(dueInformation.colorCls)}>{dueInformation.dueDateText}</div>
                            </div>
                        );
                    }
                    return (
                        <div className="started-module">
                            <div className="status full-column" data-dz-unique-id={`${this.getUniqueId()}-module-item-due-date`}>{dueInformation.dueDateText}</div>
                        </div>
                    );
                }
            }
        }
    },
    triggerModuleManipulationOption: function (selectedOption) {
        switch (selectedOption.value) {
            case "unEnroll":
                this.showConfirmationUnenrollFromModule(selectedOption);
                break;
        }
    },
    showConfirmationUnenrollFromModule: function () {
        const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
        if(this.props.moduleData.isVersionedModule() && versionConfig?.isVersionEnabled){
            this.showVersionUnEnrollConfirmation();
        }else{
            var confirmationText = S.getLocaleText("skillsView.listing.unEnrollConfirmationForModule").format(this.props.moduleData.name);
            var moduleData = this.props.moduleData;
            var audienceMeta = (moduleData.audienceMeta) ? JSON.parse(moduleData.audienceMeta) : "";
            if (audienceMeta.additionalBatches && audienceMeta.additionalBatches.length > 0) {
                this.openModule();
            } else {
                var batchInfo = new Skilltron.model.skill.ModuleBatch(moduleData.batchInfo);
                if (batchInfo.isNominationBatch) {
                    confirmationText = S.getLocaleText("skillsView.listing.unEnrollNominationConfirmation").format(this.props.moduleData.name);
                }
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                messageText={confirmationText}
                                onSubmit={this.unEnrollUserFromModule}
                                onCancel={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        }
    },

    showVersionUnEnrollConfirmation(){
        const moduleData = this.props.moduleData;
        const messageText = S.getLocaleText("moduleDetailedView.listing.unenrollVersionAlert").format(moduleData.name, moduleData?.versionNumber);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay 
                                        key={new Date().valueOf()}
                                        ctrCls={"full-app-overlay version-selection-overlay"}>
                            <CorporateUserConfirmationAlertV2   ctrCls={"version-selection-ctr"}
                                    messageText={messageText}
                                    noButtonText={S.getLocaleText("common.cancelButton")}
                                    yesButtonText={S.getLocaleText("moduleDetailedView.listing.unEnrollButton")}
                                    onCancel={()=> {Skilltron.app.AppHelper.hideUserAlert()}}
                                    onSubmit={this.unEnrollUserFromModule}/>                                      
                            </SkilltronUI.util.LocalizedOverlay>
                        )
        });
    },
    unEnrollUserFromModule: function () {
        var me = this;
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillsView.listing.unEnrollingFromModule").format(this.props.moduleData.name)});
        var unMapUserFromModuleRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/unmapPariticipantFromModule/{0}/{1}".format(this.props.moduleData.moduleId, this.props.user.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.fire("corporateflow:unenrollFromModule", me.props.moduleData);
                me.props.onUnEnrolling(me.props.moduleData.moduleId);
            }
        });
        unMapUserFromModuleRequest.submitRequest();
    },

    renderPrerequisiteMessage: function () {
        var preRequisitesMessage = "";
        if (this.state.showPreRequisitesMessage) {
            var preReqModules = this.props.moduleData.getPreRequisiteModuleNames();
            preRequisitesMessage = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"prerequisite-message"}>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.prereqModulesMessage").format(preReqModules.join(", "))}
                        </div>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.dismissButton"
                                   clickHandler={this.dismissPreRequisitesMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return preRequisitesMessage;
    },

    renderDueLockMessage: function () {
        var preRequisitesMessage = "";
        if (this.state.showDueLockMessage) {
            preRequisitesMessage = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"prerequisite-message"}>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.activitiesView.dueLockMessage").format(moment(this.props.moduleData.moduleDueDate).format("MMM Do, YYYY [at] hh:mm A"))}
                        </div>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="Dismiss"
                                   clickHandler={this.dismissDueLockMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return preRequisitesMessage;
    },

    dismissPreRequisitesMessage: function (e) {
        e.stopPropagation();
        this.setState({
            showPreRequisitesMessage: false
        })
    },

    dismissDueLockMessage: function (e) {
        e.stopPropagation();
        this.setState({
            showDueLockMessage: false
        })
    },

    getLearnerStatusAndRemainingTime: function () {
        var completionText = S.getLocaleText("moduleListItem.learnerStatus.yetToStart");
        if (this.props.moduleData.isSelfPaced()) {
            if (!this.props.moduleData.isComplete) {
                if (this.props.moduleData.completedActivitiesCount > 0 && (this.props.moduleData.activityCount !== this.props.moduleData.completedActivitiesCount)) {
                    completionText = S.getLocaleText("moduleListItem.learnerStatus.inProgress");
                } else if (this.props.moduleData.activityCount === this.props.moduleData.completedActivitiesCount) {
                    completionText = S.getLocaleText("moduleListItem.learnerStatus.completed");
                }
            } else {
                completionText = S.getLocaleText("moduleListItem.learnerStatus.completed");
            }
        } else if (this.props.moduleData.isClassRoomModule()) {
            var isPresent = false;
            if (this.props.moduleData.participationLog) {
                var participationLog = JSON.parse(this.props.moduleData.participationLog);
                if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                    var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                        return log.attendance === 0;
                    });
                    isPresent = (presentSessions.length > 0);
                } else {
                    isPresent = (participationLog.attendance === 0);
                }
            }
            if (this.props.moduleData.batchInfo && this.props.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                if (!isPresent) {
                    completionText = S.getLocaleText("moduleListItem.learnerStatus.completedNotAttended");
                } else {
                    completionText = S.getLocaleText("moduleListItem.learnerStatus.completedAndAttended");
                }
            } else {
                completionText = S.getLocaleText("moduleListItem.learnerStatus.scheduled");
            }
        } else if (this.props.moduleData.isLiveModule()) {
            return this.renderSessionAttendanceInfo();
        }

        return completionText;
    },

    renderLearnerstatusAndRemainingTime: function () {
        var completionText = this.getLearnerStatusAndRemainingTime();
        return (<div className={"status-time"}>
            <div className={"completion-text"}>
                {S.getLocaleText("moduleListItem.learnerStatus.statusText")}
                <span>{completionText}</span>
            </div>
            {this.renderDurationInfo()}
        </div>);
    },

    getSessionAttendanceInfo: function () {
        var completionText = "";
        var moduleData = this.props.moduleData;
        if (moduleData.isDraft()) {
            completionText = S.getLocaleText("moduleListItem.sessionAttendance.scheduled");
        } else if (moduleData.isLiveNow || Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleData.moduleId)) {
            completionText = S.getLocaleText("moduleListItem.sessionAttendance.live");
        } else {
            switch (moduleData.liveModuleAttendanceStatus) {
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED:
                    completionText = S.getLocaleText("moduleListItem.sessionAttendance.completedAndWatchedLive");
                    break;
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ABSENT:
                    completionText = S.getLocaleText("moduleListItem.sessionAttendance.completedNotWatchedLive");
                    break;
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.UNKNOWN:
                    completionText = S.getLocaleText("moduleListItem.sessionAttendance.completed");
                    break;
                default:
                    completionText = "";
                    break;
            }
        }
        return completionText;
    },

    renderSessionAttendanceInfo: function () {
        var completionText = this.getSessionAttendanceInfo();
        return (
            <div className={"status-time"}>
                <div className={"completion-text"}>
                    {S.getLocaleText("moduleListItem.sessionAttendance.statusText")}<span>{completionText}</span>
                </div>
                {this.renderDurationInfo()}
            </div>);
    },

    getSessionScheduleInfo: function () {
        var dueDateText = "", dueDate = "", showDownloadCertificateBtn = false, enrolledDate="", moduleStatusCls="";
        var moduleData = this.props.moduleData, cssAnimationText = "", colorCls = "", iconCls = "";
        var liveModuleMeta = moduleData.getMetaInformationObjectBasedOnType();
        // If this learner is presenter
        if (moduleData.isDraft()) {
            if (moduleData.isLiveNow || Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleData.moduleId)) {
                dueDateText = S.getLocaleText("skillDetailedView.listing.liveSessionJoinNow");
                cssAnimationText = "live-now-animation";
                colorCls = "red";
                iconCls = "icon-circle";
            }
            else {
                var sessionStart = moment(this.state.scheduledDate);
                var now = moment();
                if (now.diff(sessionStart, "minutes") > 60) {
                    dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleNotStarted"));
                    dueDate = "{0} ({1})".format(moment(this.state.scheduledDate).format("MMM Do, YYYY [at] hh:mm A "), Skilltron.app.AppHelper.getTimeZoneString());
                    moduleStatusCls = "not-started";
                }
                else {
                    dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleScheduledFor"));
                    dueDate = "{0} ({1})".format(moment(this.state.scheduledDate).format("MMM Do, YYYY [at] hh:mm A "), Skilltron.app.AppHelper.getTimeZoneString());
                    moduleStatusCls = "not-started";
                }
            }
        } else if (moduleData.isLiveNow || Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleData.moduleId)) {
            cssAnimationText = "live-now-animation";
            dueDateText = S.getLocaleText("skillDetailedView.listing.liveSessionJoinNow");
            moduleStatusCls = "live-now-animation";
            colorCls = "red";
            iconCls = "icon-circle";
        } else {
            switch (moduleData.liveModuleAttendanceStatus) {
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED:
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ABSENT:
                    dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleAttendedOn"));
                    moduleStatusCls = "completed";
                    if (moduleData.isComplete) {
                        dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleAttendedOn"));
                        dueDate = moment(moduleData.completedOn).format("MMM Do, YYYY");
                        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
                        showDownloadCertificateBtn = moduleData.isCertificateDownloadAllowed(certificatePreference);
                        moduleStatusCls = "completed";
                    }
                    else if (moduleData.isSyncingInProgress() && !moduleData.isSessionWithInScheduledDuration()) {
                        dueDateText = S.getLocaleText("skillDetailedView.listing.awaitingSyncMsg");
                        moduleStatusCls = "in-progress";
                    }
                    else if (liveModuleMeta.recordSession && liveModuleMeta.isRecordingAvailable && !moduleData.isMSTeams()) {
                        dueDateText = S.getLocaleText("skillDetailedView.listing.recordingAvailable");
                        cssAnimationText = "alert-text";
                        colorCls = "green";
                        moduleStatusCls = "due-locked";
                    }
                    else if (moduleData.isSessionWithInScheduledDuration()) {
                        dueDateText = S.getLocaleText("skillDetailedView.listing.liveSessionJoinNow");
                        cssAnimationText = "live-now-animation";
                        colorCls = "red";
                        iconCls = "icon-mic-new";
                        moduleStatusCls = "live-now-animation";
                    } else if ((liveModuleMeta.recordSession && !liveModuleMeta.isRecordingAvailable && !moduleData.isMSTeams()) || moduleData.isSessionWithInScheduledDuration()) {
                        dueDateText = S.getLocaleText("skillDetailedView.listing.recordingProcess");
                        cssAnimationText = "alert-text";
                        colorCls = "green";
                        iconCls = "icon-circle";
                        moduleStatusCls = "in-progress";
                    }
                    else if (moduleData.liveModuleAttendanceStatus === Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED) {
                        dueDateText = S.getLocaleText("skillDetailedView.listing.partiallyAttended");
                        moduleStatusCls = "completed";
                    }
                    else if (moduleData.liveModuleAttendanceStatus === Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ABSENT) {
                        dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleMissedOn"));
                        dueDate = moment(moduleData.publishDate).format("MMM Do, YYYY");
                        moduleStatusCls = "due-locked";
                    }
                    break;
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.UNKNOWN:
                    dueDateText = "{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleConcludedOn"));
                    dueDate = moment(moduleData.publishDate).format("MMM Do, YYYY");
                    moduleStatusCls = "due-locked";
                    break;
                default:
                    dueDateText = "";
                    dueDate = "";
                    break;
            }
        }
        enrolledDate = moduleData.publishDate ? moment(moduleData.publishDate).format("Do MMM, YYYY") : "";

        return {
            dueDateText: dueDateText,
            enrolledDate: enrolledDate,
            moduleStatusCls: moduleStatusCls,
            dueDate: dueDate,
            cssAnimationText: cssAnimationText,
            showDownloadCertificateBtn: showDownloadCertificateBtn,
            colorCls: colorCls,
            iconCls: iconCls
        }
    },

    renderSessionScheduleInfo: function () {
        var scheduleInfo = this.getSessionScheduleInfo();
        var downloadCertificateBtn = "";
        if (scheduleInfo.showDownloadCertificateBtn) {
            downloadCertificateBtn = (<AppButton key={5} buttonCls="preview-btn secondary-button certificate-btn"
                                                 buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                                 clickHandler={(e)=>downloadCertificate(Skilltron.model.UserCertificate.CertificateTypes.INTERNAL, this.props.moduleData.moduleId,e,this.toOpenCertificateAlert)}/>)
        }

        return (<div className={"course-dates scheduled-dates learner-course-view "}>
                    {scheduleInfo.enrolledDate.length > 0 &&
                        <span className={"due-date-title "}>{"{0} {1}".format(S.getLocaleText("common.Analytics.enrolledOn"),scheduleInfo.enrolledDate)}</span>}
                    <span className={"module-status-tag " + scheduleInfo.moduleStatusCls}>{"{0} {1}".format(scheduleInfo.dueDateText,scheduleInfo.dueDate)}</span>
                    {downloadCertificateBtn}
                </div>)

    },

    showModuleStatistic: function (iconCls, content) {
        return (
            <div className="module-stats-item">
                <AppIcon ctrCls="item-icon" iconCls={iconCls}/>
                <div className="item-content">{content}</div>
            </div>
        );
    },

    getDurationInfo: function () {
        var durationInfo = "";
        if (this.props.moduleData.isClassRoomModule() && this.props.moduleData.batchInfo) {
            var batchInfo = this.props.moduleData.batchInfo;
            var startDate = moment(batchInfo.batchStartDate);
            var endDate = moment(batchInfo.batchEndDate);
            if (endDate.diff(startDate, "days") > 0) {
                var days = endDate.diff(startDate, "days");
                durationInfo = " {0} {1}".format(days, (days === 1) ? S.getLocaleText("common.dayText") : S.getLocaleText("common.daysText"));
            } else {
                var duration = endDate.diff(startDate);
                if (duration > 0) {
                    durationInfo = " {0} {1}".format(moment.utc(duration).format("hh:mm"), S.getLocaleText("common.hours"));
                } else {
                    durationInfo = "-";
                }
            }
        } else if (this.props.moduleData.isLiveModule()) {
            var metaInformation = (this.props.moduleData.metaInformation) ? JSON.parse(this.props.moduleData.metaInformation) : "";
            if (metaInformation) {
                durationInfo = "{0} {1}".format(metaInformation.sessionDuration, S.getLocaleText("common.minutes"));
            }
        }
        return durationInfo;
    },

    renderDurationInfo: function () {
        var durationInfo = this.getDurationInfo();
        return (
            <div className={"classroom-duration-info"}>
                <span className={"separator"}>|</span>
                {S.getLocaleText("moduleListItem.durationText")}
                {durationInfo}
            </div>
        )
    },

    renderModuleImage: function () {
        var moduleData = this.props.moduleData;
        var due = moment(moduleData.moduleDueDate),todayMoment = moment();
        var isLockNeeded=moduleData.isDueLockNeeded && (moduleData.moduleDueDate != null && moment(due).isBefore(todayMoment))
        var isRetired = moduleData.isRetired && moment(moduleData.removedOn).isBefore(todayMoment) && this.props.user.isContentRetirementEnabled();
        var lockMessage = (((!moduleData.isAccessible) && this.props.moduleData.isSelfPaced()) || this.props.showLockModuleMsg || isLockNeeded) && !isRetired && !moduleData.isComplete?
            <div className={"lock-message"}>
                {S.getLocaleText("moduleListItem.lockedText")}
            </div> : "";
        return (this.props.showModuleImage) ?
            <div className={"image-and-lock"}>
                <SkilltronUI.util.SlickImage ctrCls="course-thumbnail"
                                             imageUrl={Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.props.moduleData.getModuleImageUrl(), this.props.moduleData.isMOOCMOdule())}/>
                {lockMessage}
            </div> : "";
    },

    renderProgressBar: function () {
        return (this.props.isProgressBarNeeded) ? (
            <div id={"module-progress-{0}".format(this.props.moduleData.moduleId)}
                 data-dz-unique-id={`${this.getUniqueId()}-module-item-progress`}
                 className={"module-progress-percentage-bar"}>
            </div>) : "";
    },

    isUserPresentInModule: function () {
        var isPresent = false;
        var isSessionAttendanceImportant = this.props.user.isAllSessionsAttendanceImportant();
        var moduleData = this.props.moduleData;
        if (moduleData.participationLog) {
            var participationLog = JSON.parse(moduleData.participationLog);
            if (participationLog && participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                    return log.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT;
                });
                if (isSessionAttendanceImportant) {
                    isPresent = presentSessions.length === participationLog.sessionParticipationLog.length;
                } else {
                    isPresent = (presentSessions.length > 0);
                }
            } else {
                isPresent = (participationLog && participationLog.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT);
            }
        }
        return isPresent;
    },

    getDueDateInfo: function () {
        var remainingDaysText = "", dueDate = "", moduleStatusCls = "", mergeDuedateWithText = false, showRemainingText = false,
            dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueNotStarted"), waitListCls = "",
            colorCls = "",
            iconCls = "",
            metaInformation = "", showDownloadCertificateBtn = false;
        var moduleData = this.props.moduleData;
        var enrolledDate = moment(moduleData.publishDate).format("Do MMM, YYYY");
        if (this.props.isDueDateNeeded && (moduleData.isSelfPaced() || moduleData.isClassRoomModule())) {
            if (moduleData.isClassRoomModule()) {
                dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueScheduled");
                moduleStatusCls = "not-started"
                if (moduleData.batchInfo) {
                    if (moduleData.batchInfo.batchStartDate) {
                        dueDate = moment(moduleData.batchInfo.batchStartDate).format("Do MMM, YYYY");
                    } else {
                        dueDate = S.getLocaleText("moduleListItem.learnerStatus.dueToBeAnnounced");
                    }
                }
                if (moduleData.isInWaitlist) {
                    waitListCls = "waitlisted";
                    var batchInfo = new Skilltron.model.skill.ModuleBatch(moduleData.batchInfo);
                    if (batchInfo.isNominationBatch) {
                        dueDate = S.getLocaleText("moduleListItem.learnerStatus.dueNominated");
                    } else {
                        dueDate = S.getLocaleText("moduleListItem.learnerStatus.dueWaitlisted");
                    }
                    dueDateText = dueDate;
                    moduleStatusCls = "waitlisted";
                } else {
                    var isPresent = this.isUserPresentInModule();
                    metaInformation = JSON.parse(moduleData.metaInformation);
                    if (moduleData.batchInfo && moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                        var audienceMeta = (moduleData.audienceMeta) ? JSON.parse(moduleData.audienceMeta) : "";
                        if ((typeof audienceMeta.webhookResponse === "undefined" || audienceMeta.webhookResponse === null || audienceMeta.webhookResponse === "") && isPresent && metaInformation.surveyId !== "") {
                            dueDate = moment(moduleData.batchInfo.batchStartDate).format("Do MMM, YYYY");
                            mergeDuedateWithText = true;
                            dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueAttended");
                            moduleStatusCls = "completed";
                            remainingDaysText = S.getLocaleText("skillDetailedView.listing.surveyAvailable");
                            colorCls = "green";
                            iconCls = "icon-survey-new";
                            showRemainingText = true;
                        } else {
                            if (!isPresent && moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                                dueDate = moment(moduleData.batchInfo.batchStartDate).format("Do MMM, YYYY");
                                mergeDuedateWithText = true;
                                dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueConducted");
                                moduleStatusCls = "not-started";
                                remainingDaysText = S.getLocaleText("moduleListItem.learnerStatus.markAbsent");
                                showRemainingText = true;

                            } else if (moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                                dueDate = moment(moduleData.batchInfo.batchStartDate).format("Do MMM, YYYY");
                                mergeDuedateWithText = true;
                                dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueAttended");
                                moduleStatusCls = "completed";
                                var certificatePreference = this.props.user.getModuleCertificateConfiguration();
                                showDownloadCertificateBtn = moduleData.isCertificateDownloadAllowed(certificatePreference);
                            }

                        }
                    }
                }
            } else if (moduleData.isSelfPaced()) {
                var due = moment(moduleData.moduleDueDate),
                    todayMoment = moment();
                remainingDaysText = due.fromNow();
                if (moment(due).isBefore(todayMoment)) {
                    dueDate = S.getLocaleText("moduleListItem.learnerStatus.overdue");
                }
                else {
                    dueDate = "{0} {1}".format(S.getLocaleText("moduleListItem.learnerStatus.dueIn"), moment(due).fromNow());
                }
                metaInformation = moduleData.metaInformation ? JSON.parse(moduleData.metaInformation) : {};
                if (!moduleData.isComplete) {
                    dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueNotStarted");
                    moduleStatusCls = "not-started"
                    if(this.props.user.isContentRetirementEnabled() && moduleData.isRetired && moment(moduleData.removedOn).isBefore(todayMoment)) {
                        moduleStatusCls = "due-locked";
                        dueDateText = `${moment(moduleData.removedOn).isBefore(todayMoment) 
                            ? S.getLocaleText("moduleListItem.learnerStatus.retiredOn") 
                            : S.getLocaleText("moduleListItem.learnerStatus.retiringOn")} ${moment(moduleData.removedOn).format("Do MMM, YYYY")}`;
                    }
                    else if (moduleData.completionPercentage > 0 || moduleData.startedOn) {
                        dueDateText = S.getLocaleText("moduleListItem.learnerStatus.inProgress");
                        moduleStatusCls = "in-progress";
                    } else if ((moduleData.activityCount > 0) && moduleData.completionPercentage === 100) {
                        moduleStatusCls = "completed";
                        dueDate = moment(moduleData.completedOn).format("Do MMM, YYYY");
                        remainingDaysText = "";
                        mergeDuedateWithText = true;
                        dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueCompleted");
                    } else if (metaInformation.isDueLockNeeded && (moduleData.moduleDueDate != null && moment(due).isBefore(todayMoment) )) {
                        dueDate = "";
                        dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueLocked").format(remainingDaysText);
                        moduleStatusCls = "due-locked";
                        remainingDaysText = "";
                    }
                } else {
                    dueDate = moment(moduleData.completedOn).format("Do MMM, YYYY");
                    moduleStatusCls = "completed";
                    remainingDaysText = "";
                    mergeDuedateWithText = true;
                    dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueCompleted");

                    var certificatePreference = this.props.user.getModuleCertificateConfiguration();
                    showDownloadCertificateBtn = moduleData.isCertificateDownloadAllowed(certificatePreference);
                }
            }
        }
        else if (moduleData.isMOOCMOdule()) {
            if(this.props.user.isContentRetirementEnabled() && moduleData.isRetired && moment(moduleData.removedOn).isBefore(todayMoment)) {
                moduleStatusCls = "due-locked";
                dueDateText = `${moment(moduleData.removedOn).isBefore(todayMoment) 
                    ? S.getLocaleText("moduleListItem.learnerStatus.retiredOn") 
                    : S.getLocaleText("moduleListItem.learnerStatus.retiringOn")}  ${moment(moduleData.removedOn).format("Do MMM, YYYY")}`;
            }
            else if (moduleData.isComplete) {
                dueDate = moment(moduleData.completedOn).format("Do MMM, YYYY");
                moduleStatusCls = "completed";
                mergeDuedateWithText = true;
                dueDateText = S.getLocaleText("moduleListItem.learnerStatus.dueCompleted");
                remainingDaysText = "";
            } else if (moduleData.completionPercentage > 0) {
                dueDateText = S.getLocaleText("moduleListItem.learnerStatus.inProgress");
                moduleStatusCls = "in-progress";
            }else{
                moduleStatusCls = "not-started";
            }
        }

        return {
            dueDateText: dueDateText,
            mergeDuedateWithText: mergeDuedateWithText,
            dueDate: dueDate,
            showRemainingText: showRemainingText,
            enrolledDate: enrolledDate,
            moduleStatusCls: moduleStatusCls,
            remainingDaysText: remainingDaysText,
            waitListCls: waitListCls,
            showDownloadCertificateBtn: showDownloadCertificateBtn,
            colorCls: colorCls,
            iconCls: iconCls
        }
    },

    renderDueDateInfo: function () {
        var moduleData = this.props.moduleData;
        var dueDateInfo = "";
        if (moduleData.isLiveModule()) {
            return this.renderSessionScheduleInfo();
        } else {
            var dueInfo = this.getDueDateInfo();
            var downloadCertificateBtn = "";
            if (dueInfo.showDownloadCertificateBtn) {
                downloadCertificateBtn = (<AppButton key={5} buttonCls={"preview-btn secondary-button certificate-btn download-certificate"}
                                                     buttonIconCls="" buttonLabel={"common.downloadCertificate"}
                                                     clickHandler={(e)=>downloadCertificate(Skilltron.model.UserCertificate.CertificateTypes.INTERNAL,this.props.moduleData.moduleId,e,this.toOpenCertificateAlert)}/>)
            }
            if (dueInfo) {
                var dueDateText = dueInfo.dueDateText;
                if(dueInfo.mergeDuedateWithText){
                    dueDateText = "{0} {1}".format(dueInfo.dueDateText,dueInfo.dueDate);
                }


                dueDateInfo=(
                    <div className={"course-dates learner-course-view " + dueInfo.waitListCls}>
                        <div className="due-date-title">
                            <span className="enroll-type">{S.getLocaleText("common.Analytics.enrolledOn")}</span>
                            <span className="enroll-date">{dueInfo.enrolledDate}</span>
                        </div>
                        <div className={"module-status-tag {0} {1}".format(dueInfo.moduleStatusCls,downloadCertificateBtn? "space-bottom":"")}>{dueDateText}</div>
                        {dueInfo.showRemainingText && <div className="show-remaining-text">{dueInfo.remainingDaysText}</div>}
                        {downloadCertificateBtn}
                    </div>
                )
            }

        }
        return dueDateInfo;

    },
      
    renderCertificateAlert: function(){
        var certificateAlert = "",me=this;
        if(this.state.isCertificateAlertOpen)
        {
           Skilltron.app.AppHelper.hideLoadingMask();
           certificateAlert =<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
           <SkilltronUI.util.CorporateUserConfirmationAlert
               messageText={S.getLocaleText("skillDetailedView.creation.certificateNotAvailable")}
               displayNoButton = {false}
               yesButtonText="common.okayButton"
               onSubmit={ (e)=> {
                   e.stopPropagation();
                   this.toCloseCertificateAlert();
               }}/>
           </SkilltronUI.util.LocalizedOverlay>
        }
        return certificateAlert;
    },

    renderLoadingItem: function (isListView) {
        var cls = isListView ? "list-view" : "";
        return (
            <div
                className={"pending-course-item loading-view loading-item {0}".format(cls)} data-dz-unique-id={`${this.getUniqueId()}`}>
                <div className={"course-details"}>
                    <span className={"name show-loading-placeholder"}>{"Module Name"}
                    </span>
                    <div className={"tags-container full-width show-loading-placeholder"}>
                        {"Skill Name"}
                    </div>
                    <span className={"show-loading-placeholder"}
                          dangerouslySetInnerHTML={{__html: "Module Description"}}/>
                </div>
                <div className={"course-dates "}>
                    <span className={"due-date-title show-loading-placeholder"}>{"due date label"}</span>
                    <span className={"due-date show-loading-placeholder"}>{"Due Date"}</span>
                    <span
                        className={"remaining-dates show-loading-placeholder"}>{"remaining days text"}</span>
                </div>
            </div>
        );
    },

    viewClass: function (lessonId, liveClassConfig) {
        if (this.props.moduleData.isSessionRecorded() && !this.props.moduleData.isSessionWithInScheduledDuration() && this.props.isExternalProvider) {
            Skilltron.ui.skilldetail.LiveModuleOperationsHelper.viewCompletedClass(
                lessonId, null, this.props.isExternalProvider);
        }
        else {
            var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
                lessonId, this.props.user, liveClassConfig, false, this.props.isExternalProvider);
            return learntronWindow;
        }
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openModule: function (e) {
        if (this.props.canAccessModule) {
            if (!this.props.moduleData.canBegin()) {
                var preReqModules = this.props.moduleData.getPreRequisiteModuleNames();
                /*Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.listing.prereqModulesMessage").format(preReqModules.join(", "))
                });*/
                this.setState({
                    showPreRequisitesMessage: true
                });
                return;
            }

            var isRetired = this.props.moduleData.isRetired && moment(this.props.moduleData.removedOn).isBefore(moment()) && this.props.user.isContentRetirementEnabled();
            if(isRetired) {
                return;
            }

            if (!this.props.moduleData.isAccessible && !this.props.moduleData.isComplete) {
                this.setState({
                    showDueLockMessage: true
                });
                return;
            }

            var module = this.props.moduleData;
            if (this.props.onModuleItemClick) {
                this.props.onModuleItemClick(this.props.moduleData);
            }
            Skilltron.app.AppHelper.hideUserAlert();
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                    if (!this.props.moduleData.isNotAllowedToOpenModule()) {
                        this.renderModuleDetails(module);
                    }
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                    Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                    if(module.hostedModuleInfo != null){
                       sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                        Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}".format(module.moduleId));
                    }
                    else if (module.partnerRedirectUrl) {
                        Skilltron.app.AppHelper.getPartnerRedirectUrl(this.props.moduleData.moduleId).then(moocUrls =>{
                            if (moocUrls?.partnerRedirectUrl) {
                                module.partnerRedirectUrl = moocUrls.partnerRedirectUrl;    
                            }
                            Skilltron.app.AppHelper.openClassUrl(module.partnerRedirectUrl);
                        });
                    }
                    break;
            }
        } else if (this.props.onModuleItemClick) {
            this.props.onModuleItemClick(this.props.moduleData);
        } else {
            if (e) {
                e.preventDefault();
                e.stopPropagation();
            }
        }
    },

    setDivPositionForActivityPopup: function (e) {
        e.stopPropagation();
        var div = e.currentTarget.getBoundingClientRect();
        var top = 0;
        if(div.y > 300) {
            top = 300;
        } else if(div.y < 100)
        {
            top = 100;
        } else {
          top = div.y;
        }

        this.setState({
            showActivity: false,
            currentTargetPosition : {left:div.x - 180,top:top},
            isLoadingActivity: true
        },function() {
            this.getActivities();
        });
    },

    getActivities: function () {
        var moduleActivity = this.props.getActivities(this.props.moduleData.moduleId);
        if(moduleActivity) {
            this.setState({
                isLoadingActivity: false,
                showActivity: true,
                activities: moduleActivity.activities,
                prePrequisites: moduleActivity.prePrequisites
            });
        }
        else {
            this.getActivitiesUnderModule();
        }
    },

    renderActivityPopupView: function() {
        if(!this.props.showModuleActivity) {
            return "";
        }
        return (
            <div className="activity-popup-view" style={{"left": "calc({0}px - 30%)".format(this.state.currentTargetPosition.left), top: this.state.currentTargetPosition.top}}>
                <div className={"module-header "}>
                    <div className={"module-name"} title={this.props.moduleData.name}>
                        {this.props.moduleData.name}
                    </div>
                    {
                        !this.props.moduleData.skillName ? null :
                            <SkilltronUI.util.AppTag title={this.props.moduleData.skillName}
                                                     ctrCls={"skill-name "}/>
                    }
                </div>
                {this.renderActivities()}
            </div>
        );
    },

    renderActivities: function () {
        var toRender = "";
        if (this.state.loadingActivities || this.state.loadingPreRequisites || !this.state.showActivity) {
            return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                        iconCls="icon-activities"
                                                        displayMsg={S.getLocaleText("moduleDetailedView.listing.infoFetchInProgress")}/>;
        }

        if(this.state.activities.length === 0) {
            return (
                <div className="col-xs-12 module-detail-empty-view">
                    {S.getLocaleText("personalisedSkillsView.noActivitiesText")}
                </div>
            )
        }

        if (this.props.moduleData.isSelfPaced()) {
            var activityListing = [];
            var activitiesToRender = [];
            this.state.activities.forEach(function (activity) {
                var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                    return activityToRender.groupId === activity.groupId;
                });
                if (groupIndex === -1 || activity.groupId === 0) {
                    activitiesToRender.push(activity);
                }
            });
            activitiesToRender.forEach(function (activityData, i) {
                var key = "activity-{0}".format(activityData.activityId);
                activityListing.push(
                    <SkilltronUI.view.module.LearnerActivityItemDisplay canAccess={false} key={key}
                                                                        isSelectable={this.props.toAllowActivitySelection}
                                                                        isConciseView={true}
                                                                        isActivitySelected={false}
                                                                        onActivitySelection={this.onSelectOrClearActivities}
                                                                        activityData={activityData}/>
                );
            }, this);
            toRender = <Scrollbars className={"activities-list-container"}>
                <h2 className="activity-list-header">{S.getLocaleText("personalisedSkillsView.moduleContent")}</h2>
                <ul className={"activities-list"}>
                    {activityListing}
                </ul>
            </Scrollbars>;
        } else if (this.props.moduleData.isClassRoomModule()) {
            toRender = <Scrollbars className={"activities-list-container"}>
                {/* For Pre-reads*/}
                <h2 className="activity-list-header">{S.getLocaleText("personalisedSkillsView.moduleContent")}</h2>
                {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.NORMAL)}
                {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE)}
                {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL)}
                {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE)}
            </Scrollbars>
        }
        return toRender;
    },

    getPreRequisiteModules: function () {
        var me = this;
        this.setState({
            loadingPreRequisites: true
        }, function () {
            var getPreRequisitesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPreRequisiteModuleDetails?moduleId={0}".format(this.props.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var preRequisiteResponse = JSON.parse(data), prePrequisites = [];
                    preRequisiteResponse.forEach(function (module) {
                        prePrequisites.push(new Skilltron.model.skill.LearnerSkillModule(module));
                    });
                    prePrequisites.forEach(function (preRead) {
                        preRead.setAllLearnerModules(prePrequisites);
                    });
                    me.setState({
                        preRequisites: prePrequisites,
                        loadingPreRequisites: false,
                        isLoadingActivity: false,
                        showActivity: true
                    }, function () {
                        me.props.storeActivities({
                            moduleId: me.props.moduleData.moduleId,
                            activities: me.state.activities,
                            prePrequisites: preRequisites
                        });
                    });
                }
            });
            getPreRequisitesOperation.submitRequest();
        });
    },

    getActivitiesUnderModule: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivitiesUnderModuleForLearner/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var activitiesResponse = JSON.parse(data) || [],
                activities = [];
                
                activitiesResponse.forEach(function (activity) {
                    activities.push(new Skilltron.model.LearnerActivity(activity));
                });
                me.setState({
                    activities: activities,
                    showActivity: !(me.props.moduleData.isClassRoomModule() && me.props.moduleData.preRequisiteCount > 0),
                    isLoadingActivity: me.props.moduleData.isClassRoomModule() && me.props.moduleData.preRequisiteCount > 0
                }, function () {
                    if (me.props.moduleData.isClassRoomModule() && me.props.moduleData.preRequisiteCount > 0) {
                        me.getPreRequisiteModules();
                    }
                    else {
                        me.props.storeActivities({
                            moduleId: me.props.moduleData.moduleId,
                            activities: activities,
                            prePrequisites: []
                        });
                    }
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },

    renderClassRoomSectionActivities: function (mappingType) {
        var activitiesList = this.getActivitiesUnderSection(mappingType);
        var sectionHeading = "", openHideCls = "collapsed", toRender = "", mappingTypeCls = "";
        if (activitiesList.length > 0) {
            if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.preRead.plural");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.preRead.singular");
                }
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.postRead.plural");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.postRead.singular");
                }
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.trainingMaterials");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.trainingMaterials");
                }
            }
        }
        if (this.state.preRequisites.length > 0 && mappingType === Skilltron.model.Activity.ActivityMappingTypes.NORMAL) {
            sectionHeading = S.getLocaleText("moduleDetailedView.listing.prereadmodulesheading");
            activitiesList = this.renderPreRequisiteModules();
            mappingTypeCls = " pre-read-module-list-container";
        }

        if (activitiesList.length > 0) {
            toRender = (<div className="pre-module-container mapping-section">
                <div className={"activity-list-header heading-text " + openHideCls}
                     data-mapping={mappingType}
                     onClick={this.showHideActivitiesList}>{"{0} {1}".format(activitiesList.length, sectionHeading)}
                    <AppIcon iconCls="icon-dropdown"/>
                </div>
                <ul className={"activities-list " + openHideCls + mappingTypeCls}>
                    {activitiesList}
                </ul>
            </div>);
        }
        return toRender;
    },

    renderPreRequisiteModules: function () {
        var moduleItems = this.state.preRequisites.map(function (preReadModule) {
            var isExternalProvider = preReadModule.isExternalProvider();
            return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                              showModuleImage={true}
                                                              userContext={this.props.userContext}
                                                              moduleData={preReadModule}
                                                              renderLoadingItem={false}
                                                              isDueDateNeeded={true}
                                                              isStatusInfoNeeded={true}
                                                              canAccessModule={true}
                                                              isProgressBarNeeded={true}
                                                              isTypeDurationNeeded={true}
                                                              isExternalProvider={isExternalProvider}
                                                              key={preReadModule.moduleId}/>
        }, this);
        return moduleItems;
    },

    getActivitiesUnderSection: function (mappingType) {
        var activitiesList = [], activities = [];
        if (this.state.activities.length > 0) {
            activities = this.state.activities.filter(function (activity) {
                return (activity.mappingType === mappingType);
            });
            if (activities.length > 0) {
                activities.forEach(function (activityData, i) {
                    var key = "activity-{0}".format(activityData.activityId);
                    activitiesList.push(
                        <SkilltronUI.view.module.LearnerActivityItemDisplay key={key}
                                                                            isSelectable={this.props.toAllowActivitySelection}
                                                                            canAccess={false}
                                                                            isActivitySelected={false}
                                                                            onActivitySelection={this.onSelectOrClearActivities}
                                                                            isConciseView={true}
                                                                            activityData={activityData}/>
                    );
                }, this);
            } else {
                var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
                activitiesList = <div className={"text-center empty-message"}>
                    {infoEmptyMessage}
                </div>;
            }
        }
        return activitiesList;
    },

    renderActivityPopupIcon: function () {
        if(this.props.isActivityAsPopup) {
            return (
                <div className="module-activity-as-popup" onMouseEnter={this.setDivPositionForActivityPopup}>
                    <AppIcon isNewIcon={false}
                            iconCls={"icon-info"}
                            ctrCls={"info-icon activity-popup"}
                    />
                    {this.renderActivityPopupView()}
                </div>
            );
        }
        return "";
    },
    
    toOpenCertificateAlert: function () {
        this.setState({
            isCertificateAlertOpen : true
        })
    },
     
    toCloseCertificateAlert : function () {
        this.setState({
            isCertificateAlertOpen : false
        })
    },
    
    renderVersionTag: function(versionTagCls=""){
        const { moduleData, user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionTag = moduleData.isVersionedModule() && versionConfig?.isVersionEnabled;
        const versionNumber = moduleData?.versionNumber;

        return (canShowVersionTag && versionNumber > 0) && (
            <VersionNumberTag versionNumber={versionNumber} tagCls={`module-card-version-tag-ctr ${versionTagCls}`}/>
        )
    },
    
    isVersionEnabled: function(){
        const { moduleData, user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        return moduleData.isVersionedModule() && versionConfig?.isVersionEnabled;
    },

    getUniqueId: function() {
        return `module-list-item-${this.props.moduleData.moduleId}`
    }

});