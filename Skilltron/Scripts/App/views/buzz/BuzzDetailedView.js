/**
 * Created by ragu on 31-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        buzzPost: React.PropTypes.object.isRequired,
        onNewCommentsAdded: React.PropTypes.func,
        onBack: React.PropTypes.func.isRequired,
        programId: React.PropTypes.number,
        userContext: React.PropTypes.number,
        allowRichText: React.PropTypes.bool,
        autherInfoSettings: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onNewCommentsAdded: Utils.emptyFn,
            onBack: Utils.emptyFn,
            allowRichText: false
        };
    },

    getInitialState: function () {
        return {
            buzzPostComments: [],
            viewId: 0,
            commentFormOpen: false,
            selectedAttachmentNumber: 0,
            buzzAudiences: [],
            profileDocumentLink: "",
            updateKey: new Date().valueOf()
        };
    },

    componentDidMount: function () {
        this.getBuzzPostComments();
    },

    showFetchingMessage: function () {
        if (this.state.selectedAttachmentNumber > 0) {
            return this.renderLeftPaneAndAttachments();
        }

        var message = S.getLocaleText("buzzView.detailedView.retrieveCommentsInProgress");
        return this.renderWithLeftPane(
            this.getCenteredMessageDisplay("gr-larger-part full-height position-relative " + this.props.ctrCls, message, true)
        );
    },

    showEmptyData: function () {
        if (this.state.selectedAttachmentNumber > 0) {
            return this.renderLeftPaneAndAttachments();
        }

        var firstCommentForm = "";

        if (this.props.buzzPost.buzzPostType === 1 && !this.canUserRepondToPost()) {
            firstCommentForm = (
                <div className="gr-larger-part first-to-respond-container">
                    <SkilltronUI.util.EmptyDataView ctrCls="light-background"
                                                    iconCls="icon-not-allowed"
                                                    displayMsg={S.getLocaleText("buzzView.detailedView.cannotRespondToBuzz")}/>
                </div>);
        } else {
            firstCommentForm = (
                <div className="gr-larger-part first-to-respond-container">
                    <div className="col-xs-12 heading-text">
                        {S.getLocaleText("buzzView.detailedView.firstResponse")}
                    </div>
                    <SkilltronUI.view.buzz.BuzzPostCommentCreationForm user={this.props.user}
                                                                       buzzPostId={this.props.buzzPost.buzzPostId}
                                                                       viewId={this.state.viewId}
                                                                       formCls="form-full-screen"
                                                                       formModeCls={""}
                                                                       isTextCommentFocused={true}
                                                                       onCommentPosted={this.refreshCommentList}/>
                </div>);
        }

        return this.renderWithLeftPane(firstCommentForm);
    },

    canUserRepondToPost: function () {
        var canRespond = this.props.user.canRespondToBuzz();
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canRespond = true;
            if (this.props.buzzPost.buzzPostMetaData) {
                var metaInfo = JSON.parse(this.props.buzzPost.buzzPostMetaData);
                if (metaInfo.journeyId) {
                    canRespond = false;
                }
            }
        }
        return canRespond;
    },

    showData: function () {
        if (this.state.selectedAttachmentNumber > 0) {
            return this.renderLeftPaneAndAttachments();
        }

        var comments = [];
        var commentListHeightCls = (this.props.buzzPost.buzzPostType === 1 && !this.canUserRepondToPost()) ? "cant-comment" : "comments-open";
        var commentFormDisplay = "";
        if (this.canUserRepondToPost()) {
            commentFormDisplay = <SkilltronUI.view.buzz.BuzzPostCommentCreationForm user={this.props.user}
                                                                                    buzzPostId={this.props.buzzPost.buzzPostId}
                                                                                    viewId={this.state.viewId}
                                                                                    replyForm={false}
                                                                                    isTextCommentFocused={true}
                                                                                    onCommentPosted={this.refreshCommentList}/>;
        }

        this.state.buzzPostComments.forEach(function (comment, index) {
            comments.push(
                <SkilltronUI.view.buzz.BuzzCommentItemDisplay user={this.props.user}
                                                              buzzPostComment={comment}
                                                              viewId={this.state.viewId}
                                                              isReply={false}
                                                              onReplyCountUpdate={this.updateCommentReplyCount}
                                                              onRefresh={this.refreshComments}
                                                              onCommentEdit={this.refreshCommentList}
                                                              onCommentDelete={this.deleteComment}
                                                              level={1}
                                                              key={comment.commentId}/>);
        }, this);

        return this.renderWithLeftPane(
            <div className="gr-larger-part full-height" key={this.state.updateKey}>
                {commentFormDisplay}
                <ul className={"comments-list " + commentListHeightCls}>
                    <Scrollbars className={"activities-settings "}>
                        {comments}
                    </Scrollbars>
                </ul>
            </div>);
    },

    refreshComments: function (deletedReply) {
        if (deletedReply !== null) {
            var comments = this.state.buzzPostComments;
            var commentToUpdate = comments.find(function (comment) {
                return comment.commentId === deletedReply.replyToCommentId;
            });
            if (commentToUpdate) {
                commentToUpdate.replyCount -= 1;
                this.setState({
                    buzzPostComments: comments,
                    updateKey: new Date().valueOf()
                });
            } else {
                this.setState({
                    updateKey: new Date().valueOf()
                });
            }
        } else {
            this.setState({
                updateKey: new Date().valueOf()
            });
        }
    },

    renderWithLeftPane: function (rightPaneContent) {
        var backBtnCls = (Skilltron.model.User.isLearner(this.props.userContext) && !this.props.user.isK12Segment()) ? "learner-back" : "";
        var leftPanel = <div className="gr-smaller-part buzzpost-left-panel">
            <SkilltronUI.view.buzz.BuzzPostItemDisplay buzzItem={this.props.buzzPost}
                                                       selectedAttachmentNumber={this.state.selectedAttachmentNumber}
                                                       onAttachmentSelection={this.openAttachmentInBuzzPost}
                                                       user={this.props.user}
                                                       authorInfoSettings={this.props.authorInfoSettings}
                                                       allowRichText={this.props.allowRichText}
                                                       onProfileSelect={this.openSelectedProfile}
                                                       audiencesDetail={this.state.buzzAudiences}
                                                       programId={this.props.programId}
                                                       userContext={this.props.userContext}
                                                       isDetailedView={true}
                                                       onBack={this.props.onBack}
            />
        </div>;

        if (this.state.profileDocumentLink !== "") {
            rightPaneContent = (
                <SkilltronUI.util.UserProfileDocumentViewer closeHandler={this.closeUserProfileDocument}
                                                            ctrCls={"gr-larger-part first-to-respond-container"}
                                                            documentLink={this.state.profileDocumentLink}/>);
        }

        if (this.state.selectedAttachmentNumber > 0 && (Heuristix.support.isMobilePhone())) {
            leftPanel = "";
        }
        return (
            <div className={this.props.ctrCls + " col-xs-12 full-height buzz-detail-container"}>
                <SkilltronUI.util.BackNavigationControl ctrCls={"hierarchy-back-button back-btn " + backBtnCls}/>
                {leftPanel}
                {rightPaneContent}
            </div>);
    },

    renderLeftPaneAndAttachments: function () {
        var attachmentInfo = this.props.buzzPost.attachments[this.state.selectedAttachmentNumber - 1];
        var attachmentPanel = (
            <div className="gr-larger-part attachment-panel position-relative">
                <AppButton buttonCls="attachment-close-btn" buttonIconCls="icon-close-delete"
                           clickHandler={this.closeAttachment}/>
                <SkilltronUI.view.buzz.BuzzPostAttachmentView key={attachmentInfo.attachmentId}
                                                              user={this.props.user}
                                                              isBuzzPostPublished={!this.props.buzzPost.isDraft()}
                                                              buzzPostId={this.props.buzzPost.buzzPostId}
                                                              buzzPostAttachment={attachmentInfo}/>
            </div>
        );
        return this.renderWithLeftPane(attachmentPanel);
    },

    openAttachmentInBuzzPost: function (attachmentId) {
        var indexOfItemToOpen = this.props.buzzPost.attachments.findIndex(function (a) {
            return a.attachmentId === attachmentId;
        });

        if (indexOfItemToOpen >= 0) {
            this.setState({
                selectedAttachmentNumber: indexOfItemToOpen + 1
            });
        }
    },

    closeAttachment: function () {
        this.setState({
            selectedAttachmentNumber: 0
        });
    },

    openSelectedProfile: function (user) {
        var isFileUrl = Skilltron.app.SimpleFileHelper.isFileUrl(user.profileUrl);
        if (!isFileUrl) {
            window.open(user.profileUrl);
        } else {
            this.setState({
                profileDocumentLink: user.profileDocumentLink
            });
        }
    },

    closeUserProfileDocument: function () {
        this.setState({
            profileDocumentLink: "",
            profileUrl: ""
        });
    },


    getBuzzPostComments: function () {
        var me = this;
        var isNotAuthor = (this.props.buzzPost.createdBy !== this.props.user.userId);
        const logInfo = {
            module: "Buzz",
            logSender: 'Buzz Post Comments',
            logText: "Buzz Post Comments Loaded"
        }
        me.logInitialTime(this.props.user, logInfo);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostComments/{0}/{1}"
            .format(this.props.buzzPost.buzzPostId, isNotAuthor));
        var getBuzzPostCommentsRequest = new Heuristix.AjaxCaller({
            serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.logLoadedTime({}, {serviceUrl});
                var comments = JSON.parse(data), buzzPostComments = [];
                comments.buzzPostComments.forEach(function (buzzPostComment) {
                    buzzPostComments.push(new Skilltron.model.BuzzPostComment(buzzPostComment));
                });

                if (isNotAuthor && !(comments.isViewedPreviously)) {
                    me.props.buzzPost.viewCount += 1;
                    me.props.onNewCommentsAdded(me.props.buzzPost, true, false);
                }

                me.setState({
                    buzzPostComments: buzzPostComments,
                    buzzAudiences: comments.audiencesDetail,
                    viewId: parseInt(comments.buzzPostViewId),
                    loadingState: buzzPostComments.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getBuzzPostCommentsRequest.submitRequest();
    },

    updateCommentReplyCount: function (updatedComment) {
        var comments = this.state.buzzPostComments;
        var commentToUpdate = comments.find(function (comment) {
            return comment.commentId === updatedComment.commentId;
        });
        if (commentToUpdate) {
            commentToUpdate.replyCount = updatedComment.replyCount;
        }
        this.setState({
            buzzPostComments: comments
        });
    },

    refreshCommentList: function (buzzPostComment, isNewComment) {
        var comments = this.state.buzzPostComments;
        if (isNewComment) {
            comments.splice(0, 0, new Skilltron.model.BuzzPostComment(buzzPostComment)); // Add at the beginning of the array
            this.props.buzzPost.totalReplyCount += 1;
            this.props.onNewCommentsAdded(this.props.buzzPost, true, false);
        } else {
            var commentToUpdate = comments.find(function (comment) {
                return comment.commentId === buzzPostComment.commentId;
            });
            if (commentToUpdate) {
                comments[comments.indexOf(commentToUpdate)] = new Skilltron.model.BuzzPostComment(buzzPostComment);
            }
        }
        this.setState({
            commentFormOpen: false,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            buzzPostComments: comments
        }, function () {
            this.refreshComments(null);
        });
    },

    deleteComment: function (buzzPostComment) {
        var comments = this.state.buzzPostComments;
        comments.findAndRemove(function (comment) {
            return comment.commentId === buzzPostComment.commentId;
        });
        this.props.buzzPost.totalReplyCount -= 1;
        this.setState({
            loadingState: comments.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            buzzPostComments: comments
        });
    }

});
