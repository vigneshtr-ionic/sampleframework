/**
 * Created by ragu on 28-09-2016.
 */
Utils.namespace("Skilltron.model");

Skilltron.model.BuzzPostComment = (function () {
    var BuzzPostCommentClass = function (buzzPostCommentData) {
        buzzPostCommentData = buzzPostCommentData || {};

        this.buzzPostId = buzzPostCommentData.buzzPostId || 0;
        this.commentId = buzzPostCommentData.commentId || 0;
        this.viewId = buzzPostCommentData.viewId || '';
        this.authorId = buzzPostCommentData.authorId || '';

        this.textComment = buzzPostCommentData.textComment || '';
        this.videoComment = buzzPostCommentData.videoComment || '';
        this.audioComment = buzzPostCommentData.audioComment || '';

        this.replyToCommentId = buzzPostCommentData.replyToCommentId || 0;
        this.replyCount = buzzPostCommentData.replyCount || 0;

        this.updatedOn = buzzPostCommentData.updatedOn;
        this.commentedOn = buzzPostCommentData.commentedOn;
        this.commentedUserImage = buzzPostCommentData.commentedUserImage || '';
        this.commentedUserName = buzzPostCommentData.commentedUserName || "";
        this.commentedByTeacher = buzzPostCommentData.commentedByTeacher || false;
        this.replies = buzzPostCommentData.replies || null;
        this.commentAttachments = this.initAttachments(buzzPostCommentData.commentAttachments || []);
    };

    Utils.extend(BuzzPostCommentClass.prototype, {

        setBuzzPostId: function (buzzPostId) {
            this.buzzPostId = buzzPostId;
        },

        setCommentId: function (commentId) {
            this.CommentId = commentId;
        },

        setViewId: function (viewId) {
            this.viewId = viewId;
        },

        setTextComment: function (textComment) {
            this.textComment = textComment;
        },

        setVideoComment: function (videoComment) {
            this.videoComment = videoComment;
        },

        setAudioComment: function (audioComment) {
            this.audioComment = audioComment;
        },

        initAttachments: function (attachments) {
            var toReturn = [];
            attachments.forEach(function (attachment) {
                toReturn.push(new Skilltron.model.FileAttachment(attachment));
            }, this);
            return toReturn;
        },

        setUpdatedOn: function (updatedOn) {
            this.updatedOn = new Date(updatedOn).toUTCString();
        },

        setCommentedUserName: function (commentedUserName) {
            this.commentedUserName = commentedUserName;
        },

        setCommentedUserImage: function (commentedUserImage) {
            this.commentedUserImage = commentedUserImage;
        },

        setReplies: function (replies) {
            this.replies = replies;
        },

        setAuthorId: function (authorId) {
            this.authorId = authorId;
        },

        findCommentById: function (commentId) {
            var me = this;

            var isCommentIdInReplies = function (replies) {
                var result = false, reply;
                if (replies.commentId == commentId) {
                    return true;
                }
                for (var i = 0; i < replies.length; i++) {
                    reply = replies[i];
                    if (reply.commentId === commentId) {
                        result = true;
                        break;
                    } else {
                        var repliesUnderCurrentReply = reply.replies;
                        result = result || isCommentIdInReplies(repliesUnderCurrentReply);
                        if (result) {
                            break;
                        }
                    }
                }
                return result;
            };

            var r = isCommentIdInReplies(this);
            return r;
        }
    });
    return BuzzPostCommentClass;
})();

module.exports = Skilltron.model.BuzzPostComment;