Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.UserListItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userItem: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        userDeleteHandler: React.PropTypes.func,
        userSelectHandler: React.PropTypes.func,
        canDeleteUser: React.PropTypes.bool,
        canSelectUser: React.PropTypes.bool,
        currentDeletingItem: React.PropTypes.object,
        canMoveUser: React.PropTypes.bool,
        showMoveBtn: React.PropTypes.bool,
        showChangeBtn: React.PropTypes.bool,
        changeHandler: React.PropTypes.func,
        userMoveConfirmationMsg: React.PropTypes.string,
        userMoveHandler: React.PropTypes.func,
        enableHover: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            user: null,
            canMoveUser: false,
            userMoveHandler: Utils.emptyFn,
            showMoveBtn: false,
            userMoveConfirmationMsg: "",
            enableHover: false
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            userToDelete: null,
            userToMove: null,
            showMoveConfirmation: false
        }
    },

    render: function () {
        var profilePic = Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.props.userItem.profilePic == null ? Skilltron.model.User.GENERIC_USER_IMAGE : this.props.userItem.profilePic);
        var nameChar = this.props.userItem.profilePic == null ? Skilltron.model.User.getProfileAlias(this.props.userItem.userFullName) : "";
        var mode = (typeof this.props.userItem.participantMode !== "undefined") ? this.props.userItem.participantMode : "";
        var participantId = this.props.userItem.userId;
        const selectableCls = this.props.canSelectUser ? "selectable" : "";
        const movableCls = this.props.canMoveUser ? "user-draggable" : "";
        const noHoverCls = this.props.enableHover ? "" : "no-hover";
        var inActiveCls = "", attrs = {};
        var userMetaFields =  [
            <div className="user-metadata" key={0}>{ this.props.userItem.metadata_0}</div>,
            <div className="user-metadata" key={1}>{this.props.userItem.metadata_1}</div>
        ];
        if (this.props.userItem.metadata_1 === "Invitation Rejected") {
            inActiveCls = "inactive-user";
        }
        if (Number(this.props.userItem.userStatus) === Skilltron.model.User.UserStatus.INACTIVE || this.props.userItem.userStatus === Skilltron.model.User.getUserStatus(Skilltron.model.User.UserStatus.INACTIVE)) {
            inActiveCls = "inactive-user";
            attrs.title = S.getLocaleText("common.inActiveUserTitle");
        }
        if (this.props.user) { // when a consumer does not pass this in
            var udfConfig = this.props.user.getLeaderboardConfiguration();
            if (udfConfig && (typeof udfConfig.userCardProps !== "undefined")) {
                var userMetaFieldsPerConfig = [], key = 0;
                if (udfConfig.userCardProps.userProps && udfConfig.userCardProps.userProps.length > 0) {
                    udfConfig.userCardProps.userProps.forEach(function (userProp) {
                        if (this.props.userItem[userProp]) {
                            userMetaFieldsPerConfig.push(
                                <div className="user-metadata" key={key++}>{this.props.userItem[userProp]}</div>);
                        }
                    }, this);
                }
                if (udfConfig.userCardProps.fieldIds && udfConfig.userCardProps.fieldIds.length > 0) {
                    userMetaFields = udfConfig.userCardProps.fieldIds.map(function (fieldId) {
                        var field = (this.props.userItem.userDefinedFields || []).find(function (udf) {
                            return udf.fieldId === fieldId;
                        });
                        if (field) {
                            userMetaFieldsPerConfig.push(
                                <div className="user-metadata" key={key++}>{field.fieldValue}</div>);
                        }
                    }, this);
                }
                if (userMetaFieldsPerConfig.length > 0) {
                    userMetaFields = userMetaFieldsPerConfig;
                }
            }
        }

        return (
            <div
                className={`user-listing-item ${noHoverCls} user-thumbnail-list ${selectableCls} ${movableCls} ${inActiveCls}`}
                key={"user-{0}".format(this.props.userItem.userId)}
                onClick={this.onUserSelectHandler.bind(this, this.props.userItem)} data-mode={mode}
                data-placement="auto-right" title={this.props.userItem.email}
                data-userId={participantId} {...attrs}>
                {this.props.userItem.profilePic == null ? <div className="round-thumbnail large-thumbnail">
                        <div className="thumbnail-name">
                            {nameChar}
                        </div>
                    </div> :
                    <div className="round-thumbnail large-thumbnail" style={{backgroundImage: "url({0})".format(profilePic)}} />}
                <div className="user-details">
                    <div className="user-name" title={this.props.userItem.userFullName}>{this.props.userItem.userFullName}</div>
                    {(inActiveCls && this.props.userItem.metadata_1 !== "Invitation Rejected")?"({0})".format(S.getLocaleText("admin.userAdministration.userManipulationScreen.inactive")):""}
                    {userMetaFields}
                </div>
                {this.props.showMoveBtn ? <AppButton buttonCls="user-move-btn" buttonIconCls="icon-share"
                                                     buttonData={this.props.userItem}
                                                     clickHandler={this.displayMoveConfirmation}/> : ""}
                {this.props.showChangeBtn ?
                    <AppButton buttonCls="user-batch-move-btn" buttonIconCls="icon-importnexport"
                               buttonData={this.props.userItem}
                               clickHandler={this.props.changeHandler}/> : ""}
                {!this.props.canDeleteUser ? "" : (
                    <AppButton buttonCls="user-delete-btn deletion-icon" buttonIconCls="icon-trash"
                               disabled={this.props.currentDeletingItem != null} buttonData={this.props.userItem}
                               clickHandler={this.displayDeleteConfirmation}/>)
                }
                {/*{!this.props.canMoveUser ? "" : <AppButton buttonCls="move-icon" buttonIconCls="icon-drag"/>}*/}
                {this.showDeleteConfirmation(this.props.userItem)}
                {this.showDeletingMessage(this.props.userItem)}
                {this.showMoveConfirmation(this.props.userItem)}
            </div>);
    },

    showDeletingMessage: function (user) {
        if (this.props.currentDeletingItem == null || user.userId !== this.props.currentDeletingItem.userId) {
            return "";
        }

        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="module-buttons-container">
                    <div className="heading-text">{S.getLocaleText("widgets.userListItem.removeUserInProgress")}</div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    showDeleteConfirmation: function (user) {
        var toDisplay = "";
        if (this.state.showDeleteConfirmation && user.userId === this.state.userToDelete.userId) {
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="confirmation-alert">
                        <div className="module-buttons-container">
                            <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                            <AppButton buttonLabel="common.yesButton" buttonCls="text-uppercase"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.proceedToUserDeletion}/>
                            <AppButton buttonLabel="common.noButton" buttonCls="negative-button text-uppercase"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.cancelDeleteUser}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },


    showMoveConfirmation: function (user) {
        var toDisplay = "";
        if (this.state.showMoveConfirmation && user.userId === this.state.userToMove.userId) {
            toDisplay = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{this.props.userMoveConfirmationMsg}</div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedToMoveUser}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelMoveUser}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        return toDisplay;
    },

    displayDeleteConfirmation: function (e, user) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true,
            userToDelete: user
        });
    },

    displayMoveConfirmation: function (e, user) {
        e.stopPropagation();
        this.setState({
            showMoveConfirmation: true,
            userToMove: user
        });
    },

    proceedToUserDeletion: function (e) {
        var user = this.state.userToDelete;
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false,
            userToDelete: null
        }, function () {
            this.props.userDeleteHandler(user);
        });
    },

    proceedToMoveUser: function (e) {
        var user = this.state.userToMove;
        e.stopPropagation();
        this.setState({
            showMoveConfirmation: false,
            userToMove: null
        }, function () {
            this.props.userMoveHandler(user.participantMode, user.participantId);
        });
    },

    cancelMoveUser: function (e) {
        e.stopPropagation();
        this.setState({
            showMoveConfirmation: false,
            userToMove: null
        });
    },

    cancelDeleteUser: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false,
            userToDelete: null
        });
    },

    onUserSelectHandler: function (user) {
        if (this.props.canSelectUser) {
            this.props.userSelectHandler(user);
        }
    }
});
