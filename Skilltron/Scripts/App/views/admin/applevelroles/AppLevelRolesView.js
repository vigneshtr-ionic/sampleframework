Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.AppLevelRolesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {}
    },

    getInitialState: function () {
        return {
            viewState: 1,  // 1 - Listing, 2 - Add / Edit, 3 - UserList carrying a specific role
            roleToManipulate: null,
            rolesAndPermissionsList: [],
            permissionsList: [],
            isRestrictedDeletionPopUpShown: false
        };
    },

    componentDidMount: function () {
        var me = this;
        var getRolesAndPermissions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getAllRolesAndPermissions"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var rolesAndPermissionsData = JSON.parse(data), rolesAndPermissions = [], allRoleNames = [];
                rolesAndPermissionsData.rolesAndPermissionsList.forEach(function (roleData) {
                    roleData.uniqueId = parseInt(Math.random() * 100000);
                    rolesAndPermissions.push(roleData);
                    allRoleNames.push(roleData.roleName);
                });

                me.setState({
                    loadingState: rolesAndPermissions.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    rolesAndPermissionsList: rolesAndPermissions,
                    permissionsList: rolesAndPermissionsData.permissionsList
                });
            }
        });

        getRolesAndPermissions.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.appLevelRoles.rolesView.fetchingMessage");
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", message, true);
    },

    showEmptyData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var cls = "col-xs-12 col-sm-offset-1 col-sm-10 col-lg-offset-2 col-lg-8 data-input-form app-roles-section";
            toRender = (
                <div className={cls}>
                    <div className="text-center">
                        <div>{this.getPageTitle()}</div>
                        <AppButton buttonLabel={"admin.appLevelRoles.rolesView.createRoleButtonLabel"}
                                   buttonIconCls="icon-add" buttonCls="create-role-btn"
                                   clickHandler={this.enterRoleCreation}/>
                    </div>
                </div>);
        } else if (this.state.viewState === 2) {
            toRender = (
                <SkilltronUI.view.admin.AppLevelRoleManipulationScreen key={new Date().valueOf()}
                                                                       user={this.props.user}
                                                                       roleObject={this.state.roleToManipulate}
                                                                       allRoleNames={this.getAllRoleNamesCaseInsensitive()}
                                                                       onDone={this.showRoleCreationOnDone}
                                                                       onCancel={this.backToRolesList}/>
            );
        }
        return toRender;
    },
    hideRestrictedDeletionPopUp: function()
    {
       this.setState({isRestrictedDeletionPopUpShown: false})
    },

    showData: function () {
        var toRender, me = this;
        var permissionCls = "";
        if (this.state.viewState === 1) {

            if (!this.props.user.isK12Segment()) {
                permissionCls = "col-xs-4 break-long-text"
            } else {
                permissionCls = "col-xs-6 break-long-text"
            }
            var columns = [
                {
                    key: "roleName",
                    name: S.getLocaleText("admin.appLevelRoles.rolesView.roleNameColumnHeading"),
                    cls: "col-xs-2 break-long-text half-string-column",
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "permissions",
                    renderer: function (data) {
                        var permissionNames = data.permissions.map(function (permissionInfo) {
                            return Skilltron.app.TerminologyHelper.curateTerms(Skilltron.app.TerminologyHelper.replaceToConditionalTerms(permissionInfo.permissionName));
                        });
                        return permissionNames.join(", ");
                    },
                    name: S.getLocaleText("admin.appLevelRoles.rolesView.permissionsColumnHeading"),
                    cls: permissionCls,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "associatedContextName",
                    name: S.getLocaleText("admin.appLevelRoles.rolesView.contextColumnHeading"),
                    renderer: function (data) {
                        return Skilltron.app.TerminologyHelper.curateTerms(data["associatedContextName"]);
                    },
                    cls: "col-xs-2 break-long-text half-string-column",
                    type: Skilltron.model.ColumnType.STRING
                }
            ];

            if (!this.props.user.isK12Segment()) {
                columns.push({
                    key: "userCount",
                    name: S.getLocaleText("admin.appLevelRoles.rolesView.userCountColumnHeading"),
                    cls: "col-xs-2 break-long-text text-center",
                    renderer: function (data) {
                        return (data.userCount === 0) ? "0" : data.userCount;
                    },
                    isClickable: function (data) {
                        return (data.userCount > 0 && data["associatedContextId"]===Skilltron.app.AppHelper.UserContexts.SKILLMASTER);
                    },
                    onClick: function (data) {
                        me.getUsersUnderRole(data);
                    },
                    type: Skilltron.model.ColumnType.NUMBER
                });
            }

            var myButtons = [
                <AppButton buttonLabel={"admin.appLevelRoles.rolesView.createRoleButtonLabel"} buttonIconCls="icon-add"
                           key={101}
                           clickHandler={me.enterRoleCreation}/>
            ];

            toRender =
            <div className="admin-container">
                <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                               nonSelectable={true}
                                               title={this.getPageTitle()}
                                               identifierColumn="uniqueId"
                                               rowsData={this.state.rolesAndPermissionsList}
                                               columns={columns}
                                               ctrCls="col-xs-12 col-lg-offset-1 col-lg-10 user-admin-section"
                                               editable={true}
                                               searchable={false}
                                               onEdit={this.enterRoleModification}
                                               deletable={true}
                                               onDelete={this.deleteRole}
                                               hideBottomButtons={true}>
                    {myButtons}
                </SkilltronUI.util.SearchWidget>
                {(this.state.isRestrictedDeletionPopUpShown)? 
                  <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                     messageText={S.getLocaleText("admin.appLevelRoles.rolesView.roleWithUserDeletionAlert")}
                     displayNoButton={false}
                     yesButtonText={S.getLocaleText("common.okayButton")}
                     onSubmit={this.hideRestrictedDeletionPopUp}/>
                    </SkilltronUI.util.LocalizedOverlay>:""}
                </div>
        } else if (this.state.viewState === 2) {
            toRender = (
                <SkilltronUI.view.admin.AppLevelRoleManipulationScreen key={new Date().valueOf()}
                                                                       user={this.props.user}
                                                                       roleObject={this.state.roleToManipulate}
                                                                       allRoleNames={this.getAllRoleNamesCaseInsensitive()}
                                                                       onDone={this.showRoleCreationOnDone}
                                                                       onCancel={this.backToRolesList}/>
            );
        } else if (this.state.viewState === 3) {
            var columns = Skilltron.model.User.getUserSearchWidgetConfig();
            var showExportCls = Heuristix.support.os.ios ? " hide" : "";
            var myButtons = [
                <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button cancel-btn"
                           buttonIconCls="icon-close-delete"
                           key={1} clickHandler={this.backToRolesList}/>,
                <AppButton buttonLabel={S.getLocaleText("common.exportToExcel")} buttonCls={showExportCls}
                           buttonIconCls="icon-download"
                           disabled={!this.state.enableExport}
                           key={2} clickHandler={this.exportToExcel}/>];
            var title = (S.getLocaleText("admin.appLevelRoles.rolesView.tableTitle").format(this.state.currentRole.roleName));
            toRender = (
                <SkilltronUI.util.SearchWidget title={title}
                                               rowsData={this.state.roleUserList}
                                               columns={columns}
                                               needHorizontalScroll={true}
                                               identifierColumn="userId"
                                               nonSelectable={true}
                                               searchable={true}
                                               ctrCls="col-xs-12 col-lg-offset-1 col-lg-10 user-admin-section"
                                               includeUseButttonInMyChildren={false}
                                               children={myButtons} 
                                               hideBottomButtons={true}
                                               />
                                               );
        }

        return toRender;
    },

    getUsersUnderRole: function (role) {
        this.setState({
            enableExport: false
        });
        var me = this;
        var searchUsers = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUsersUnderRole/{0}".format(role.roleName)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                me.setState({
                    viewState: 3,
                    roleUserList: result,
                    currentRole: role
                }, function () {
                    me.getUserDefinedFieldsOfUsers(result)
                });
            }
        });

        searchUsers.submitRequest();
    },

    getUserDefinedFieldsOfUsers: function (userList) {
        var me = this;
        var usersArray = userList.map(function (user) {
            return user.userId;
        });

        var getUDFOfUsers = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(usersArray),
            callback: function (response) {
                var udfForUsers = JSON.parse(response);
                userList.forEach(function (data, index) {
                    var userUDF = udfForUsers.find(function (userData) {
                        return userData.userId === Number(data.userId);
                    });
                    if (userUDF) {
                        userUDF.userDefinedFields.forEach(function (userData) {
                            data[Skilltron.model.UserDefinedField.getFormattedFieldKey(userData.fieldName)] = userData.fieldValue;
                        });
                    }
                });
                me.setState({
                    userUdfFields: JSON.parse(response),
                    roleUserList: userList,
                    enableExport: true
                });
            }
        });
        getUDFOfUsers.submitRequest();
    },

    getUdfColumns: function () {
        var udfObject = this.state.userUdfFields[0];
        return udfObject.userDefinedFields.map(function (udfValue) {
            return udfValue.fieldName;
        });
    },

    exportToExcel: function () {
        excelColumns = [{
            fieldName: 'userName',
            fieldDisplayName: S.getLocaleText("admin.common.userName")
        }, {
            fieldName: 'userFullName',
            fieldDisplayName: S.getLocaleText("admin.common.userFullName")
        }];

        this.getUdfColumns().forEach(function (udfColumn) {
            excelColumns.push({
                fieldName: Skilltron.model.UserDefinedField.getFormattedFieldKey(udfColumn),
                fieldDisplayName: udfColumn.replace("_", " ").toUpperCase()
            });
        });


        var data = this.state.roleUserList.map(function (item) {
            var userData = {};
            excelColumns.forEach(function (user) {
                userData[user.fieldName] = item[user.fieldName]
            })
            return userData;
        }, this);
        var me = this;
        var workSheetName = S.getLocaleText("admin.appLevelRoles.rolesView.exportWorkSheetName") + me.state.currentRole.roleName;
        var params = {
            excelFields: excelColumns,
            data: data,
            workSheetName: workSheetName
        };

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(params)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format(workSheetName, moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },


    getPageTitle: function () {
        return S.getLocaleText("admin.appLevelRoles.rolesView.tableAndPageTitle");
    },

    showRoleCreationOnDone: function (savedRoleData) {
        // Find if the saved (either newly created or edited) role, is present inside this.state.rolesAndPermissionsList
        var roles = this.state.rolesAndPermissionsList;
        var position = roles.findIndex(function (role) {
            return role.roleName === savedRoleData.oldRoleName;
        });

        var savedRoleInfo = {
            roleName: savedRoleData.roleName,
            associatedContextName: savedRoleData.associatedContextName,
            permissions: savedRoleData.permissions
        };

        if (position === -1) { // Means savedRoleData pertains to new role
            var newRoleInfo = Utils.extend({
                // This needs to be assigned on newly added roles, for proper functioning within the SearchWidget
                uniqueId: parseInt(Math.random() * 100000)
            }, savedRoleInfo);
            roles.push(newRoleInfo);
        } else {
            Utils.extend(roles[position], savedRoleInfo);
        }

        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            rolesAndPermissionsList: roles,
            viewState: 1
        });
    },

    enterRoleCreation: function () {
        var tempList = [];
        this.state.permissionsList.forEach(function (userPermission) {
            var clonedObj = Utils.extend({}, userPermission);
            tempList.push(clonedObj);
        });

        this.setState({
            viewState: 2,
            roleToManipulate: new Skilltron.model.AppLevelRolesAndPermissions({
                roleName: "",
                associatedContextName: "",
                permissions: tempList
            })
        });
    },

    enterRoleModification: function (roleToModify) {
        var tempList = [];
        this.state.permissionsList.forEach(function (permission) {
            var permissionInList = roleToModify.permissions.find(function (userPermission) {
                return userPermission.permissionId === permission.permissionId;
            });
            if (permissionInList) {
                var clonedObj = Utils.extend({}, permission);
                clonedObj.checked = true;
                clonedObj.permissionMetaData = permissionInList.permissionMetaData;
                tempList.push(clonedObj);
            } else {
                var clonedObj = Utils.extend({}, permission);
                tempList.push(clonedObj);
            }
        }, this);

        this.setState({
            viewState: 2,
            roleToManipulate: new Skilltron.model.AppLevelRolesAndPermissions({
                roleName: roleToModify.roleName,
                associatedContextName: roleToModify.associatedContextName,
                permissions: tempList
            })
        });
    },

    backToRolesList: function () {
        this.setState({
            viewState: 1,
            roleUserList: [],
            enableExport: false,
            userUdfFields: [],
            currentRole: {}
        });
    },


    deleteRole: function (roleToDelete, onDeleteFailed) {
        if(roleToDelete.userCount>0)
        {
            this.setState({isRestrictedDeletionPopUpShown: true})
            return;
        }
        var me = this;
        var deleteRoleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/deleteRole/{0}".format(roleToDelete.roleName)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true, // In order to explicitly handle any error from server-side operation
            callback: function (response) {
                var result = JSON.parse(response);
                if (result) {
                    // Find the deleted role from me.state.rolesAndPermissionsList and remove it
                    var roles = me.state.rolesAndPermissionsList;
                    var removedItem = roles.findAndRemove(function (role) {
                        return role.roleName === roleToDelete.roleName;
                    });

                    if (removedItem) {
                        me.setState({
                            loadingState: roles.length === 0 ?
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            rolesAndPermissionsList: roles,
                            viewState: 1
                        });
                    }
                }
            }
        });

        deleteRoleOperation.submitRequest({
            scope: this,
            errorHandler: function (status, statusText, responseText) {
                var result = JSON.parse(responseText);
                onDeleteFailed(result.exceptionMessage);
            }
        });
    },

    getAllRoleNamesCaseInsensitive: function () {
        var allRoleNames = this.state.rolesAndPermissionsList.map(function (role) {
            return role.roleName.toLowerCase();
        });
        return allRoleNames;
    }

});

