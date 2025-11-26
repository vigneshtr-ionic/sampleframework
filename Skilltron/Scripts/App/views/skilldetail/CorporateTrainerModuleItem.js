Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
import VersionNumberTag from "../versioning/components/VersionNumberTag";
import InfoIconTooltip from "../../components/InfoIconTooltip";

SkilltronUI.view.skilldetail.CorporateTrainerModuleItem = React.createClass({

    propTypes: {
        userContext: React.PropTypes.number.isRequired,
        user: React.PropTypes.object,
        moduleData: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number,
        editable: React.PropTypes.bool,
        selectable: React.PropTypes.bool,
        getOptionsList: React.PropTypes.func,
        fromSearchView: React.PropTypes.bool,
        onModuleClick: React.PropTypes.func,
        isLoading: React.PropTypes.bool,
        isLiveNow: React.PropTypes.bool,
        isJourneyView: React.PropTypes.bool,
        onDelete: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            selectable: true,
            getOptionsList: Utils.emptyFn,
            fromSearchView: false,
            onModuleClick: Utils.emptyFn,
            isLoading: false,
            isLiveNow: false,
            isJourneyView: false,
            onDelete: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            optionsClicked: false,
            isDeleting: false,
            isTransitionDisabled: false
        }
    },


    render: function () {
        var toRender;

        if (this.props.isLoading) {
            toRender = this.renderModuleItemWithImage("");
        } else {
            toRender = this.renderBothWithTransitionOnHover();
        }

        return toRender;
    },

    renderBothWithTransitionOnHover: function () {
        var toRender;
        var onClickHandler = this.props.moduleData.isAccessible && !this.props.moduleData.isDeleted ? this.props.onModuleClick : Utils.emptyFn;
        var disableHoverCls = this.state.isTransitionDisabled ? "disable-card-transition":""

        toRender = (
            <div className="corp-module-transition-container position-relative" onBlur={this.onBlur}
                 onClick={onClickHandler} tabIndex={0}>
                <div className={`flip-card-inner ${disableHoverCls}`}>
                    {this.renderModuleItemWithDescription()}
                    {this.renderModuleItemWithImage()}
                </div>
            </div>
        );

        return toRender;
    },

    renderModuleItemWithImage: function () {
        var moduleDetails = this.getModuleNameAndImage();

        var moduleTypeText = moduleDetails.name;
        var imageUrl = this.props.moduleData.moduleImageUrl || moduleDetails.image;
        var moduleState = this.getModuleState();
        var isActiveModule = false, loadingClass = "";
        if (this.props.activeModule) {
            isActiveModule = this.props.moduleData.moduleId === this.props.activeModule.moduleId;
        }
        if (this.props.isLoading) {
            loadingClass = "show-loading-animation";
            imageUrl = " ";
        }
        var isLiveModuleAndConcluded = this.props.moduleData.isLiveModule() && !this.props.moduleData.isDraft();

        var extraCls = "non-hover-card " + (isActiveModule ? " active-module" : "");

        let retiredDiv = null;
        const isRetired = moment(this.props.moduleData.removedOn).isBefore(
            moment()
        );
        const retiringText =
            Skilltron.model.skill.SkillModule.getRemainingDaysTextForRetirement(
                this.props.moduleData
            );
        if (this.props.moduleData.isRetired) {
            retiredDiv = (
                <div className={`retiring-tag ${isRetired ? "retired" : ""}`}>
                    <AppIcon
                        isNewIcon={true}
                        iconCls={
                            isRetired ? "forbidden-icon" : "hour-glass-icon"
                        }
                        ctrCls={"retired-icon"}
                    />
                    <span>{retiringText}</span>
                </div>
            );
        }

        var toRender = (
            <div
                className={"new-corp-module-item-container-with-image trainer-listing new-trainer-listing {0} flip-card-front".format(extraCls)}>
                {this.props.moduleData.isRetired && retiredDiv}    
                <div className={"img-container"}>
                    <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder {0}".format(loadingClass)}
                                                 imageUrl={imageUrl}/>
                    {this.props.moduleData.isDraft() && !this.props.isLoading ?
                        <div className="module-state draft">{moduleState}</div> : ""}
                    {isLiveModuleAndConcluded && !this.props.isLoading ?
                        <div className="module-state concluded">{S.getLocaleText("moduleExploration.itemView.concludedLabel")}</div> : ""}
                    {!this.props.moduleData.isGoOneModule() ? "" :
                        <div className={"go1-module"}>
                            <div className="go1-logo"/>
                        </div>
                    }
                    {!this.props.isLoading && this.props.moduleData.isLiveModule() && this.props.moduleData.moduleTypeImageUrl ?
                        <div className={"go1-module logo-on-top"}>
                            <SkilltronUI.util.SlickImage ctrCls="module-mooc-image"
                                                         imageUrl={this.props.moduleData.moduleTypeImageUrl}/>
                        </div> : ""
                    }
                </div>
                <div className="module-content corp-content-section">
                    <div className={"module-title-container corp-title-container {0}".format(loadingClass)}
                         title={this.props.moduleData.name}>
                        {this.props.moduleData.name}
                    </div>
                    <div className={"module-type-container eq-height-div"}>
                        {this.props.isLoading ? <div className="show-loading-animation"/> :
                            <SkilltronUI.util.AppTag ctrCls={"module-type type-tag {0}".format(loadingClass)}
                                                     title={moduleTypeText}/>}
                        {this.renderVersionTag()}
                    </div>
                    {this.props.isLoading ? "" : this.getDueDateContentBasedOnType()}
                </div>
                {this.renderReadOnlyOverlay()}
            </div>
        );

        return toRender;
    },
    renderReadOnlyOverlay: function () {
        var toRender = "";
        var content = [];
        if (!this.props.moduleData.isAccessible && !this.props.isLoading) {
            content.push(<div key={1}
                              className="overlay-content">{S.getLocaleText("trainerView.listing.readOnlyText")}</div>);
        }
        if (this.props.isLiveNow) {
            content.push(
                <div key={2} className="live-now-message text-center">
                    {S.getLocaleText("skillDetailedView.listing.liveModuleCurrentlyInProgress")}
                </div>);
        }
        if (this.props.moduleData.isDeleted) {
            content.push(<div key={3}
                              className="overlay-content">{S.getLocaleText("skillDetailedView.moduleDeletionInProgress")}</div>);
        }
        if (content.length > 0) {
            toRender = (
                <div className="read-only-overlay">
                    {content}
                </div>);
        }
        return toRender;
    },

    renderOptions: function () {
        if (!this.props.fromSearchView && this.props.moduleData.isAccessible && !this.props.isLiveNow && !this.props.moduleData.isDeleted) {
            var expandedOptions = this.props.getOptionsList();
            return expandedOptions && expandedOptions.props.children.length > 0 ? (
                <div className="options-button-container corp-options-button-container"
                     onClick={this.expandOptions}
                     onBlur={this.collapseOptions}
                     tabIndex={0}>
                    <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                    {this.state.optionsClicked ? expandedOptions : ""}
                </div>
            ) : "";

        }
        return "";
    },
    onBlur: function (e) {
        e.stopPropagation();
        this.setState({
            mouseOver: false
        });
    },

    renderModuleItemWithDescription: function () {
        var toRender;
        var nonClickableClass = this.isModuleClickable() ? "" : " non-clickable";

        var extraCls = "hover-card " + nonClickableClass;
        if (!this.props.moduleData.isMOOCMOdule()) {
            var isActiveModule = false;
            if (this.props.activeModule) {
                isActiveModule = this.props.moduleData.moduleId === this.props.activeModule.moduleId;
            }
            extraCls += (isActiveModule ? " active-module" : "");
            toRender = (
                <div
                    className={"new-corp-module-item-container trainer-listing new-trainer-listing corp-trainer-listing {0} flip-card-back".format(extraCls)}>
                    <div className="module-desc corp-desc">
                        <div className="module-title-container corp-title-container" title={this.props.moduleData.name}>
                            {this.props.moduleData.name}
                        </div>
                        {this.props.moduleData.authorName ?
                            <div className="module-author-name">
                                {S.getLocaleText("skillsView.listing.byAuthor").format(this.props.moduleData.authorName)}
                            </div> : ""}
                        {
                            this.props.moduleData.description ?
                                <div className="module-description" title={this.props.moduleData.description}>
                                    {this.getModuleDescription()}
                                </div> : ""
                        }
                        {this.renderContentBasedOnType()}
                        {this.renderSkillInformationOnSearchView()}
                        {this.props.isJourneyView ? <div className={"button-container"}>
                            <AppButton buttonIconCls="icon-trash" buttonCls={"secondary-button deletion-icon"}
                                       clickHandler={this.props.onDelete.bind(null, this.props.moduleData.moduleId)}/>
                        </div> : ""}
                    </div>
                    {this.renderOptions()}
                    {/* {this.renderExpansionIcon()} */}
                </div>);
        } else {
            toRender = this.renderMoocModuleCard(extraCls);
        }

        return toRender;
    },


    getModuleDescription: function () {
        if (String.isRichText(this.props.moduleData.description)) {
            return Skilltron.model.quiz.QuizQuestion.getQuestionAsText(this.props.moduleData.description);
        } else {
            return this.props.moduleData.description;
        }
    },

    renderSkillInformationOnSearchView: function () {
        var toRender = "";
        if (this.props.fromSearchView) {
            var title = "{0} : {1}".format(S.getLocaleText("common.skill"), this.props.moduleData.skillName);
            toRender = (
                <div className="skill-name-tag-ctr" title={title}>{/* div tag for showing title incase of long names */}
                    <SkilltronUI.util.AppTag ctrCls={"skill-name type-tag "} title={title}/>
                </div>
            );
        }
        return toRender;
    },

    renderExpansionIcon: function () {
        return (
            <div className="expansion-icon-container" onClick={this.expandModule}>
                <AppIcon iconCls="icon-down-arrow" ctrCls="module-expansion-icon"/>
            </div>
        )
    },

    expandModule: function (e) {
        e.stopPropagation();
        this.props.setActiveModule(this.props.moduleData, this.props.itemIndex);
    },

    renderMoocModuleCard: function (cls) {
        var description = this.props.moduleData.description.sanitizeForXSS();
        return (
            <div
                className={"new-corp-module-item-container trainer-listing new-trainer-listing corp-trainer-listing {0} flip-card-back".format(cls)}>
                <div className="module-desc corp-desc">
                    <div className="module-title-container corp-title-container" title={this.props.moduleData.name}>
                        {this.props.moduleData.name}
                    </div>
                    {
                        this.props.moduleData.description ?
                            <div className="module-description mooc-desc"
                                 dangerouslySetInnerHTML={{__html: description}}/>
                            : ""
                    }
                    {this.renderContentBasedOnType()}
                    {this.renderSkillInformationOnSearchView()}
                </div>
                {this.renderOptions()}
            </div>);
    },


    renderContentBasedOnType: function () {
        switch (this.props.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                return this.renderSelfPacedContentData();
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return this.renderClassroomContentData();
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return this.renderLiveContentData();
            default:
                return "";
        }
    },
    renderSelfPacedContentData: function () {
        return (
            <div className="module-content-data">
                {this.getActivityCount()}
                {this.props.fromSearchView ? "" : this.getCompletionRate()}
                {this.getPublishedDate()}
            </div>
        )
    },

    renderClassroomContentData: function () {
        if (this.props.fromSearchView) {
            return "";
        }
        return (
            <div className="module-content-data">
                {this.getBatchesInfo()}
                {this.getConfirmedUsers()}
                {this.getWaitlistedUsers()}
                {this.getNominatedUsers()}
            </div>
        )
    },

    renderLiveContentData: function () {
        if (this.props.fromSearchView) {
            return "";
        }
        return (
            <div className="module-content-data">
                {this.getInviteesInfo()}
                {this.props.moduleData.isComplete ? this.getCompletedInfo() : ""}
                {this.props.moduleData.isComplete && !this.props.moduleData.isExternalProvider() ? this.getGuestInfo() : ""}
            </div>
        );
    },

    getBatchesInfo: function () {
        var batchesCount = this.props.moduleData.moduleBatches.length, textToRender = "";
        var batchText = S.getLocaleText("common.batches");
        if (batchesCount === 1) {
            batchText = S.getLocaleText("common.batch");
        }
        textToRender = "{0} {1}".format(batchesCount, batchText);
        return this.showModuleStatistic("corp-notification-icon-18", textToRender, "", true);
    },
    getConfirmedUsers: function () {
        var confirmedUsersCount = this.props.moduleData.confirmedUsersCount;
        var usersText = S.getLocaleText("common.multipleUsers"), textToRender = "";
        if (confirmedUsersCount === 1) {
            usersText = S.getLocaleText("common.singleUser");
        }
        textToRender = S.getLocaleText("skillDetailedView.listing.confirmedUsersCount").format(confirmedUsersCount, usersText);
        return this.showModuleStatistic("corp-confirmed-user-18", textToRender, "", true);
    },

    getWaitlistedUsers: function () {
        var waitlistedUsersCount = this.props.moduleData.waitlistedUsersCount, textToRender = "";
        if (waitlistedUsersCount === 0) {
            return "";
        }
        var usersText = S.getLocaleText("common.multipleUsers");
        if (waitlistedUsersCount === 1) {
            usersText = S.getLocaleText("common.singleUser");
        }
        textToRender = S.getLocaleText("skillDetailedView.listing.waitlistedUsersCount").format(waitlistedUsersCount, usersText);
        return this.showModuleStatistic("corp-waitlisted-user-18", textToRender, "", true);
    },

    getNominatedUsers: function () {
        var nominatedUsersCount = this.props.moduleData.nominatedUsersCount, textToRender = "";
        if (nominatedUsersCount === 0) {
            return "";
        }
        var usersText = S.getLocaleText("common.multipleUsers");
        if (nominatedUsersCount === 1) {
            usersText = S.getLocaleText("common.singleUser");
        }
        textToRender = S.getLocaleText("skillDetailedView.listing.nominatedUsersCount").format(nominatedUsersCount, usersText);
        return this.showModuleStatistic("corp-waitlisted-user-18", textToRender, "", true);
    },

    getActivityCount: function () {
        var moduleActivities = this.props.moduleData.activities.map(function (activity) {
            return new Skilltron.model.Activity(activity);
        });
        var groupedActivities = moduleActivities.groupBy(function (activity) {
            return activity.groupId;
        });
        if (groupedActivities.length === 1) {
            var activity = this.props.moduleData.activities[0];
            var activityDisplayMeta = activity.getActivityTypeDisplayMeta(this.props.userContext);
            return this.showModuleStatistic(activityDisplayMeta.iconCls, activityDisplayMeta.typeName);
        }
        if (groupedActivities.length > 1) {
            var activityCaption = S.getLocaleText("common.activities");
            var activityContent = activityCaption ? groupedActivities.length + " " + activityCaption : "";
            return this.showModuleStatistic("corp-info-icon", activityContent);
        }
        return "";

    },

    getCompletionRate: function () {
        var completionRateText = "";
        if (this.props.moduleData.isDraft()) {
            completionRateText = S.getLocaleText("skillDetailedView.creation.publishMonitorCompletionRates");
        } else {
            var completedCount = this.props.moduleData.completedLearnersCount;
            if (completedCount === 0) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.noneCompleted");
            } else if (completedCount < this.props.moduleData.allLearnersCount) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.someCompleted").format(completedCount, this.props.moduleData.allLearnersCount);
            } else {
                completionRateText = S.getLocaleText("skillDetailedView.creation.allCompleted").format(this.props.moduleData.allLearnersCount);
            }
        }
        return this.showModuleStatistic("corp-completed-icon", completionRateText)
    },

    getPublishedDate () {
        const publishDate = this.props.moduleData?.publishDate ? moment(this.props.moduleData?.publishDate).format("MMM DD, YYYY") : "";
        if (publishDate && this.props.moduleData?.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
            const publishText = this.getPublishDateText(publishDate);
            return this.showModuleStatistic("corp-icon-due-18", publishText, "", true)
        }
        return "";
    },

    getPublishDateText (date = "") {
        switch (this.props.moduleData?.state) {
            case Skilltron.model.skill.SkillModule.States.DRAFT:
                return S.getLocaleText("skillDetailedView.creation.notPublished");
            case Skilltron.model.skill.SkillModule.States.REOPENED:
                return S.getLocaleText("skillDetailedView.creation.lastPublished").format(date);
        }
        return S.getLocaleText("gradebookView.publishedOnDateLabel").format(date);;
    },

    getDueDateContentBasedOnType: function () {
        if (!this.props.moduleData.isGoOneModule() && this.props.moduleData.matchedActivityName && !this.props.isLoading) {
            return (
                <div className="activity-name-match">
                    <span className={"name-label"}>{S.getLocaleText("common.activity")}: </span>
                    <span className={"name-text"}>{this.props.moduleData.matchedActivityName}</span>
                </div>);
        }

        switch (this.props.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                if (this.props.moduleData.isGoOneModule() && this.props.moduleData.getGoOneProviderImage()) {
                    return <SkilltronUI.util.SlickImage ctrCls="module-mooc-image"
                                                        imageUrl={this.props.moduleData.getGoOneProviderImage()}/>;
                }
                else if (this.props.moduleData.isCreatorEconomyModule() && this.props.moduleData.moduleTypeImageUrl) {
                    return (
                            <div className="due-date-module-icon-container">
                                {this.renderDueDateForSelfPaced()}
                                <SkilltronUI.util.SlickImage ctrCls="module-mooc-image"
                                                        imageUrl={this.props.moduleData.moduleTypeImageUrl} />
                            </div>
                        );
                }
                else {
                    return this.renderDueDateForSelfPaced();
                }
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return this.renderDueDateForClassroom();
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return this.renderDueDateForLive();
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                return <SkilltronUI.util.SlickImage ctrCls="module-mooc-image"
                                                    imageUrl={this.props.moduleData.moduleTypeImageUrl}/>;
            default:
                return "";
        }
    },

    renderDueDateForSelfPaced: function () {
        var dueDateStatistic = "";
        var moduleData = this.props.moduleData;
        if (moduleData.isDraft()) {
            if (moduleData.isOptedPublishLater) {
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.scheduledpublish").format(moment(moduleData.publishDate).format("Do MMM, Y hh:mm a"));
            } else {
                dueDateStatistic = S.getLocaleText("skillDetailedView.creation.setDueDatePublish");
            }
        } else {
            if (this.props.moduleData.moduleDueDate) {
                var dueDateMoment = moment(this.props.moduleData.moduleDueDate);
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.dueOn").format(dueDateMoment.format("MMM Do, YYYY"));
            }
        }
        var dueDateContent = dueDateStatistic ? this.showModuleStatistic("corp-icon-due-18", dueDateStatistic, "due-date", true) : "";
        return dueDateContent;
    },

    renderDueDateForClassroom: function () {
        if (this.props.fromSearchView) {
            return "";
        }
        var moduleData = this.props.moduleData;
        var batchInfo = moduleData.batchInfo;
        if (!batchInfo) {
            var firstBatch = moduleData.moduleBatches.length > 0 ? moduleData.moduleBatches[0] : null;
            batchInfo = firstBatch;
        }
        var dateDetail = S.getLocaleText("skillDetailedView.listing.datestobeAnnounces");
        if (batchInfo && batchInfo.batchStartDate && batchInfo.batchEndDate) {
            dateDetail = S.getLocaleText("skillDetailedView.listing.barchFromToDate").format(moment(batchInfo.batchStartDate).format("Do MMM, Y hh:mm a"), moment(batchInfo.batchEndDate).format("Do MMM, Y hh:mm a"));
        }
        return this.showModuleStatistic("corp-icon-due-18", dateDetail, "due-date", true);

    },
    renderDueDateForLive: function () {
        var dueDateStatistic = "";
        if (this.props.moduleData.metaInformation) {
            var metaInfo = JSON.parse(this.props.moduleData.metaInformation);
            var scheduledDate = metaInfo.scheduledDate;
            var scheduledText = S.getLocaleText("skillDetailedView.listing.scheduledOn");
            if (this.props.moduleData.isComplete) {
                scheduledDate = this.props.moduleData.liveSessionEndTime;
                scheduledText = S.getLocaleText("skillDetailedView.listing.completedOn");
            }
            if (this.props.isLiveNow) {
                scheduledText = S.getLocaleText("skillDetailedView.listing.sessionStartedOn");
                scheduledDate = this.props.moduleData.publishDate;
            }
            if (scheduledDate) {
                dueDateStatistic = "{0} {1} {2}".format(scheduledText, moment(scheduledDate).format("MMM Do, YYYY [at] H:mm"), Skilltron.app.AppHelper.getTimeZoneString());
            } else {
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.liveModuleScheduleMessage");
            }
            if (this.props.moduleData.isSyncingInProgress()) {
                dueDateStatistic = S.getLocaleText("skillDetailedView.listing.awaitingSyncMsg");
            }

        } else {
            dueDateStatistic = S.getLocaleText("skillDetailedView.listing.liveModuleScheduleMessage");
        }
        return this.showModuleStatistic("corp-icon-due-18", dueDateStatistic, "due-date", true);

    },
    showModuleStatistic: function (iconCls, content, ctrCls, newIcon) {
        ctrCls = ctrCls ? ctrCls : "";
        newIcon = Boolean(newIcon);
        if (content) {
            return (
                <div className={"activity-data-sub eq-height-div {0}".format(ctrCls)}>
                    <AppIcon ctrCls="activity-icon" iconCls={iconCls} isNewIcon={newIcon}/>
                    <div className="item-content">{content}</div>
                </div>
            );
        } else {
            return null;
        }

    },

    getInviteesInfo: function () {
        var inviteesInfo = "";
        var text;
        var inviteeCount = this.props.moduleData.allLearnersCount;
        if (this.props.moduleData.allLearnersCount === undefined || this.props.moduleData.allLearnersCount === null) {
            return null;
        }
        if (inviteeCount && this.props.moduleData.guestUsersCount && !this.props.moduleData.isComplete) {
            inviteeCount = inviteeCount - this.props.moduleData.guestUsersCount;
        }
        text = inviteeCount === 0 ? S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel") :
            "{0} {1}".format(inviteeCount, inviteeCount === 1 ? S.getLocaleText("common.invitee") : S.getLocaleText("common.invitees"));
        inviteesInfo = this.showModuleStatistic("icon-people-completed", text);

        return inviteesInfo;
    },

    getCompletedInfo: function () {
        var completedInfo = "";
        var text;
        var totalCount = this.props.moduleData.completedLearnersCount;
        var guestCount = this.props.moduleData.guestUsersCount;
        var participantsCount = totalCount;
        if (totalCount === undefined || totalCount === null) {
            return null;
        }
        // if (guestCount) {
        //     participantsCount = Math.abs(totalCount - guestCount);
        // }

        text = participantsCount === 0 ? S.getLocaleText("skillDetailedView.listing.noParticipants") :
            "{0} {1}".format(participantsCount, S.getLocaleText("skillDetailedView.listing.participantsAttended"));
        if (this.props.moduleData.isSyncingInProgress()) {
            text = S.getLocaleText("skillDetailedView.listing.awaitingSyncMsg");
        }
        completedInfo = this.showModuleStatistic("icon-people-completed", text);
        return completedInfo;
    },

    getGuestInfo: function () {
        var guestInfo = "";
        var text;
        var guestCount = this.props.moduleData.guestUsersCount;
        if (this.props.moduleData.guestUsersCount === null || this.props.moduleData.guestUsersCount === undefined) {
            return null;
        }
        guestCount = guestCount === 0 ? S.getLocaleText("common.noButton") : guestCount;
        text = S.getLocaleText("skillDetailedView.listing.guestCount").format(guestCount);
        guestInfo = this.showModuleStatistic("icon-people-completed", text);

        return guestInfo;
    },

    getSessionDurationInfo: function () {
        var sessionDurationDisplay = "";
        var text;
        var duration;
        if (this.props.moduleData.isDraft()) {
            duration = this.props.sessionDuration || 60;
            text = "{0} {1}".format(duration,
                duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
            sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
        } else if (this.props.moduleData.actualSessionDuration != null) {
            duration = this.props.moduleData.actualSessionDuration;
            text = "{0} {1}".format(duration,
                duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
            sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
        } else {
            sessionDurationDisplay = null;

        }

        return sessionDurationDisplay;
    },

    getModuleNameAndImage: function () {
        var details = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();

        var detail = details.find(function (item) {
            return item.moduleType === this.props.moduleData.moduleType
        }, this);

        return {
            name: detail.typeName,
            image: detail.defaultImagePlaceHolder
        }
    },

    getModuleState: function () {
        var moduleType = this.props.moduleData.moduleType;
        if (moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED || moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
            switch (this.props.moduleData.state) {
                case Skilltron.model.skill.SkillModule.States.DRAFT:
                    return S.getLocaleText("skillDetailedView.listing.draft");
                case Skilltron.model.skill.SkillModule.States.REOPENED:
                    return S.getLocaleText("skillDetailedView.listing.reopened");

            }
        } else if (moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE) {
            if (!this.props.moduleData.getScheduledDate()) {
                return S.getLocaleText("skillDetailedView.listing.draft");
            } else {
                return S.getLocaleText("skillDetailedView.listing.scheduled");
            }
        } else {
            return "";
        }

    },

    getModuleTypeIcon: function () {
        switch (this.props.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                return "icon-self-paced2";
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                return "icon-live-module";
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                return "icon-mooc2";
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                return "icon-class-room";
        }

    },

    expandOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked
        });
    },

    collapseOptions: function (e) {
        e.stopPropagation();
        this.setState(function (prevState, props) {
            if (prevState.optionsClicked) {
                return ({
                    optionsClicked: false
                })
            }
        })


    },

    preventClick: function (e) {
        e.preventDefault();
        e.stopPropagation();
    },

    navigateToModule: function () {
        // if (!this.props.moduleData.isAccessible) {
        //     return this.showPermissionDenied();
        // }
        if (this.props.selectable) {


            switch (this.props.moduleData.moduleType) {
                // case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                // Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.state.moduleData.moduleId));
                // break;

                // case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                // window.open(this.props.moduleData.enrollmentUrl);
                // break;

                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    Skilltron.app.AppHelper.navigateToUrl("/module/selfpaced/{0}/{1}".format(this.props.skillId, this.props.moduleData.moduleId));
                    break;

                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    Skilltron.app.AppHelper.navigateToUrl("/module/classroom/{0}/{1}/1".format(this.props.skillId, this.props.moduleData.moduleId));
                    break;
            }
        }

    },

    isModuleClickable: function () {
        var clickable = false;
        if (this.props.moduleData.isAccessible && !this.props.moduleData.isDeleted) {
            clickable = true;

            switch (this.props.moduleData.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    clickable = true;
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    clickable = true;
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    clickable = true;
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                    clickable = true;
                    break;
                default:
                    clickable = false;
                    break;
            }
        }


        return clickable;

    },

    disableCardTransition: function(e){
        this.setState({
            isTransitionDisabled:true
        });
    },

    enableCardTransition: function(e){
        this.setState({
            isTransitionDisabled:false
        });
    },

    renderVersionTag: function() {
        const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionTag = this.props.moduleData.isVersionedModule() && versionConfig?.isVersionEnabled;
        const { versionNumber } = this.props.moduleData;
        
        return canShowVersionTag && (
            <div className="versioning-ctr trainer-module-version-tag-ctr">
                <VersionNumberTag versionNumber={versionNumber}/>
                <div onMouseEnter={this.disableCardTransition}
                     onMouseLeave={this.enableCardTransition}>
                    <InfoIconTooltip
                        tooltipMessage={S.getLocaleText("versioning.trainerView.moduleCardTooltipInfo")} 
                        position={Skilltron.model.PositionTypes.TOP}
                        tooltipCls = {"trainer-module-item-tooltip"}
                    />    
                </div>                     
            </div>
        )
    }

});
