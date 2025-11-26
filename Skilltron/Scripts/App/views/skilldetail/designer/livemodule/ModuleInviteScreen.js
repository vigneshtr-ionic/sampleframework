import { getInactiveAndEnrolledUsers, showInValidUsersAlert, exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport } from '../../../../helpers/ExportInvalidUsersWithReasonHelper';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleInviteScreen = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleData: React.PropTypes.any,
        user: React.PropTypes.object,
        skillId: React.PropTypes.number,
        userContext: React.PropTypes.number,
        onModuleInviteCompleted: React.PropTypes.func,
        backToModulesListing: React.PropTypes.func,
        isExternalProvider: React.PropTypes.bool
    },
    getDefaultProps: function () {
        return {
            backToModulesListing: Utils.emptyFn,
            onModuleInviteCompleted: Utils.emptyFn,
            isExternalProvider: false
        }
    },
    getInitialState: function () {
        var metaInfo = this.props.moduleData.metaInformation ? JSON.parse(this.props.moduleData.metaInformation) : {};
        return {
            moduleData: this.props.moduleData,
            scheduledDateFrom: metaInfo.scheduledDate,
            scheduledDateTo: metaInfo.scheduledDate ? moment(metaInfo.scheduledDate).add(metaInfo.sessionDuration, "minutes") : null,
            sessionDuration: metaInfo.sessionDuration,
            sessionPresenterId: metaInfo.sessionPresenterId ? metaInfo.sessionPresenterId : this.props.user.userId,
            sessionPresenterUserName: metaInfo.sessionPresenterUserName ? metaInfo.sessionPresenterUserName : this.props.user.userName,
            sessionPresenterName: metaInfo.sessionPresenterName ? metaInfo.sessionPresenterName : this.props.user.getFullName(),
            moderatorCount: metaInfo.moderators ? metaInfo.moderators.length : 0,
            moderators: metaInfo.moderators ? metaInfo.moderators : [],
            recordSession: metaInfo.recordSession,
            terminateSessionAt: metaInfo.terminateSessionAt,
            allowGuests: metaInfo.allowGuest,
            learnerCount: metaInfo.learnerCount,
            fetchingInProgress: false,
            selectedPublishType: 1,
            selectedLearners: [],
            moduleAudiences: [],
            viewMode: 1,
            inviteesListParsingInProgress: false,
            localFileSelector: null,
            udfUpdateKey: new Date().valueOf(),
            invalidUsersToExport: []
        }
    },
    componentDidMount: function () {
        var me = this;
        if (this.state.learnerCount > 0) {
            // Get all learners invited for this live module at present
            var getLiveClassInvitees = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLearnersForModule/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var learnerList = JSON.parse(data), selectedLearners = [];
                    learnerList.forEach(function (learner) {
                        if (me.state.sessionPresenterId !== learner.userId) {
                            selectedLearners.push(learner.userId);
                        } else {
                            // Ignore the learner, who may be presenter
                        }
                    });
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        selectedLearners: selectedLearners,
                        learnerCount: selectedLearners.length
                    });
                }
            });
            getLiveClassInvitees.submitRequest();
        }
        else {
            me.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },
    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },
    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form module-creation live-module-creation",
            S.getLocaleText("skillDetailedView.liveModuleItem.fetchinglearnerDetails"), true);
    },
    showData: function () {
        var ctrCls = "col-xs-12 col-lg-offset-1 col-lg-10 data-input-form module-details-input-form module-creation live-module-creation publish-options-selector data-input-form";

        if (this.state.inviteesListParsingInProgress) {
            var infoFetchMessage = S.getLocaleText("common.processingExcel");
            return <SkilltronUI.util.EmptyDataView ctrCls={ctrCls + " excel-process"}
                                                   iconCls="icon-whiteboard"
                                                   displayMsg={infoFetchMessage}
                                                   displayAddBtn={false}/>;
        }
        var formHeading, saveButton, inviteBtn = "",
            cancelBtnText = "common.cancelButton";

        if (!this.state.moduleData.isNew() && this.state.moduleData.isDraft()) {
            inviteBtn = <AppButton buttonLabel={S.getLocaleText("skillDetailedView.liveModuleItem.sendInviteLabel")}
                                   buttonCls="classroom-main-btn"
                                   buttonIconCls="icon-invite"
                                   clickHandler={this.sendInviteConfirmation}/>;
        }
        saveButton = <AppButton buttonLabel="common.saveAndContinue" buttonCls="classroom-main-btn"
                                buttonIconCls="icon-add" buttonData={this.state.moduleData}
                                clickHandler={this.publishModule} disabled={!this.canCreateModule()}/>;
        var displayCls = this.props.moduleData.isDraft() ? "" : " hide", toRender;
        var learnerCount = this.state.learnerCount;
        var learnerText = learnerCount === 1 ?
            S.getLocaleText("common.learner") : S.getLocaleText("common.learners"),
            learnersButtonText = learnerCount === 0 ?
                S.getLocaleText("moduleDetailedView.modulepublish.selectedLearnersButtonLabel") :
                "{0} {1}".format(learnerCount, learnerText);

        var participantSelection = "";
        var addLearnerValidationMsg = "";
        if (this.props.isExternalProvider) {
            if (this.state.moduleData.isMSTeams()) {
                addLearnerValidationMsg = <span className={"external-provider-valid-email-msg"}>{S.getLocaleText("skillDetailedView.liveModuleItem.validActiveDirectoryEmailMsg")}</span>
            }
            else {
                addLearnerValidationMsg = <span className={"external-provider-valid-email-msg"}>{S.getLocaleText("skillDetailedView.liveModuleItem.validEmailMsg")}</span>
            }
        }
        if (this.state.moduleData.isDraft() && !this.state.moduleData.autoPublish) {
            participantSelection = (<div className="input-item participant-selection">
                <ul>
                    {/*<li className={"list-item "}*/}
                    {/*onClick={this.selectPublishType} data-publishtype={1}>*/}
                    {/*<SkilltronUI.util.Checkbox checked={this.state.selectedPublishType === 1}/>*/}
                    {/*<span className="publish-option-text">*/}
                    {/*{S.getLocaleText("moduleDetailedView.modulepublish.allLearnersText")}*/}
                    {/*</span>*/}
                    {/*</li>*/}
                    <li className={"list-item learner-addition "}
                        onClick={this.selectPublishType} data-publishtype={3}>
                        {/*<SkilltronUI.util.Checkbox checked={this.state.selectedPublishType === 3}/>*/}
                        <AppButton buttonLabel={learnersButtonText}
                                   clickHandler={this.showLearnerSelection}/>
                        <span className={"or-label"}>OR</span>
                        <SkilltronUI.util.UserImportButton ctrCls={"add-participant-btn"}
                                                           buttonLabel={S.getLocaleText("skillDetailedView.creation.importUsersLabel")}
                                                           clickHandler={this.promptForUserImportExcelFileSelection}
                                                           toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")}/>
                        {addLearnerValidationMsg}
                    </li>
                </ul>
            </div>);
        }
        switch (this.state.viewMode) {
            case 1:
                toRender = (<div className={ctrCls + " module-settings-view"}>
                    <div className="col-1">
                        {this.renderMandatorySettingsOptions()}
                        {participantSelection}
                        {this.renderSelfEnrollmentSettingOptions()}
                    </div>
                    <SkilltronUI.view.skilldetail.ModuleDiscoverabilitySettingsView
                        udfUpdateKey={this.state.udfUpdateKey}
                        skillId={this.props.skillId}
                        user={this.props.user}
                        showUdfOptions={true}
                        onSettingsChange={this.onSettingsChange}
                        discoverabilityData={this.state.moduleData.discoverabilityData}
                        isModuleAuthor={this.state.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId)}
                        ctrCls={"settings-group target-audiences"}/>

                    <div className="button-container text-center creation-btns highlighted">
                        <SkilltronUI.util.BackNavigationControl ctrCls={"classroom-main-btn secondary-button"}
                                                                displayLabel={cancelBtnText}
                                                                displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                                onBack={this.props.backToModulesListing}/>
                        {inviteBtn}
                        {saveButton}
                    </div>
                </div>);
                break;
            case 2:
                var moderatorIds = this.state.moderators.map(function (moderatorId) {
                    return parseInt(moderatorId);
                });
                moderatorIds.push(this.state.sessionPresenterId);
                toRender = (<div className="col-xs-8 col-xs-offset-2 learner-selection">
                    <SkilltronUI.util.UserSelectionWidget key={this.props.moduleData.skillId}
                                                          ctrCls=""
                                                          onProcessSelection={this.selectLearners}
                                                          user={this.props.user}
                                                          userIdsToExclude={moderatorIds}
                                                          moduleId={this.props.moduleData.moduleId}
                                                          excludeSelectedUsers={false}
                                                          toValidateEmailIds={this.props.isExternalProvider}
                                                          selectedUsers={this.getLearnerUserIdsFromParticipantsState()}
                                                          proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                          onCancel={this.backToCreation}
                                                          excludeLockedUsers={true}
                                                          extraQueryParams={{
                                                              restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                              userContexts: [Skilltron.app.AppHelper.UserContexts.LEARNER]
                                                          }}/>
                </div>)
                break;
            case 3:
                var usersForImport = this.state.usersForImport;
                var defaultUsers = this.state.selectedLearners;
                var me = this;
                if (usersForImport.length > 0) {
                    var moderators = this.state.moderators.map(function (moderatorId) {
                        return parseInt(moderatorId);
                    });
                    usersForImport.forEach(function (user) {
                        user.isSelectable = function (data) {
                            return ((me.props.moduleData.authorUserId !== data.userId) && !defaultUsers.contains(data.userId) && !moderators.contains(data.userId) && me.state.sessionPresenterId !== data.userId);
                        };
                        user.notSelectableReason = function (data) {
                            if (data.userStatus === 2) {
                                return S.getLocaleText("skillDetailedView.liveModuleInvitees.importWarningText");
                            }
                            if (data.userName.length === 0) {
                                return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                            }
                            if (defaultUsers.contains(data.userId)) {
                                return S.getLocaleText("skillDetailedView.liveModuleInvitees.existsWaring");
                            }
                            if (me.props.moduleData.authorUserId === data.userId) {
                                return S.getLocaleText("moduleDetailedView.moduleAnalytics.authorOfModule");
                            }
                            if (moderators.contains(user.userId)) {
                                return S.getLocaleText("skillDetailedView.liveModuleItem.moderatorOnthisModule");
                            }
                            if (me.state.sessionPresenterId === data.userId) {
                                return S.getLocaleText("skillDetailedView.liveModuleItem.presenterOnthisModule");
                            }
                            return "";
                        };
                    });
                    toRender = (<SkilltronUI.util.SearchWidget ctrCls={ctrCls}
                                                               rowsData={this.state.usersForImport}
                                                               identifierColumn="userId"
                                                               needHorizontalScroll={true}
                                                               onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                                               isPagingNeeded={true}
                                                               title={this.getSearchWidgetTitle}
                                                               proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                               onProcessSelection={this.selectLearners}
                                                               onCancel={this.backToCreation}
                                                               columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>);
                }
                break;
        }
        return toRender;
    },
    renderMandatorySettingsOptions: function () {
        var moduleData = this.props.moduleData;
        var value = 0;
        if (moduleData.autoPublish) {
            value = 1;
        }
        if (moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY
            || moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH) {
            value = 2;
        }

        var affectedSettingCount = 0;
        if (this.props.moduleData.moduleRemedials.length > 0) {
            affectedSettingCount += 1;
        }
        if (this.props.moduleData.preRequisiteModules.length > 0) {
            affectedSettingCount += 1;
        }
        if (this.props.moduleData.isPrivate) {
            affectedSettingCount += 1;
        }

        var countText = "";
        if (affectedSettingCount > 0) {
            countText = <div className={"change-count-span"}>
                {affectedSettingCount}
            </div>;
        }

        var mandatorySettingLabel = S.getLocaleText("skillDetailedView.creation.moduleSettings.pushEnrollmentHeading");
        return <div className={"settings-group mandatory-settings"}>
            <div className={"settings-heading"}>
                {mandatorySettingLabel}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getMandatorySettingOptions()}
                                             onChange={this.setModuleMandatorySetting} ctrCls={"mandatory-setting"}
                                             value={value}/>
            </div>
        </div>
    },
    getMandatorySettingOptions: function () {
        var options = [
            {
                value: 1,
                label: this.props.moduleData.isDraft() ?
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toallexistingandnewlearner") :
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toallnewlearner")
            }
        ];
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: this.props.moduleData.isDraft()  ?
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.toexistingandnewwithTA") :
                    S.getLocaleText("skillDetailedView.creation.moduleSettings.tonewlearnerswithTA")
            });
        }
        options.push({
            value: 0,
            label: S.getLocaleText("skillDetailedView.creation.moduleSettings.liveLearnerSelection")
        });
        return options;
    },
    renderSelfEnrollmentSettingOptions: function () {
        var moduleData = this.props.moduleData;
        var value = 0;
        if (moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
            value = 1;
        }
        if (moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY
            || moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH) {
            value = 2;
        }
        return <div className={"settings-group selfenrollment-settings"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.selfEnrollmentHeading")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup options={this.getSelfEnrollmentSettingOptions()}
                                             onChange={this.setModuleEnrollmentSetting} ctrCls={"enrolment-setting"}
                                             value={value}/>
            </div>
        </div>;
    },

    checkIfListTypeUDFPresent: function () {
        var isListTypeUDFPresent = false;
        this.props.user.organizationalMetaDataFields.forEach(function (item) {
            if (item.fieldType === "List") {
                isListTypeUDFPresent = true;
            }
        });

        return isListTypeUDFPresent;
    },

    getSelfEnrollmentSettingOptions: function () {
        var options = [
            {
                value: 0,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.donotAllowAllSelfEnroll")
            },
            {
                value: 1,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.allowAllSelfEnroll")
            }
        ];
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.targettedSelfEnrollment")
            });
        }
        return options;
    },

    setModuleMandatorySetting: function (selectedOption) {
        var moduleData = this.state.moduleData;
        var updatedSettingValue = selectedOption.value;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY : 0;
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0) ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH : Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY;
        }
        moduleData.autoPublish = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            udfUpdateKey: new Date().valueOf(),
            canSendMailToInvitees: moduleData.autoPublish,
            moduleData: moduleData
        });
    },

    setModuleEnrollmentSetting: function (selectedOption) {
        var updatedSettingValue = selectedOption.value;
        var moduleData = this.state.moduleData;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY : 0;
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0) ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH : Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY;
        }
        moduleData.discoverabilityData.isSelfEnrollmentAllowed = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            udfUpdateKey: new Date().valueOf(),
            moduleData: moduleData
        });
    },

    backToCreation: function () {
        this.setState({
            viewMode: 1
        })
    },
    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },
    showLearnerSelection: function () {
        this.setState({
            viewMode: 2
        })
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
    sendInviteConfirmation: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText:
                (<SkilltronUI.util.LocalizedOverlay
                    ctrCls={"full-app-overlay"}><SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"add-team-alert"}
                    onSubmit={this.sendInvite}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert()
                    }}
                    messageText={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.sendInviteText")}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });

    },
    sendInvite: function () {
        Skilltron.app.AppHelper.hideUserAlert()
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.liveModuleItem.sendingInviteLabel")});
        var sendInviteProcess = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sendLiveModuleInvite/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();

            }
        });
        sendInviteProcess.submitRequest();
    },
    getLearnerUserIdsFromParticipantsState: function () {
        var learnerIdsSelected = this.state.selectedLearners.map(function (userId) {
            return parseInt(userId);
        });
        var learnerIdObject = [];
        learnerIdsSelected.forEach(function (learner) {
            learnerIdObject.push({
                userId: learner
            });
        });
        return learnerIdObject;
    },
    onLocalFileSelected: function () {
        const me = this;
        const displayAlertForEmptyImport = () => {
            me.setState({
                inviteesListParsingInProgress: false,
                viewState: 1
            }, function () {
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
            });
        }
        this.setState({
            inviteesListParsingInProgress: true
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}?canReturnInvalidUsers={2}".format(this.props.moduleData.moduleId, this.props.skillId, true)),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    if (parsedResult !== "[]" && parsedResult.message !== "[]") {
                        var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                        if (me.props.isExternalProvider) {
                            resultUsers = resultUsers.filter(function (userData) {
                                var userObject = new Skilltron.model.User(userData);
                                return userObject.isValidEmail();
                            });
                        }
                        resultUsers.forEach(userData => usersForImport.push(userData));

                        const { validUsers, inactiveUsers, invalidUsers } = getInactiveAndEnrolledUsers(usersForImport)

                        if (!validUsers.length || inactiveUsers.length > 0) {
                            me.setState({
                                inviteesListParsingInProgress: false,
                                viewState: 1,
                                invalidUsersToExport: invalidUsers
                            }, () => {
                                showInValidUsersAlert(invalidUsers, me.exportInvalidUsersToExcel);
                            });
                        } else {
                            me.setState({
                                usersForImport: validUsers,
                                viewMode: 3,
                                inviteesListParsingInProgress: false
                            });
                        } 
                    } else {
                        if(parsedResult.message === "[]"){
                            me.setState({
                                inviteesListParsingInProgress: false,
                                viewState: 1
                            }, function () {
                                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
                            }); 
                        }
                        else{
                            displayAlertForEmptyImport();
                        }
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        inviteesListParsingInProgress: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },
    
    exportInvalidUsersToExcel () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });

        exportInvalidUserAsExcel({
            excelFields: getColumnsForExport(),
            data: getExcelDataToExport(this.state.invalidUsersToExport),
            workSheetName: "Invalid-Users"
        })
    },

    selectLearners: function (selectedLearners) {
        var selectedLearnersList = [], learnerCount = 0;
        if (this.state.viewMode === 2) {
            // var defaultList = this.state.participants.map(function (audience) {
            //     return audience.userId;
            // });
            // var newLearners = selectedLearners.filter(function (learner) {
            //     return !defaultList.contains(parseInt(learner.userId));
            // });
            selectedLearnersList = selectedLearners.map(function (learner) {
                return parseInt(learner.userId);
            });
            learnerCount = selectedLearnersList.length;
        }
        else {
            selectedLearnersList = selectedLearners.map(function (learner) {
                return (this.state.viewMode === 3) ? parseInt(learner.data.userId) : parseInt(learner.userId); // Data from older search widget handled here
            }, this);
            selectedLearnersList = selectedLearnersList.concat(this.state.selectedLearners);
            learnerCount = selectedLearnersList.length;
        }
        this.setState({
            selectedLearners: selectedLearnersList,
            learnerCount: learnerCount,
            viewMode: 1
        });
    },
    canEdit: function () {
        return this.props.moduleData.canUserEditThisModule(this.props.user.userId);
    },
    canCreateModule: function () {
        return true;
    },
    selectPublishType: function (event) {
        var publishType = parseInt(event.currentTarget.getAttribute("data-publishtype"));
        if (publishType !== this.state.selectedPublishType) {
            this.setState({
                selectedPublishType: publishType,
                isModuleVisibleToNewLearners: false,
                selectedLearners: (publishType !== 3) ? [] : this.state.selectedLearners
            });
        }
    },
    onSettingsChange: function (newSettings) {
        var moduleData = this.state.moduleData;
        moduleData.discoverabilityData = newSettings;
        this.setState({
            moduleData: moduleData
        });
    },
    publishModule: function (e, moduleData) {
        // Ensuring additional properties are set on the object to save, for this Live module
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.liveModuleItem.savingModuleMsg")
        });

        var createUrl = "api/livemodule/updateLiveModule";
        this.packageAddtionalDataToSave(moduleData);
        moduleData.toAllLearnersUnderSkill = this.state.moduleData.autoPublish;
        moduleData.isModuleVisibleToNewLearners = this.state.moduleData.autoPublish;
        moduleData.canSendUpdateEmail = false;
        moduleData.learnerIds = this.state.selectedLearners;
        var moduleToUpdate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Live Modules"
        }, moduleData);

        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(createUrl),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                moduleData.skillId = me.props.skillId;
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                }, function () {
                    this.props.onModuleInviteCompleted(this.state.moduleData, this.state.moduleMirror)
                });
            }
        });
        createModuleOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = (response.message) ? response.message : S.getLocaleText("common.genericErrorMessage");
                try{
                    errorMessage = JSON.parse(errorMessage)
                }catch(e){}
                if(errorMessage.ErrorCode == "JS_Zoom_206"){
                    errorMessage = S.getLocaleText("skillDetailedView.creation.licensedZoomUser");
                }else if(errorMessage.ErrorCode == "JS_Zoom_210"){
                    errorMessage = S.getLocaleText("skillDetailedView.creation.enableRecordingDownload");
                }
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },
    packageAddtionalDataToSave: function (moduleData) {
        moduleData.logoIdentifier = LogoLoader.getLogoIdentifier();
        var metaInfo = moduleData.getMetaInformationObjectBasedOnType();
        metaInfo.learnerCount = this.state.selectedLearners.length;
        moduleData.metaInformation = JSON.stringify(metaInfo);
    }


})
