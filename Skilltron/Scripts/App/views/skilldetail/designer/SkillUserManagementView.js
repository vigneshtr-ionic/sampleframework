import {setRefreshSkill} from "../../../redux/actions/skill/SkillActions";
import {connect} from "react-redux";
import getDeletionMessage from "../../../helpers/SkillUserHelper";
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport, getInvalidUserReason } from "../../../helpers/ExportInvalidUsersWithReasonHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const SkillUserManagementView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],
    propTypes: {
        skillId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCountUpdate: React.PropTypes.func,
        breadCrumbRenderer: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        isNavigatedFromTrainerSkillsViewV2: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            user: {},
            onCountUpdate: Utils.emptyFn,
            key: new Date().valueOf(),
            breadCrumbRenderer: Utils.emptyFn,
            isEditable: true,
            isNavigatedFromTrainerSkillsViewV2: false
        }
    },

    componentDidMount: function () {
        this.getSkillRoles();
        this.getUDFSMappingsSummaryForSKill();
    },

    getSkillRoles: function () {
        var me = this;
        var getSkillRoles = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getRoleDetailsUnderSkill/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            userName: this.props.user.userName,
            callback: function (data) {
                var resp = JSON.parse(data);
                /*                var skillPermissionIds = resp.userSkillRoleInfo.permissions.map(function (p) {
                                    return p.permissionId;
                                });
                                me.props.user.setSubjectLevelPermissions(skillPermissionIds);*/
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    skillRoles: resp,
                    totalCount: resp.enrolledUsersCount,
                    showloadingSpinner: false
                }, me.props.onCountUpdate.bind(null, resp.enrolledUsersCount));
                me.setCategoryAndPermissions(resp.permissionsList);
            }
        });
        getSkillRoles.submitRequest();
    },

    getUDFSMappingsSummaryForSKill: function () {
        var me = this;
        var getUDFSMappingsSummaryForSKill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getUDFSMappingsSummaryForSKill?skillId={0}"
                .format(this.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (resp) {
                var list = JSON.parse(resp);
                var udfSkillsMappings = list.map(function (data) {
                    return new Skilltron.model.UserDefinedFieldsSkillsMappingEntity(data);
                });
                me.setState({
                    udfSkillsMappings: udfSkillsMappings
                });
            }
        });

        getUDFSMappingsSummaryForSKill.submitRequest();
    },

    getInitialState: function () {
        return {
            currentRole: "",
            skillRoles: [],
            showloadingSpinner: false,
            totalCount: 0,
            showDefaultUserMapping: false,
            udfSkillsMappings: [],
            key: new Date().valueOf(),
            permissionCategories: [],
            showUserSelection: false,
            usersForImport: [],
            usersToUnenroll: [],
            selectedUsersToUnenroll: [],
            notDeletableUsers: [],
            showUnmappingDoneInBackgroundMessage: false,
            isDeletionInBackground: false,
            showUsersNotDeletedView : false,
            invalidUsersToExport: []
        }
    },

    showData: function () {
        var roles = [];
        var canManageUsers = (this.props.user.skillPermissions !== null && this.props.user.canManageSkillUsers());
        var isSkillMaster = Skilltron.model.User.isTeacher(this.props.userContext);
        this.state.skillRoles.allSkillRoles.forEach(function (item, index) {
            roles.push(
                <li className={"role-item-container role-item {0} {1}".format(this.state.showloadingSpinner ? "show-loading-placeholder" : "", !this.props.isEditable ? "default" : "")}
                    key={item.roleName} onClick={this.setCurrentRole.bind(null, item.roleName)}>
                    <div className={"role-item {0}".format(this.state.currentRole === item.roleName ? "active" : "")}>
                        <div className={"role"}>{item.roleName}</div>
                        <div className={"role-user-count"}>({item.userCount})</div>
                        {this.props.isEditable ?
                            <div className={"add-user-btn"} onClick={this.addUserToRole.bind(this, item)}>+</div> : ""}
                    </div>
                    <div className={"permission-info-ctr"}>
                        <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                        <div className={"permission-ctr"}>
                            {this.renderPermissionCollection(item.roleName)}
                        </div>
                    </div>
                </li>)
        }, this);
        roles.unshift(
            <li className={"role-item default input-group {0} {1}".format(this.state.currentRole === "" ? "active" : "inactive", this.state.showloadingSpinner ? "show-loading-placeholder" : "")}
                title={S.getLocaleText("skillDetailedView.allUsers").format(this.state.totalCount)}
                onClick={this.setCurrentRole.bind(null, "")}>
                <div>{S.getLocaleText("skillDetailedView.allUsers").format(this.state.totalCount)}</div>
                <div className="input-group-addon corp-user-addition-menu">{this.renderUploadAndDownloadOptions()}</div>
            </li>)

        var userCount = this.getUserCount();
        var headerLabel = !!this.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.pureSkillUsers") : S.getLocaleText("skillDetailedView.skillUsers");
        return <div className={"skill-roles-listing"}>
            {this.props.breadCrumbRenderer()}
            <div className={"skill-user-management-ctr"}>
                <Scrollbars>
                    <ul className={"role-items-ctr {0}".format(this.state.showloadingSpinner ? "loading-view" : "")}>
                        {roles}
                    </ul>
                    <div
                        className={"users-under-role-listing {0}".format(this.state.udfSkillsMappings.length < 1 ? "fit-screen" : "")}>
                        <SkilltronUI.util.SkillUserListingWidget
                            key={this.state.key}
                            user={this.props.user}
                            skillId={this.props.skillId}
                            roleName={this.state.currentRole}
                            showRoleNameForUser={true}
                            isEditable={this.props.isEditable}
                            isDeletable={isSkillMaster && canManageUsers}
                            userCount={userCount}
                            headerLabel={headerLabel}
                            onUnmapUsers={this.unmapUsers}
                            onAddUsersToCurrentRole={this.addUsersToCurrentRole}
                            isNavigatedFromTrainerSkillsViewV2={this.props.isNavigatedFromTrainerSkillsViewV2}
                            />
                    </div>
                </Scrollbars>
            </div>
            {this.renderDefaultUserMappings()}
            {this.renderUserAdditionView()}
            {this.renderImportUsersView()}
            {this.renderUnenrollUsersView()}
            {this.renderUsersNotDeletedAlert()}
            {this.renderDeletionInBGMsg()}
        </div>;
    },


    showFetchingMessage: function () {
        var displayMsg = !!this.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.pureSkillFetchingMessage") : S.getLocaleText("skillDetailedView.fetchingMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                               iconCls={"icon-skill-loading"}
                                               displayMsg={displayMsg}/>;
    },

    getUserCount: function () {
        if (this.state.currentRole === "") {
            return this.state.totalCount;
        } else {
            var currentRole = this.state.skillRoles.allSkillRoles.find(function (role) {
                return this.state.currentRole === role.roleName;
            }, this);
            return currentRole.userCount;
        }
    },


    unmapUsers: function () {
        this.showLoadingSpinnerAndGetRole();
    },

    setCurrentRole: function (role) {
        this.setState({
            currentRole: role
        })
    },

    showEmptyData: function () {
        return null;
    },

    addUsersToCurrentRole: function (rolename, e) {
        var role = this.state.skillRoles.allSkillRoles.find(function(skill){
            return skill.roleName === rolename
        });
        this.addUserToRole(role, e);
    },

    addUserToRole: function (role, e) {
        e.stopPropagation();
        this.setState({
            selectedSkillRoleForUserAddition: role,
            showAddUserList: true
        });

    },

    hideUserAdditionToSkill: function () {
        this.setState({
            curentRoleToAdd: null,
            showAddUserList: false
        });
    },

    renderUserAdditionView: function () {
        if (this.state.showAddUserList) {
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view"}>
                    <SkilltronUI.util.UserSelectionWidget key={this.state.selectedSkillRoleForUserAddition.roleName}
                                                          proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                                          onProcessSelection={this.saveNewLearners}
                                                          onCancel={this.hideUserAdditionToSkill}
                                                          user={this.props.user}
                                                          toIncludeTeamFilter={true}
                                                          ctrCls={"skill-user-addition-listing"}
                                                          excludeLockedUsers={true}
                                                          extraQueryParams={{
                                                              restrictToMyUsers: this.props.user.isRestrictedAdminUser(),
                                                              skillFilterInfo: {
                                                                  skillId: this.props.skillId,
                                                                  skillRoleName: this.state.selectedSkillRoleForUserAddition.roleName
                                                              }
                                                          }}/>
                </SkilltronUI.util.LocalizedOverlay>)
        }
    },

    renderImportUsersView: function () {
        if (this.state.showImportedUsers) {
            var toRender = "";
            var usersForImport = this.state.usersForImport;

            var me = this;
            if (usersForImport.length > 0) {
                usersForImport.forEach(function (user) {
                    user.isSelectable = function (data) {
                        return user.userStatus === 2;
                    }
                    user.notSelectableReason = function (data) {
                        var msg = "";
                        switch (data.userStatus) {
                            case 1:
                                msg = !!me.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.pureSkillUserMappedToSKillWarning").format(data.roleName) : S.getLocaleText("skillDetailedView.userMappedToSKillWarning").format(data.roleName);
                                break;
                            case 3:
                                msg = S.getLocaleText("skillDetailedView.notAValidRoleWarning");
                                break;
                            case 4:
                                msg = S.getLocaleText("skillDetailedView.contextNotPresentWarnig")
                                break;
                        }
                        return msg;
                    };
                });
                var columns = Skilltron.model.User.getUserSearchWidgetConfig();
                var columnForRole = columns.find(function (item) {
                    return item.key === "roleName"
                });
                if(!columnForRole) {
                    columns.splice(2, 0, {
                        key: "roleName",
                        name: S.getLocaleText("skillDetailedView.addLearners.roleName")
                    });
                }
                toRender = <SkilltronUI.util.SearchWidget
                    ctrCls={"col-xs-12 "}
                    rowsData={usersForImport}
                    identifierColumn="index"
                    needHorizontalScroll={true}
                    isPagingNeeded={true}
                    onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                    searchable={false}
                    proceedButtonLabel={S.getLocaleText("common.import")}
                    onProcessSelection={this.onImportUserSelection}
                    includeUseButttonInMyChildren={true}
                    onCancel={this.hideImportedUserSelection}
                    columns={columns}/>
            } else {
                toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 "
                                                           iconCls="icon-whiteboard"
                                                           displayMsg={S.getLocaleText("common.processingExcel")}
                                                           displayAddBtn={false}/>;
            }
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view"}>
                <div className={"user-import-selection"}>
                    <div className={"header"}> {S.getLocaleText("skillDetailedView.selectUsersToImport")} </div>
                 {toRender}
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    onImportUserSelection: function (participantData) {
        var me = this;
         var data = participantData.map(function (participant) {
                return participant.data;
         });
        this.setState({
            showImportedUsers: false
        },me.mapSelectedUsers.bind(null,data));
    },

    hideImportedUserSelection: function () {
        this.setState({
            showImportedUsers: false
        });
    },

    renderUnenrollUsersView: function () {
        if (this.state.showUsersToUnenroll) {
            var toRender = "";
            var usersToUnenroll = this.state.usersToUnenroll;

            var me = this;
            if (usersToUnenroll.length > 0) {
                usersToUnenroll.forEach(function (user) {
                    user.isSelectable = function (data) {
                        return user.userStatus === 1;
                    }
                    user.notSelectableReason = function (data) {
                        var msg = "";
                        switch (data.userStatus) {
                            case 2:
                                msg = !!me.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.pureSkillUserNotMappedToSKillWarning").format(data.roleName) : S.getLocaleText("skillDetailedView.userNotMappedToSKillWarning").format(data.roleName);
                                break;
                            case 3:
                                msg = S.getLocaleText("skillDetailedView.notAValidRoleWarning");
                                break;
                            case 4:
                                msg = S.getLocaleText("skillDetailedView.contextNotPresentWarnig")
                                break;
                        }
                        return msg;
                    };
                });
                var columns = Skilltron.model.User.getUserSearchWidgetConfig();
                var columnForRole = columns.find(function (item) {
                    return item.key === "roleName"
                });
                if(!columnForRole) {
                    columns.splice(2, 0, {
                        key: "roleName",
                        name: S.getLocaleText("skillDetailedView.removeLearners.roleName")
                    });
                }
                toRender = <SkilltronUI.util.SearchWidget
                    ctrCls={"col-xs-12 "}
                    rowsData={usersToUnenroll}
                    identifierColumn="index"
                    needHorizontalScroll={true}
                    isPagingNeeded={true}
                    onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                    searchable={false}
                    proceedButtonLabel={S.getLocaleText("common.unenroll")}
                    onProcessSelection={this.onImportUserToUnenrollSelection}
                    includeUseButttonInMyChildren={true}
                    onCancel={this.hideImportUsersToUnenrollSelection}
                    columns={columns}/>
            } else {
                toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 col-lg-10 col-lg-offset-1 "
                                                           iconCls="icon-whiteboard"
                                                           displayMsg={S.getLocaleText("skillDetailedView.removeLearners.noUserMsg")}
                                                           displayAddBtn={false}/>;
            }
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"skill-user-addition-view"}>
                <div className={"user-import-selection"}>
                    <div className={"header"}> {S.getLocaleText("skillDetailedView.selectUsersToUnenroll")} </div>
                 {toRender}
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    onImportUserToUnenrollSelection: function (participantData) {
         var data = participantData.map(function (participant) {
                return participant.data;
         });
        this.setState({
            showUsersToUnenroll: false
        },this.unmapSelectedUsers.bind(null,data));
    },

    hideImportUsersToUnenrollSelection: function () {
        this.setState({
            showUsersToUnenroll: false,
            usersToUnenroll: []
        });
    },

    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    saveNewLearners: function (selectedLearners) {
        var me = this;
        this.setState({
            showAddUserList: false
        });
        Skilltron.app.AppHelper.showLoadingMask({
            text: !!me.props.isNavigatedFromTrainerSkillsViewV2 
                   ? S.getLocaleText("skillDetailedView.addLearners.pureSkillSaveInProgress", null, selectedLearners.length).format(selectedLearners.length) 
                   : S.getLocaleText("skillDetailedView.addLearners.saveInProgress", null, selectedLearners.length).format(selectedLearners.length)
        });

        var me = this,
            newLearnerIds = selectedLearners.map(function (learner) {
                return parseInt(learner.userId);
            });
        var learnersToAdd = {
            skillId: this.props.skillId,
            learnerIds: newLearnerIds,
            userContext: this.state.selectedSkillRoleForUserAddition.contextId,
            userRoleName: this.state.selectedSkillRoleForUserAddition.roleName,
            isSkillDrivenEnrolment: true,
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapUserstoSkill"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                me.props.setRefreshSkill({refreshSkill: true});
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedSkillRoleForUserAddition: null,
                    showAddUserList: false
                }, me.showLoadingSpinnerAndGetRole);
            }
        });
        saveNewLearnersOperation.submitRequest();
    },

    showLoadingSpinnerAndGetRole: function () {
        this.setState({
            showloadingSpinner: true,
            key: new Date().valueOf()
        }, this.getSkillRoles);
    },

    renderDefaultUserMappings: function () {
        var toRender = "";
        if (this.state.udfSkillsMappings.length > 0) {
            var udfMappings = [];
            this.state.udfSkillsMappings.forEach(function (data, i) {
                if (data.qualifyingFields.length > 0) {
                    var rule = data.qualifyingFields.map(function (field, index) {
                        var fieldValues = field.getListItemValueObjects().map(function (listItemValueObject) {
                            return listItemValueObject.listItemValue;
                        });
                        var criteriaNotLast = data.qualifyingFields.length !== 1 && index !== data.qualifyingFields.length - 1;
                        return (<div className='criteria-ctr'>
                            <span className='bold-text'>{"{0}. {1}".format(i + 1, field.fieldName)}</span>
                            {" = {0}".format(fieldValues.join(", "))}
                        </div>);
                    });
                    udfMappings.push(rule);
                }
            }, this);
            toRender = (
                <div className={"user-mappings-ctr {0}".format(!this.state.showDefaultUserMapping ? "collapsed" : "")}>
                    <div className={"heading"} onClick={this.showUserMapping}>
                        <div className="heading-text">{S.getLocaleText("skillDetailedView.defaultMappingHeading")}</div>
                        <div
                            className="heading-count">{"{0} {1}".format(this.state.udfSkillsMappings.length, this.state.udfSkillsMappings.length === 1 ? "condition" : "conditions")}</div>
                        <AppButton buttonIconCls="icon-right-chevron"
                                   buttonCls={"accordion-icon {0}".format(this.state.showDefaultUserMapping ? "up-arrow" : "down-arrow")}
                        />
                    </div>
                    <div className={"content-ctr {0}".format(this.state.showDefaultUserMapping ? "show" : "hide")}>
                        <div className={"mapping-for"}>
                            {!!this.props.isNavigatedFromTrainerSkillsViewV2 ? S.getLocaleText("skillDetailedView.pureSkillDefaultUsers") : S.getLocaleText("skillDetailedView.defaultUsers")}
                        </div>
                        <div className={"udf-mappings"}>
                            {udfMappings}
                        </div>
                    </div>
                </div>);
        }

        return toRender;
    },

    showUserMapping: function () {
        var showUserMapping = !this.state.showDefaultUserMapping;
        this.setState({
            showDefaultUserMapping: showUserMapping
        })
    },

    getPermissionIdsForChosenSkillRole: function (role) {
        var skillRoleInfo = this.state.skillRoles.allSkillRoles.find(function (skillRole) {
            return skillRole.roleName === role;
        }, this);
        var permissionIds = skillRoleInfo.permissions.map(function (permission) {
            return permission.permissionId;
        });
        return permissionIds;
    },

    renderPermissionCollection: function (role) {
        var me = this, toRender = [];
        var permissionIds = this.getPermissionIdsForChosenSkillRole(role);
        me.state.permissionCategories.forEach(function (permissionCategory) {
            var list = (
                <div className={"col-sm-4 permission-info-splitter"}>
                    <div className={"heading"}>{Skilltron.app.TerminologyHelper.curateTerms(permissionCategory)}</div>
                    <ul>{me.getpermissionCategoryItems(permissionCategory, me.state.groupedPermissions, permissionIds)}</ul>
                </div>
            );
            toRender.push(list);
        }, this);
        return (
            <div className={"input-item permission-container"}>
                <div className={"row"}>
                    {toRender}
                </div>
            </div>
        )
    },

    getpermissionCategoryItems: function (permissionCategory, permissions, permissionIds) {
        var toRender = [], ctrCls;
        permissions.forEach(function (permissionInfo) {
            if (permissionInfo.permissionCategory === permissionCategory) {
                ctrCls = permissionIds.contains(permissionInfo.permission.permissionId) ? "" : "inactive";
                var permissionName = "";
                if (permissionInfo.permission.permissionId === 21 || permissionInfo.permission.permissionId === 22 || permissionInfo.permission.permissionId === 23 || permissionInfo.permission.permissionId === 24 || permissionInfo.permission.permissionId === 19 || permissionInfo.permission.permissionId === 14) {
                    permissionName = "{0} ({1})".format(Skilltron.app.TerminologyHelper.curateTerms(permissionInfo.permission.permissionName), Skilltron.app.TerminologyHelper.curateTerms(permissionInfo.permission.contextName));
                } else {
                    permissionName = Skilltron.app.TerminologyHelper.curateTerms(permissionInfo.permission.permissionName)
                }
                toRender.push(
                    <li key={permissionInfo.permission.permissionId} className={ctrCls}>{permissionName}</li>
                );
            }
        }, this);
        return toRender;
    },

    setCategoryAndPermissions: function (permissions) {
        var me = this;
        var groupedPermissions = [];
        var permissionCategories = [];
        permissions.forEach(function (permission) {
            var permissionCategory = me.getCategoryTerm(permission.permissionName);
            if (!permissionCategories.includes(permissionCategory)) {
                permissionCategories.push(permissionCategory);
            }
            groupedPermissions.push({permissionCategory: permissionCategory, permission: permission});
        }, this);
        groupedPermissions.sort(function (a, b) {
            if (a.permissionCategory === "Others" || b.permissionCategory === "Others") {
                return 1;
            } else {
                return 0;
            }
        });
        me.setState({
            permissionCategories: permissionCategories,
            groupedPermissions: groupedPermissions
        });
    },

    getCategoryTerm: function (string) {
        var regExp = new RegExp("(\{term_)+.*?\}", "gi");
        var result = string.match(regExp);
        if (result) {
            return Skilltron.app.TerminologyHelper.curateTerms(result[0]);
        } else {
            return "Others";
        }
    },

    renderUploadAndDownloadOptions: function () {
        var expandedOptions = this.getUploadAndDownloadOptions();
        return (
            <div
                className={"options-button-container corp-template-options-container Select {0}".format(this.state.showTemplateOptions ? 'is-open' : '')}
                onClick={this.toggleTemplateOptions} onBlur={this.closeTemplateOptions} tabIndex={0}>
                <div className={"Select-arrow-zone"}><span className={"Select-arrow"}/></div>
                {this.state.showTemplateOptions ? expandedOptions : ""}
            </div>
        )
    },

    getUploadAndDownloadOptions: function () {
        var downloadLabel = S.getLocaleText("skillDetailedView.DownloadTemplate");
        var importLabel = S.getLocaleText("skillDetailedView.importUsersMsg");
        var downloadLabelToUnenroll = S.getLocaleText("skillDetailedView.DownloadTemplateToUnenroll");
        var importLabelToUnenroll = S.getLocaleText("skillDetailedView.importUnenrollMsg");

        return (
            <ul className={"options-list list-group template-options"}>
                <li key="1" className="option-item list-group-item" onClick={this.downloadTemplate.bind(this,1)}>
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/><span
                    className="option-label">{downloadLabel} </span>
                </li>
                <li key="2" className="option-item list-group-item" onClick={this.promptForUserImportExcelFileSelection}>
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/><span
                    className="option-label">{importLabel}</span>
                </li>
                <li key="3" className="option-item list-group-item" onClick={this.downloadTemplate.bind(this,2)}>
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/><span
                    className="option-label">{downloadLabelToUnenroll} </span>
                </li>
                <li key="4" className="option-item list-group-item" onClick={this.promptForUnenrollUserImportExcelFileSelection}>
                    <AppIcon ctrCls="option-icon" iconCls="corp-download-icon"/><span
                    className="option-label">{importLabelToUnenroll}</span>
                </li>
            </ul>
        )
    },

    downloadTemplate: function (templateType,e) {
        e.stopPropagation();

        var me = this;
        var downloadUrl = "api/account/getSkillUserImportTemplate/{0}".format(this.props.user.dbPointer);
        var workSheetName = "";
        if(templateType === 1){
            workSheetName = "Excel-Template-For-Skill-User-Import";
        }
        else if(templateType === 2){
            workSheetName = "Excel-Template-For-Skill-User-Unenroll";
        }

        var downloadTemplateRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(downloadUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}.xlsx".format( workSheetName );
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(
                    fileData,
                    fileName,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                );
                me.setState({showTemplateOptions: false});
            }
        });

        downloadTemplateRequest.submitRequest({responseType: "arraybuffer"});
    },

    toggleTemplateOptions: function (e) {
        e.stopPropagation();
        this.setState({
            showTemplateOptions: !this.state.showTemplateOptions
        });
    },

    closeTemplateOptions: function () {
        this.setState({
            showTemplateOptions: false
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

    promptForUnenrollUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelectorToUnenroll) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelectorToUnenroll = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelectedToUnenrollUsers,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelectorToUnenroll: localFileSelectorToUnenroll
            }, function () {
                localFileSelectorToUnenroll.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelectorToUnenroll.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/importUserForSkill?skillId={0}".format(this.props.skillId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult !== "[]" && parsedResult.message!=="[]") { //parsedResult.message is not available
                    var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                    const isInactiveOrLockedUserInList = resultUsers.find(user => user.reasonCode === Skilltron.model.User.UserStatus.INACTIVE || user.reasonCode === Skilltron.model.User.UserStatus.LOCKED)
                    
                    resultUsers.forEach(function (userData,index) {
                        //var userObject = new Skilltron.model.User(userData);
                        userData.index=index;
                        usersForImport.push(userData);
                    });
                    
                    if (isInactiveOrLockedUserInList) {
                        const invalidUsers = me.getInvalidUsersFromResult(resultUsers);
                        me.setState({
                            invalidUsersToExport: invalidUsers,
                            showImportedUsers: false
                        }, () => me.showInValidUsersAlert(invalidUsers));
                    } else {
                        me.setState({
                            usersForImport: usersForImport,
                            showImportedUsers: true
                        });
                    }
                } else {
                    if(parsedResult.message==="[]"){
                        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
                    }
                    else{
                        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.importUserAlert")});
                    }
                }
            }
        });
        parseUserListOperation.submitRequest();
    },

    showInValidUsersAlert (invalidUsers) {
        const downloadLinkText = invalidUsers?.length > 1 
                                    ? S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._plural") 
                                    : S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._singular");
        const messageText = S.getLocaleText("skillDetailedView.exportInvalidLearners.containsInvalidUsers");
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"invalid-batch-users-overlay user-alert-overlay"}>
                    <CorporateUserConfirmationAlertV2 
                        ctrCls={"invalid-batch-users-popup"}
                        yesButtonText={"common.okay"}
                        displayNoButton={false}
                        onSubmit={() => Skilltron.app.AppHelper.hideUserAlert()}
                        messageText={messageText}
                        canDownloadReport={true}
                        downloadReportText={downloadLinkText}
                        onExcelExport={this.exportInvalidUsersToExcel}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        }) 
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

    onLocalFileSelectedToUnenrollUsers: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var Url = "api/user/importUserToUnenrollForSkill?skillId={0}".format(this.props.skillId);

        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(Url),
            fileObj: this.state.localFileSelectorToUnenroll.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult !== "[]" && parsedResult.message !== "[]") { //parsedResult.message is not available
                    var resultUsers = JSON.parse(parsedResult), usersToUnenroll = [];
                    const isInactiveOrLockedUserInList = resultUsers.find(user => user.reasonCode === Skilltron.model.User.UserStatus.INACTIVE || user.reasonCode === Skilltron.model.User.UserStatus.LOCKED)
                    
                    resultUsers.forEach(function (userData,index) {
                        //var userObject = new Skilltron.model.User(userData);
                        userData.index=index;
                        usersToUnenroll.push(userData);
                    });

                    if (isInactiveOrLockedUserInList) {
                        let invalidUsers = me.getInvalidUsersFromResult(resultUsers);
                        invalidUsers = invalidUsers.reduce((acc, cur) => {
                            const userIds = acc?.map(u => u.userId);
                            if (!userIds.contains(cur?.userId)) {
                                acc.push(cur);
                            }
                            return acc;
                        }, []);
                        me.setState({
                            invalidUsersToExport: invalidUsers,
                            showUsersToUnenroll: false
                        }, () => me.showInValidUsersAlert(invalidUsers));
                    } else {
                        me.setState({
                            usersToUnenroll: usersToUnenroll,
                            showUsersToUnenroll: true
                        });
                    }
                } else {
                    me.setState({
                        showUsersToUnenroll: false
                    },
                    function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText:
                            S.getLocaleText("skillDetailedView.removeLearners.importUserAlert")})
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                if(response.errorCode==="EMPTY_EXCEL"){
                    Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
                    return
                }
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });

    },

    getInvalidUsersFromResult (resultUsers) {
        let invalidUsers = [];
        resultUsers.forEach(user => {
            if (user?.reasonCode === Skilltron.model.User.UserStatus.INACTIVE || user?.reasonCode === Skilltron.model.User.UserStatus.LOCKED) {
                user.reason = getInvalidUserReason(user?.reasonCode);
                invalidUsers.push(user)
            }
        });
        return invalidUsers;
    },

    mapSelectedUsers:function (selectedUsers) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: !!me.props.isNavigatedFromTrainerSkillsViewV2 
                  ? S.getLocaleText("skillDetailedView.addLearners.pureSkillSaveInProgress", null, selectedUsers.length).format(selectedUsers.length)
                  : S.getLocaleText("skillDetailedView.addLearners.saveInProgress", null, selectedUsers.length).format(selectedUsers.length)
        });
        var usersToImport = [];
        var usersGroupedOnRoles = selectedUsers.groupBy(function (item) {
            return item.roleName;
        });
        usersGroupedOnRoles.forEach(function (item,index) {
            var role = JSON.parse(item.key);
            if(item.values.length>0) {
                var newLearnerIds = item.values.map(function (learner) {
                    return parseInt(learner.userId);
                });
                var learnersToAdd = {
                    skillId: me.props.skillId,
                    learnerIds: newLearnerIds,
                    userContext: item.values[0].contexts,
                    userRoleName: role,
                    isSkillDrivenEnrolment: true,
                };
            }
            usersToImport.push(learnersToAdd);
        });

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapUserstoSkillFromImport"),
            parameterString: JSON.stringify(usersToImport),
            callback: function (data) {
                me.props.setRefreshSkill({refreshSkill: true});
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedSkillRoleForUserAddition: null,
                    usersForImport:[]
                }, me.showLoadingSpinnerAndGetRole());
            }
        });
        saveNewLearnersOperation.submitRequest();

    },

    isUserDeletable: function (user) {
        var canManageUsers = (this.props.user.skillPermissions !== null && this.props.user.canManageSkillUsers());
        var canDeleteUser = canManageUsers && (user.userId !== this.props.user.userId);
            if (user.participationLog) {
                var participationLog = JSON.parse(user.participationLog);
                canDeleteUser = (canDeleteUser && participationLog.attendance === 0) ? false : canDeleteUser;
            }

        return canDeleteUser;
    },

    getUsersToDelete: function (selectedUsers) {
        var userIds=[];
        selectedUsers.forEach(function (user) {
                if (this.isUserDeletable(user)) {
                    userIds.push({userId: user.userId, userRoleName: user.roleName});
                }
        }, this);
        return  userIds;
    },

    unmapSelectedUsers:function (selectedUsers) {
        var me = this;
        var usersToUnenroll = [];
        usersToUnenroll = this.getUsersToDelete(selectedUsers);


        var notDeletableUsers = [];
        if(usersToUnenroll.length > 0){
            selectedUsers.forEach(function (sUser) {
                var notDeletableUser = usersToUnenroll.find(function(user){
                    return (user.userId == sUser.userId)
                });
                if(!notDeletableUser)
                    notDeletableUsers.push(sUser);
            });
        }
        else{
            selectedUsers.forEach(function(user){
                notDeletableUsers.push(user);
            });
        }

        var params = {
            skillId: me.props.skillId,
            users: usersToUnenroll
        }

        Skilltron.app.AppHelper.showLoadingMask({
            text: !!me.props.isNavigatedFromTrainerSkillsViewV2 
                   ? S.getLocaleText("skillDetailedView.removeLearners.pureSkillSaveInProgress", null, usersToUnenroll.length).format(usersToUnenroll.length)
                   : S.getLocaleText("skillDetailedView.removeLearners.saveInProgress", null, usersToUnenroll.length).format(usersToUnenroll.length)
        });

        var saveRemoveLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/unmapParticipantsFromSkillAsynch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(params),
            callback: function (data) {
                me.props.setRefreshSkill({refreshSkill: true});
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                result.forEach(function (user) {
                    var isUserPresent = notDeletableUsers.find(function (cUser) {
                        return user.userId === cUser.userId;
                    });
                    if(!isUserPresent) {
                        var currentUser = null;
                        currentUser = selectedUsers.find(function (cUser) {
                            return user.userId === cUser.userId;
                        });
                        if(currentUser)
                        {
                            currentUser.errorCode = user.errorCode;
                        }
                        notDeletableUsers.push(currentUser);
                    }
                });

                me.setState({
                     usersToUnenroll:[],
                     selectedUsersToUnenroll: selectedUsers,
                     notDeletableUsers: notDeletableUsers,
                     showUsersNotDeletedView: notDeletableUsers.length > 0 ? true : false,
                     isDeletionInBackground: usersToUnenroll.length > 0,
                     showUnmappingDoneInBackgroundMessage: notDeletableUsers.length === 0 &&  usersToUnenroll.length > 0
                }, function() {
                    if(me.state.notDeletableUsers.length === 0 && !me.state.showUnmappingDoneInBackgroundMessage) {
                        me.showLoadingSpinnerAndGetRole()
                    }
                });
            }
        });
        saveRemoveLearnersOperation.submitRequest();

    },

    renderUsersNotDeletedAlert: function () {
        if(this.state.showUsersNotDeletedView) {
            var currentUser = this.state.selectedUsersToUnenroll.find(function (user) {
                return user.userId === this.state.notDeletableUsers[0].userId;
            },this);
            var deletionMsgs = getDeletionMessage(this.props.isNavigatedFromTrainerSkillsViewV2);
            var authorDeletionMsg = deletionMsgs.authorDeletionMsg;
            var userDeletionMsg = deletionMsgs.userDeletionMsg;
            var errorMessage =currentUser.errorCode == Skilltron.model.SkillUsersManagementErrorTypes.SKILL_AUTHOR_DETECTED ? authorDeletionMsg : userDeletionMsg;
            return (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()} ctrCls={"full-app-overlay"}>
                        <div className={"bulk-unenroll-users-not-deleted-ctr"}>
                            <div className={"heading"}>
                                <AppIcon iconCls="icon-alert" />
                                {errorMessage}
                            </div>
                            <div className={"users-detail"}>
                                <SkilltronUI.util.SkillUserListItem  user = {currentUser}
                                                                     key = {"user-{0}".format(currentUser.userId)}
                                                                     showRoleNameForUser = {this.props.showRoleNameForUser}/>
                            </div>
                            <div className={"buttons-ctr"}>
                                {this.state.notDeletableUsers.length > 1 ? <AppButton buttonCls="action"
                                           buttonLabel={S.getLocaleText("skillDetailedView.skipAll")}
                                           clickHandler={this.skipAllUsers}/> : ""}
                                <AppButton buttonCls="action"
                                           buttonLabel={S.getLocaleText("skillDetailedView.skip")}
                                           clickHandler={this.skipCurrentUser.bind(null,currentUser)}/>
                            </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    renderDeletionInBGMsg: function () {
      if(this.state.showUnmappingDoneInBackgroundMessage) {
          return <SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()} ctrCls={"full-app-overlay"}>
                      <div className={"bulk-unenroll-user-bg-delete"}>
                          <div className={"heading"}>
                              <AppIcon iconCls="icon-alert" />
                              {S.getLocaleText("skillDetailedView.userDeletionInBackgroundMsg")}
                          </div>
                          <div className={"buttons-ctr"}>
                              <AppButton buttonCls="action"
                                         buttonLabel={"common.okayButton"}
                                         clickHandler={this.closeBGMsg}/>
                          </div>
                      </div>
                </SkilltronUI.util.LocalizedOverlay>
      }
    },

    closeBGMsg: function () {
        var me = this;
      this.setState({
          showUnmappingDoneInBackgroundMessage: false,
          isDeletionInBackground:false
      },function () {
          me.showLoadingSpinnerAndGetRole();
      })
    },

    skipAllUsers: function () {
        var me = this;
        this.setState({
            notDeletableUsers : [],
            showUnmappingDoneInBackgroundMessage : this.state.isDeletionInBackground,
            showUsersNotDeletedView : false
        },function(){
            if(!me.state.showUnmappingDoneInBackgroundMessage) {
                me.showLoadingSpinnerAndGetRole();
            }
        });
    },

    skipCurrentUser: function (currentUser) {
        var me = this;
        var users = this.state.notDeletableUsers;

        users.findAndRemove(function (user) {
                                return user.userId === currentUser.userId
                            });
        this.setState({
            notDeletableUsers : users,
            showUsersNotDeletedView : users.length > 0 ? true : false,
            showUnmappingDoneInBackgroundMessage : users.length === 0 && this.state.isDeletionInBackground,
        },function(){
            if(this.state.notDeletableUsers.length === 0 && !this.state.showUnmappingDoneInBackgroundMessage) {
                me.showLoadingSpinnerAndGetRole();
            }
        });
    },
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data))
})

SkilltronUI.view.skilldetail.SkillUserManagementView = connect(null, mapDispatchToProps)(SkillUserManagementView);

