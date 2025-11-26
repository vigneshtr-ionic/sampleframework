Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.BatchDetailsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.EditableItemPatternMixin],

    propTypes: {
        batchId: React.PropTypes.number.isRequired,
        batchName: React.PropTypes.string,
        closeHandler: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        courseId: React.PropTypes.number,
        allBatchRoles: React.PropTypes.array,
        user: React.PropTypes.object,
        onBatchUpdate: React.PropTypes.func,
        batchEndDate: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onBatchUpdate: Utils.emptyFn,
            closeHandler: Utils.emptyFn,
            batchEndDate: ""
        };
    },


    getInitialState: function () {
        return {
            profileDocumentLink: "",
            userListing: null,
            batchName: this.props.batchName,
            viewState: 1, //1. batch details 2. adding user to role. 3. adding import user 4. import parsing
            showClearConfirmation: false,
            copyBatchSelectedItem: {},
            showMappingConflict: false,
            conflictUserNames: [],
            localFileSelector: null,
            isOverride: false,
            userMapDetails: null,
            batchEndDate: this.props.batchEndDate,
            isDatePickerShown: false,
            toUpdateStudent: null,
            batchEndDateForStudent: null,
            isBatchEndDateForStudentEmptyInitially: false,
            isDownloading: false
        };
    },

    componentDidMount: function () {
        var me = this;
        var getBatchesUserListing = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getAllUsersUnderBatch/{0}"
                .format(this.props.batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var userDetails = JSON.parse(responseText);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    userListing: userDetails.usersList,
                    allOtherCouseBatches: userDetails.allOtherCouseBatches
                });
            }
        });
        getBatchesUserListing.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("courseManagementView.batchDetails.fetchInProgress");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (
            <div className={this.props.ctrCls}>
                <div className="user-group-listing">
                    <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                               buttonCls="overlay-close"/>
                    <div className="center-message text-center">
                        No user details found.
                    </div>
                </div>
            </div>);
    },

    showData: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                toRender = this.renderBatchDetails();
                break;
            case 2:
                toRender = this.getUserListWidget();
                break;
            case 3:
                toRender = this.showImportUser();
                break;
            case 4:
                toRender = this.getParsingMessage();
        }
        return toRender;
    },

    renderBatchDetails: function () {
        var endDate = "";
        var me = this;
        if (this.state.isDatePickerShown) {
            endDate = (
                <div className="lesson-planning">
                    <div className="topic-listing">
                        <div className="datepicker-view">
                            <div className="datepicker-wrapper student-end-date-picker">
                                <div className="datepicker-header-container">
                                    <AppIcon iconCls="icon-activities"/>
                                    <div className="summary-text text-uppercase">
                                        {S.getLocaleText("courseManagementView.batchDetails.studentBatchEndDatePopupHeading")}
                                    </div>
                                </div>
                                <div className="container input-item">
                                    <SkilltronUI.util.DateTimePicker
                                        isRequired={false}
                                        disallowPastDateSelection={true}
                                        placeholder={"Section End Date"}
                                        initialValue={this.state.batchEndDateForStudent}
                                        includeTimeSelection={false}
                                        autoClose={false}
                                        ctrCls="due-date-picker"
                                        onDateChange={this.setEndDateForStudent}
                                        isClearable={true}
                                        onClear={function () {
                                            me.setState({batchEndDateForStudent: null})
                                        }}
                                        ref="datepicker"/>
                                </div>
                                <div>
                                    <AppButton buttonIconCls="icon-wrong" buttonLabel="common.cancelButton"
                                               buttonCls="secondary-button text-uppercase"
                                               clickHandler={this.hideDatePicker}/>
                                    <AppButton buttonIconCls="icon-correct" buttonLabel="common.okayButton"
                                               buttonCls="action text-uppercase"
                                               disabled={!this.isStudentEndDateSaveAllowed()}
                                               clickHandler={this.saveEndDateForStudent}/>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            );
        }


        var userListingItems = [], canManageUsers = this.props.user.canEnrolUsersToCourse();
        var userListingGroup = this.state.userListing.groupBy(function (item) {
            return item.roleName;
        });

        this.props.allBatchRoles.forEach(function (roleItem, index) {
            var itemGroup = userListingGroup.find(function (userListing) {
                return userListing.values[0].roleName === roleItem.roleName;
            });

            var usersUnderBatchRole = "", roleNameHeading = roleItem.roleName;
            if (itemGroup != undefined && itemGroup.values.length > 0) {
                var isStudentUserGroup = Skilltron.model.User.isLearner(roleItem.contextId);
                if (isStudentUserGroup) {
                    itemGroup.values.forEach(function (user) {
                        user.profileDocumentLink = "dummy ";
                    });
                }
                usersUnderBatchRole = (
                    <SkilltronUI.util.UserListingWidget userList={itemGroup.values}
                                                        key={this.state.userListing.length}
                                                        userSelectHandler={this.showEndDatePicker}
                                                        user={this.props.user}
                                                        currentDeletingItem={this.state.currentDeletingItem}
                                                        canDeleteUser={canManageUsers}
                                                        userDeleteHandler={this.unmapUserFromBatch}
                                                        canSelectUser={isStudentUserGroup}/>);
            } else {
                roleNameHeading = S.getLocaleText("courseManagementView.batchDetails.noRoleName").format(roleItem.roleName);
            }

            var addGroupUsersButton = "";
            if (canManageUsers) {
                addGroupUsersButton = <AppButton buttonIconCls="icon-add" buttonData={roleItem}
                                                 buttonCls="category-add-user hidden-xs hidden-sm"
                                                 clickHandler={this.triggerAddHandler}/>;
            }

            userListingItems.push(
                <div key={index} className="user-role-group">
                    <div className="role-name-display">
                        <div className="role-name">{roleNameHeading}</div>
                        {addGroupUsersButton}
                    </div>
                    {usersUnderBatchRole}
                </div>);
        }, this);

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <div className="item-text text-uppercase">
                        {"{0} ({1})".format(dropdownItem.courseName, dropdownItem.batchName)}
                    </div>
                </div>);
        };

        var userMappingAssistanceDropdown = "";
        if (canManageUsers) {
            userMappingAssistanceDropdown = (
                <div className="input-item">
                    <div className="label-text copy-label">
                        <div className="input-label-item">
                            {S.getLocaleText("courseManagementView.batchDetails.copyMappingDropdown")}
                        </div>
                    </div>
                    <div className="half-width">
                        <SkilltronUI.util.Dropdown items={this.state.allOtherCouseBatches}
                                                   onSelect={this.selectCopyOption}
                                                   data="batchId"
                                                   valueRenderFunction={optionRenderer}/>
                    </div>
                </div>);
        }

        var editOptions = this.renderEditablePattern({
            ctrCls: "edit-icon-wrapper",
            onEdit: this.displayDatePickerForBatch,
            onAcceptEdit: this.updateBatchEndDate,
            onCancelEdit: this.exitEditMode,
            onDeleteEdit: this.removeBatchEndDate
        });

        if (canManageUsers) {
            // displayMode state variable present in EditableItemPatternMixin
            var isBatchEndDateEditModeEnabled = !(this.state.displayMode === 1), batchEndDataInput = "";
            batchEndDataInput = (

                <div className="batch-end-date-field">
                    <div className="input-label-item">
                        {S.getLocaleText("courseManagementView.batchCreation.batchEndDateField")}
                    </div>
                    <div>
                        <SkilltronUI.util.DateTimePicker ctrCls="input-item" isRequired={false}
                                                         disallowPastDateSelection={true}
                                                         placeholder={S.getLocaleText("courseManagementView.batchCreation.batchEndDatePlaceHolder")}
                                                         initialValue={this.state.batchEndDate}
                                                         includeTimeSelection={false}
                                                         disabled={!isBatchEndDateEditModeEnabled}
                                                         onDateChange={this.setEndDateForBatch}/>
                        {editOptions}
                    </div>
                </div>


            );
        } else {
            if (this.state.batchEndDate) {
                batchEndDataInput = (
                    <div className="batch-end-date-field">
                        <div className="input-label-item">
                            {S.getLocaleText("courseManagementView.batchCreation.batchEndDateField")}
                        </div>
                        <div>{moment(this.state.batchEndDate).format("MMM Do, YYYY")}</div>
                    </div>
                );
            }
        }
        return (
            <div className={this.props.ctrCls + " data-input-form"}>
                <div className="user-group-listing">
                    <div className="text-center form-heading">
                        {S.getLocaleText("courseManagementView.batchDetails.heading").format(this.state.batchName)}
                    </div>
                    <div className="form-heading small-heading">
                        {S.getLocaleText("courseManagementView.batchDetails.batchInfoSectionHeading")}
                    </div>
                    <div className="input-item batch-basic-details">
                        <div className="batch-name-field">
                            <div className="input-label-item">
                                {S.getLocaleText("courseManagementView.batchCreation.batchNameField")}
                            </div>
                            {canManageUsers ?
                                <SkilltronUI.util.EditableExpandingTextAreaControl rows="1" value={this.state.batchName}
                                                                                   showSpinnerPostEdit={true}
                                                                                   placeholder={"Batch End Date"}
                                                                                   onEditComplete={this.onNameUpdate}/> :
                                <div>{this.state.batchName}</div>
                            }
                        </div>
                        {batchEndDataInput}
                    </div>
                    {userMappingAssistanceDropdown}
                    <div className="form-heading small-heading user-listing-header">
                        <div className="header-text">
                            {S.getLocaleText("courseManagementView.batchDetails.batchUsersSectionHeading")}
                        </div>
                        <div className="export-button">
                            <AppButton buttonIconCls="icon-download"
                                       buttonCls="hidden-xs"
                                       buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                       disabled={this.state.isDownloading}
                                       clickHandler={this.exportToExcel}/>
                        </div>
                    </div>
                    {userListingItems}
                    <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                               buttonCls="overlay-close"/>
                    {this.showMappingClearConfirmation()}
                    {this.showConflictConfirmation()}
                </div>
                {endDate}
            </div>);
    },

    showConflictConfirmation: function () {
        var toDisplay = "";
        var userItems = this.state.conflictUserNames.map(function (user) {
            return user.userFullName;
        }).join(", ");

        if (this.state.showMappingConflict) {
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="fixed-loading">
                    <div className="module-buttons-container user-conflict-container">
                        <div className="col-xs-12 col-md-6 col-md-offset-3">
                            <div className="heading-text">
                                {S.getLocaleText("courseManagementView.batchDetails.existingMappingConflictConfirmation")}
                            </div>
                            <div className="conflict-user-list">
                                {userItems}
                            </div>
                            <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.startCopyWithReplaceOption}/>
                            <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.cancelCopyOption}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    showMappingClearConfirmation: function () {
        var toDisplay = "";
        if (this.state.showClearConfirmation) {
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="fixed-loading">
                    <div className="module-buttons-container">
                        <div className="heading-text">
                            {S.getLocaleText("courseManagementView.batchDetails.existingMappingClearConfirmation")}
                        </div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedCopyOption}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelCopyOption}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    selectCopyOption: function (selectedItem) {
        var me = this;
        if (this.state.userListing.length > 0) {
            this.setState({
                copyBatchSelectedItem: selectedItem,
                showClearConfirmation: true
            });
        } else {
            this.setState({
                copyBatchSelectedItem: selectedItem,
                showClearConfirmation: false
            }, function () {
                me.startCopyOption();
            });
        }
    },

    proceedCopyOption: function () {
        this.startCopyOption();
    },

    cancelCopyOption: function () {
        this.setState({
            copyBatchSelectedItem: {},
            showClearConfirmation: false,
            showMappingConflict: false,
            conflictUserNames: []
        });
    },

    startCopyWithReplaceOption: function () {
        this.startCopyOption(true);
    },

    startCopyOption: function (isOverride) {
        var selectedItem = this.state.copyBatchSelectedItem;
        this.setState({
            showClearConfirmation: false
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("courseManagementView.batchDetails.replicateUserMapInProgress")});
        var me = this;
        var copyBatchMapping = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/copyMappingFromBath/{0}/{1}/{2}/{3}/{4}"
                .format(this.props.batchId, this.props.courseId, selectedItem.batchId,
                    selectedItem.courseId, isOverride === undefined ? false : isOverride)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(responseText);
                if (response.isSuccess) {
                    me.setState({
                        copyBatchSelectedItem: {},
                        showClearConfirmation: false,
                        showMappingConflict: false,
                        conflictUserNames: [],
                        userListing: response.usersList
                    });
                } else {
                    if (response.isConflict) {
                        me.setState({
                            showMappingConflict: true,
                            conflictUserNames: response.conflictUsers
                        })
                    }
                }
            }
        });
        copyBatchMapping.submitRequest();
    },

    onNameUpdate: function (newText, onUpdateComplete) {
        this.setState({
            batchName: newText
        }, function () {
            this.saveRemotely(onUpdateComplete)
        });
    },

    saveRemotely: function (onUpdateComplete) {
        var batchData = {
            batchId: this.props.batchId,
            courseId: this.props.courseId,
            batchName: this.state.batchName,
            batchEndDate: (this.state.batchEndDate == null) ? null : moment(this.state.batchEndDate)
        };
        var me = this;
        var updateBatchOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/saveBatch"),
            parameterString: JSON.stringify(batchData),
            callback: function (data) {
                var batches = JSON.parse(data);
                onUpdateComplete && onUpdateComplete();
                batchData.batchEndDate = me.state.batchEndDate;
                me.props.onBatchUpdate(batchData);
            }
        });
        updateBatchOperation.submitRequest();
    },

    unmapUserFromBatch: function (user) {
        this.setState({
            currentDeletingItem: user
        });
        var me = this;
        var removeUserOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/unmapParticipantFromBatch/{0}/{1}"
                .format(this.props.batchId, user.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data), users = me.state.userListing;
                var unmappedUser = users.findAndRemove(function (cUser) {
                    return cUser.userId == user.userId;
                });
                if (unmappedUser) {
                    me.setState({
                        userListing: users,
                        currentDeletingItem: null
                    });
                }
            }
        });
        removeUserOperation.submitRequest();
    },

    getParsingMessage: function () {
        var message = "Reading user information from Excel...";
        return this.getCenteredMessageDisplay("col-xs-12 col-lg-10 col-lg-offset-1 full-height", message, true);
    },

    getUserListWidget: function () {
        var getCourseParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getParticipantsByBatchRole/{0}/{1}/{2}"
                .format(this.props.courseId, this.props.batchId, this.state.selectedBatchRoleForUserAddition.roleName)),
            parameterString: JSON.stringify([])
        });

        /*var existingUsers = this.state.userListing.filter(function (user) {
         return user.roleName == this.state.selectedBatchRoleForUserAddition.roleName;
         }, this);*/

        var key = "search-widget-{0}-{1}-{2}".format(this.props.batchId, this.props.courseId,
            this.state.selectedBatchRoleForUserAddition.roleName);
        return (
            <SkilltronUI.util.SearchWidget key={key}
                                           ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 full-height"
                                           ajaxOperation={getCourseParticipantsOperation}
                                           identifierColumn="userId"
                                           markDefaultSelectionAsReadonly={true}
                                           needHorizontalScroll={true}
                                           title={this.getSearchWidgetTitle}
                                           onProcessSelection={this.saveUsersToBatch}
                                           includeUseButttonInMyChildren={true}
                                           onCancel={this.backToListing}
                                           columns={Skilltron.model.User.getUserSearchWidgetConfig()}>
                {this.state.selectedBatchRoleForUserAddition.contextId === Skilltron.app.AppHelper.UserContexts.STUDENT ?
                    <AppButton buttonLabel="Import" buttonIconCls="icon-import"
                               key={3} clickHandler={this.promptForUserImportExcelFileSelection}/> : ""}
            </SkilltronUI.util.SearchWidget>);
    },

    showImportUser: function () {
        var columns = [
            {
                key: "userName",
                name: "UserName",
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            },
            {
                key: "password",
                name: "Password",
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            },
            {
                key: "userFullName",
                renderer: function (data) {
                    return data.getFullName();
                },
                name: "User Full Name",
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            },
            {
                key: "email",
                name: "Email",
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            }
        ];

        // Add to columns pertaining to the usersForImport's organizationalMetaDataFields, to the columns config
        var usersForImport = this.state.usersForImport;
        if (usersForImport.length > 0) {
            usersForImport[0].organizationalMetaDataFields.forEach(function (metaDataField) {
                columns.push({
                    key: "metaField_{0}".format(metaDataField.fieldId),
                    renderer: function (data) {
                        var thisField = data.organizationalMetaDataFields.find(function (field) {
                            return this.key == "metaField_{0}".format(field.fieldId);
                        }, this);

                        return thisField.fieldValue;
                    },
                    name: metaDataField.fieldName,
                    cls: "raw-column-data break-long-text",
                    sortable: true,
                    searchable: true,
                    filterable: false
                });
            });
        }
        var me = this;
        // Set the criteria for invalid rows that should not be selectable
        usersForImport.forEach(function (user) {
            user.setUserImage(""); // Ignore default user image getting saved to DB for users when imported
            user.isSelectable = function (data) {
                return data.userStatus === 1;
            };
            user.notSelectableReason = function (data) {
                if (data.userStatus === 2) {
                    return "The UserName value for this user, already exists.";
                } else if (data.userStatus === 3) {
                    if (me.state.userMapDetails !== null) {
                        if (me.props.batchName === me.state.userMapDetails[data.userId]) {
                            return "This user is already mapped to this batch";
                        } else {
                            return "This user is already mapped to {0}".format(me.state.userMapDetails[data.userId]);
                        }

                    }
                    return "This user is already mapped to batch/course"; // userDetails wont be empty if the validation status is 3.
                } else if (data.userStatus === 4) {
                    return "This user does not have {0} view.".format(me.state.selectedBatchRoleForUserAddition.roleName);
                }
                if (data.userName.length === 0 || data.password.length === 0 || data.firstName.length === 0) {
                    return "One or more mandatory user columns are empty.";
                }
                return "";
            };
        }, this);

        return (
            <SkilltronUI.util.SearchWidget title={this.getWidgetTitleForImportUsers}
                                           rowsData={this.state.usersForImport}
                                           columns={columns}
                                           identifierColumn="uniqueId"
                                           ctrCls="col-xs-12 col-lg-offset-1 col-lg-10 parsed-users-list"
                                           onCancel={this.backToAddHandler}
                                           includeUseButttonInMyChildren={true}
                                           proceedButtonLabel="Proceed"
                                           needHorizontalScroll={true}
                                           onProcessSelection={this.importSelectedUsers}>
                <div className={"settings-container "}>
                    <SkilltronUI.util.Checkbox cls="download-setting-checkbox" checked={this.state.isOverride}
                                               onCheckboxChange={this.changeOverrideOption}/>
                    <div className="settings-text">Update data on existing users</div>
                </div>
                <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button" buttonIconCls="icon-close-delete"
                           key="import-2" clickHandler={this.backToAddHandler}/>
            </SkilltronUI.util.SearchWidget>);
    },

    changeOverrideOption: function () {
        this.setState({
            isOverride: !this.state.isOverride
        })
    },

    getWidgetTitleForImportUsers: function (totalUserCount) {
        return "{0} {1} read from file".format(totalUserCount, totalUserCount === 1 ? "User" : "Users");
    },


    importSelectedUsers: function (selectedUsers) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: "Adding selected users to {0}".format(this.props.batchName)
        });
        var usersToSave = selectedUsers.map(function (selectedUser) {
            if (selectedUser.data.userId === 0) {
                selectedUser.data.contexts = JSON.stringify([this.state.selectedBatchRoleForUserAddition.contextId]);
                selectedUser.data.productPermissions = [];
            }
            else {
                selectedUser.data.contexts = JSON.stringify(selectedUser.data.allowedContexts);
                selectedUser.data.productPermissions = selectedUser.data.productPermissions;
            }
            return selectedUser.data;
        }, this);

        var importData = {
            batchId: this.props.batchId,
            courseId: this.props.courseId,
            users: usersToSave,
            userContext: this.state.selectedBatchRoleForUserAddition.contextId,
            userRoleName: this.state.selectedBatchRoleForUserAddition.roleName,
            isOverride: this.state.isOverride
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/importNewUsersIntoBatch"),
            parameterString: JSON.stringify(importData),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result.usersList) {
                    me.setState({
                        viewState: 1,
                        userListing: result.usersList,
                        selectedBatchRoleForUserAddition: "",
                        usersForImport: null
                    });
                }
            }
        });
        saveNewLearnersOperation.submitRequest();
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
        this.setState({
            viewState: 4
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/parseUserImportForBatch/{0}/{1}".format(this.props.batchId, this.state.selectedBatchRoleForUserAddition.roleName)),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                    resultUsers.users.forEach(function (userData) {
                        var userObject = new Skilltron.model.User(userData);
                        userObject.uniqueId = parseInt(Math.random() * 100000);

                        // Allowing only learner context in a Hard-coded way
                        if (me.props.user.isK12Segment()) {
                            userObject.setAllowedContexts([Skilltron.app.AppHelper.UserContexts.STUDENT]);
                        } else {
                            userObject.setAllowedContexts([Skilltron.app.AppHelper.UserContexts.LEARNER]);
                        }
                        usersForImport.push(userObject);
                    });

                    me.setState({
                        usersForImport: usersForImport,
                        userMapDetails: resultUsers.userMappingDetails,
                        viewState: 3
                    });
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                    me.setState({
                        viewState: 2
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });

    },

    triggerAddHandler: function (e, selectedBatchRoleName) {
        this.setState({
            viewState: 2,
            selectedBatchRoleForUserAddition: selectedBatchRoleName
        });
    },

    backToAddHandler: function () {

        this.setState({
            viewState: 2
        });
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            selectedBatchRoleForUserAddition: ""
        });
    },

    saveUsersToBatch: function (selectedUsers) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.usersSaveInProgress")
                .format(selectedUsers.length, this.state.batchName)
        });
        var me = this,
            newLearnerIds = selectedUsers.map(function (learner) {
                return parseInt(learner.data.userId);
            });
        var learnersToAdd = {
            batchId: this.props.batchId,
            courseId: this.props.courseId,
            userIds: newLearnerIds,
            userContext: this.state.selectedBatchRoleForUserAddition.contextId,
            userRoleName: this.state.selectedBatchRoleForUserAddition.roleName
        };

        var saveBatchUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/mapUserstoBatch"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (result.usersList) {
                    me.setState({
                        viewState: 1,
                        userListing: result.usersList
                    });
                }
            }
        });
        saveBatchUsersOperation.submitRequest();
    },

    setEndDateForBatch: function (value) {
        if (!moment(this.state.batchEndDate).isSame(moment(value), 'day')) {
            this.setState({
                batchEndDate: value
            });
        }
    },
    showEndDatePicker: function (student) {
        this.setState({
            isDatePickerShown: true,
            toUpdateStudent: student,
            batchEndDateForStudent: (student.userCourseEndDate === "") ? null : student.userCourseEndDate,
            isBatchEndDateForStudentEmptyInitially: (student.userCourseEndDate === "")
        }, function () {
            var pickerInstance = this.refs.datepicker.getPickerInstance();
            pickerInstance.show();
        });
    },
    hideDatePicker: function () {
        this.setState({
            isDatePickerShown: false,
            toUpdateStudent: null,
            batchEndDateForStudent: null,
            isBatchEndDateForStudentEmptyInitially: false
        });
    },

    setEndDateForStudent: function (value) {
        if (!moment(this.state.batchEndDateForStudent).isSame(moment(value), 'day')) {
            this.setState({
                batchEndDateForStudent: value
            });
        }
    },

    isStudentEndDateSaveAllowed: function () {
        return (this.state.batchEndDateForStudent !== null || !this.state.isBatchEndDateForStudentEmptyInitially);
    },

    saveEndDateForStudent: function () {
        var batchData = {
            batchId: this.props.batchId,
            courseId: this.props.courseId,
            batchEndDate: (this.state.batchEndDateForStudent) ? moment(this.state.batchEndDateForStudent) : null,
            userId: parseInt(this.state.toUpdateStudent.userId)
        };
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Saving Course End Date for {0} ".format(this.state.toUpdateStudent.userFullName)});

        var updateBatchEndDateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/updateCourseEndDateForStudent"),
            parameterString: JSON.stringify(batchData),
            callback: function (data) {
                var batches = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.state.toUpdateStudent.userCourseEndDate = batchData.batchEndDate;
                me.setState({
                    isDatePickerShown: false,
                    toUpdateStudent: null,
                    batchEndDateForStudent: null,
                    isBatchEndDateForStudentEmptyInitially: false,
                    userListing: me.state.userListing
                });
            }
        });
        updateBatchEndDateOperation.submitRequest();
    },

    removeBatchEndDate: function () {
        this.showSpinner(function () {
            this.setState({batchEndDate: null}, function () {
                this.saveRemotely(this.hideSpinner)
            });
        })
    },

    displayDatePickerForBatch: function () {
        this.enterEditMode();
    },

    updateBatchEndDate: function () {
        this.showSpinner(this.saveRemotely(this.hideSpinner));
    },

    exportToExcel: function () {
        var excelColumns = [{
            fieldName: 'userId',
            fieldDisplayName: 'User Id'
        }, {
            fieldName: 'userName',
            fieldDisplayName: 'User Name'
        }, {
            fieldName: 'roleName',
            fieldDisplayName: 'Role Name'
        }];

        var data = [];


        var userListingGroup = this.state.userListing.groupBy(function (item) {
            return item.roleName;
        });

        userListingGroup.forEach(function (userListing, index) {
            var roleName = userListing.key.replace(/"/g, '');
            userListing.values.forEach(function (user, index) {
                var dataItem = {
                    userId: user.userName,
                    userName: user.userFullName,
                    roleName: roleName
                };
                data.push(dataItem);
            });

        });

        var batchData = {
            excelFields: excelColumns,
            data: data,
            workSheetName: "BatchData"
        };

        if (data.length <= 0) {
            console.log("zero rows available");
            return;
        }

        this.setState({isDownloading: true});

        var me = this;
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(batchData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("BatchData", moment().format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    }
});
