Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.NewLiveModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        viewMode: React.PropTypes.number.isRequired,
        componentCls: React.PropTypes.string,
        moduleData: React.PropTypes.object.isRequired,
        skillId: React.PropTypes.number.isRequired,
        isLiveNow: React.PropTypes.bool,
        liveClassConfig: React.PropTypes.object,
        onConfigSettings: React.PropTypes.func,
        onModuleEdit: React.PropTypes.func,
        selectable: React.PropTypes.bool,
        onModuleDelete: React.PropTypes.func,
        onModuleCopy: React.PropTypes.func,
        userContext:React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            componentCls: "",
            onModuleEdit: Utils.emptyFn,
            onConfigSettings: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleCopy: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            viewMode: this.props.viewMode,
            moduleName: this.props.moduleData.name || "",
            moduleData: this.props.moduleData,
            isLiveNow: this.props.isLiveNow || this.props.moduleData.isLiveNow || false,
            isLiveClassStarting: false,
            showButtons: false,
            scheduledDate: null,
            showDeleteConfirmationButtons: false,
            showCopyConfirmationButtons: false

        };
    },

    // Implemented to parse and use metaInformation inside moduleData
    componentWillMount: function () {
        if (this.state.moduleData.metaInformation && this.state.moduleData.metaInformation.length > 0) {
            var meta = JSON.parse(this.state.moduleData.metaInformation);
            var moderators = meta.moderators != undefined ? meta.moderators : [];
            this.setState({
                scheduledDate: meta.scheduledDate,
                sessionDuration: meta.sessionDuration || "",
                learnerCount: meta.learnerCount || 0,
                sessionPresenterId: meta.sessionPresenterId || this.state.sessionPresenterId,
                sessionPresenterUserName: meta.sessionPresenterUserName || this.state.sessionPresenterUserName,
                sessionPresenterName: meta.sessionPresenterName || this.state.sessionPresenterName,
                moderators: moderators,
                isModuleVisibleToNewLearners: (typeof meta.isModuleVisibleToNewLearners === "undefined") ? false : meta.isModuleVisibleToNewLearners,
                moderatorCount: meta.moderatorCount != undefined ? meta.moderatorCount : 0,
                guestUrl: meta.guestUrl || ""
            });
        }
        if (this.state.viewMode === 1) {
            this.setState({
                participants: []
            });
        }
    },

    componentDidMount: function () {
        if(Skilltron.model.User.isTeacher(this.props.userContext)){
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }
        // if learnercount (ie invitee count) on the Live Module is greater than 0, then fetch the participants
        // info which will needed when modifying the invitees
        if (this.state.learnerCount > 0 && this.state.viewMode !== 2) {
            // Get all learners invited for this live module at present
            var me = this;
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), participants = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            participants.push(new Skilltron.model.User(learner));
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        participants: participants
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
    },

    componentWillUnmount: function () {
        if(Skilltron.model.User.isTeacher(this.props.userContext)) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateStart", this.checkAndIndicateClassInProgress);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateEnd", this.checkAndRemoveClassInProgress);
        }

        Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.checkAndRemoveClassInProgress);
    },

    render: function () {
        var toRender;
        switch (this.state.viewMode) { // 1 - Create New, 2 - Card View, 4 - Add Learners, 5 - Add Presenter 6 - Add Moderator 7 - Import Learners
            case 1:
                Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.state.moduleData.moduleId));
                break;
            case 2:
                toRender = this.showLiveModuleView(true);
        }

        return toRender;
    },

    canEdit: function () {
        return this.props.moduleData.canUserEditThisModule(this.props.user.userId);
    },

    renderPrivateSettings: function () {
        var moduleToUpdate = this.state.moduleData;
        if (moduleToUpdate.isNew() || !this.canEdit()) {
            return "";
        }
        moduleToUpdate.metaInformation = JSON.stringify({
            scheduledDate: moment(this.state.scheduledDate),
            sessionDuration: this.state.sessionDuration,
            learnerCount: this.state.learnerCount,
            sessionPresenterId: this.state.sessionPresenterId,
            sessionPresenterUserName: this.state.sessionPresenterUserName,
            sessionPresenterName: this.state.sessionPresenterName,
            isModuleVisibleToNewLearners: this.state.isModuleVisibleToNewLearners,
            moderators: this.getModeratorIdsFromState(),
            moderatorCount: this.state.moderatorCount,
            isPrivate: !moduleToUpdate.isPrivate,
            guestUrl: this.state.guestUrl
        });
        var saveDownloadableOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });
        return <div className="input-item col-xs-6 no-padding certificate-settings">
            <SkilltronUI.view.activity.OptionManipulator key={12} ctrCls="hidden-xs certificate-manipulator"
                                                         isOptionAllowed={this.state.moduleData.isPrivate}
                                                         optionText={S.getLocaleText("skillDetailedView.creation.privateSettingLabel")}
                                                         callBack={this.updatePrivateSettings}
                                                         saveOperation={saveDownloadableOperation}/>
        </div>;
    },

    getLearnersUnderSkill: function () {
        var me = this;
        var getAvailableAttendeesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
            parameterString: JSON.stringify({
                skillId: this.props.skillId,
                skillPermissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.LEARNING_SKILLS]
            }),
            callback: function (response) {
                response = JSON.parse(response);
                me.setState({
                    searchWidgetData: response,
                    fetchingInProgress: false
                });
            }
        });
        getAvailableAttendeesOperation.submitRequest();
    },

    getPresentersUnderSkill: function () {
        var me = this;
        var getAvailableSkillMastersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
            parameterString: JSON.stringify({
                skillId: this.props.skillId,
                skillPermissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_LIVE_MODULES,
                    Skilltron.model.CorpUser.SkillLevelPermissions.LEARNER_DELIVER_LIVE_MODULES]
            }),
            callback: function (response) {
                response = JSON.parse(response);
                var moderators = me.state.moderators.map(function (moderator) {
                    return parseInt(moderator);
                });
                var availablePresenters = [];
                response.forEach(function (presenter) {
                    if (!moderators.contains(parseInt(presenter.userId))) {
                        availablePresenters.push(presenter);
                    }
                });
                me.setState({
                    searchWidgetData: availablePresenters,
                    fetchingInProgress: false
                });
            }
        });
        getAvailableSkillMastersOperation.submitRequest();
    },

    getModeratorsUnderSkill: function () {
        var me = this;
        var getAvailableModeratorOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
            parameterString: JSON.stringify({
                skillId: this.props.skillId,
                skillPermissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.MODERATE_LIVE_MODULES]
            }),
            callback: function (response) {
                response = JSON.parse(response);
                var availableModerators = [];
                response.forEach(function (presenter) {
                    if (me.state.sessionPresenterId !== parseInt(presenter.userId)) {
                        availableModerators.push(presenter);
                    }
                });
                me.setState({
                    searchWidgetData: availableModerators,
                    fetchingInProgress: false
                });
            }
        });
        getAvailableModeratorOperation.submitRequest();
    },

    promptForUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },


    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getSearchModerateWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleItem.selectFromModeratorsLabel")
            .format(totalLearnerCount);
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    getSearchWidgetTitleProceedModeratorButtonLabel: function (selectedModeratorCount) {
        return S.getLocaleText("skillDetailedView.liveModuleItem.proceedwithModeratorsLabel")
            .format(selectedModeratorCount);
    },


    backToCreation: function () {
        this.setState({
            viewMode: 1
        });
    },

    checkAndIndicateClassInProgress: function (listofSessions) {
        listofSessions = listofSessions || [];
        var liveSessionIds = listofSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.props.moduleData.lessonId)) {
            return;
        }
        this.props.moduleData.setLiveNow(true);
        this.setState({
            isLiveNow: true
        });
    },

    checkAndRemoveClassInProgress: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        var liveSessionIds = lessonIdsOfLiveSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        if (!liveSessionIds.contains(this.props.moduleData.lessonId)) {
            return;
        }
        this.setState({
            isLiveNow: false
        });
    },


    showLiveModuleView: function () {

        var classInProgressMessage = "",
            onModuleSelection = this.props.selectable ? this.navigateToLiveModuleView : Utils.emptyFn;
        if (this.state.isLiveNow) {
            onModuleSelection = Utils.emptyFn;
            classInProgressMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.liveModuleCurrentlyInProgress")}
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        var extraCls = this.state.showButtons || !this.props.selectable ? "not-clickable" : "";
        var description = this.props.moduleData.description;
        var draftDisplay = "";
        if (!this.state.scheduledDate) {
            draftDisplay = (
                <div className="ribbon-box">
                    <div
                        className="ribbon-text">{this.props.moduleData.isInReOpenedState() ? S.getLocaleText("skillDetailedView.creation.reopened") : S.getLocaleText("skillDetailedView.creation.draft")}</div>
                </div>);
        }

        return (
            <li className={"list-item module-card-item live " + extraCls} onClick={onModuleSelection}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-live-interaction"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.live")}
                    </div>
                    {draftDisplay}
                    {this.displayMoreOptions()}
                </div>
                <div className="module-info">
                    <div className="module-name text-center" title={this.props.moduleData.name}>{this.props.moduleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.live")}
                    </div>
                    <div className="module-author text-uppercase text-center">{this.getAuthorName()}</div>
                    <div className="skill-name text-uppercase text-center">{this.props.moduleData.skillName}</div>
                    <div className="module-description" title={description}>{description}</div>
                    {this.getSessionScheduleInfo()}
                    {this.getSessionDurationInfo()}
                    {this.getInviteesInfo()}
                </div>
                {this.checkAndDisplayCopyConfirmationButtons()}
                {this.checkAndDisplayDeleteConfirmationButtons()}
                {classInProgressMessage}
            </li>);
    },

    getAuthorName: function () {
        return "{0}{1}".format(this.props.moduleData.authorName,
            this.props.moduleData.authorUserId === this.props.user.userId ? S.getLocaleText("skillDetailedView.listing.currentAuthorLabel") : "");
    },

    displayMoreOptions: function () {
        if (!this.props.user.canScheduleLiveModules() || !this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            return "";
        }

        var optionsItems = [];
        optionsItems.push({value: "empty", displayValue: S.getLocaleText("common.empty"), iconCls: "icon-more"});
        optionsItems.push({value: "cloneModule", displayValue: S.getLocaleText("skillDetailedView.listing.cloneText"), iconCls: "icon-run-in-bg"});

        optionsItems.push({value: "delete", displayValue: S.getLocaleText("common.delete"), iconCls: "icon-trash"});

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text">{dropdownItem.displayValue}</div>
                </div>);
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent}>
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="module-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           onSelect={this.triggerModuleManipulationOption}
                                           items={optionsItems}/>
            </div>);
    },

    triggerModuleManipulationOption: function (selectedOption) {
        if (selectedOption.value === "edit") {
            this.triggerModuleEdit();
        } else if (selectedOption.value === "delete") {
            this.triggerModuleDelete();
        }
        else if (selectedOption.value === "cloneModule") {
            this.triggerModuleCopy();
        }
    },

    showModuleStatistic: function (iconCls, content) {
        return (
            <div className="module-stats-item">
                <AppIcon ctrCls="item-icon" iconCls={iconCls}/>
                <div className="item-content">{content}</div>
            </div>
        );
    },

    getInviteesInfo: function () {
        var inviteesInfo = "", text, inviteeCount = this.state.learnerCount;
        // if (this.props.moduleData.isDraft()) {
        text = inviteeCount === 0 ? S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel") :
            "{0} {1}".format(inviteeCount, inviteeCount === 1 ? S.getLocaleText("common.invitee") : S.getLocaleText("common.invitees"));
        inviteesInfo = this.showModuleStatistic("icon-peers", text);
        //  } else {
        //       var attendeesCount = this.props.moduleData.attendeesCount;
        //       text = attendeesCount === 0 ? S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesAttended") :
        //           "{0} / {1} {2} attended".format(attendeesCount, inviteeCount, inviteeCount === 1 ? S.getLocaleText("common.invitee") : S.getLocaleText("common.invitees"));
        //       inviteesInfo = this.showModuleStatistic("icon-peers", text);
        //   }
        return inviteesInfo;
    },

    getSessionDurationInfo: function () {
        var sessionDurationDisplay = "", text, duration;
        if (this.props.moduleData.isDraft()) {
            duration = this.state.sessionDuration || 60;
            if(this.state.sessionDuration) {
                text = "{0} {1}".format(duration,
                    duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
            } else {
                text = S.getLocaleText("common.noDuration");
            }
            sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
        } else if (this.props.moduleData.actualSessionDuration != null) {
            duration = this.props.moduleData.actualSessionDuration;
            text = "{0} {1}".format(duration,
                duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
            sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
        } else {
            sessionDurationDisplay = ( // Show spinner until this info becomes available
                <div className="module-stats-item">
                    <div className="item-icon loading-spinner"></div>
                    <div className="item-content">
                        {S.getLocaleText("skillDetailedView.listing.fetchingDuration")}
                    </div>
                </div>);
        }

        return sessionDurationDisplay;
    },

    getSessionScheduleInfo: function () {
        var scheduleInfo = "";
        if (this.props.moduleData.isDraft()) {
            scheduleInfo = this.showModuleStatistic("icon-schedule-colorful",
                <div className="module-date-text text-center">
                    {this.state.scheduledDate ? S.getLocaleText("skillDetailedView.listing.liveModuleScheduledFor") : S.getLocaleText("skillDetailedView.listing.liveModuleScheduleMessage")}
                    <b>{this.state.scheduledDate ? "{0} ({1})".format(moment(this.state.scheduledDate).format("MMM Do, YYYY"), Skilltron.app.AppHelper.getTimeZoneString()) : ""}</b>
                </div>);
        } else {
            scheduleInfo = this.showModuleStatistic("icon-correct",
                <div className="module-date-text">
                    {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleConcludedOn"))}
                    <b>{"{0} ({1})".format(moment(this.props.moduleData.publishDate).format("MMM Do, YYYY"), Skilltron.app.AppHelper.getTimeZoneString())}</b>
                </div>);
        }

        return scheduleInfo;
    },

    checkAndDisplayDeleteConfirmationButtons: function () {
        if (!this.state.showDeleteConfirmationButtons) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideLiveModuleButtons}/>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.listing.liveModuleDeleteConfirmationMsg")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.proceedModuleDeletion}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideLiveModuleButtons}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    checkAndDisplayCopyConfirmationButtons: function () {
        if (!this.state.showCopyConfirmationButtons) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideLiveModuleButtons}/>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.listing.liveModuleCopyConfirmationMessage")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.proceedModuleCopy}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideLiveModuleButtons}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },


    viewCompletedClass: function () {
        this.setState({
            showButtons: false
        });
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.viewCompletedClass(
            this.state.moduleData.lessonId);
    },
    copyGuestUrl: function () {
        var moduleData = this.props.moduleData;
        var metaInformation = JSON.parse(moduleData.metaInformation);
        if (typeof metaInformation.guestUrl !== "undefined" && metaInformation.guestUrl !== "") {
            copyToClipboard(metaInformation.guestUrl);
            this.setState({
                displayTransientCopiedMessage: true
            }, function () {
                var me = this;
                setTimeout(function () {
                    me.setState({
                        displayTransientCopiedMessage: false
                    });
                }, 4000);
            });
        }
    },
    onNameChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setName(newText);
        this.setState({
            moduleName: newText
        });
    },

    onDescriptionChange: function (newText) {
        var moduleData = this.state.moduleData;
        moduleData.setDescription(newText);
        this.setState({
            moduleData: moduleData
        });
    },

    handleCreate: function (e, moduleData) {
        // Ensuring additional properties are set on the object to save, for this Live module
        this.packageAddtionalDataToSave(moduleData);
        this.props.onCreate("Live Modules", moduleData); // TODO: Handle hard-coded Topic Name
    },

    triggerModuleEdit: function (e) {
        Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.state.moduleData.moduleId));
    },

    proceedModuleDeletion: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        }, function () {
            this.props.onModuleDelete(this.state.moduleData.moduleId);
        });
    },

    proceedModuleCopy: function (e) {
        e.stopPropagation();
        this.setState({
            showCopyConfirmationButtons: false
        }, function () {
            this.props.onModuleCopy(this.state.moduleData.moduleId, this.state.moduleData.name);
        });
    },

    triggerModuleDelete: function (e) {
        this.setState({
            showDeleteConfirmationButtons: true
        });
    },
    triggerModuleCopy: function () {
        this.setState({
            showCopyConfirmationButtons: true
        });
    },


    toggleAnalyticsView: function () {
        this.setState({
            analyticsViewOpen: !this.state.analyticsViewOpen
        })
    },


    triggerReplaySettings: function () {
        this.props.onConfigSettings(this.props.moduleData.moduleId);
    },

    navigateToLiveModuleView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/module/create/{0}/{1}/2".format(this.props.skillId, this.state.moduleData.moduleId));
    },

    hideLiveModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showButtons: false,
            showDeleteConfirmationButtons: false,
            showCopyConfirmationButtons: false
        });
    }

});
