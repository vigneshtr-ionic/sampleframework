Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");
import { getBatchInstructorIdsToExclude } from "../../../helpers/ClassroomHelper";
import { exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport, getInactiveAndEnrolledUsers, showInValidUsersAlert } from "../../../helpers/ExportInvalidUsersWithReasonHelper";

SkilltronUI.view.skilldetail.ClassroomUsersNotifyView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        skillId: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        batchData: React.PropTypes.object,
        onClose: React.PropTypes.func,
        moduleBatches: React.PropTypes.array,
        toggleBackDatedBatchInviteToast: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onClose: Utils.emptyFn,
            moduleBatches: [],
            toggleBackDatedBatchInviteToast: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            selectedNotificationType: 0,
            learnersToNotify: [],
            showUserSelection: false,
            localFileSelector: null,
            moduleAudiences: [],
            invitees: [],
            showImportedUsers: false,
            invalidUsersToExport: []
        }
    },
    componentDidMount: function () {
        this.fetchAudienceList();
    },
    fetchAudienceList: function () {
        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        let batchId = this.props.batchData.batchId;
        if (!iltFeatureCheck.toEnableMultiBatchSupportForLearners()) {
            batchId = 0; // to fetch all learners and invitees under the module
        }
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.fetchingnoficationOptionsmessage")});
        var getModuleAudiencesListOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleAudienceList?moduleId={0}&batchId={1}".format(this.props.moduleData.moduleId, batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var data = JSON.parse(response);
                me.setState({
                    moduleAudiences: data.audiences,
                    invitees: data.invitees,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getModuleAudiencesListOperation.submitRequest();
    },

    showEmptyData: function () {
        return <div/>;
    },

    showFetchingMessage: function () {
        return <div/>; //Empty div as we are showing loading mask on ajax call.
    },

    showData: function () {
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
                           clickHandler={this.props.onClose}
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

        return contentToRender;
    },
    getNotifyUsersButtonText: function () {
        var buttonText = "{0} {1}".format(S.getLocaleText("skillDetailedView.creation.inviteLabel"), S.getLocaleText("common.learners"));
        if ((this.state.selectedNotificationType === 3 || this.state.selectedNotificationType === 4) && this.state.learnersToNotify.length > 0) {
            buttonText = "{0} {1} {2}".format(S.getLocaleText("skillDetailedView.creation.inviteLabel"), this.state.learnersToNotify.length, S.getLocaleText("common.learners"));
        }
        return buttonText;
    },

    renderNotifyOptions: function () {
        var notificationTypes = [
            {
                type: 1,
                typeLabel: S.getLocaleText("skillDetailedView.creation.notifyAllSkillLearners")
            },
            {
                type: 2,
                typeLabel: S.getLocaleText("skillDetailedView.creation.notifyAllSystemlearners")
            },
            {
                type: 3,
                typeLabel: S.getLocaleText("skillDetailedView.listing.selectLearners")
            },
            {
                type: 4,
                typeLabel: S.getLocaleText("skillDetailedView.creation.notifyexcelupload")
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
                    <SkilltronUI.util.UserImportButton ctrCls={"add-participant-btn"}
                                                       buttonLabel={S.getLocaleText("skillDetailedView.listing.uploadExcel")}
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
    setNotifyType: function (e) {
        this.preventClick(e);
        var selectedNotificationType = e.currentTarget.getAttribute("data-model");
        this.setState({
            selectedNotificationType: parseInt(selectedNotificationType)
        });
    },
    promptForUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected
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
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}?canReturnInvalidUsers={2}&batchId={3}".format(this.props.moduleData.moduleId, this.props.skillId, true, this.props.batchData.batchId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult !== "[]") { //parsedResult.message is not available
                    var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                    const { validUsers, inactiveUsers, invalidUsers } = getInactiveAndEnrolledUsers(resultUsers);

                    validUsers.forEach(userData => {
                        if (!audienceIds.contains(userData.userId)) {
                            //var userObject = new Skilltron.model.User(userData);
                            usersForImport.push(userData);
                        }
                    });

                    if (!validUsers.length || inactiveUsers.length > 0 || !usersForImport.length) {
                        me.setState({
                            invalidUsersToExport: invalidUsers,
                            showImportedUsers: false
                        }, () => {
                            showInValidUsersAlert(invalidUsers, me.exportInvalidUsersToExcel);
                        })
                    } else {
                        me.setState({
                            usersForImport: usersForImport,
                            showImportedUsers: true
                        });
                    }
                } else {
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
                }
            }
        });
        parseUserListOperation.submitRequest();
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

    renderUserSelection: function () {
        var idsToExclude = this.state.moduleAudiences.map(function (audience) {
            return audience.userId;
        });
        idsToExclude = idsToExclude.concat(this.state.invitees);
        const instructorIds = getBatchInstructorIdsToExclude(this.props.moduleBatches, this.props.batchData);
        idsToExclude = [...idsToExclude, ...instructorIds];
        return <SkilltronUI.util.UserSelectionWidget key={this.props.skillId}
                                                     ctrCls=""
                                                     proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                     onProcessSelection={this.onParticipantSelection}
                                                     selectedUsers={this.getSelectedUsers()}
                                                     excludeSelectedUsers={false}
                                                     userIdsToExclude={idsToExclude}
                                                     user={this.props.user}
                                                     onCancel={this.hideUserSelection}
                                                     excludeLockedUsers={true}
                                                     extraQueryParams={{
                                                         restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                         fetchAllLearners: true
                                                     }}
                                                     toIncludeTeamFilter={true}
                                                     />;
    },

    getSelectedUsers: function () {
        var selectedUsers = this.state.learnersToNotify.map(function (learner) {
            return {userId: learner.userId};
        });
        return selectedUsers;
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
        const instructorIds = getBatchInstructorIdsToExclude(this.props.moduleBatches, this.props.batchData);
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
                        return me.props.moduleData.authorUserId !== data.userId && !instructorIds.contains(data.userId);
                    };
                    user.notSelectableReason = function (data) {
                        /*if (data.userStatus === 2) {
                            return S.getLocaleText("skillDetailedView.creation.classroomimportMessage");
                        }*/
                        if (data.userName.length === 0) {
                            return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                        }
                        if (me.props.moduleData.authorUserId === data.userId) {
                            return S.getLocaleText("moduleDetailedView.modulepublish.moduleAuthor");
                        }
                        if (instructorIds.contains(data.userId)){
                            return S.getLocaleText("skillDetailedView.creation.instructorOfBatch");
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
                proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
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
    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },
    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },
    notifySelectedUsers: function (e) {
        e.stopPropagation();
        var userIdsToNotify = this.state.learnersToNotify.map(function (user) {
            return user.userId;
        });
        var notificationData = {
            moduleId: this.props.moduleData.moduleId,
            batchId: this.props.batchData.batchId,
            notifyType: this.state.selectedNotificationType,
            usersToNotify: userIdsToNotify,
            isNominationBatch: this.props.batchData && this.props.batchData.isBatchIsNominationBatch()
        };
        this.setState({
            showNotifyConfirmation: false
        }, function () {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.inviteloadingmessage")});
            var notifyUsersOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/notifyClassroomToLearners"),
                parameterString: JSON.stringify(notificationData),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        learnersToNotify: [],
                        usersForImport: [],
                        selectedNotificationType: 0
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillDetailedView.creation.inviteProgressmessage"),
                            okButtonClickHandler: () => me.props.toggleBackDatedBatchInviteToast(true)
                        });
                        me.props.onClose();
                    });
                }
            });
            notifyUsersOperation.submitRequest();
        });
    },
});
