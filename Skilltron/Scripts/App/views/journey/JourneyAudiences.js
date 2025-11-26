import getErrorMessage  from "../../errors/baseErrorCode";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyAudiences = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object,
        isAssignInProgess: React.PropTypes.bool,
        isReadOnly: React.PropTypes.bool,
        onUserCountUpdate: React.PropTypes.func,
        initiateGenericProcess: React.PropTypes.func,
        checkProcessProgress: React.PropTypes.func,
        refreshJourneyDetails: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Journey User Listing 2 - User Selection 3  - User import
            userList: [],
            selectedUsers: [],
            selectedUsersToDelete: [],
            usersForImport: [],
            UsersToDisplay: [],
            showAssignConfirmation: false,
            pageSize: 25,
            currentPaginationIndex: 1,
            isFilterChanged: false,
            userSelectedValues: [],
            userFilteredValues: {},
            isAllUsersSelected: false,
            fetchingInProgress: true,
            totalCount: 0,
            isAllExistingUsersSelected: false,
            isDeleteDisabled: false,
            userListKey: new Date().valueOf(),
            initiateGenericProcess: Utils.emptyFn,
            checkProcessProgress: Utils.emptyFn,
            launchedDateFilterOptions: []
        }
    },

    getDefaultProps: function () {
        return {
            isAssignInProgess: false,
            isReadOnly: false,
            onUserCountUpdate: Utils.emptyFn
        }
    },

    componentDidMount: function () {
        this.getJourneyUsers();
        if (this.props.journeyData.isDripJourney()) {
            this.getLaunchedDateFilterOptions();
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.isAssignInProgess && !nextProps.isAssignInProgess) {
            this.reloadData();
        }
    },

    showFetchingMessage: function () {
        return (
            <div className={"master-journeys-list journey-step"}>
                <div className={"journeys-header"}>
                    <div className={"journeys-heading"}>
                        {S.getLocaleText("skillDetailedView.journey.journeyUsers")}
                        {this.getSearchForm()}
                    </div>
                </div>
                <SkilltronUI.util.EmptyDataView ctrCls={"buzz-empty-view empty-buzz-ctr " + this.props.ctrCls}
                                                displayMsg={S.getLocaleText("skillDetailedView.journey.fetchingUsersLabel")}
                                                iconCls="icon-buzz-bubbles"/>
            </div>);
    },

    showEmptyData: function () {
        if (this.state.viewState === 2) {
            return this.renderUserSelection();
        }
        var emptyMessageText = this.state.userSelectedValues.length > 0
            ? S.getLocaleText("skillDetailedView.journey.userSearchResultEmpty")
            : S.getLocaleText("skillDetailedView.journey.noUsersAssignedLabel")
        return (
            <div className={"master-journeys-list journey-step empty-view"}>
                <div className={"journeys-header"}>
                    <div className={"journeys-heading"}>
                        {S.getLocaleText("skillDetailedView.journey.journeyUsers")}
                        {this.getSearchForm()}
                    </div>
                    {this.props.isAssignInProgess ? <div className={"reload-btn"} key={0}
                                                         onClick={this.reloadData}><AppIcon
                        isNewIcon={true}
                        ctrCls={"{0}".format(this.state.isDataLoading ? "disabled" : "")}
                        iconCls="corp-refresh-icon"/></div> : ""}
                </div>
                <div className={"empty-data-view-ctr buzz-empty-view empty-buzz-ctr"}>
                    <AppIcon ctrCls="body-icon not-themed" iconCls={"corp-journey-icon-36"} isNewIcon={true}/>
                    <div className="summary-text text-center">{emptyMessageText}</div>
                    {this.props.isAssignInProgess || this.props.isReadOnly ? "" : <div className={"buttons-ctr"}>
                        <AppButton
                            buttonLabel={S.getLocaleText("skillDetailedView.journey.addUsersLabel")}
                            buttonCls="app-button    secondary-button cancel-btn"
                            clickHandler={this.showUserSelection}/>
                        <SkilltronUI.util.UserImportButton ctrCls={"journey-import"}
                                                           buttonLabel={S.getLocaleText("moduleDetailedView.moduleAnalytics.importLearnersButton")}
                                                           clickHandler={this.promptForUserImportExcelFileSelection}
                                                           toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")}/>
                    </div>}
                </div>
            </div>);
    },

    renderUserSelection: function () {
        return (<div className={"journey-step"}>
            <SkilltronUI.util.UserSelectionWidget ref="userListing"
                                                  user={this.props.user}
                                                  windowHeading={S.getLocaleText("skillDetailedView.journey.assignUsersToJourneyLabel")}
                                                  proceedButtonLabel={this.proceedButtonLabel}
                                                  onProcessSelection={this.assignJourneyToUsers}
                                                  extraQueryParams={{
                                                      restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                      fetchAllLearners: true,
                                                      journeyId: this.props.journeyData.journeyId,
                                                      fetchOnlyActiveUsers: true
                                                  }}
                                                  onCancel={this.backToUserList}
                                                  toIncludeTeamFilter={true}/>
            {this.renderAssignConfirmation()}
        </div>);
    },

    proceedButtonLabel: function (markedUserCount) {
        return S.getLocaleText("admin.userDeviceManagement.proceedButtonLabel").format(markedUserCount, (markedUserCount === 1) ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    renderUserList: function () {
        var userListing = this.state.userList.map(function (item, index) {
            var toggleUserSelection = this.props.isReadOnly ? Utils.emptyFn : this.toggleUserSelection.bind(null, index);
            return <SkilltronUI.util.SkillUserListItem user={item}
                                                       key={"user-{0}".format(item.dbId)}
                                                       showRoleNameForUser={false}
                                                       clickHander={toggleUserSelection}/>
        }, this);

        return <div className={"user-listing-ctr "}>
            <div className={"user-listing"} onScroll={this.onUserScroll}>
                <Scrollbars>
                    <div className={"user-listing-left-pane"}>
                        {userListing}
                        {this.renderScrollLoadingSpinner()}
                    </div>
                </Scrollbars>
            </div>
        </div>
    },

    renderScrollLoadingSpinner: function () {
        var toRender = "";
        if (this.state.userList.length < this.state.totalCount && this.state.fetchingInProgress && this.state.currentPaginationIndex !== 1) {
            toRender = <SkilltronUI.util.LoadingMore/>;
        }

        return toRender;
    },

    onUserScroll: function () {
        if (!this.state.fetchingInProgress && this.state.userList.length < this.state.totalCount) {
            this.getJourneyUsers()
        }
    },

    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        })
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false
        })
    },

    onUserRemove: function () {
        this.setState({
            showDeleteConfirmation: false
        })
        if (this.state.selectedUsersToDelete.length > 0) {
            var me = this;
            var loadingMsg = this.state.selectedUsersToDelete.length === 1 ? S.getLocaleText("skillDetailedView.journey.removingUsersFromJourneyLabel") : S.getLocaleText("skillDetailedView.journey.removingUsersFromJourneyLabel_n");
            Skilltron.app.AppHelper.showLoadingMask({text: loadingMsg});
            var param = {
                journeyId: this.props.journeyData.journeyId,
                userIdsToRemove: this.state.selectedUsersToDelete,
                isTrainer: true
            }
            var deletMemberFromTeamOperationUser = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/unAssignJourneyToUser"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(param),
                callback: function (responseText) {
                    me.reloadData();
                    me.props.refreshJourneyDetails(true);
                }
            });
            deletMemberFromTeamOperationUser.submitRequest();
        }
    },

    toggleUserSelection: function (index) {
        var users = this.state.userList;
        var user = users[index];
        var selectedUsers = this.state.selectedUsersToDelete;

        var curUser = selectedUsers.find(function (item) {
            return user.dbId === item
        });

        if (curUser == null || curUser == undefined) {
            users[index].isSelected = true;
            selectedUsers.push(user.dbId);
        } else {
            users[index].isSelected = false;
            var index = selectedUsers.findIndex(function (item) {
                return item === user.dbId
            })
            selectedUsers.splice(index, 1);
        }

        this.setState({
            selectedUsersToDelete: selectedUsers,
            isAllUsersSelected: selectedUsers.length === this.state.userList.length,
            isAllExistingUsersSelected: selectedUsers.length === this.state.totalCount,
            userList: users
        })
    },

    renderDeleteConfirmation: function () {
        var toDisplay = "";
        if (this.state.showDeleteConfirmation) {
            var journeyMsg = this.state.selectedUsersToDelete.length === 1 ? S.getLocaleText("skillDetailedView.journey.deleteConfirmationMsg_1").format(this.state.selectedUsersToDelete.length) : S.getLocaleText("skillDetailedView.journey.deleteConfirmationMsg_n").format(this.state.selectedUsersToDelete.length);
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                     displayNoButton={true}
                                                                     yesButtonText={S.getLocaleText("common.proceed")}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     onSubmit={this.onUserRemove}
                                                                     onCancel={this.hideDeleteConfirmation}
                                                                     messageText={journeyMsg}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    selectUnselectAllUsers: function () {
        var isAllUsersSelected = !this.state.isAllUsersSelected;
        var users = this.state.userList;
        var selectedUsers = [];
        if (isAllUsersSelected) {
            users.forEach(function (user) {
                user.isSelected = true;
                selectedUsers.push(user.dbId);
            })
        } else {
            users.forEach(function (user) {
                user.isSelected = false;
            })
        }

        this.setState({
            selectedUsersToDelete: selectedUsers,
            userList: users,
            isAllUsersSelected: isAllUsersSelected,
            isAllExistingUsersSelected: false
        });
    },

    getLaunchedDateFilterOptions: function () {
        var me = this;
        var getLaunchedDateFilterOptions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journey/{0}/launchedDate".format(this.props.journeyData.journeyId)),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var filterOption = JSON.parse(responseText);
                me.setState({
                    launchedDateFilterOptions: filterOption
                });
            }
        });
        getLaunchedDateFilterOptions.submitRequest();
    },

    getJourneyUsers: function () {
        this.setState({
            fetchingInProgress: true
        })
        var param = {
            fetchCount: 70,
            offset: ((this.state.currentPaginationIndex || 1) - 1) * 70,
            timezoneOffsetInMins: new Date().getTimezoneOffset(),
            journeyId: this.props.journeyData.journeyId,
            includeInActiveUsers: true
        };
        param = this.getFilters(param);
        var me = this;
        var getJourneyAnalyticsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getJourneyUsers"),
            parameterString: JSON.stringify(param),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (responseText) {
                var userList = JSON.parse(responseText);
                Skilltron.app.AppHelper.hideLoadingMask();
                var totalCount = userList.length > 0 ? userList[0].totalCount : 0;
                userList.forEach(function (user) {
                    user.status = 1;
                    user.roleName = "Assigned";
                    user.userFullName = user.userName ? user.userName : user.userId
                });
                userList = me.state.userList.concat(userList);
                if (me.state.isAllExistingUsersSelected) {
                    userList.forEach(function (user) {
                        user.isSelected = true;
                    })
                }
                me.setState({
                    loadingState: (userList.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    userList: userList,
                    userListKey: new Date().valueOf(),
                    fetchingInProgress: false,
                    isAllUsersSelected: me.state.isAllExistingUsersSelected,
                    currentPaginationIndex: me.state.currentPaginationIndex + 1,
                    totalCount: me.state.currentPaginationIndex === 1 ? totalCount : me.state.totalCount
                }, me.props.onUserCountUpdate.bind(null, userList.length));
            }
        });
        getJourneyAnalyticsOperation.submitRequest();
    },

    getFilters: function (queryParam) {
        var fieldIds = [];
        var fieldValues = [];
        this.state.userSelectedValues.forEach(function (item) {
            queryParam["userName"] = item["userId"] ? item["userId"] : item["userName"];
            var keys = Object.keys(item);
            if (keys.length > 1) {
                fieldIds.push(item["fieldId"]);
                if (Array.isArray(item["fieldValue"])){
                    fieldValues.push(item["fieldValue"].join(","))
                }
                else{
                    fieldValues.push(item["fieldValue"])
                }
            } else {
                var key = Object.keys(item)[0];
                queryParam[key] = item[key];
            }
        });
        queryParam.fieldId = fieldIds;
        queryParam.fieldValue = fieldValues;
        return queryParam;
    },

    showData: function () {
        var toRender = "";
        var headingText = S.getLocaleText("skillDetailedView.journey.showingUsersMsg").format(this.state.userList.length, this.state.totalCount);
        switch (this.state.viewState) {
            case 1:
                toRender = (<div className={"master-journeys-list journey-step journey-audience-step"}>
                    <div className={"journeys-header"}>
                        <div className={"journeys-heading"}>
                            {headingText}
                            {this.getSearchForm()}
                            {this.checkAndRenderSelectedUserController()}
                        </div>
                        {this.checkAndRenderAddRefreshUserController()}
                    </div>
                    {this.renderSelectAllMessageCtr()}
                    {this.renderUserList()}
                    {this.renderDeleteConfirmation()}
                </div>);
                break;
            case 2:
                toRender = this.renderUserSelection();
                break;
            case 3:
                toRender = this.renderUsersImport();
                break;
        }
        return toRender;
    },

    checkAndRenderSelectedUserController: function () {
        var toRender = "";
        if (!this.props.isReadOnly) {
            toRender = (<div className={"controller-container"}>
                <SkilltronUI.util.Checkbox checked={this.state.isAllUsersSelected}
                                           disabled={this.state.fetchingInProgress || this.props.isReadOnly}
                                           onCheckboxChange={this.selectUnselectAllUsers}/>
                <div className={"Select-msg"}>{S.getLocaleText("skillDetailedView.journey.selectAll")}</div>
                <AppButton buttonCls={"delete-user-btn deletion-icon"}
                           buttonIconCls="corp-trash-icon"
                           disabled={this.state.selectedUsersToDelete.length === 0 || this.state.fetchingInProgress || this.state.isDeleteDisabled || this.props.isReadOnly}
                           clickHandler={this.showDeleteConfirmation}
                />
            </div>);
        }
        return toRender;
    },

    checkAndRenderAddRefreshUserController: function () {
        var toRender = "";
        if (!this.props.isReadOnly) {
            toRender = (<div className={"controller-container"}>
                {this.props.isAssignInProgess ? "" : <AppButton
                    buttonLabel={S.getLocaleText("skillDetailedView.journey.addUsersLabel")}
                    buttonCls="app-button    secondary-button cancel-btn"
                    disabled={this.props.isReadOnly}
                    clickHandler={this.showUserSelection}/>}
                {this.props.isAssignInProgess ? "" : <SkilltronUI.util.UserImportButton ctrCls={"journey-import"}
                                                                                        buttonLabel={S.getLocaleText("moduleDetailedView.moduleAnalytics.importLearnersButton")}
                                                                                        clickHandler={this.promptForUserImportExcelFileSelection}
                                                                                        disabled={this.props.isReadOnly}
                                                                                        toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")}/>}
                {this.props.isAssignInProgess ? <div className={"reload-btn"} key={0}
                                                     onClick={this.reloadData}><AppIcon
                    isNewIcon={true}
                    ctrCls={"{0}".format(this.state.isDataLoading ? "disabled" : "")}
                    iconCls="corp-refresh-icon"/></div> : ""}
            </div>);
        }
        return toRender;
    },

    renderSelectAllMessageCtr: function () {
        if (this.state.selectedUsersToDelete.length >= this.state.userList.length && this.state.isAllUsersSelected) {
            var allUsersSelected = (this.state.userList.length === this.state.totalCount || this.state.isAllExistingUsersSelected);
            var msg = "";
            if (allUsersSelected) {
                msg = S.getLocaleText("widgets.userSelectionWidget.allUsersSelected", true, this.state.selectedUsersToDelete.length).format(this.state.totalCount);
            } else {
                msg = S.getLocaleText("widgets.userSelectionWidget.currentPageSelectedUser", true, this.state.selectedUsersToDelete.length).format(this.state.selectedUsersToDelete.length);
            }

            return <div className="all-selected-users-ctr">
                <span className="message-text">{msg}</span>
                <span className="clickable"
                      onClick={!allUsersSelected ? this.selectAllExistingUsers : this.selectUnselectAllUsers}>{allUsersSelected ? S.getLocaleText("widgets.userSelectionWidget.clearSelection") : S.getLocaleText("widgets.userSelectionWidget.selectAllUsers").format(this.state.totalCount)}</span>
            </div>
        }
        return "";
    },

    isAssignmentNeeded: function () {
        var unassignedUsers = this.state.userList.filter(function (user) {
            return user.status === 0;
        });
        return unassignedUsers.length > 0;
    },

    selectAllExistingUsers: function () {
        if (this.state.totalCount > this.state.userList.length) {
            this.setState({
                isAllExistingUsersSelected: true,
                isDeleteDisabled: true,
            })
            var me = this;
            var getUsersIdsUnderJourney = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getJourneyUserIds?journeyId={0}".format(this.props.journeyData.journeyId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var response = JSON.parse(data);
                    var selectedUserIds = response;
                    me.setState({
                        isDeleteDisabled: false,
                        selectedUsersToDelete: selectedUserIds
                    })
                }
            });
            getUsersIdsUnderJourney.submitRequest();
        } else {
            this.setState({
                isAllExistingUsersSelected: true
            })
        }
    },


    showUserSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    backToUserList: function () {
        this.setState({
            viewState: 1
        });
    },

    reloadData: function (toResetOnlyData = false) {
        this.setState({
            viewState: 1,
            usersForImport: [],
            userList: [],
            selectedUsers: [],
            selectedUsersToDelete: [],
            showAssignConfirmation: false,
            currentPaginationIndex: 1,
            isAllUsersSelected: false,
            isAllExistingUsersSelected: false,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            if (!toResetOnlyData) {
                if (this.props.isAssignInProgess) {
                    var processResponse = {
                        errorMessage: "",
                        processStatus: Skilltron.model.ProgressProcessResponse.processStatus.INPROGRESS,
                        processToken: "JourneyAssign-{0}-{1}".format(this.props.journeyData.journeyId, this.props.user.dbPointer)
                    }
                    var progressProcessResponse = new Skilltron.model.ProgressProcessResponse(processResponse);
                    this.props.checkProcessProgress(progressProcessResponse);
                }
                if (this.props.journeyData.isDripJourney()) {
                    this.getLaunchedDateFilterOptions();
                }
                this.getJourneyUsers();
            }
        });
    },

    assignJourneyToUsers: function (selectedUsers) {
        this.setState({
            selectedUsers: selectedUsers,
            showAssignConfirmation: true
        })
    },

    hideAssignConfirmation: function () {
        this.setState({
            showAssignConfirmation: false
        })
    },

    renderAssignConfirmation: function () {
        var toDisplay = "";
        if (this.state.showAssignConfirmation) {
            var journeyMsg = this.state.selectedUsers.length === 1 ? S.getLocaleText("skillDetailedView.journey.journeyAssignConfirmation_1") : S.getLocaleText("skillDetailedView.journey.journeyAssignConfirmation_n");
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box delete-confirm-box"}
                                                                     displayNoButton={true}
                                                                     yesButtonText={S.getLocaleText("common.proceed")}
                                                                     noButtonText={S.getLocaleText("common.cancelButton")}
                                                                     onSubmit={this.assignJourneyToUsersInBg}
                                                                     onCancel={this.hideAssignConfirmation}
                                                                     messageText={journeyMsg.format(this.state.selectedUsers.length)}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    assignJourneyToUsersInBg: function () {

        // Removing unused fields form selectusers because there is conflit between status(udf and Class model )
        var parameterObject = {
            // userIds: userIds,
            selectedUsers: this.state.selectedUsers.map(value=>{
                return {userId:value.userId, userName:value.userName,email:value.email
                 }}),
            journeyId: this.props.journeyData.journeyId,
            isUserTobeNotified: true,
            logoIdentifier: LogoLoader.getLogoIdentifier(),
            enrollmentType: Skilltron.model.Journey.EnrollmentType.PUSH
        };
        this.reloadData(true);
        this.props.initiateGenericProcess(parameterObject, "JourneyAssign-{0}".format(parameterObject.journeyId), "assignJourneyToUsers", this.reloadData);
    },

    onLearnerAddition: function () {
        var allUsers = this.state.userList;
        allUsers.forEach(function (user) {
            user.status = 1;
            user.roleName = "Assigned";
        });
        this.setState({
            userList: allUsers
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
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.processingExcel")
        });
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/parseUsersExcelForImportIntoJourney?journeyId={0}".format(this.props.journeyData.journeyId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult !== "[]" && parsedResult.message!=="[]") {
                    var resultUsers = JSON.parse(parsedResult), usersForImport = [], UsersToDisplay = [];
                    resultUsers.totalUserRecord.forEach(function (userData) {
                        //var userObject = new Skilltron.model.User(userData);
                        usersForImport.push(userData);
                    });
                    resultUsers.frontendResponse.forEach(function (userData) {
                        UsersToDisplay.push(userData)
                    });
                    me.setState({
                        usersForImport: usersForImport,
                        UsersToDisplay: UsersToDisplay,
                        viewState: 3,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE, //renderUserImport is part of the show data method so making it available here and resetting on cancel
                        inviteesListParsingInProgress: false
                    });
                    }
                else {
                    me.setState({
                        inviteesListParsingInProgress: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.journey.journeyUserImportError")});
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                const message = JSON.parse(response?.message)
                const errorMessageForbidden = getErrorMessage(message?.errorCode)
                if (!!errorMessageForbidden){
                     Skilltron.app.AppHelper.showUserAlert({messageText: errorMessageForbidden});
                }
                else {
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        inviteesListParsingInProgress: false,
                        viewState: 1
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
        }
        });
    },

    renderUsersImport: function () {
        var usersForImport = this.state.usersForImport;
        const userForDisplayExists= this.state.UsersToDisplay?.length > 0 ;
        if (usersForImport.length > 0) {
            var children = [<AppButton disabled= {!userForDisplayExists} buttonLabel={"common.proceed"} buttonCls="action use-btn"
                                       key={2}
                                       clickHandler={this.assignJourneyToUsers.bind(null, this.state.UsersToDisplay)}
            />]
            return (<div
                className={"col-xs-12  col-sm-offset-1 col-lg-10 module-analytics  user-import"}>
                <SkilltronUI.util.SearchWidget ctrCls={"user-import-listing static-widget"}
                                               rowsData={this.state.UsersToDisplay.slice(0, 25)}
                                               identifierColumn="userId"
                                               needHorizontalScroll={true}
                                               onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                                               isPagingNeeded={false}
                                               allowMultiSelect={false}
                                               nonSelectable={true}
                                               searchable={false}
                                               serverSidePaging={false}
                                               totalCount={this.state.usersForImport.length}
                                               pageSize={25}
                                               children={children}
                                               includeUseButttonInMyChildren={false}
                                               title={this.getSearchWIdgetTitle}
                                               onCancel={this.backToAudienceView}
                                               columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>
                {this.renderAssignConfirmation()}
            </div>);
        }
    },

    getusersForImportCount: function () {
        return this.state.usersForImport.length || this.state.selectedUsers.length;
    },

    getSearchWIdgetTitle: function (count) {
        if (this.state.usersForImport.length === count) {
            var msg = this.state.usersForImport.length === 1 ? S.getLocaleText("skillDetailedView.journey.showingAllUsersForImport_1") : S.getLocaleText("skillDetailedView.journey.showingAllUsersForImport_n");
            return msg.format(this.state.usersForImport.length)
        } else {
            var msg = count === 1 ? S.getLocaleText("skillDetailedView.journey.showingLimitedUsersForImport_1") : S.getLocaleText("skillDetailedView.journey.showingLimitedUsersForImport_n");
            return msg.format(count, this.state.usersForImport.length)
        }
    },

    backToAudienceView: function () {
        this.setState({
            viewState: 1,
            usersForImport: []
        });
    },

    getSearchForm: function () {
        return <div className={"journey-analytics-filter-container audience-filter"}>
            <SkilltronUI.util.UserSearchFilter key="journey-user-search-filter"
                                               isSearchInProgress={this.state.isDataLoading}
                                               onSearch={this.triggerFilter}
                                               additionalUserFilters={this.getAdditionalFilterParams()}
                                               isFilterChanged={this.state.isFilterChanged}
                                               userFilteredValues={this.state.userFilteredValues}
                                               user={this.props.user}/>
        </div>
    },

    getAdditionalFilterParams: function () {

        var additionalUserFilters = [];
        if (this.state.launchedDateFilterOptions.length > 0) {
            var launchedDateFilterOptions = this.state.launchedDateFilterOptions.map(function (date) {
                return {
                    label: moment(date).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime()),
                    value: moment(date).format("YYYY-MM-DD")
                }
            })
            additionalUserFilters.push({
                type: "list",
                multiSelect: true,
                key: "launchDateFilter",
                label: S.getLocaleText("analyticsView.completionRatioAnalytics.launchedDateLabel"),
                options: launchedDateFilterOptions
            })
        }

        return additionalUserFilters;

    },

    triggerFilter: function (selections, udfSelectedValues) {
        var me = this;
        var userFilteredValues = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getUserFilteredValues(selections, udfSelectedValues);
        var userSelectedValues = this.getFilterValues(selections);
        this.setState({
            isDataLoading: true,
            userSelectedValues: userSelectedValues,
            userFilteredValues: userFilteredValues,
            currentPaginationIndex: 1,
            userList: [],
            selectedUsersToDelete: [],
            isAllUsersSelected: false,
            isAllExistingUsersSelected: false,
            isFilterChanged: true,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            isLoading: true
        }, function () {
            me.getJourneyUsers();
        })
    },

    getFilterValues: function (selections) {
        var userSelectedValues = Skilltron.app.AppHelper.getFilterValues(selections);
        if (selections.searchString) {
            userSelectedValues.push({searchText: selections.searchString.trim()});
        }
        return userSelectedValues;
    }
});
