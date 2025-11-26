Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.SkillUserDetailItem = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object,
        currentUserId:  React.PropTypes.number.isRequired,
        canDeleteUser: React.PropTypes.bool,
        onDelete: React.PropTypes.func,
        isDeleteDisabled: React.PropTypes.bool,
        roleName: React.PropTypes.string,
        usersWithAllDetails: React.PropTypes.array,
        onUserDetailFetched: React.PropTypes.func,
        showRoleNameForUser: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            user:{},
            canDeleteUser: true,
            onDelete: Utils.emptyFn,
            onUserDetailFetched:  Utils.emptyFn,
            usersWithAllDetails: [],
            isDeleteDisabled: true,
            roleName:"",
            showRoleNameForUser: false
        }
    },

    componentDidMount: function () {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        },this.getUserDetails.bind(null,this.props.currentUserId,this.props.roleName));
    },

    getInitialState: function () {
        return {
            currentUser: null
        };
    },

    showData: function () {
        return this.renderUserDetails();
    },

    showFetchingMessage: function () {
        return this.renderUserDetails();
    },

    showEmptyData: function () {
        return null
    },

    renderUserDetails: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var currentUser = isLoading ? this.getMockData() : this.state.currentUser;

        var nameChar = currentUser.profilePic == null ? Skilltron.model.User.getProfileAlias(currentUser.userFullName) : "";
        var profilePic = Skilltron.app.SimpleFileHelper.getThumbnailUrl(currentUser.profilePic == null ? Skilltron.model.User.GENERIC_USER_IMAGE : currentUser.profilePic);
        var metaDetails = [];
        var managers = [];
        currentUser.organizationalMetaDataFields.forEach(function (item, index) {
                metaDetails.push(
                    <div className={"user-meta field {0}".format(isLoading ? "show-loading-placeholder" : "")} key={item.fieldValue + "" + index}>
                        <span className={"user-meta-label"}>{item.fieldName}</span>
                        <span className={"user-meta-value"}>{item.fieldValue || "-"}</span>
                    </div>);
        });
        currentUser.managers.forEach(function (item, index) {
            managers.push(<div className={"user-meta "} key={item.userFullName + "" + index}>
                <AppIcon iconCls="icon-user"/>
                <div className={"{0}".format(isLoading ? "show-loading-placeholder" : "")}>{item.userFullName}</div>
            </div>)
        });
        return (
            <div className={"user {0}".format(isLoading ? "loading-view" : "")}>
                <div className={"skill-user-listing-item skill-user-thumbnail-list "}
                     key={"user-{0}".format(currentUser.userId)}>
                    {currentUser.profilePic == null ? <div className="round-thumbnail">
                            <div className={"thumbnail-name {0}".format(isLoading ? "show-loading-placeholder" : "")}>
                                {nameChar}
                            </div>
                        </div> :
                        <div className="round-thumbnail large-thumbnail"
                             style={{backgroundImage: "url({0})".format(profilePic)}}/>}
                    <div className={"user-details"}>
                        <div className={"user-name {0}".format(isLoading ? "show-loading-placeholder" : "")}>{currentUser.userFullName}</div>
                        {this.props.showRoleNameForUser ? <div>{currentUser.roleName}</div> : ""}
                    </div>
                </div>
                <div className={"user-btn-ctr"}>
                    {this.props.canDeleteUser ? <AppButton buttonLabel={S.getLocaleText("common.delete")}
                                                           disabled={this.props.isDeleteDisabled}
                                                           clickHandler={this.props.onDelete}
                                                           buttonCls ={"{0}".format(isLoading ? "show-loading-placeholder" : "")}
                    />:""}
                    { this.props.isDeleteDisabled && this.props.canDeleteUser ?
                        <div className={"info-ctr"}> <AppIcon isNewIcon = {true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/> <div className={"info-text"}> {S.getLocaleText("skillDetailedView.userDeletionWarning")}</div> </div> :""
                    }
                </div>
                <div className={"user-meta-details "}>
                    {metaDetails}
                    {currentUser.email ?
                        <div className={"user-meta field {0}".format(isLoading ? "show-loading-placeholder" : "")}>
                            <span className={"user-meta-label"}>{S.getLocaleText("common.email") || "-"}</span>
                            <span className={"user-meta-value"}>{currentUser.email}</span>
                        </div> : ""}
                    {managers}
                </div>
            </div>);
    },

/*    getUserDetails: function (userId,roleName) {
        var me = this;
        var selectedUsers = this.state.selectedUsers;
        var getUserDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/usermanagement/getUserDetails?inputUserId={0}"
                .format(userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var user = JSON.parse(data);
                user.roleName = roleName;
                if (me.state.isMultiSelectEnabled) {
                    selectedUsers.unshift(user);
                } else {
                    selectedUsers[0] = user;
                }
                me.setState({
                    selectedUsers: selectedUsers,
                    userDetails: user
                });
            }
        });
        getUserDetails.submitRequest();
    },*/

    getUserDetails: function (userId,roleName) {
        var me = this;
        var currentUser = this.props.usersWithAllDetails.find(function (user) {
            return user.userId === userId
        });
        if(currentUser) {
            currentUser.roleName = roleName;
            me.setState({
                currentUser: currentUser,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        } else {
            var getUserDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/usermanagement/getUserDetails?inputUserId={0}"
                    .format(userId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var user = JSON.parse(data);
                    user.roleName = roleName;
                    me.setState({
                        currentUser: user,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    },me.props.onUserDetailFetched.bind(null,user));
                }
            });
            getUserDetails.submitRequest();
        }
    },

    getMockData: function() {
        var mockUser = {
            profilePic: null,
            userFullName : "User FullName",
            managers: [{
                userFullName: "Reporting Manager1"
            },{
                userFullName: "Reporting Manager2"
            },{
                userFullName: "Reporting Manager3"
            }],
            organizationalMetaDataFields: [
                {
                    fieldValue : "User Defined 1"
                },{
                    fieldValue : "User Defined 2"
                },{
                    fieldValue : "User Defined 3"
                }
            ],
            userId: 0
        };
        return mockUser;
    }

});