import getDeletionMessage from "../../../../helpers/SkillUserHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.SkillUserListingWidget = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        roleName: React.PropTypes.string,
        user: React.PropTypes.object,
        skillId: React.PropTypes.number,
        showSelectedUserDetails: React.PropTypes.bool,
        onFilter: React.PropTypes.func,
        headerLabel: React.PropTypes.string,
        isDeletable: React.PropTypes.bool,
        isMovable: React.PropTypes.bool,
        showRoleNameForUser: React.PropTypes.bool,
        showUserdetails: React.PropTypes.bool,
        onDelete: React.PropTypes.func,
        onMove: React.PropTypes.func,
        canDeleteSelf: React.PropTypes.bool,
        userCount: React.PropTypes.number,
        onUnmapUsers: React.PropTypes.func,
        onAddUsersToCurrentRole: React.PropTypes.func,
        isEditable: React.PropTypes.bool,
        isNavigatedFromTrainerSkillsViewV2: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            roleName: "",
            showSelectedUserDetails: false,
            onFilter: Utils.emptyFn,
            headerLabel: "",
            isDeletable: true,
            isMovable: false,
            showRoleNameForUser: false,
            showUserdetails: false,
            onDelete: Utils.emptyFn,
            onMove: Utils.emptyFn,
            canDeleteSelf: false,
            userCount:0,
            onUnmapUsers: Utils.emptyFn,
            onAddUsersToCurrentRole: Utils.emptyFn,
            isEditable: true,
            isNavigatedFromTrainerSkillsViewV2: false
        }
    },

    getInitialState: function () {
        return {
            users: [],
            isMultiSelectEnabled: false,
            isMultiSelectCheckBoxEnabled: false,
            selectedUsers: [],
            searchText: "",
            searchCount: 0,
            notDeletableUsers: [],
            searchData: {},
            showUsersNotDeletedView: false,
            usersWithAllDetails: [],
            isAllUserSelected: false,
            selectedUserIds: [],
            isDeleteDisabled: false,
            isAllExistingUsersSelected: false,
            showUnmappingDoneInBackgroundMessage: false,
            isDeletionInBackground:false
        };
    },

    componentDidMount: function () {
        this.getUsersUnderRole(this.props.roleName, false);
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.roleName !== nextProps.roleName) {
            this.setState({
                searchText:"",
                users: [],
                selectedUsers: [],
                notDeletableUsers:[],
                selectedUserIds:[],
                usersWithAllDetails: [],
                offset:0,
                currentUser: null,
                isAllUserSelected:false,
                isAllExistingUsersSelected: false,
                isMultiSelectEnabled: false,
                isMultiSelectCheckBoxEnabled: false,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            },this.getUsersUnderRole.bind(null,nextProps.roleName, false))
        }
    },

    getUsersUnderRole: function(role) {
        this.setState({
            fetchingInProgress: true,
        });

        var me = this;
/*        var apiUrl = "api/usermanagement/getUsersUnderRole";
        var parameters = {
            skillId: this.props.skillId,
            roleName: role || "",
            limit: 50,
            offset: this.state.offset,
            searchText: this.state.searchText || "",
        }
        var url = this.bindParametersWithUrl(apiUrl, parameters);*/
        var getUsersUnderRole = new Heuristix.AjaxCaller({
            serviceUrl: me.getUsersUnderRoleUrl(role,true),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var response = JSON.parse(data);
                var users = [];
                var selectedUsers = me.state.isAllExistingUsersSelected ? [] :  me.state.selectedUsers;
                var notDeletableUsers = me.state.notDeletableUsers;
                users = users.concat(me.state.users);
                var searchCount = response.searchCount;
                if(role) {
                    response.userDetails.forEach(function (item) {
                        item.roleName = role
                    });
                }
                users = users.concat(response.userDetails);
                if(me.state.isAllExistingUsersSelected) {
                    users.forEach(function (user) {
                        user.isSelected = true;
                        selectedUsers.push(user);
                        if(!me.isUserDeletable(user)) {
                            notDeletableUsers.push(user);
                        }
                    })
                }
                var isAllUserSelected = false;
                if((me.state.selectedUsers.length === users.length || me.state.isAllExistingUsersSelected) && searchCount !== 0) {
                    isAllUserSelected = true;
                }
                var isMultiSelectCheckBoxEnabled = ((selectedUsers.length > 1 || me.state.isMultiSelectCheckBoxEnabled) && !isAllUserSelected)
                me.setState({
                    totalCount: response.totalCount,
                    fetchingInProgress: false,
                    loadingState: response.userDetails.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    users: users,
                    offset:users.length,
                    selectedUsers:selectedUsers,
                    notDeletableUsers:notDeletableUsers,
                    searchCount: searchCount,
                    isAllUserSelected: isAllUserSelected,
                    isMultiSelectCheckBoxEnabled: isMultiSelectCheckBoxEnabled,
                    isMultiSelectEnabled: isMultiSelectCheckBoxEnabled || isAllUserSelected,
                    usersWithAllDetails: []
                });
            }
        });
        getUsersUnderRole.submitRequest();
    },

    showData: function () {
        var userListing = [];
        this.state.users.forEach(function (item, index) {

            userListing.push(
                <SkilltronUI.util.SkillUserListItem  user = {item}
                                    key = {"user-{0}".format(item.userId)}
                                    showRoleNameForUser = {this.props.showRoleNameForUser}
                                    clickHander = {this.selectUnselectUser.bind(null, index)}/>
            )
        }, this);

        var currentUser = this.state.currentUser;

        var currentUserData = "";
        var buttonsCtr = [];
        if (currentUser) {

            currentUserData = <SkilltronUI.util.SkillUserDetailItem key={currentUser.userId}
                                                                    user = {this.props.user}
                                                                    currentUserId = {currentUser.userId}
                                                                    canDeleteUser = {!this.state.isMultiSelectEnabled && this.props.isEditable}
                                                                    onDelete = {this.showDeleteConfirmation}
                                                                    isDeleteDisabled = {!this.isUserDeletable(currentUser)}
                                                                    roleName = {this.props.roleName}
                                                                    usersWithAllDetails = {this.state.usersWithAllDetails}
                                                                    onUserDetailFetched={this.saveUserDetails}
                                                                    showRoleNameForUser = {this.props.showRoleNameForUser}
                                                                    />

            buttonsCtr.push(
                <AppButton buttonCls={"close-btn"} clickHandler={this.unSelectCurrentUser} buttonIconCls="corp-close-icon" isNewIcon={true}/>
            );

            var currentuserIndex = this.state.selectedUsers.findIndex(function (item) {
                return this.state.currentUser.userId === item.userId;
            }, this);

            if (currentuserIndex > 0) {
                buttonsCtr.push(
                    <AppButton buttonIconCls="icon-right-chevron" buttonCls={"skill-user-nav left-arrow"}
                               clickHandler={this.showNextuser}
                    />
                );
            }

            if (currentuserIndex < this.state.selectedUsers.length - 1) {
                buttonsCtr.push(
                    <AppButton buttonIconCls="icon-right-chevron" buttonCls={"skill-user-nav right-arrow"}
                               clickHandler={this.showPrevioususer}
                    />
                );
            }
        }


        return <div className={"skill-user-listing-ctr"}>
            {this.getHeaderSection()}
            {this.renderSelectAllMessageCtr()}
            <div
                className={"user-listing-ctr {0}".format(this.state.selectedUsers.length > 0 ? "slide-in" : "slide-out")}>
                <div className={"user-listing"} onScroll={this.onUserScroll}>
                    <Scrollbars>
                        <div className={"user-listing-left-pane"}>
                            {userListing}
                            {this.renderScrollLoadingSpinner()}
                        </div>
                    </Scrollbars>
                </div>
                <div className={"user-details-container"}>
                    <Scrollbars>
                        <div className={"user-alldetails"}>
                            <div className={"skill-user-details"}>
                                {currentUserData}
                            </div>
                            {buttonsCtr}
                        </div>
                    </Scrollbars>
                </div>
            </div>
            {this.renderDeleteConfirmation()}
            {this.renderUsersNotDeletedAlert()}
            {this.renderDeletionInBGMsg()}
        </div>
    },

    saveUserDetails: function (user) {
        this.state.usersWithAllDetails.push(user);
    },

    onUserScroll: function () {
        if (!this.state.fetchingInProgress && this.state.users.length < this.getCountChecker()) {
            this.getUsersUnderRole(this.props.roleName);
        }
    },

    getCountChecker: function () {
            return this.state.searchCount;
    },

    showFetchingMessage: function () {
        return (<div className={"skill-user-listing-ctr"}>
            {this.getHeaderSection()}
            <div className={"user-listing-ctr fetching-ctr"}>
                <div className="animated-spinner-2"/>
                <div>{S.getLocaleText("skillDetailedView.fetchingUserList")}</div>
            </div>
        </div>);
    },

    showEmptyData: function () {
        return (<div className={"skill-user-listing-ctr"}>
            {this.getHeaderSection()}
            <div className={"user-listing-ctr fetching-ctr"}>
                <div>{S.getLocaleText("skillDetailedView.noUsermapped").format(this.props.roleName === "" ? S.getLocaleText("common.all") : this.props.roleName)}</div>
            </div>
        </div>);
    },

    renderSearchForm: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var additionalUserFilters = [{
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("widgets.userSelectionWidget.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions()
        }];
        return <SkilltronUI.util.UserSearchFilter key="analytics-user-search-filter"
                                                  isSearchInProgress={isLoading}
                                                  onSearch={this.onSearch}
                                                  additionalUserFilters={additionalUserFilters}
                                                  toIncludeTeamFilter={true}
                                                  user={this.props.user}/>;
    },

    renderSelectAllMessageCtr: function () {
        if((this.state.selectedUsers.length === this.state.users.length || this.state.selectedUserIds.length === this.state.searchCount) && this.state.isAllUserSelected) {
            var allUsersSelected = (this.state.users.length === this.getCountChecker() || this.state.isAllExistingUsersSelected);
            var msg = "";
            if (allUsersSelected) {
                msg = S.getLocaleText("widgets.userSelectionWidget.allUsersSelected", true, this.state.selectedUsers.length).format(this.state.searchCount);
            }
            else {
                msg = S.getLocaleText("widgets.userSelectionWidget.currentPageSelectedUser", true, this.state.selectedUsers.length).format(this.state.selectedUsers.length);
            }

            return <div className="all-selected-users-ctr">
                <span className="message-text">{msg}</span>
                <span className="clickable"
                      onClick={!allUsersSelected ? this.selectAllExistingUsers : this.toggleAllRowsSelection.bind(null, false)}>{allUsersSelected ? S.getLocaleText("widgets.userSelectionWidget.clearSelection") : S.getLocaleText("widgets.userSelectionWidget.selectAllUsers").format(this.state.searchCount)}</span>
            </div>
        }
        return "";
    },

    selectAllExistingUsers: function () {
        if(this.state.searchCount > this.state.users.length) {
            this.setState({
                isAllExistingUsersSelected: true,
                isDeleteDisabled: true,
            })
            var me = this;
            var getUsersIdsUnderRole = new Heuristix.AjaxCaller({
                serviceUrl: me.getUsersUnderRoleUrl(me.props.roleName, false),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var response = JSON.parse(data);
                    var selectedUserIds = response;
                    me.setState({
                        isDeleteDisabled: false,
                        selectedUserIds: selectedUserIds
                    })
                }
            });
            getUsersIdsUnderRole.submitRequest();
        } else {
            this.setState({
                isAllExistingUsersSelected: true,
                selectedUserIds: this.state.selectedUsers,
            })
        }
    },

    submitSearchRequest: function () {
        this.setState({
            offset: 0,
            users: [],
            selectedUsers: [],
            notDeletableUsers:[],
            selectedUserIds:[],
            usersWithAllDetails: [],
            isAllUserSelected: false,
            isAllExistingUsersSelected: false,
            isMultiSelectEnabled: false,
            isMultiSelectCheckBoxEnabled: false,
            currentUser:null,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        },this.getUsersUnderRole.bind(null, this.props.roleName, true))
    },

    onSearch: function (searchData) {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return;
        }
        var me = this;
        this.setState({
            searchData: searchData,
            currentPaginationIndex: 1,
            totalCount: 0
        }, function () {
            me.submitSearchRequest();
        });
    },

    getHeaderSection: function () {
        var userCount  = this.state.searchCount;
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var addUsersToCurrentRoleBtn = (this.props.roleName !== "" && this.props.isEditable) ? <AppButton
                                                                        buttonLabel={S.getLocaleText("buzzView.sharePreferences.addColleguesButtonLabel")}
                                                                        clickHandler={this.props.onAddUsersToCurrentRole.bind(null, this.props.roleName)}
                                                                        buttonCls={"add-users-to-map"} /> : null;
        var selectedUserCount = 0;
        if(this.state.selectedUserIds.length > 0) {
            selectedUserCount = this.state.selectedUserIds.length;
        } else {
            selectedUserCount = this.state.selectedUsers.length;
        }
        var isDeleteDisabled = false;
        if(this.state.isMultiSelectEnabled) {
            isDeleteDisabled = this.state.selectedUsers.length === 0 || this.state.isDeleteDisabled;
        } else {
            isDeleteDisabled = true;
        }

        var headerLabel = this.props.headerLabel || S.getLocaleText("common.multipleUsers");

        return (
            <div className={"header-ctr"}>
                <div className={"header-leftPane"}>
                    <div className={"header-label"}>
                        <div className={"header-txt"}>{"{0} - {1}".format(headerLabel, this.props.roleName === "" ? S.getLocaleText("common.all") : this.props.roleName)}</div>
                        <div className={"result-count"}> {S.getLocaleText("skillDetailedView.showingUsersMessage").format(this.state.users.length,userCount)}</div>
                    </div>
                    <div className={"search-ctr"}>
                        {this.renderSearchForm()}
                    </div>
                    <div className={"multiSelect-ctr"}>
                        <SkilltronUI.util.Checkbox         checked={this.state.isMultiSelectCheckBoxEnabled}
                                                                                checkBoxLabel = {S.getLocaleText("skillDetailedView.selectFew").format(this.state.isMultiSelectCheckBoxEnabled ? "({0})".format(selectedUserCount): "")}
                                                                                onCheckboxChange={this.toggleMultiSelect}/>
                    </div>
                    {this.props.isEditable ? <div className={"multiSelect-ctr select-all-input"}>
                        <SkilltronUI.util.Checkbox checked={this.state.isAllUserSelected}
                                                   disabled={this.state.fetchingInProgress}
                                                   onCheckboxChange={this.toggleAllRowsSelection.bind(null,!this.state.isAllUserSelected)}/>
                        <div>{S.getLocaleText("skillDetailedView.selectAll").format(this.state.isAllUserSelected ? "({0})".format(selectedUserCount): "")}</div>
                    </div> : ""}
                    {addUsersToCurrentRoleBtn}
                    <div className={"btn-ctr {0}".format(this.props.roleName === "" ? "delete-for-all-users" : "")}>
                        <AppButton buttonCls={"refresh-btn"} buttonIconCls="corp-refresh-icon" isNewIcon={true} disabled={isLoading} clickHandler = {this.reloadData}/>
                        {this.props.isEditable ? <AppButton buttonCls={"delete-user-btn deletion-icon"} buttonIconCls="corp-trash-icon" disabled={isDeleteDisabled} clickHandler={this.showDeleteConfirmation}
                        />:""}
                    </div>
                </div>
            </div>);

    },

    reloadData: function () {
        //this.props.onRefresh();
        this.props.onUnmapUsers();
    },

    toggleMultiSelect: function () {
        var me = this;
        var isMultiSelectCheckBoxEnabled = !this.state.isMultiSelectCheckBoxEnabled;
        this.setState({
            isMultiSelectCheckBoxEnabled: isMultiSelectCheckBoxEnabled,
            isMultiSelectEnabled: isMultiSelectCheckBoxEnabled || this.state.isAllUserSelected,
            isAllExistingUsersSelected: false,
            isAllUserSelected: false,
            selectedUserIds:[]
        }, function () {
            if (!me.state.isMultiSelectEnabled) {
                var users = me.state.users
                users.forEach(function (user) {
                    user.isSelected = false;
                });
                me.setState({
                    users: users,
                    notDeletableUsers:[],
                    selectedUsers: []
                });
            } else {
                if(me.state.selectedUsers.length > 0) {
                    var currentUser = me.state.selectedUsers[0];
                    var notDeletableUsers = []
                    if (!me.isUserDeletable(currentUser)) {
                        notDeletableUsers.push(currentUser);
                    }
                    me.setState({
                        notDeletableUsers: notDeletableUsers
                    });
                }
            }
        });
    },

    toggleAllRowsSelection: function (isAllUserSelected) {
        var me = this;
        var users = me.state.users;
        var notDeletableUsers = [];
        var selectedUsers = [];
        var currentUser = null;
        if(isAllUserSelected) {
            users.forEach(function (user) {
                user.isSelected = true;
                selectedUsers.push(user);
                if(!me.isUserDeletable(user)) {
                    notDeletableUsers.push(user);
                }
            });
            currentUser = selectedUsers[0];
        } else {
            users.forEach(function (user) {
                user.isSelected = false;
            });
        }

        this.setState({
            isAllUserSelected: isAllUserSelected,
            selectedUsers:selectedUsers,
            isAllExistingUsersSelected: false,
            selectedUserIds:[],
            isMultiSelectEnabled: isAllUserSelected || this.state.isAllUserSelected,
            isMultiSelectCheckBoxEnabled : false,
            notDeletableUsers:notDeletableUsers,
            currentUser: currentUser,
            users: users
        });
    },

    selectUnselectUser: function (index) {
        var users = this.state.users;
        var selectedUsers = this.state.selectedUsers;
        var notDeletableUsers = this.state.notDeletableUsers;
        var selectedUserIds = this.state.selectedUserIds;
        var currentUser = users[index];
        if (this.state.isMultiSelectEnabled) {
            currentUser.isSelected = !currentUser.isSelected;
            if (!currentUser.isSelected) {
                var unSelectedUsers = selectedUsers.findAndRemove(function (item) {
                    return item.userId === users[index].userId;
                });

                var unSelectedUsers = notDeletableUsers.findAndRemove(function (item) {
                    return item.userId === users[index].userId;
                });

                if (selectedUsers.length > 0) {
                     currentUser = selectedUsers[selectedUsers.length - 1]
                } else {
                    currentUser = null
                }

                if(this.state.isAllExistingUsersSelected) {
                    var unSelectedUsers = selectedUserIds.findAndRemove(function (item) {
                        return item.userId === users[index].userId;
                    });
                }
            } else {
                selectedUsers.push(currentUser);
                if(!this.isUserDeletable(currentUser)) {
                    notDeletableUsers.push(currentUser);
                }
                if (selectedUsers.length === 1) {
                    currentUser = selectedUsers[0]
                } else {
                    currentUser = this.state.currentUser;
                }

                if(this.state.isAllExistingUsersSelected) {
                    var selectedUser = selectedUserIds.find(function (item) {
                        return item.userId === users[index].userId;
                    });
                    if(!selectedUser) {
                        selectedUserIds.push({userId:currentUser.userId,roleName:currentUser.roleName})
                    }
                }
            }

        } else {
            if (!currentUser.isSelected) {
                users.forEach(function (item, i) {
                    if (i !== index) {
                        users[i].isSelected = false;
                    }
                });
                currentUser.isSelected = !currentUser.isSelected;
                selectedUsers[0] = currentUser;
            } else {
                currentUser.isSelected = !currentUser.isSelected;
                selectedUsers = [];
                notDeletableUsers = [];
                currentUser = null;
            }
        }

        var isAllusersSelected = users.length === selectedUsers.length;
        var isMultiSelectCheckBoxEnabled = (((selectedUsers.length > 1 && users.length !== selectedUsers.length) || this.state.isMultiSelectCheckBoxEnabled) && !isAllusersSelected)
        this.setState({
            users: users,
            selectedUsers: selectedUsers,
            isAllUserSelected: isAllusersSelected,
            isMultiSelectCheckBoxEnabled: isMultiSelectCheckBoxEnabled,
            isMultiSelectEnabled: isMultiSelectCheckBoxEnabled || isAllusersSelected,
            notDeletableUsers: notDeletableUsers,
            currentUser: currentUser
        })
    },

    unSelectCurrentUser: function () {
        var currentUserIndex = this.state.users.findIndex(function (item) {
            return this.state.currentUser.userId === item.userId;
        }, this);

        this.selectUnselectUser(currentUserIndex);
    },

    showNextuser: function () {
        var currentUserIndex = this.state.selectedUsers.findIndex(function (item) {
            return this.state.currentUser.userId === item.userId;
        }, this);

        this.setState({
            currentUser: this.state.selectedUsers[currentUserIndex - 1]
        })
    },

    showPrevioususer: function () {
        var currentUserIndex = this.state.selectedUsers.findIndex(function (item) {
            return this.state.currentUser.userId === item.userId;
        }, this);

        this.setState({
            currentUser: this.state.selectedUsers[currentUserIndex + 1]
        });
    },

    bindParametersWithUrl: function (url, param) {
        var keys = Object.keys(param);
        keys.forEach(function (item, index) {
            if (index === 0) {
                url = url + "?{0}={1}".format(item, param[item])
            } else {
                url = url + "&{0}={1}".format(item, param[item])
            }
        });
        return url;
    },

    isUserDeletable: function (user) {
        var canDeleteUser = this.props.isDeletable && (this.props.canDeleteSelf || user.userId !== this.props.user.userId);
            if (user.participationLog) {
                var participationLog = JSON.parse(user.participationLog);
                canDeleteUser = (canDeleteUser && participationLog.attendance === 0) ? false : canDeleteUser;
            }
        var userRoles  = user.roleName.split(",");
            if(userRoles.length > 1){
                canDeleteUser = false;
            }
        return canDeleteUser;
    },

    unmapUserFromSkill: function () {

        this.hideDeleteConfirmation();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.unmappingUsers")
        });
        var user = this.state.currentUser;
        var me = this;
        var apiUrl = "";
        var users =[];
        if(this.state.isMultiSelectEnabled) {
            users =  this.getUsersToDelete();
        } else {
            users.push({userId:user.userId,userRoleName:user.roleName});
        }
        if(users.length > 0) {

            var param = {
                skillId:this.props.skillId,
                users: users
            }
            var apiUrl = "api/skill/unmapParticipantsFromSkill";
            if(users.length > 50) {
                apiUrl = "api/skill/unmapParticipantsFromSkillAsynch";
            }
            var removeUserOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(param),
                callback: function (data) {
                    var result = JSON.parse(data);
                        Skilltron.app.AppHelper.hideLoadingMask();
                        var notDeletableUsers = me.state.notDeletableUsers;
                        result.forEach(function (user) {
                            var isUserPresent = notDeletableUsers.find(function (cUser) {
                                return user.userId === cUser.userId;
                            });
                            if(!isUserPresent) {
                                var currentUser = null;
                                if(me.state.isAllExistingUsersSelected) {
                                    currentUser = me.state.selectedUserIds.find(function (cUser) {
                                        return user.userId === cUser.userId;
                                    })
                                } else {
                                    currentUser = me.state.users.find(function (cUser) {
                                        return user.userId === cUser.userId;
                                    })
                                }
                                if(currentUser)
                                {
                                    currentUser.errorCode = user.errorCode;
                                }
                                notDeletableUsers.push(currentUser);
                            }
                        });
                        me.setState({
                            currentUser: null,
                            selectedUsers: [],
                            selectedUserIds:[],
                            isAllExistingUsersSelected: false,
                            notDeletableUsers: notDeletableUsers,
                            showUsersNotDeletedView: notDeletableUsers.length > 0 ? true : false,
                            isDeletionInBackground: users.length > 50,
                            showUnmappingDoneInBackgroundMessage: notDeletableUsers.length === 0 &&  users.length > 50
                        }, function() {
                            if(me.state.notDeletableUsers.length === 0 && !me.state.showUnmappingDoneInBackgroundMessage) {
                                me.props.onUnmapUsers();
                            }
                        });
                }
            });
            removeUserOperation.submitRequest();
        } else {
            users = me.state.users;
            users.forEach(function (user) {
                user.isSelected = false;
            })
            me.setState({
                currentUser: null,
                selectedUsers: [],
                showUnmappingDoneInBackgroundMessage: false,
                showUsersNotDeletedView: me.state.notDeletableUsers.length > 0 ? true : false
            },function () {
                Skilltron.app.AppHelper.hideLoadingMask();
            });
        }
    },

    renderScrollLoadingSpinner: function () {
        var toRender = "";
        var countChecker = this.getCountChecker();
        if (this.state.users.length < countChecker && this.state.fetchingInProgress) {
            toRender = <SkilltronUI.util.LoadingMore />;
        }

        return toRender;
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

    renderDeleteConfirmation: function () {
        if(this.state.showDeleteConfirmation) {
            var userCount = this.state.isAllExistingUsersSelected ? this.state.selectedUserIds.length : this.state.selectedUsers.length;
            return (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()} ctrCls={"full-app-overlay"}>
                        <div className={"delete-confirmation-ctr"}>
                                <div className={"heading"}>
                                    <AppIcon iconCls="icon-alert" />
                                    {S.getLocaleText("skillDetailedView.deleteLearnersMsg").format(userCount,userCount === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"))}
                                </div>
                                <div className={"buttons-ctr"}>
                                    <AppButton buttonCls="negative-button"
                                               buttonLabel={S.getLocaleText("common.noButton")}
                                               clickHandler={this.hideDeleteConfirmation}/>
                                    <AppButton buttonCls=""
                                               buttonLabel={S.getLocaleText("common.yesButton")}
                                               clickHandler={this.unmapUserFromSkill}/>
                                </div>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    getUsersToDelete: function () {
        var userIds=[];
        var selectedUsers = !this.state.isAllExistingUsersSelected ? this.state.selectedUsers : this.state.selectedUserIds;
        selectedUsers.forEach(function (user) {
                if (this.isUserDeletable(user)) {
                    userIds.push({userId: user.userId, userRoleName: user.roleName});
                }
        }, this);
        return  userIds;
    },

    renderUsersNotDeletedAlert: function () {
        if(this.state.showUsersNotDeletedView) {
            var currentUser = this.state.users.find(function (user) {
                return user.userId === this.state.notDeletableUsers[0].userId;
            },this);
            currentUser.isSelected = false;
            var deletionMsgs = getDeletionMessage(this.props.isNavigatedFromTrainerSkillsViewV2);
            var authorDeletionMsg = deletionMsgs.authorDeletionMsg;
            var userDeletionMsg = deletionMsgs.userDeletionMsg;
            var errorMessage =currentUser.errorCode == Skilltron.model.SkillUsersManagementErrorTypes.SKILL_AUTHOR_DETECTED ? authorDeletionMsg : userDeletionMsg;
            return (<SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()} ctrCls={"full-app-overlay"}>
                        <div className={"users-not-deleted-ctr"}>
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
                                {this.state.notDeletableUsers.length > 0 ? <AppButton buttonCls="action"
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
                      <div className={"user-bg-delete"}>
                          <div className={"heading"}>
                              <AppIcon iconCls="icon-warning" />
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
          me.props.onUnmapUsers();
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
                me.props.onUnmapUsers();
            }
        });
    },

    skipCurrentUser: function (currentUser) {
        var me = this;
        var users = this.state.notDeletableUsers;

        var skippedUser =   users.findAndRemove(function (user) {
                                return user.userId === currentUser.userId
                            });
        this.setState({
            notDeletableUsers : users,
            showUsersNotDeletedView : users.length > 0 ? true : false,
            showUnmappingDoneInBackgroundMessage : users.length === 0 && this.state.isDeletionInBackground,
        },function(){
            if(me.state.notDeletableUsers.length === 0 && !me.state.showUnmappingDoneInBackgroundMessage) {
                me.props.onUnmapUsers();
            }
        });
    },


    getUsersUnderRoleUrl: function (role,details) {
        var url = Skilltron.app.AppHelper.getServerUrl("api/usermanagement/getUsersUnderRole");
        return "{0}?{1}".format(url, this.getUsersUnderRoleQueryString(role,details));
    },

    getUsersUnderRoleQueryString: function (role,details) {
        var limit = 50,
            offset = this.state.offset,
            searchData = this.state.searchData,
            params = {
                limit: details? limit : this.state.totalCount,
                skillId:this.props.skillId,
                roleName: role  || "",
                offset: details? offset : 0,
                details: details,
                firstName: searchData.firstName,
                lastName: searchData.lastName,
                userId: searchData.userId,
                email: searchData.email,
                userStatus: searchData.userStatus,
                searchString: searchData.searchString
            },
            udfFilterParams = (searchData.userFieldFilters || [])
                .reduce(function (r, c) {
                    r["udf_{0}_{1}".format(c.fieldType, c.fieldId)] = c.fieldType == 'List'
                        ? c.listItemIds.join(",")
                        : c.fieldValueSearchString;
                    return r;
                }, {});
        
        if(searchData?.teamFilters?.length){
            params.teamFilterIds = searchData.teamFilters;
        }

        params = Utils.extend(params, Utils.extend(udfFilterParams, {}));
        var queryString = Object
            .keys(params)
            .reduce(function (r, k) {
                if (typeof params[k] !== "undefined") {
                    r.push("{0}={1}".format(k, params[k]))
                }
                return r;
            }, [])
            .join('&');
        return queryString;
    },

});
