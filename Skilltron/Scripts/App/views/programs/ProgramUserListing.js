Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramsUserListing = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number.isRequired,
        closeHandler: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            closeHandler: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            profileDocumentLink: "",
            profileUrl: "",
            userListing: null
        };
    },

    componentDidMount: function () {
        var me = this;
        var getProgramsUserListing = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getAllUsersUnderProgram/{0}"
                .format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var userListing = JSON.parse(responseText);
                me.setState({
                    loadingState: userListing.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    userListing: userListing
                });
            }
        });
        getProgramsUserListing.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("programsView.userListing.fetchingMessage");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (<div className={this.props.ctrCls}>
            <div className="user-group-listing">
                <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                           buttonCls="overlay-close"/>
                <div className="center-message text-center">
                    {S.getLocaleText("programsView.userListing.noUsers")}
                </div>
            </div>
        </div>);
    },

    showData: function () {
        var userListingItems = [];
        var userListingGroup = this.state.userListing.groupBy(function (item) {
            return item.roleName;
        });

        userListingGroup.forEach(function (itemGroup, index) {
            userListingItems.push(
                <div key={index} className="user-role-group">
                    <div className="role-name">{itemGroup.values[0].roleName}</div>
                    <SkilltronUI.util.UserListingWidget userList={itemGroup.values}
                                                        userSelectHandler={this.showUserProfileDocument}
                                                        canDeleteUser={false}
                                                        canSelectUser={true}/>
                </div>);
        }, this);

        var userProfileDisplay = "", ctrCls = this.props.ctrCls;
        if (this.state.profileDocumentLink !== "") {
            ctrCls += " user-split-view";
            userProfileDisplay =
                <SkilltronUI.util.UserProfileDocumentViewer closeHandler={this.closeUserProfileDocument}
                                                            documentLink={this.state.profileDocumentLink}/>
        }

        return (
            <div className={ctrCls}>
                <div className="user-group-listing">
                    <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                               buttonCls="overlay-close"/>
                    {userListingItems}
                </div>
                {userProfileDisplay}
            </div>);
    },

    showUserProfileDocument: function (user) {
        if (user.profileDocumentLink) {
            var isFileUrl = Skilltron.app.SimpleFileHelper.isFileUrl(user.profileUrl);
            if (isFileUrl) {
                this.setState({
                    profileDocumentLink: user.profileDocumentLink,
                    profileUrl: user.profileUrl
                });
            } else {
                window.open(user.profileUrl);
            }
        } else if (this.state.profileDocumentLink) {
            this.setState({
                profileDocumentLink: "",
                profileUrl: ""
            });
        }
    },

    closeUserProfileDocument: function () {
        this.setState({
            profileDocumentLink: "",
            profileUrl: ""
        });
    }
});