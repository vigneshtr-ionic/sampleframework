/**
 * Created by ragu on 31-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzCommentItemDisplay = React.createClass({
    mixins: [SkilltronUI.mixin.ContentFileDownloadMixin],
    propTypes: {
        user: React.PropTypes.object,
        buzzPostComment: React.PropTypes.object.isRequired,
        isReply: React.PropTypes.bool,
        level: React.PropTypes.number,
        onCommentDelete: React.PropTypes.func,
        onRefresh: React.PropTypes.func,
        onCommentEdit: React.PropTypes.func,
        onReplyCountUpdate: React.PropTypes.func,
        showReplies: React.PropTypes.bool
    },

    getInitialState: function () {
        return {
            showReplyForm: false,
            showReplies: false,
            replies: [],
            replyCount: this.props.buzzPostComment.replyCount,
            isLoadingReplies: false,
            showCopyThis: false,
            displayCopiedMessage: false,
            isDeletionInProgress: false,
            showCommentDeleteOverlay: false,
            showEditMode: false,
            updateKey: new Date().valueOf()
        };
    },

    getDefaultProps: function () {
        return {
            level: 1,
            maxLevel: 3,
            onCommentDelete: Utils.emptyFn,
            onRefresh: Utils.emptyFn,
            onCommentEdit: Utils.emptyFn,
            onReplyCountUpdate: Utils.emptyFn
        }
    },

    componentDidMount: function () {
        this.initPlayers();
    },

    initPlayers: function () {
        if (this.props.buzzPostComment.videoComment !== '') {
            var player = this.refs.desktopvideoplayer;
            var videoType = 'mp4';
            if (videoType === "m3u8") {
                videoType = "application/x-mpegurl";
            } else {
                videoType = "video/{0}".format(videoType);
            }
            var source = this.props.buzzPostComment.videoComment;
            var fpKeyValue = Skilltron.app.AppHelper.getFlowPlayerKey();
            var desktopVideoPlayer = flowplayer(player,
                {
                    clip: {
                        sources: [
                            {
                                type: videoType,
                                src: source
                            }
                        ]
                    },
                    key: fpKeyValue,
                    embed: false,
                    autoplay: false,
                    native_fullscreen: true,
                    keyboard: false
                }
            );
            var player1 = this.refs.mobilevideoplayer;
            var mobileVideoPlayer = flowplayer(player1,
                {
                    clip: {
                        sources: [
                            {
                                type: videoType,
                                src: source
                            }
                        ]
                    },
                    key: fpKeyValue,
                    embed: false,
                    autoplay: false,
                    native_fullscreen: true,
                    keyboard: false
                }
            );
        }
    },

    canUserRepondToPost: function () {
        var canRespond = this.props.user.canRespondToBuzz();
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            canRespond = true;
        }
        return canRespond;
    },


    render: function () {
        var toRender;
        var replies = [], repliesList = "";
        var updatedOn = moment.utc(this.props.buzzPostComment.updatedOn).toDate();  //Incoming date value is in UTC, moment.utc will convert it to the User's timezone
        updatedOn = moment(updatedOn).fromNow();
        var audioPlayer = "";
        var deleteBtn = "", editBtn = "";
        if (this.props.buzzPostComment.audioComment !== '') {
            audioPlayer =
                <SkilltronUI.view.buzz.AudioPlayer audioSource={this.props.buzzPostComment.audioComment}/>;
        }

        var videoComment = (this.props.buzzPostComment.videoComment !== '') ? (
            <div ref="desktopvideoplayer"></div>) : '';
        var videoComment1 = (this.props.buzzPostComment.videoComment !== '') ? (
            <div ref="mobilevideoplayer"></div>) : '';

        var replyCountText = (this.state.replyCount > 0) ? (
            <div className="reply-count"
                 onClick={this.showHideReplies}>{this.state.replyCount + ((this.state.replyCount === 1) ? S.getLocaleText("common.reply") : S.getLocaleText("common.replies"))}</div>) : '';

        var replyForm = "";
        if (this.state.showReplyForm) {
            replyForm = <SkilltronUI.view.buzz.BuzzPostCommentCreationForm user={this.props.user}
                                                                           buzzPostId={this.props.buzzPostComment.buzzPostId}
                                                                           viewId={this.props.viewId}
                                                                           isReplyForm={true}
                                                                           key={new Date().getTime()}
                                                                           onCancel={this.closeReplyForm}
                                                                           commentId={this.props.buzzPostComment.commentId}
                                                                           onCommentPosted={this.onCommentPosted}/>;
        }

        var replyButton = (!this.canUserRepondToPost() || this.props.buzzPostComment.commentId === 0 || (this.props.level > this.props.maxLevel)) ? "" : (
            <AppButton buttonCls="reply-to-comment-button" buttonData={this.props.buzzPostComment.commentId}
                       clickHandler={this.displayReplyForm}
                       buttonIconCls="icon-reply"/>);

        if (this.state.isLoadingReplies) {
            repliesList = <ul className="reply-list">
                <div className="loading-spinner enabled-status"></div>
            </ul>;
        }


            if (this.state.replies.length > 0 && this.state.showReplies) {
                var repliesArray = this.state.replies;
                var me = this;
                repliesArray.forEach(function (reply, index) {
                    replies.push(<SkilltronUI.view.buzz.BuzzCommentItemDisplay user={this.props.user}
                                                                               buzzPostComment={reply}
                                                                               onRefresh={function () {
                                                                                   me.deleteReply(reply);
                                                                               }}
                                                                               level={this.props.level + 1}
                                                                               viewId={this.props.viewId}
                                                                               isReply={true}
                                                                               key={reply.commentId}/>);
                }, this);
                repliesList = <ul className={"reply-list level-" + this.props.level}>{replies}</ul>;
            }

        var nameChar = this.props.buzzPostComment.commentedUserImage === '' ? Skilltron.model.User.getProfileAlias(this.props.buzzPostComment.commentedUserName) : "";

        var commentText = String.lineBreakToNewline(this.props.buzzPostComment.textComment);
        var linkProps = {
            target: {
                url: null
            },
            attributes: {
                onClick: function (e) {
                    e.stopPropagation();
                    e.preventDefault();
                    var link = e.currentTarget.getAttribute("href");
                    Skilltron.app.AppHelper.openLinkInBrowser(link);
                    return false;
                }
            }
        };

        var buzzCommentText = <Linkify tagName="div" className="feed-text"
                                       options={linkProps}>{commentText}</Linkify>;

        if (this.props.buzzPostComment.authorId === this.props.user.userId || this.props.user.isSuperAdmin()) {
            deleteBtn = (
                <div className="delete-button-container">
                    <AppButton buttonCls="buzz-post-trash-button reply-to-comment-button" buttonIconCls="icon-trash"
                               clickHandler={this.showDeleteConfirmationOverlay}/>
                </div>);
        }
        if (this.props.buzzPostComment.authorId === this.props.user.userId) {
            editBtn = (
                <div className="delete-button-container">
                    <AppButton buttonCls="buzz-comment-edit-btn reply-to-comment-button" buttonIconCls="icon-edit"
                               clickHandler={this.showCommentInEditMode}/>
                </div>);
        }

        toRender = <li className="user-thumbnail-list" key={this.state.updateKey}>
            <div className="col-xs-12 feed-detail-cover">
                <div className="col-xs-12 margin-bottom feed-detail-content hidden-xs">
                    <div className="posted-by-contain">
                        <div className="posted-by-detail">
                            <span
                                className="posted-name">{this.props.buzzPostComment.commentedUserName ? this.props.buzzPostComment.commentedUserName.trim() : this.props.buzzPostComment.commentedUserName}</span>
                            <span className="posted-date">{updatedOn}</span>
                            {this.renderTag()}
                        </div>
                        <div className="comment-thumbnail">
                            {this.props.buzzPostComment.commentedUserImage === '' ?
                                <div className="round-thumbnail">
                                    <div className="thumbnail-name">
                                        {nameChar}
                                    </div>
                                </div> :
                                <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail"
                                                             imageUrl={this.props.buzzPostComment.commentedUserImage}/>
                            }
                        </div>
                    </div>
                    <div className=" buzz-posted-by">
                        {buzzCommentText}
                        {editBtn}
                        {deleteBtn}
                        {this.checkAndRenderDeleteConfirmationOverlay()}
                        {this.checkAndRenderCopyButton()}
                        {this.showCopiedSuccess()}
                        {this.renderAttachmentList()}
                        {videoComment}
                        {audioPlayer}
                        {replyCountText}
                        {replyButton}
                    </div>
                </div>

                <div
                    className="col-xs-12 margin-bottom feed-detail-content hidden-lg hidden-md hidden-sm">
                    <div className="posted-by-contain">
                        <div className="comment-thumbnail">
                            {this.props.buzzPostComment.commentedUserImage === '' ?
                                <div className="round-thumbnail">
                                    <div className="thumbnail-name">
                                        {nameChar}
                                    </div>
                                </div> :
                                <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail"
                                                             imageUrl={this.props.buzzPostComment.commentedUserImage}/>
                            }
                        </div>
                    </div>
                    <div className=" buzz-posted-by">
                        <span className="posted-name">{this.props.buzzPostComment.commentedUserName}</span>
                        <span className="posted-date">{updatedOn}</span>
                        {buzzCommentText}
                        {this.renderAttachmentList()}
                        {videoComment1}
                        {audioPlayer}
                        {replyCountText}
                        {replyButton}
                    </div>
                </div>
                {replyForm}
                {repliesList}
                {this.renderEditModeOverlay()}
            </div>
        </li>;

        if (this.props.isReply) {
            toRender = <li key={this.state.updateKey}>
                <div className="col-xs-12 margin-bottom feed-detail-content">
                    <div className=" buzz-posted-by">
                        <span className="posted-name">{this.props.buzzPostComment.commentedUserName}</span>
                        <span className="posted-date">{updatedOn}</span>
                        {buzzCommentText}
                        {deleteBtn}
                        {this.checkAndRenderDeleteConfirmationOverlay()}
                        {this.checkAndRenderCopyButton()}
                        {this.showCopiedSuccess()}
                        {replyCountText}
                        {replyButton}
                    </div>
                </div>
                {replyForm}
                {repliesList}
            </li>;
        }
        return toRender;
    },

    renderEditModeOverlay: function () {
        var toRender = "";
        if (this.state.showEditMode) {
            var comment = new Skilltron.model.BuzzPostComment(Object.assign({}, this.props.buzzPostComment));
            comment.replyCount = this.state.replyCount;
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"text-left buzz-comment-edit-overlay"}>
                <SkilltronUI.view.buzz.BuzzPostCommentCreationForm user={this.props.user}
                                                                   commentData={comment}
                                                                   buzzPostId={this.props.buzzPostComment.buzzPostId}
                                                                   viewId={this.props.viewId}
                                                                   isReplyForm={this.props.isReply}
                                                                   key={new Date().getTime()}
                                                                   onCancel={this.hideEditMode}
                                                                   onCommentPosted={this.props.onCommentEdit}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    checkAndRenderDeleteConfirmationOverlay: function () {
        var confirmationOverlay = "";
        if (this.state.showCommentDeleteOverlay) {
            var confirmationText = S.getLocaleText("buzzView.commentDeleteConfirmation");
            var deletingText = S.getLocaleText("buzzView.commentDeleting");
            if (this.props.isReply) {
                confirmationText = S.getLocaleText("buzzView.replyDeleteConfirmation");
                deletingText = S.getLocaleText("buzzView.replyDeleting")
            }
            var deleteOverlayContent = (
                <div className="buzz-alert comment-delete-alert">
                    <div className="text-center confirmation-text">
                        {confirmationText}
                    </div>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls="negative-button"
                               buttonLabel="common.noButton"
                               clickHandler={this.hideDeleteConfirmationOverlay}/>
                    <AppButton buttonIconCls="icon-okay"
                               buttonLabel="common.yesButton"
                               clickHandler={this.deleteComment}/>
                </div>);

            if (this.state.isDeletionInProgress) {
                deleteOverlayContent =
                    <div className="buzz-alert">{deletingText}</div>
            }

            confirmationOverlay = (
                <SkilltronUI.util.LocalizedOverlay>
                    {deleteOverlayContent}
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return confirmationOverlay;
    },

    deleteComment: function (e) {
        e.stopPropagation();
        var buzzCommentId = this.props.buzzPostComment.commentId, me = this;
        this.setState({
            isDeletionInProgress: true
        }, function () {
            var deleteBuzzCommentRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/deleteBuzzComment?commentId={0}".format(buzzCommentId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    me.setState({
                        isDeletionInProgress: false,
                        showCommentDeleteOverlay: false
                    }, function () {
                        if (me.props.isReply) {
                            me.deleteReply(me.props.buzzPostComment);
                        } else {
                            me.props.onCommentDelete(me.props.buzzPostComment);
                        }
                    });
                }
            });
            deleteBuzzCommentRequest.submitRequest();
        });
    },

    deleteReply: function (deletedReply) {
        var replies = this.state.replies;
        var deletedReplyRecord = replies.findAndRemove(function (reply) {
            return reply.commentId === deletedReply.commentId;
        });
        if (deletedReplyRecord) {
            this.props.buzzPostComment.replyCount = replies.length;
            this.setState({
                replyCount: replies.length,
                replies: replies
            });
        } else {
            this.props.onRefresh(deletedReply);
        }
    },

    renderTag: function () {
        var tag = "";
        if (this.props.buzzPostComment.commentedByTeacher) {
            tag = (<div className="buzz-comment-tag">{S.getLocaleText("buzzView.expertTag")}</div>)
        }
        return tag;
    },

    renderAttachmentList: function () {
        var attachmentList = "";
        var attachmentsData = this.props.buzzPostComment.commentAttachments;
        if (typeof attachmentsData !== "undefined" && this.props.buzzPostComment.commentAttachments.length > 0) {
            var commentAttachments = this.props.buzzPostComment.commentAttachments;
            var attachments = [];
            commentAttachments.forEach(function (attachment) {
                attachments.push(<SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                                    attachmentData={attachment}
                                                                                    user={this.props.user}
                                                                                    isDownloadable={true}
                                                                                    renderVisually={true}
                                                                                    notDeletable={true}/>);
            }, this);
            attachmentList = <ul className="buzz-attachments-list attachment-panel">{attachments}</ul>;
        }
        return attachmentList;
    },

    downloadAttachment: function (e, attachmentId) {
        e.stopPropagation();
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
            .format(attachmentId));
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            var downloadUrl = "{0}/{1}/{2}".format(documentFileUrl, this.props.user.dbPointer, this.props.user.userId);
            Skilltron.app.NativeAppHelper.downloadResourceContent(downloadUrl);
        }
        else {
            this.contentFileDownload(documentFileUrl);
        }
    },

    showCommentInEditMode: function () {
        this.setState({
            showEditMode: true
        });
    },

    hideEditMode: function () {
        this.setState({
            showEditMode: false
        });
    },

    showDeleteConfirmationOverlay: function () {
        this.setState({
            showCommentDeleteOverlay: true
        });
    },

    hideDeleteConfirmationOverlay: function () {
        this.setState({
            showCommentDeleteOverlay: false
        });
    },

    displayReplyForm: function (e) {
        e.preventDefault();
        this.setState({
            showReplyForm: true
        }, this.getReplies);
    },

    onCommentPosted: function (reply) {
        var replies = this.state.replies;
        replies.push(reply);
        this.setState({
            replies: replies,
            replyCount: replies.length,
            showReplies: true,
            showReplyForm: false
        }, function () {
            this.props.buzzPostComment.replyCount = replies.length;
            this.props.onReplyCountUpdate(this.props.buzzPostComment);
        });
    },

    closeReplyForm: function () {
        this.setState({
            showReplies: true,
            showReplyForm: false
        });
    },

    showHideReplies: function () {
        if (this.state.showReplies === false) {
            // IF data retrieved for this.state.replies
            if (this.state.replies.length > 0) {
                this.setState({
                    showReplies: true
                });
            } else {
                // Perform ajax cal here to Retrieve data
                // on success
                this.getReplies();
            }
        } else {
            this.setState({
                showReplies: false
            });
        }
    },

    getReplies: function () {
        var me = this;
        me.setState({
            isLoadingReplies: true
        });
        var getBuzzPosts = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getCommentReplies/{0}".format(this.props.buzzPostComment.commentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var data = JSON.parse(data);
                me.setState({
                    replies: data, // data from AJAX call
                    showReplies: true,
                    isLoadingReplies: false
                });
            }
        });
        getBuzzPosts.submitRequest();
    },

    showCopyButton: function () {
        if (this.state.showCopyThis === true) {
            this.setState({
                showCopyThis: !this.state.showCopyThis
            });
        } else {
            this.setState({
                showCopyThis: !this.state.showCopyThis
            });
        }
    },

    checkAndRenderCopyButton: function () {
        return (<AppButton buttonCls={this.state.showCopyThis ? "copy-button active" : "copy-button"}
                           buttonLabel="Copy this" clickHandler={this.copyBuzzText}/>);
    },

    showCopiedSuccess: function () {
        return (<AppButton buttonCls={this.state.displayCopiedMessage ? "copied-success active" : "copied-success"}
                           buttonLabel="Its copied!"/>);
    },

    copyBuzzText: function () {
        copyToClipboard(String.lineBreakToNewline(this.props.buzzPostComment.textComment));
        this.setState({
            displayCopiedMessage: true
        }, function () {
            var me = this;
            setTimeout(function () {
                me.setState({
                    displayCopiedMessage: false,
                    showCopyThis: !me.state.showCopyThis
                });
            }, 2000);
        });
    }
});
