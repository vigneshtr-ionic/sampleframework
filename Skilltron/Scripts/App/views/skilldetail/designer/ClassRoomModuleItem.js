Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ClassRoomModuleItem = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
    propTypes: {
        editable: React.PropTypes.bool,
        skillId: React.PropTypes.number,
        dependentModules: React.PropTypes.array,
        onConfigSettings: React.PropTypes.func,
        onModuleEdit: React.PropTypes.func,
        onModuleDelete: React.PropTypes.func,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        onCancel: React.PropTypes.func,
        viewMode: React.PropTypes.number,
        unEnrollFromBatch: React.PropTypes.func,
        showSessionDetails: React.PropTypes.func
    },

    getDefaultProps: function () {

    },

    getInitialState: function () {
        return {
            moduleData: this.props.moduleData,
            showDeleteConfirmationButtons: false,
            showAvailableBatches: Utils.emptyFn,
            showSkillPicker: false,
            moduleCloneOperation: false,
            displayTransientCopiedMessage: false,
            showNotifyOptions: false,
            selectedNotificationType: 0,
            showUserSelection: false,
            showImportUsers: false,
            learnersToNotify: [],
            learnersToImport: [],
            moduleAudiences: [],
            isDownloading: false
        };
    },

    componentDidMount: function () {
        this.getSharableLink();
    },

    componentWillUnmount: function () {
        this.moduleSharableLink = null;
    },

    render: function () {
        return this.renderClassRoomCard();
    },

    renderClassRoomCard: function () {
        if (this.state.showUserSelection) {
            return <SkilltronUI.util.LocalizedOverlay
                ctrCls="module-migration-view module-notify-view nomination-selection">
                {this.renderUserSelection()}
            </SkilltronUI.util.LocalizedOverlay>;
        }
        var draftDisplay = "", moreOptions = "",
            moduleData = new Skilltron.model.skill.ClassRoomModule(this.props.moduleData);
        if (moduleData.isDraft() && (!Skilltron.model.User.isLearner(this.props.userContext))) {
            var displayText = S.getLocaleText("skillDetailedView.creation.draft");
            draftDisplay = (
                <div className="ribbon-box">
                    <div className="ribbon-text">{displayText}</div>
                </div>);
        }
        if (this.props.moduleData.isInWaitlist) {
            draftDisplay = (
                <div className="ribbon-box">
                    <div className="ribbon-text">Waitlisted</div>
                </div>);
        }
        var extraCls = this.props.selectable ? "" : "not-clickable";
        if (!Skilltron.model.User.isLearner(this.props.userContext)) {
            moreOptions = this.displayMoreOptions();
        }
        var toastMsg = "";
        if (this.state.displayTransientCopiedMessage) {
            toastMsg = <div
                className="copied-transient-message">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLSuccess")}</div>;
        }
        return (
            <li className={"list-item module-card-item self-paced {0}".format(extraCls)}
                onClick={this.navigateToModule}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-whiteboard"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.classroom")}
                    </div>
                    {draftDisplay}
                    {moreOptions}
                </div>
                <div className="module-info">
                    <div className="module-name text-center"
                         title={moduleData.name}>{moduleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.classroom")}
                        <div className="text-capitalize">
                            {S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.moduleData.skillName)}
                        </div>
                    </div>
                    <div className="module-author text-uppercase text-center">{this.getAuthorName()}</div>
                    <div className="skill-name text-uppercase text-center">{moduleData.skillName}</div>
                    <div className="module-description"
                         title={moduleData.description}>{moduleData.description}</div>
                    {this.renderBatchDetail()}
                    {this.renderBatchAttachments()}
                    {this.renderBatchInCardView()}
                </div>
                {this.checkAndDisplayDeleteConfirmationButtons()}
                {this.checkAndDisplayModuleImage()}
                {this.checkAndRenderNotifyOverlay()}
                {this.checkAndDisplayModuleMigrationScreen()}
                {this.checkAndRenderNotifyOptions()}
                {toastMsg}
            </li>);
    },

    navigateToModule: function (e) {
        if (e) {
            e.stopPropagation();
        }
        if (this.props.selectable) {
            if (Skilltron.model.User.isLearner(this.props.userContext)) {
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleData.moduleId));
            } else {
                var param = {
                    skillId: this.props.skillId,
                    skillName: this.props.moduleData.skillName,
                    programId: this.props.moduleData.programId,
                    programName: this.props.moduleData.programName,
                    skillPermissions: this.props.user.skillPermissions
                };
                var meta = btoa(JSON.stringify(param));
                Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(this.props.moduleData.skillId, this.props.moduleData.moduleId, meta));
            }
        }
    },

    renderBatchDetail: function () {
        var batchDetail = "";
        var batchInfo = this.props.moduleData.batchInfo;
        if (batchInfo && batchInfo.batchMetaData !== "") {
            var meta = JSON.parse(batchInfo.batchMetaData);
            var dateDetail = (batchInfo.batchStartDate && batchInfo.batchEndDate) ? "{0} to {1}".format(moment(batchInfo.batchStartDate).format("DD MMM, Y hh:mm a"), moment(batchInfo.batchEndDate).format("DD MMM, Y hh:mm a")) : "Dates to be announced";
            batchDetail = (<div className={"batch-detail-container"}>
                <div className={"batch-detail"}>
                    <div className={"batch-date"}>{dateDetail}</div>
                    <div className={"venue-detail"}>{meta.venue}</div>
                </div>
                {this.renderChangeBatchButton()}
            </div>);
        }
        return batchDetail;
    },


    renderChangeBatchButton: function () {
        var changeBatchBtn = "", unEnrollBtn = "";
        var selectedBatch = this.props.moduleData.moduleBatches.find(function (batch) {
            return batch.batchId === this.props.moduleData.batchInfo.batchId;
        }, this);
        var otherAvailableBatches = this.props.moduleData.moduleBatches.filter(function (batch) {
            return (batch.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED && batch.batchId !== this.state.moduleData.batchInfo.batchId && (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isAfter(moment())));
        }, this);

        var batchMeta = JSON.parse(this.props.moduleData.batchInfo.batchMetaData);
        var audienceMeta = JSON.parse(this.props.moduleData.audienceMeta);
        var registrationClosingDate = moment(batchMeta.registrationClosingDate).subtract(1, "days");
        var canUnEnroll = (registrationClosingDate.isAfter(moment()) &&
            this.props.moduleData.batchInfo.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED &&
            audienceMeta.enrollmentType === Skilltron.model.skill.SkillModule.EnrollmentTypes.SELF);

        var canChangeBatch = false;
        if (otherAvailableBatches.length > 0) {
            var isModuleSelfEnrollable = this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed;
            var isSelectedBatchCompleted = (selectedBatch && selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
            canChangeBatch = isModuleSelfEnrollable && (
                this.props.moduleData.isUserSelfEnrolledToModule() ||
                (isSelectedBatchCompleted && !this.props.moduleData.isComplete)
            );
        }

        var viewSessions = "";
        if (selectedBatch && selectedBatch.iltBatchSessions.length > 0) {
            viewSessions = <AppButton buttonLabel="View Sessions" buttonCls="action text-uppercase"
                                      clickHandler={this.props.showSessionDetails}/>;
        }

        if (canChangeBatch) {
            changeBatchBtn =
                <AppButton buttonLabel="Change Batch" buttonCls="action text-uppercase"
                           clickHandler={this.props.showAvailableBatches}/>;
        }

        if (canUnEnroll) {
            unEnrollBtn = <AppButton buttonLabel="Un-enroll" buttonCls="action text-uppercase"
                                     clickHandler={this.props.unEnrollFromBatch}/>;
        }
        return <div className={"batch-change-container"}>
            {viewSessions}
            {changeBatchBtn}
            {unEnrollBtn}
        </div>;
    },

    renderBatchAttachments: function () {
        var toRender = "";
        var me = this;
        var selectedBatch = this.props.moduleData.moduleBatches.find(function (batch) {
            return batch.batchId === this.props.moduleData.batchInfo.batchId;
        }, this);
        if (this.state.isDownloading) {
            return <div className={"attachments-container"}>
                <div className="loading-spinner"/>
            </div>;
        }
        if (selectedBatch && selectedBatch.attachments.length > 0) {
            var attachmentLinks = selectedBatch.attachments.map(function (attachment) {
                return <div className={"attachment-row"} onClick={function () {
                    me.downloadAttachment(attachment.attachmentId)
                }}>
                    {Skilltron.app.SimpleFileHelper.getFileNameFromPath(attachment.fileUrl)}
                </div>
            });
            toRender = <div className={"attachments-container"}>
                <div className={"attachments-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.attachmentsLabel")}
                </div>
                {attachmentLinks}
            </div>
        }
        return toRender;
    },

    downloadAttachment: function (attachmentId) {
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
            .format(attachmentId));
        var me = this;
        this.setState({
            isDownloading: true
        }, function () {
            var downloadActivity = new Heuristix.AjaxCaller({
                serviceUrl: documentFileUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var fileData = [data];
                    var mimeType = downloadActivity.getResponseHeader("content-type");
                    var contentDepo = downloadActivity.getResponseHeader("Content-Disposition");
                    var fileName = me.getFileName(contentDepo);
                    Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, mimeType);
                    me.setState({isDownloading: false});
                }
            });

            downloadActivity.submitRequest({responseType: "arraybuffer"});
        });
    },

    getFileName: function (data) {
        var name = "";
        if (data && data.indexOf('attachment') !== -1) {
            var filenameRegex = /filename[^;=\n]*=((['"]).*?\2|[^;\n]*)/;
            var matches = filenameRegex.exec(data);
            if (matches != null && matches[1]) {
                name = matches[1].replace(/['"]/g, '');
            }
        }
        return name;
    },

    renderBatchInCardView: function () {
        var batchDetail = "";
        var batchInfo = this.props.moduleData.batchInfo;
        if (Skilltron.model.User.isLearner(this.props.userContext) && batchInfo && batchInfo.batchMetaData !== "") {
            var meta = JSON.parse(batchInfo.batchMetaData);
            var scheduleInfo = this.showModuleStatistic("icon-schedule-colorful",
                <div className="module-date-text text-center">
                    {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleScheduledFor"))}
                    <b>{moment(this.state.scheduledDate).format("MMM Do, YYYY [at] H:mm")}</b>
                </div>);
            batchDetail = (<div className={"batch-detail-card"}>
                {scheduleInfo}
                <div className="module-stats-item">
                    <AppIcon ctrCls="item-icon" iconCls={"icon-timer"}/>
                    <div className="item-content">{this.getDurationInfo()}</div>
                </div>
                <div className="module-stats-item">
                    <AppIcon ctrCls="item-icon" iconCls={"icon-info"}/>
                    <div className="item-content">{meta.venue}</div>
                </div>
            </div>);
        } else {
            if (this.props.moduleData.moduleBatches.length > 0) {
                var batchText = (this.props.moduleData.moduleBatches.length === 1) ? S.getLocaleText("common.batch") : S.getLocaleText("common.batches");
                batchDetail = (
                    <div className="module-stats-item">
                        <AppIcon ctrCls="item-icon" iconCls={"icon-module2"}/>
                        <div
                            className="item-content">{"{0} {1}".format(this.props.moduleData.moduleBatches.length, batchText)}</div>
                    </div>
                );
            }
        }
        return batchDetail;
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
        var batchInfo = this.props.moduleData.batchInfo;
        var startDate = moment(batchInfo.batchStartDate);
        var endDate = moment(batchInfo.batchEndDate);
        if (endDate.diff(startDate, "days") > 0) {
            var days = endDate.diff(startDate, "days");
            durationInfo = S.getLocaleText("skillDetailedView.listing.durationDayInfo").format(days, (days === 1) ? S.getLocaleText("common.dayText") : S.getLocaleText("common.daysText"));
        } else {
            var duration = endDate.diff(startDate);
            if (duration > 0) {
                durationInfo = S.getLocaleText("skillDetailedView.listing.durationHourInfo").format(moment.utc(duration).format("hh:mm"));
            } else {
                durationInfo = "-";
            }
        }
        return durationInfo;
    },

    displayMoreOptions: function () {
        var optionsItems = [];
        optionsItems.push({value: "empty", displayValue: S.getLocaleText("common.empty"), iconCls: "icon-more"});
        if (this.state.moduleData.canUserEditThisModule(this.props.user.userId)) {
            optionsItems.push({value: "edit", displayValue: S.getLocaleText("common.edit"), iconCls: "icon-edit"});
            optionsItems.push({value: "delete", displayValue: S.getLocaleText("common.delete"), iconCls: "icon-trash"});
        }
        optionsItems.push({value: "cloneModule", displayValue: S.getLocaleText("skillDetailedView.listing.cloneText"), iconCls: "icon-run-in-bg"});

        if (this.props.moduleData.isClassRoomModulePublished() && this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            if (this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
                optionsItems.push({value: "notifyLearners", displayValue: S.getLocaleText("skillDetailedView.listing.notifyText"), iconCls: "icon-notifications"});
            }
            optionsItems.push({value: "shareUrl", displayValue: S.getLocaleText("skillDetailedView.listing.shareText"), iconCls: "icon-share2"});
        }


        var displayTriggerRenderer = function () {
            return (
                <div className="user-context-item" data-value={-1}>
                    <AppIcon iconCls="icon-more"/>
                </div>
            );
        };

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
                                           displayTriggerRenderer={displayTriggerRenderer}
                                           items={optionsItems}/>
            </div>);
    },

    checkAndDisplayModuleMigrationScreen: function () {
        if (this.state.showSkillPicker) {
            return (
                <div onClick={this.preventClick}>
                    <SkilltronUI.view.skilldetail.ModuleMigrationView
                        skillId={this.props.skillId}
                        user={this.props.user}
                        isCloningMode={this.state.moduleCloneOperation}
                        userContext={this.props.userContext}
                        onCancel={this.removeModuleMigrationMode}
                        onSuccess={this.removeCurrentModule}
                        moduleData={this.props.moduleData}/>
                </div>
            );
        }
        return "";
    },

    checkAndRenderNotifyOptions: function () {
        var toRender = "";
        if (this.state.showNotifyOptions) {
            var canNotify = this.state.selectedNotificationType !== 0;
            if (this.state.selectedNotificationType === 3 || this.state.selectedNotificationType === 4) {
                canNotify = this.state.learnersToNotify.length > 0;
            }

            var contentToRender = "";
            if (this.state.showUserSelection) {
                contentToRender = this.renderUserSelection();
            } else if (this.state.showImportedUsers) {
                contentToRender = this.renderUsersToImport();
            } else {
                contentToRender = <div className="view-container">
                    <AppButton buttonCls="close-popup"
                               clickHandler={this.hideNotifyOptions}
                               buttonData={true}
                               buttonIconCls="icon-close-delete"/>
                    <div className="journey-planner-header">
                        <div className="title">{S.getLocaleText("skillDetailedView.listing.notifyHeading")}</div>
                    </div>
                    {
                        this.renderNotifyOptions()
                    }
                    <div className={"button-container"}>
                        <AppButton buttonCls="" buttonLabel={this.getNotifyUsersButtonText()}
                                   disabled={!canNotify}
                                   clickHandler={this.notifySelectedUsers}/>
                    </div>
                </div>;
            }

            toRender = <div onClick={this.preventClick}>
                <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view module-notify-view">
                    {contentToRender}
                </SkilltronUI.util.LocalizedOverlay>
            </div>
        }
        return toRender;
    },

    getNotifyUsersButtonText: function () {
        var buttonText = S.getLocaleText("skillDetailedView.listing.notifyLearners");
        if ((this.state.selectedNotificationType === 3 || this.state.selectedNotificationType === 4) && this.state.learnersToNotify.length > 0) {
            buttonText = S.getLocaleText("skillDetailedView.listing.notifyLearnersWithCount").format(this.state.learnersToNotify.length);
        }
        return buttonText;
    },

    renderNotifyOptions: function () {
        var notificationTypes = [
            {
                type: 1,
                typeLabel: S.getLocaleText("skillDetailedView.listing.allLearnersinSkill")
            },
            {
                type: 2,
                typeLabel: S.getLocaleText("skillDetailedView.listing.allLearnersinSystem")
            },
            {
                type: 3,
                typeLabel: S.getLocaleText("skillDetailedView.listing.selectLearners")
            },
            {
                type: 4,
                typeLabel: S.getLocaleText("skillDetailedView.listing.uploadLearners")
            }
        ];
        var notifyOptions = [];
        notificationTypes.forEach(function (notificationType) {
            var optionBtn = "";
            if (notificationType.type === 3) {
                optionBtn =
                    <AppButton buttonCls="" buttonLabel={S.getLocaleText("skillDetailedView.listing.selectLearners")}
                               clickHandler={this.showUserSelection}/>
            } else if (notificationType.type === 4) {
                optionBtn =
                    <SkilltronUI.util.UserImportButton ctrCls={"add-participant-btn"} buttonLabel={S.getLocaleText("skillDetailedView.listing.uploadExcel")}
                                                       clickHandler={this.promptForUserImportExcelFileSelection}
                                                       toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")}/>;
            }
            notifyOptions.push(<div className={"batch-option col-xs-12"} key={notificationType.type}
                                    onClick={this.setNotifyType} data-model={notificationType.type}>
                <SkilltronUI.util.Checkbox cls="enabled-status"
                                           checked={this.state.selectedNotificationType === notificationType.type}/>
                <div className="invite-preference-description">
                    {notificationType.typeLabel}
                    {optionBtn}
                </div>
            </div>);
        }, this);
        return <div className={"notify-options"}>
            {notifyOptions}
        </div>;
    },

    showUserSelection: function () {
        this.setState({
            showUserSelection: true,
            selectedNotificationType: 3
        });
    },

    hideUserSelection: function () {
        this.setState({
            showUserSelection: false
        });
    },

    showImportedUserSelection: function () {
        this.setState({
            showImportUsers: true,
            selectedNotificationType: 4
        });
    },

    hideImportedUserSelection: function () {
        this.setState({
            showUserSelection: false,
            showImportedUsers: false
        });
    },

    renderUserSelection: function () {
        var idsToExclude = this.state.moduleAudiences.map(function (audience) {
            return audience.userId;
        });
        return <SkilltronUI.util.UserSelectionWidget key={this.props.skillId}
                                                     ctrCls=""
                                                     proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                     onProcessSelection={this.onParticipantSelection}
                                                     userIdsToExclude={idsToExclude}
                                                     user={this.props.user}
                                                     onCancel={this.hideUserSelection}
                                                     extraQueryParams={{
                                                         restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                         fetchAllLearners: true
                                                     }}/>;
    },

    onParticipantSelection: function (participantData) {
        var data = participantData;
        if (this.state.showImportedUsers) {
            data = participantData.map(function (participant) {
                return participant.data;
            });
        }
        this.setState({
            learnersToNotify: data,
            showUserSelection: false,
            showImportedUsers: false
        });
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    renderUsersToImport: function () {
        var toRender = "";
        var usersForImport = this.state.usersForImport;
        var defaultUsers = this.state.moduleAudiences.map(function (audience) {
            return audience.userId;
        });
        var sessionInstructorIds = [];

        var availableLearners = [], me = this;
        if (usersForImport.length > 0) {
            usersForImport.forEach(function (user) {
                if (!defaultUsers.contains(user.userId)) {
                    availableLearners.push(user);
                }
            });
            if (availableLearners.length > 0) {
                availableLearners.forEach(function (user) {
                    user.isSelectable = function (data) {
                        return me.props.moduleData.authorUserId !== data.userId;
                    };
                    user.notSelectableReason = function (data) {
                        /*if (data.userStatus === 2) {
                            return S.getLocaleText("skillDetailedView.creation.classroomimportMessage");
                        }*/
                        if (data.userName.length === 0) {
                            return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                        }
                        if (me.props.moduleData.authorUserId === data.userId) {
                            return S.getLocaleText("moduleDetailedView.moduleAnalytics.authorOfModule");
                        }
                        return "";
                    };
                });
            }


            toRender = <SkilltronUI.util.SearchWidget
                ctrCls={"col-xs-12 participants-invite-selection"}
                rowsData={availableLearners}
                identifierColumn="userId"
                needHorizontalScroll={true}
                onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                isPagingNeeded={true}
                title={this.getSearchWidgetTitle}
                proceedButtonLabel={S.getLocaleText("skillDetailedView.listing.selectLabel")}
                onProcessSelection={this.onParticipantSelection}
                includeUseButttonInMyChildren={true}
                onCancel={this.hideImportedUserSelection}
                columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>
        } else {
            toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 "
                                                       iconCls="icon-whiteboard"
                                                       displayMsg={S.getLocaleText("common.processingExcel")}
                                                       displayAddBtn={false}/>;
        }
        return toRender;
    },

    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    notifySelectedUsers: function (e) {
        e.stopPropagation();
        var userIdsToNotify = this.state.learnersToNotify.map(function (user) {
            return user.userId;
        });
        var notificationData = {
            moduleId: this.props.moduleData.moduleId,
            notifyType: this.state.selectedNotificationType,
            usersToNotify: userIdsToNotify
        };
        this.setState({
            showNotifyConfirmation: false
        }, function () {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.sendingNotifications")});
            var notifyUsersOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/notifyClassroomToLearners"),
                parameterString: JSON.stringify(notificationData),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        showNotifyOptions: false,
                        learnersToNotify: [],
                        usersForImport: [],
                        selectedNotificationType: 0
                    });
                }
            });
            notifyUsersOperation.submitRequest();
        });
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

    onLocalFileSelected: function () {
        var me = this;
        var audienceIds = [];
        if (this.state.moduleAudiences) {
            audienceIds = this.state.moduleAudiences.map(function (audience) {
                return audience.userId;
            });
        }
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}".format(this.props.moduleData.moduleId, this.props.skillId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult.message !== "[]") { //parsedResult.message is not available
                    var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                    resultUsers.forEach(function (userData) {
                        if (!audienceIds.contains(userData.userId)) {
                            //var userObject = new Skilltron.model.User(userData);
                            usersForImport.push(userData);
                        }
                    });
                    me.setState({
                        usersForImport: usersForImport,
                        showImportedUsers: true
                    });
                } else {
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    setNotifyType: function (e) {
        this.preventClick(e);
        var selectedNotificationType = e.currentTarget.getAttribute("data-model");
        this.setState({
            selectedNotificationType: parseInt(selectedNotificationType)
        });
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    showNotifyOptions: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.fetchingModuleAudience")});
        var getModuleAudiencesListOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleAudienceList/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var audiences = JSON.parse(response);
                me.setState({
                    moduleAudiences: audiences,
                    showNotifyOptions: true
                });
            }
        });
        getModuleAudiencesListOperation.submitRequest();
    },


    hideNotifyOptions: function () {
        this.setState({
            showNotifyOptions: false
        });
    },

    removeCurrentModule: function (moduleId, destinationSkillId) {
        var me = this;
        if (!this.state.moduleCloneOperation) {
            this.props.onModuleMoved(this.state.moduleData.moduleId);
        } else if (destinationSkillId === this.props.skillId) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.listing.clonerenamemessage").format(this.props.moduleData.name),
                okButtonClickHandler: function () {
                    me.openClonedModule(destinationSkillId, moduleId);
                }
            })
        }
        this.removeModuleMigrationMode();
    },

    openClonedModule: function (skillId, moduleId) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_CLONED, true);
        Skilltron.app.AppHelper.navigateToUrl("/module/classroom/{0}/{1}/1".format(skillId, moduleId));
    },

    getSharableLink: function () {
        var me = this;
        var getSharableLinkRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharableLinkForModule/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var link = JSON.parse(response);
                me.moduleSharableLink = link;
            }
        });
        getSharableLinkRequest.submitRequest();
    },

    triggerModuleManipulationOption: function (selectedOption) {
        if (selectedOption.value === "edit") {
            this.navigateToModule();
        } else if (selectedOption.value === "delete") {
            this.triggerModuleDelete();
        } else if (selectedOption.value === "notifyLearners") {
            this.showNotifyOptions();
        } else if (selectedOption.value === "cloneModule") {
            this.displaySkillPicker();
        } else if (selectedOption.value === "shareUrl") {
            this.copySharableLink();
        }
    },

    copySharableLink: function () {
        var me = this;
        if (this.moduleSharableLink) {
            copyToClipboard(this.moduleSharableLink);
            this.setState({
                displayTransientCopiedMessage: true
            }, function () {
                setTimeout(function () {
                    me.setState({
                        displayTransientCopiedMessage: false
                    });
                }, 4000);
            });
        }
    },

    displaySkillPicker: function () {
        this.setState({
            showSkillPicker: true,
            moduleCloneOperation: true
        });
    },

    removeModuleMigrationMode: function () {
        this.setState({
            showSkillPicker: false,
            moduleCloneOperation: false
        });
    },

    triggerModuleEdit: function () {
        this.props.onModuleEdit(this.props.moduleData);
    },

    triggerModuleDelete: function () {
        this.setState({
            showDeleteConfirmationButtons: true
        });
    },

    checkNotifyableUsers: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.classroomNotificationPrepareMessage")});
        var getNotifyUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getUsersToNotify/{0}/{1}".format(this.props.skillId, this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                if (response.usersToNotify.length > 0) {
                    me.setState({
                        notificationData: response,
                        showNotifyConfirmation: true
                    });
                } else {
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.creation.classroomNotificationNoLearnerMessage")});
                }
            }
        });
        getNotifyUsersOperation.submitRequest();
    },

    notifyUsers: function (e) {
        e.stopPropagation();
        this.setState({
            showNotifyConfirmation: false
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.sendingNotifications")});
            var notifyUsersOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/notifyClassroomToSkillUsers"),
                parameterString: JSON.stringify(this.state.notificationData),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            });
            notifyUsersOperation.submitRequest();
        });

    },

    getAuthorName: function () {
        return "{0}{1}".format(this.props.moduleData.authorName,
            this.props.moduleData.authorUserId === this.props.user.userId ? S.getLocaleText("skillDetailedView.listing.currentAuthorLabel") : "");
    },

    checkAndDisplayModuleImage: function () {
        var moduleImage = "";
        if (this.props.moduleData.moduleImageUrl) {
            moduleImage = <img className="module-image" src={this.props.moduleData.moduleImageUrl}/>;
        }
        return moduleImage;
    },

    checkAndDisplayDeleteConfirmationButtons: function () {
        if (!this.state.showDeleteConfirmationButtons) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideDeleteModuleButtons}/>
                <div className="module-buttons-container">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.listing.classRoomModuleDeleteConfirmationMsg")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.proceedModuleDeletion}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideDeleteModuleButtons}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    checkAndRenderNotifyOverlay: function () {
        var toRender = "";
        if (this.state.showNotifyConfirmation) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"notify-alert"}
                                                                     onCancel={this.hideNotifyAlert}
                                                                     onSubmit={this.notifyUsers}
                                                                     messageText={S.getLocaleText("skillDetailedView.creation.classroomnotifymessage").format(this.state.notificationData.usersToNotify.length, this.state.notificationData.totalLearnerCount)}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    hideNotifyAlert: function (e) {
        e.stopPropagation();
        this.setState({showNotifyConfirmation: false});
    },

    hideDeleteModuleButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        });
    },

    proceedModuleDeletion: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmationButtons: false
        }, function () {
            this.props.onModuleDelete(this.state.moduleData.moduleId);
        });

    }
});
