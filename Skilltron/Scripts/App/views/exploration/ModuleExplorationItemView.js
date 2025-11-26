import ReportContent from "./nsfw/ReportContent";
import Toast from "../../components/Toast";
import NSFWReportTypes from "../../model/enum/NSFWReportTypes";
import VersionNumberTag from "../versioning/components/VersionNumberTag";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ModuleExplorationItemView = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.object.isRequired,
        onModuleItemClick: React.PropTypes.func,
        getModuleDetails: React.PropTypes.func,
        showSkillInfo: React.PropTypes.bool,
        isJourneyMode: React.PropTypes.bool,
        isSelected: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        onModuleSelection: React.PropTypes.func,
        renderNewModuleItem: React.PropTypes.bool,
        isActive: React.PropTypes.bool,
        isExpandedViewRequired: React.PropTypes.bool,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse: React.PropTypes.bool,
        isLearnerJourney: React.PropTypes.bool,
        userContext: React.PropTypes.number,
        canShowVersionTag: React.PropTypes.bool,
        userContext: React.PropTypes.number,
        showPublishedDate:React.PropTypes.bool,
        showEnrolledCount:React.PropTypes.bool
    },

    getInitialState() {
        return {
            showDropDown: false,
            showReportContent: false,
            showToast: false,
            showErrorToast: false,
        };
    },

    getDefaultProps: function () {
        return {
            onModuleItemClick: Utils.emptyFn,
            getModuleDetails: Utils.emptyFn,
            showSkillInfo: false,
            isJourneyMode: false,
            isSelected: false,
            toBeAddedButtonLabel: "",
            alreadyAddedButtonLabel: "",
            onModuleSelection: Utils.emptyFn,
            renderNewModuleItem: true,//Done intentionally to have new cards in all places
            isActive: false,
            isExpandedViewRequired: false,
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            isLearnerJourney: false,
            canShowVersionTag: false
        };
    },

    componentDidMount: function () {
        var moduleId = Skilltron.app.AppHelper.getModuleId();
        if (Number(moduleId)) {
            this.props.getModuleDetails(JSON.parse(moduleId));
        }
    },

    render: function () {
        if (this.props.renderNewModuleItem) {
            return this.renderNewModuleExploreItem();
        }
        var moduleDescription = "",
            skillInfoCls = (this.props.showSkillInfo) ? "" : "hide";

        //check for highlights
        var skillName = this.getSkillName();

        moduleDescription = this.getModuleDescription();
        var moduleName = this.getModuleName();
        var moduleCls = (this.props.isJourneyMode) ? "journey-mode" : "";
        if (!this.props.showSkillInfo) {
            moduleCls += " without-skill-tag";
        }

        var extraButton = this.renderExtraButton();
        var moduleImage = "", moduleItemHeightCls = "without-image";
        if (this.props.user.toDisplayModuleImages()) {
            moduleImage = <SkilltronUI.util.SlickImage imageUrl={this.props.moduleData.getModuleImageUrl()}
                ctrCls="module-image" uniqueId={`${this.getUniqueId()}-image`}/>;
            moduleItemHeightCls = "with-image";
        }

        var enrolledLabel = this.getEnrolledLabel();

        var readOnly = "";
        if (this.isReadOnlyModule()) {
            readOnly = <div className="read-only-overlay" data-dz-unique-id={`${this.getUniqueId()}-read-only-overlay`}>
                <div className="overlay-content">{S.getLocaleText("trainerView.listing.readOnlyText")}</div>
            </div>
        }

        var metaInformation = this.props.moduleData.metaInformation;
        var isSurveyAvailable = false;
        if (metaInformation) {
            var metaInfo = JSON.parse(metaInformation);
            isSurveyAvailable = (typeof metaInfo.surveyId !== "undefined" && metaInfo.surveyId !== "");
        }
        var priceInfo = this.renderPriceInfo();

        var canShowVersionTag = this.isVersionedModule();
        var versionTag = canShowVersionTag ? this.renderVersionTag() : ""
        skillInfoCls +=  canShowVersionTag ? " version-module-item-tag " : " "       

        return (
            <li className={"module-item-container list-item {0} {1}".format(moduleCls, moduleItemHeightCls)}
                onClick={this.onModuleItemClick} data-dz-unique-id={`${this.getUniqueId()}`}>
                {moduleImage}
                {readOnly}
                <div className={"module-details"}>
                    {priceInfo}
                    {this.renderRatingTag()}
                    {moduleName}
                    {

                    }
                    {
                        skillName !== "" ? (<SkilltronUI.util.AppTag title={skillName}
                            uniqueId={`${this.getUniqueId()}-skill-name`}
                            ctrCls={"program-skill-name show-loading-placeholder {0}".format(skillInfoCls)} />) : null
                    }
                    {versionTag}
                    {/*<div className={"program-skill-name " + skillInfoCls}>
                    {programSkillDetails}
                </div>*/}
                    {moduleDescription}
                    {this.renderModuleType()}
                    {extraButton}
                    {/*<SkilltronUI.util.RatingStars totalStarCount={5}
                                              ratingStarCount={"8"}
                                              appIconSize={16}
                                              showRateCountText={false}/>*/}
                </div>
                {enrolledLabel}
            </li>
        );
    },
    renderExtraButton: function () {
        var extraButton = "";
        if ((this.props.isJourneyMode || this.props.toAllowActivitySelection) && !this.props.includeFiltersInResponse) {
            if (this.props.isSelected) {
                extraButton = (
                    <div data-dz-unique-id={`${this.getUniqueId()}-extra-btn`} onClick={this.props.isLearnerJourney ? this.onModuleSelection : this.triggerAddToJourney}><AppIcon iconCls="icon-correct"
                        ctrCls="selection-indicator selected add-journey" />
                    </div>
                );
            } else {
                if (this.props.toAllowActivitySelection) {
                    extraButton = "";
                }
                else {
                    extraButton = (
                        <div data-dz-unique-id={`${this.getUniqueId()}-extra-btn`} className="selection-indicator blank-selection add-journey"
                            onClick={this.props.isLearnerJourney ? this.onModuleSelection : this.triggerAddToJourney} />
                    );
                }
            }
        }
        return extraButton;
    },

    renderPriceInfo: function () {
        var priceInfo = "";
        if (this.props.user.isLearningWalletEnabled()) {
            var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
            if (this.props.moduleData.modulePrice > 0) {
                if (learnerWalletConfig.getCurrencyImage() && learnerWalletConfig.getCurrencyImage().length > 0) {
                    priceInfo = (
                        <div className={"module-wallet-price-info"} data-dz-unique-id={`${this.getUniqueId()}-price-info`}>
                            <SkilltronUI.util.SlickImage ctrCls={"currency-image"} imageUrl={learnerWalletConfig.getCurrencyImage()} />
                            <span>{this.props.moduleData.modulePrice}</span>
                        </div>);
                } else {
                    priceInfo = <div className={"module-wallet-price-info"} data-dz-unique-id={`${this.getUniqueId()}-price-info`}>{"{0} {1}".format(learnerWalletConfig.getCurrencySymbol(), this.props.moduleData.modulePrice)}</div>;
                }
            }
            else {
                priceInfo = <div className={"module-wallet-price-info"} data-dz-unique-id={`${this.getUniqueId()}-price-info`}>{S.getLocaleText("moduleExploration.itemView.freePrice")}</div>;
            }
        }
        return priceInfo;
    },

    renderRatingTag: function () {
        var ratingTag = "";
        if (this.props.moduleData.rating !== -1) {
            ratingTag = <div className={"rating-card show-loading-placeholder"} data-dz-unique-id={`${this.getUniqueId()}-rating-tag`}>
                <span className={"rate"}> {"{0}/".format(this.props.moduleData.rating)}</span>5
            </div>;
        }
        return ratingTag;
    },

    getModuleName: function () {
        return <div className="module-name show-loading-placeholder" title={this.props.moduleData.name} data-dz-unique-id={`${this.getUniqueId()}-module-name`}>
            {this.props.moduleData.name}
        </div>;
    },

    getModuleDescription: function () {
        var moduleDescription = "", toRender = "";
        moduleDescription = this.props.moduleData.description;
        if (String.isRichText(moduleDescription)) {
            moduleDescription = Skilltron.model.quiz.QuizQuestion.getQuestionAsText(moduleDescription);
        }
        toRender = (<div className="module-description" title={moduleDescription} data-dz-unique-id={`${this.getUniqueId()}-module-description`}>
            {moduleDescription}
        </div>);
        return toRender;
    },

    getSkillName: function () {
        var moduleData = this.props.moduleData;
        var artifactSkill;
        if (moduleData.isArtifact()) {
            artifactSkill = moduleData.isMappedToSkills() ? moduleData.skills[0] : "";
        }
        var skillName = (moduleData.highlights || {})['skill_name'] || artifactSkill || moduleData.skillName;
        return skillName;

    },
    getSkillNames: function(){
        var moduleData = this.props.moduleData;
        if (this.props.user.isMultiTaggingEnabledLxpClient() && moduleData.isArtifact() && moduleData.skills && moduleData.skills.length > 0) {
            return moduleData.skills;
        }
        if(this.props.user.isMultiTaggingEnabledLxpClient() && moduleData.allSkills && moduleData.allSkills.length > 0){
            return moduleData.allSkills.map(i=> i.skillName);
        }
        return [];
    },
    handleNonMobileCompatible: function (e) {
        e.preventDefault();
        e.stopPropagation();
    },

    reportContent: function (e) {
        e.stopPropagation();
        this.toggleDropDown(e);
        this.toggleShowReportContent(e);
    },

    toggleDropDown(e) {
        e.stopPropagation();
        this.setState(() => (
            { showDropDown: !this.state.showDropDown }
        ));
    },

    toggleShowReportContent(e) {
        e.stopPropagation();
        this.setState(() => (
            { showReportContent: !this.state.showReportContent }
        ));
    },

    toggleShowToast(errorToast = false) {
  
        this.setState(() => (
            { 
                showToast: !this.state.showToast,
                showErrorToast: errorToast,
            }
        ));
    },

    onSubmitReport: function(reasonText) {
        if(reasonText === NSFWReportTypes.INAPPROPRIATE) {
            Skilltron.app.AppHelper.fire('corporateflow:onNSFWContentReport', this.props.moduleData.moduleId);
        }
    },

    renderNewModuleExploreItem: function () {
        var imgUrl = this.props.moduleData.getPosterImage();
        var isActiveClass = this.props.isActive ? "active" : "";
        var onClick = this.props.isExpandedViewRequired ? this.onModuleSelection : this.onModuleItemClick;
        var artifactInfo = null;
        if (this.props.moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT) {
            var infoText = S.getLocaleText("moduleExploration.itemView.readText");
            var artifactInfoIcon = "icon-document-18";
            var isNewIcon = true;
            if (this.props.moduleData.isVideo()) {
                artifactInfoIcon = "icon-play-filled-18";
                infoText = S.getLocaleText("moduleExploration.itemView.watchText")
            } else if (this.props.moduleData.isPodcast()) {
                artifactInfoIcon = "icon-audio";
                infoText = S.getLocaleText("moduleExploration.itemView.listenText")
                isNewIcon = false;
            }
            var durationInSeconds = this.props.moduleData.getArtifactDurationInMinutes() * 60;
            artifactInfo = (<div className={"artifact-info"} data-dz-unique-id={`${this.getUniqueId()}-artifact-info`}>
                <AppIcon ctrCls={"artifact-info-icon {0}".format(this.props.moduleData.isVideo() ? "video-icon" : "")}
                    iconCls={artifactInfoIcon}
                    isNewIcon={isNewIcon} />
                {durationInSeconds > 0 ? (
                    <span className="duration" data-dz-unique-id={`${this.getUniqueId()}-duration`}>
                        {Date.formatToHumanizedText(durationInSeconds)}
                        {infoText}
                    </span>
                ) : (null)}
            </div>);
        } else if (this.props.moduleData.isGoOneModule()) {
            artifactInfo = (
                <div className={"artifact-info go1-module"} data-dz-unique-id={`${this.getUniqueId()}-artifact-info`}>
                    <div className="go1-logo" />
                </div>);
        }
        var readOnly = "", isReadOnlyModule = this.isReadOnlyModule();
        if (isReadOnlyModule) {
            readOnly = <div className="read-only-overlay" data-dz-unique-id={`${this.getUniqueId()}-read-only-overlay`}>
                <div className="overlay-content">{S.getLocaleText("trainerView.listing.readOnlyText")}</div>
            </div>;
            onClick = Utils.emptyFn;
        }

        var nonMobileCompatibleTag = "";
        if (this.props.moduleData.isGoOneModule() && !this.props.moduleData.isMobileCompatible()) {
            nonMobileCompatibleTag = (<div className="non-mobile-compatible-block" onClick={this.handleNonMobileCompatible}
                data-dz-unique-id={`${this.getUniqueId()}-non-mobile`}>
                <SkilltronUI.util.Tooltip message={S.getLocaleText("moduleExploration.nonMobileCompatible")} position={"bottom"}>
                    <AppIcon iconCls="icon-non-mobile-compatible" isNewIcon={true} />
                </SkilltronUI.util.Tooltip>
            </div>)

        }

        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        const isNSFWEnabled = this.props.user.isNSFWContentManagementEnabled();
        var remainingDaysText = Skilltron.model.skill.SkillModule.getRemainingDaysTextForRetirement(this.props.moduleData)

        var canShowVersionTag = this.isVersionedModule();
        var versionTag = canShowVersionTag ? this.renderVersionTag() : ""
        var moduleTagCls =  canShowVersionTag ? " version-module-item-tag " : " "   

        return (
            <div
                className={"new-corp-module-explore-item item-differentiator {0} {1}".format(isActiveClass, isReadOnlyModule ? "read-only-module" : "")} onClick={onClick}
                style={{
                    position: "relative",
                }}
                data-dz-unique-id={`${this.getUniqueId()}`}
            >
                {this.props.moduleData.isRetired && (
                  <div data-dz-unique-id={`${this.getUniqueId()}-retaired`} className={`retiringOn-date ${moment(this.props.moduleData.removedOn).isBefore(moment()) ? 'retired' : ''}`}>
                    <AppIcon isNewIcon={true} iconCls={moment(this.props.moduleData.removedOn).isBefore(moment()) ? "forbidden-icon" :"hour-glass-icon"} ctrCls={"retired-icon"} />
                    <span data-dz-unique-id={`${this.getUniqueId()}-remaining-days`}>{remainingDaysText}</span>
                  </div>
                )}
                <div className="img-container">
                    {artifactInfo}
                    {nonMobileCompatibleTag}
                    {this.getPremiumPointsLabel()}
                    {this.getEnrolledLabel()}
                    <SkilltronUI.util.SlickImage ctrCls="module-image" imageUrl={imgUrl} uniqueId={`${this.getUniqueId()}-image`}/>
                    {readOnly}
                    {this.renderRatingTag()}
                </div>
                <div data-dz-unique-id={`${this.getUniqueId()}-module-detils-text`} 
                    className={`module-text-details-ctr ${this.props.showPublishedDate || this.props.showEnrolledCount ? 'module-card-add-height' : ''}`}>
                    {this.renderExtraButton()}
                    <div className="module-details-container">
                        {this.getModuleName()}
                        {!this.props.isActive && this.getSkillName() ? <SkilltronUI.util.AppTag title={this.getSkillName()} titles = {this.getSkillNames()}
                            ctrCls={`program-skill-name show-loading-placeholder ${moduleTagCls}`} uniqueId={`${this.getUniqueId()}-skill-name`} /> : ""}
                        {versionTag}
                        {this.props.moduleData.matchedActivityName ? this.displayMatchedActivityName() : this.getModuleDescription()}
                    </div>
                    {this.props.showPublishedDate && (this.getPublishedDateItem())}
                    {this.props.showEnrolledCount && (this.getEnrolledCountItem())}
                    <div className="module-btm-details">
                        {this.renderModuleType()}
                        {this.renderPriceInfo()}
                    </div>
                </div>
                {(this.props.moduleData.isArtifact() === true && isLearner === true && isNSFWEnabled === true) && (
                    <div className="report-content-dropdown-button-container">
                        <div className="drop-down-btn"
                        >
                            <div className="drop-down-base"
                                onClick={this.toggleDropDown}
                            >
                                <img className="" src="Images/nsfwReport/threeDots.svg" />
                            </div>
                            {this.state.showDropDown === true && (
                                <div>
                                    <div className="outer-tooltip-cover" 
                                        onClick={this.toggleDropDown}
                                    ></div>
                                    <div 
                                        className="report-content-dropdown-button"
                                        onClick={this.reportContent}
                                    >
                                        {S.getLocaleText("nsfwReportContent.miscellaneous.reportContentHeader")}
                                    </div>
                                </div>
                            )}
                        </div>
                        {this.state.showReportContent === true && (
                            <ReportContent toggleShowReportContent={this.toggleShowReportContent}
                                entityId={this.props.moduleData.moduleId}
                                entityType={Skilltron.model.Journey.LearningItemType.ARTIFACTS}
                                toggleShowToast={this.toggleShowToast}
                                onSubmit={this.onSubmitReport}
                            />
                        )}
                    </div>
                )}
                {this.state.showToast === true && (
                    <Toast
                        toastId={new Date().valueOf()}
                        message={ this.state.showErrorToast ?
                            S.getLocaleText("nsfwReportContent.miscellaneous.toastFailure") :
                            S.getLocaleText("nsfwReportContent.miscellaneous.toastSuccess")
                        }
                        autoDismiss={true}
                        autoDismissTime={2000}
                        type={ this.state.showErrorToast ? Toast.Type.FAIL :  Toast.Type.SUCCESS}
                        position={Toast.Position.BOTTOM_LEFT}
                        showTitle={false}
                        onClose={this.toggleShowToast}
                    />
                )}
            </div>
        )

    },

    getPublishedDateItem:function(){
        var publishedOn = moment(new Date(this.props.moduleData.publishDate ?? this.props.moduleData.publishedOn));
        return(
             <div className={`module-additional-calender-details show-loading-placeholder`} data-dz-unique-id={`${this.getUniqueId()}-module-published-date`}>
               <AppIcon iconCls={'calendar-icon-36'} ctrCls={'module-details-calender-icon'}/>
                {S.getLocaleText("corpLandPageView.recommendationsView.moduleAddedDate").format(moment().diff(publishedOn, "days"))}
             </div>
         );
    },

    getEnrolledCountItem:function(){
        return(
            <div className={`module-additional-enrolled-details show-loading-placeholder `} data-dz-unique-id={`${this.getUniqueId()}-enrolled-count`}>
               <AppIcon iconCls={'icon-enrolled-users'} ctrCls={'module-details-enrolled-icon'}/>
                {S.getLocaleText("corpLandPageView.recommendationsView.moduleEnrolledUsers").format(this.props.moduleData.enrolledUsers)}
            </div>
        );
    },

    isReadOnlyModule: function () {
        /**
         * when trainer search is made `includeFiltersInResponse` is passed as true
         * which represents additional filter facets
         * supplied for trainer search for program and skill filters
         */
        if (this.props.includeFiltersInResponse) {
            return !this.props.moduleData.isAccessible
        }
        else {
            /**
             * if the current context is learner
             * then return readonly if the current user is the
             * author of the module
             */
            return this.isModuleAuthor() && Skilltron.model.User.isLearner(this.props.userContext);
        }
    },
    displayMatchedActivityName: function () {
        return (
            <div className="matched-activity-name" title={this.props.moduleData.matchedActivityName} data-dz-unique-id={`${this.getUniqueId()}-module-description`}>
                <span className="activity-text">{"{0}: ".format(S.getLocaleText("common.activity"))}</span>
                <span className="matched-name">{this.props.moduleData.matchedActivityName}</span>
            </div>
        )
    },
    onModuleSelection: function () {
        this.props.onModuleSelection(this.props.moduleData);
    },

    renderModuleType: function () {
        var toRender;
        if (this.props.moduleData.moduleTypeImageUrl) {
            toRender = (
                <SkilltronUI.util.Tooltip message={this.props.moduleData.moocCourseProviderName} position={"top"}
                    ctrCls={"module-type-name mooc-provider-logo show-loading-placeholder eq-padding noleft-padding"}>
                    <div className="module-type-name mooc-provider-logo"
                        style={{ backgroundImage: "url({0}".format(this.props.moduleData.moduleTypeImageUrl) }} />
                </SkilltronUI.util.Tooltip>
            );
        } else {
            toRender = (
                <div className="module-type-name name-text text-capitalize show-loading-placeholder eq-padding"
                    title={this.props.moduleData.getModuleTypeName()} data-dz-unique-id={`${this.getUniqueId()}-module-type-name`}>
                    {this.props.moduleData.getModuleTypeName()}
                </div>);
        }
        return toRender;
    },

    onModuleItemClick: function (e) {
        e.stopPropagation();
        this.props.onModuleItemClick(this.props.moduleData);
    },

    triggerAddToJourney: function (e) {
        e.stopPropagation();
        if (this.props.onModuleItemClick !== Utils.emptyFn) {
            Skilltron.app.AppHelper.fire("eduflow:addToJourneyHandler", null, this.props.moduleData);
        }
    },

    getPremiumPointsLabel: function () {
        var premiumPointsLabel = "";
        if (this.props.moduleData.isSelfPaced()) {
            var leaderboardPointsSettingValue = this.props.user.getLeaderboardConfiguration();
            var learderBoardPoint = leaderboardPointsSettingValue.pointsTable.selfPacedModuleCompletion;
            if (this.props.moduleData.moduleLeaderboardPoints && this.props.moduleData.moduleLeaderboardPoints.points > learderBoardPoint) {
                premiumPointsLabel = (
                    <div className="premium-points-indicator">
                        <img className="premium-points-icon" src="Images/merit_point.svg" />
                        <div className="premium-points-box above-normal-points">
                            <div className="premium-points-text" data-dz-unique-id={`${this.getUniqueId()}-permium-points`}>
                                {S.getLocaleText("moduleExploration.itemView.meritPoints")}
                            </div>
                        </div>
                    </div>
                )
            } else if (this.props.moduleData.moduleLeaderboardPoints && this.props.moduleData.moduleLeaderboardPoints.points < learderBoardPoint) {
                premiumPointsLabel = (
                    <div className="premium-points-indicator">
                        <img className="premium-points-icon" src="Images/merit_point.svg" />
                        <div className="premium-points-box below-normal-points">
                            <div className="premium-points-text" data-dz-unique-id={`${this.getUniqueId()}-permium-points`}>
                                {S.getLocaleText("moduleExploration.itemView.belowNormalPoints")}
                            </div>
                        </div>
                    </div>
                )
            }
        }
        return premiumPointsLabel;
    },

    getEnrolledLabel: function () {
        var enrolledLabel = "";
        var ribbonLabel = "";
        if (this.props.moduleData.isEnrolledAlready) {
            ribbonLabel = S.getLocaleText("moduleExploration.itemView.enrolledLabel");
        }
        if (!this.isModuleAuthor() && !this.props.moduleData.isClassRoomModule()) {
            var moduleState = Skilltron.model.skill.SkillModule.getModuleState(this.props.moduleData, this.props.user)
            if (moduleState === Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.COMPLETED) {
                ribbonLabel = S.getLocaleText("moduleExploration.itemView.completedLabel");
            }
        } else if (this.props.moduleData.isClassRoomModule() && this.props.moduleData.batchInfo) {
            if (this.props.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                var participationLog = JSON.parse(this.props.moduleData.participationLog);
                if (participationLog) {
                    ribbonLabel = participationLog.attendance === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.PRESENT ? S.getLocaleText("moduleExploration.itemView.completedLabel") : S.getLocaleText("moduleExploration.itemView.enrolledLabel");
                }
            }
        }

        if (ribbonLabel) {
            enrolledLabel = (<div className="ribbon-box">
                <div className="ribbon-text" data-dz-unique-id={`${this.getUniqueId()}-ribbon-label`}>
                    {ribbonLabel}
                </div>
            </div>);
        }

        return enrolledLabel;
    },

    isModuleAuthor: function () {
        return this.props.moduleData.authorUserId === this.props.user.userId
    },

    isVersionedModule: function() {
        const { user ={}, moduleData = {}, canShowVersionTag = false} = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();

        return versionConfig?.isVersionEnabled && moduleData.isVersionedModule() && canShowVersionTag
    },

    renderVersionTag(){
        const {moduleData={}} = this.props
        const versionNumber = moduleData?.versionNumber;

        return (versionNumber > 0) && (            
            <VersionNumberTag versionNumber={versionNumber} tagCls={`module-card-version-tag-ctr explore-item-tag`} uniqueId={`${this.getUniqueId()}-version-number`}/>
        )
    },

    getUniqueId() {
        return `module-exploration-view-1743654089230-${this.props.moduleData.moduleId}`
    }

});
