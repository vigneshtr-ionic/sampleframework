Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IDAPActivityConversationView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        idapDocument: React.PropTypes.object,
        onStateUpdate: React.PropTypes.func,
        allowedSubElements: React.PropTypes.array,
        otherUserInfo: React.PropTypes.object,
        currentConvoActivity: React.PropTypes.object,
        currentConvoActivityType: React.PropTypes.number,
        currentSkillName: React.PropTypes.string,
        onClose: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            showCommentBox: false,
            newComment: null
        };
    },

    render: function () {
        var currentActivity = this.props.currentConvoActivity;
        if (currentActivity === null)
            return "";


        var addBtn = "", markBtn = "", commentBtn = "", cancelBtn = "", commentBox = "";
        var commentBoxCls = "";
        if (!this.state.showCommentBox) {
            var idapDocument = this.props.idapDocument;
            if ((idapDocument.userId !== this.props.user.userId) && !this.state.showCommentBox && !currentActivity.statusUpdates.isComplete && idapDocument.idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED) {
                markBtn = <AppButton
                    buttonCls={"action"}
                    buttonIconCls="icon-okay"
                    buttonLabel={"Mark as Complete"}
                    clickHandler={this.showCompletionConfirmation}/>;
            }
            addBtn = <AppButton
                buttonIconCls="icon-add"
                buttonLabel={"Add an Update"}
                clickHandler={this.showCommentUpdateBox}/>;
        }
        else {
            commentBoxCls = "with-comment-box";
            commentBox = <SkilltronUI.util.ExpandingTextArea
                ctrCls={"comment-box"}
                key={this.state.newComment.timestamp}
                onChange={this.updateCurrentComment}
                value={this.state.newComment.message}
                placeholder="Type your comment..."
            />;
            commentBtn = <AppButton
                buttonCls={"action"}
                buttonIconCls="icon-okay"
                disabled={this.state.newComment.message.trim().length === 0}
                buttonLabel={"Post"}
                clickHandler={this.addComment}/>;
            cancelBtn = <AppButton
                buttonCls={"secondary-button"}
                buttonIconCls="icon-close-delete"
                buttonLabel={"common.cancelButton"}
                clickHandler={this.hideCommentUpdateBox}/>;
        }

        var convoThread = "";
        if (currentActivity.statusUpdates.messages.length > 0) {
            convoThread = currentActivity.statusUpdates.messages.map(function (message) {
                var messageCls = (message.userName === this.props.user.userName) ? "my-comment" : "other-comment";
                var messagedByName = "", profilePic = "";
                if (message.userName === this.props.user.userName) {
                    messagedByName = "{0} {1}".format(this.props.user.firstName, this.props.user.lastName);
                    profilePic = this.props.user.profilePic;
                } else {
                    var otherUser = this.props.otherUserInfo;
                    profilePic = otherUser.profilePic;
                    messagedByName = "{0} {1}".format(otherUser.firstName, otherUser.lastName)
                }

                return <div className={"message-holder user-thumbnail-list"}>
                    <div className={"message-row " + messageCls}>
                        {!profilePic ?
                            <div className="profile-thumbnail user-thumbnail clickable">
                                <div className="thumbnail-name">
                                    {Skilltron.model.User.getProfileAlias(messagedByName)}
                                </div>
                            </div> :
                            <SkilltronUI.util.SlickImage
                                ctrCls="user-thumbnail clickable"
                                imageUrl={Skilltron.app.SimpleFileHelper.getThumbnailUrl(profilePic)}/>
                        }
                        <div className={"message-section"}>
                            <div className={"message-info"}>
                                <div className={"message-by"}>
                                    {"{0}".format(messagedByName)}
                                    <div className={"commented-on"}>
                                        {moment(message.timestamp).format("D MMM, YY")}
                                    </div>
                                </div>
                            </div>
                            <div className={"message-bubble"}>
                                {message.message}
                            </div>
                        </div>
                    </div>
                </div>
            }, this);
        }


        return (<SkilltronUI.util.LocalizedOverlay ctrCls={"convo-overlay"}>
            <div className={"col-xs-5 col-xs-offset-4 no-padding convo-comment-view"}>
                <div className={"convo-heading"}>
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onClose}/>
                    <AppIcon iconCls={"icon-buzz-bubbles"} ctrCls={"convo-heading-icon"}/>
                    <div className={"heading-text"}>
                        Update Status and Comments
                    </div>
                </div>
                <div className={"convo-section " + commentBoxCls}>
                    <div className={"skill-name-heading"}>
                        {this.props.currentSkillName}
                    </div>
                    <div className={"convo-thread"}>
                        {convoThread}
                    </div>
                </div>
                {commentBox}
                <div className={"buttons-section"}>
                    {addBtn}
                    {markBtn}
                    {cancelBtn}
                    {commentBtn}
                </div>
            </div>
            {this.renderCompletionConfirmation()}
        </SkilltronUI.util.LocalizedOverlay>);
    },

    renderCompletionConfirmation: function () {
        var toRender = "";
        if (this.state.showCompletionConfirmation) {
            toRender = (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert onCancel={this.hideCompletionConfirmation}
                                                                onSubmit={this.markActivityAsCompleted}
                                                                displayIcon={false}
                                                                messageText={"This action will mark this activity as complete. Do you wish to proceed?"}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    updateCurrentComment: function (comment) {
        var message = this.state.newComment;
        message.message = comment;
        this.setState({
            newComment: message
        });
    },

    markActivityAsCompleted: function () {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedActivityCollection;
        if (this.props.currentConvoActivityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (this.props.currentConvoActivityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        }
        var selectedActivity = selectedActivityCollection.find(function (activity) {
            return activity.activityId === this.props.currentConvoActivity.activityId;
        }, this);
        selectedActivity.statusUpdates.isComplete = true;
        this.hideCompletionConfirmation();
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating information..."});
        this.props.onStateUpdate(idapDocument);
    },

    addComment: function () {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedActivityCollection;
        if (this.props.currentConvoActivityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (this.props.currentConvoActivityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        }
        var selectedActivity = selectedActivityCollection.find(function (activity) {
            return activity.activityId === this.props.currentConvoActivity.activityId;
        }, this);
        selectedActivity.statusUpdates.messages.push(this.state.newComment);
        this.notifyStatusUpdate(this.state.newComment.message);
        this.setState({
            showCommentBox: false,
            newComment: {
                userName: this.props.user.userName,
                message: "",
                timestamp: new Date().valueOf()
            }
        }, function () {
            this.props.onStateUpdate(idapDocument);
        });
    },

    notifyStatusUpdate: function (message) {
        var idapDocument = this.props.idapDocument;
        var updateStatusUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/notifyIdapStatusUpdate"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                userId: this.props.user.userId,
                receivingUserId: this.props.otherUserInfo.userId,
                userName: this.props.user.userName,
                userFullName: "{0} {1}".format(this.props.user.firstName, this.props.user.lastName),
                updatedUserType: (idapDocument.userId === this.props.user.userId) ? 1 : 2,
                statusText: " ({0}) - {1}".format(this.props.currentSkillName, message),
                idapJourneyId: idapDocument.journeyId
            }),
            callback: function (data) {

            }
        });
        updateStatusUpdateOperation.submitRequest();
    },

    showCommentUpdateBox: function () {
        this.setState({
            showCommentBox: true,
            newComment: {
                userName: this.props.user.userName,
                message: "",
                timestamp: new Date().valueOf()
            }
        });
    },

    hideCommentUpdateBox: function () {
        this.setState({
            showCommentBox: false,
            newComment: null
        });
    },

    showCompletionConfirmation: function () {
        this.setState({
            showCompletionConfirmation: true
        });
    },

    hideCompletionConfirmation: function () {
        this.setState({
            showCompletionConfirmation: false
        });
    },
});