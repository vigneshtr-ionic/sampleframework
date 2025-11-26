/**
 * Created by ragu on 31-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostCommentCreationForm = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],
    propTypes: {
        user: React.PropTypes.object,
        buzzPostId: React.PropTypes.number.isRequired,
        viewId: React.PropTypes.number.isRequired,
        onCommentPosted: React.PropTypes.func.isRequired,
        formCls: React.PropTypes.string,
        isReplyForm: React.PropTypes.bool,
        isTextCommentFocused: React.PropTypes.bool,
        onCancel: React.PropTypes.func,
        commentData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            isTextCommentFocused: true,
            onCancel: Utils.emptyFn,
            commentData: null
        }
    },

    getInitialState: function () {
        var textComment = "", videoComment = "", audioComment = "", attachmentFiles = [], videoData = null,
            isEditMode = false;
        if (this.props.commentData) {
            textComment = this.props.commentData.textComment;
            videoComment = this.props.commentData.videoComment;
            audioComment = this.props.commentData.audioComment;
            attachmentFiles = this.props.commentData.commentAttachments;
            isEditMode = true;
        }
        return {
            viewState: 1,  // 1 - Text comment 2 - Video capture 3 - Audio Capture
            textComment: textComment,
            videoComment: videoComment,
            audioComment: audioComment,
            isVideoComment: false,
            recordingState: false,
            videoData: videoData,
            attachmentFiles: attachmentFiles,
            localFileSelector: null,
            updateKey: new Date().valueOf(),
            deletedAttachmentIds: [],
            isEditMode: isEditMode
        };
    },

    componentDidMount: function () {

    },

    render: function () {
        var toRender;
        var attachmentPanel = "";
        var stopRecordingButton = "";
        var formButtons = [];
        var commentPlaceHolder = S.getLocaleText("buzzView.postCommentCreation.commentPlaceholder");
        var hideTextCommentCls = (!this.state.recordingState) ? '' : 'hide';
        var isNotMobilePhone = !(Heuristix.support.isMobilePhone());
        if (this.state.isVideoComment) {
            attachmentPanel =
                <SkilltronUI.view.buzz.CaptureVideo mediaType={this.state.mediaType}
                                                    onStartRecord={this.onStartRecord}
                                                    onStop={this.onRecordStop}
                                                    key={this.state.mediaType}
                                                    onDismiss={this.onDismiss}/>;
        }


        formButtons.push(<AppButton buttonCls="action" buttonIconCls="icon-okay" key="1"
                                    buttonLabel={S.getLocaleText("common.post")}
                                    disabled={!this.commentFormValid()}
                                    clickHandler={this.postComment}/>);

        if (this.props.formModeCls !== "" && this.props.commentData !== null) {
            formButtons.push(<AppButton buttonIconCls="icon-close-delete" key="2" buttonCls="secondary-button"
                                        buttonLabel="common.cancelButton"
                                        clickHandler={this.onCancel}/>
            );
        }


        var postedByDetail = "", mediaComments = "", attachmentList = "";

        if (!this.props.isReplyForm) {
            if (!this.state.recordingState && this.state.videoData === null && !Heuristix.support.os.ios) {
                var anyAttachmentsExists = (this.state.isEditMode && ((this.state.audioComment !== "" || this.state.videoComment !== "") || this.state.attachmentFiles.length > 0));
                mediaComments = (<div className="media-comment-contain">
                    {(this.state.isEditMode && (this.state.audioComment !== "" || this.state.videoComment !== "")) ? "" :
                        <AppButton buttonLabel={S.getLocaleText("buzzView.addAttachment")}
                                   buttonIconCls="icon-attachment"
                                   buttonCls="add-attachment-btn text-uppercase"
                                   clickHandler={this.showFileSelection}/>}
                    {anyAttachmentsExists ? "" :
                        <AppButton buttonCls="text-uppercase  hidden-sm hidden-md hidden-xs" buttonIconCls="icon-say"
                                   buttonLabel={S.getLocaleText("buzzView.sayItButtonLabel")}
                                   disabled={this.state.recordingState}
                                   clickHandler={this.captureAudio}/>}
                    {anyAttachmentsExists ? "" : <AppButton buttonCls="text-uppercase  hidden-sm hidden-md hidden-xs"
                                                            buttonIconCls="icon-capture"
                                                            disabled={this.state.recordingState}
                                                            buttonLabel={S.getLocaleText("buzzView.captureItButtonLabel")}
                                                            clickHandler={this.captureVideo}/>}
                </div>);
            } else if (Skilltron.app.NativeAppHelper.isiOS11()) {
                mediaComments = (<div className="media-comment-contain">
                    <AppButton buttonLabel={S.getLocaleText("buzzView.addAttachment")}
                               buttonIconCls="icon-attachment"
                               buttonCls="add-attachment-btn text-uppercase"
                               clickHandler={this.showFileSelection}/>
                </div>);
            }

            var nameChar = this.props.user.userImage === '' ? Skilltron.model.User.getProfileAlias(this.props.user.getFullName()) : "";

            if (this.state.attachmentFiles.length > 0) {
                var attachments = [];
                var attachmentFiles = this.state.attachmentFiles;
                attachmentFiles.forEach(function (attachment, index) {
                    var deleteHandle = "";
                    if (this.state.isDeleting) {
                        deleteHandle = <div className="loading-spinner"></div>;
                    } else {
                        deleteHandle =
                            <AppButton buttonCls={"remove-attachment-btn comment-form-remove-btn deletion-icon"}
                                       buttonIconCls="icon-trash" buttonData={index}
                                       clickHandler={this.removeAttachment}/>;
                    }
                    var fileName = Skilltron.app.SimpleFileHelper.getFileNameFromPath(attachment.name ? attachment.name : attachment.fileUrl);
                    var extension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(fileName);
                    var fileIcon = Skilltron.app.SimpleFileHelper.getFileIconFromExtension(
                        extension, "staticfile");
                    var attachmentItem = (<li className={"list-item attachment-item "} key={index}>
                        <AppIcon ctrCls="attachment-file-type-icon" iconCls={fileIcon}/>
                        <div className={"attachment-file-name "}>{fileName}</div>
                        {deleteHandle}
                    </li>);
                    attachments.push(attachmentItem);
                }, this);
                attachmentList = <ul className="buzz-attachments-list comment-attachments-list">{attachments}</ul>;
            }
            else if (this.state.isEditMode && (this.state.videoComment !== "" || this.state.audioComment !== "")) {
                var recordingUrl = this.state.videoComment !== "" ? this.state.videoComment : this.state.audioComment;
                var fileName = Skilltron.app.SimpleFileHelper.getFileNameFromPath(recordingUrl);
                var extension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(fileName);
                var fileDisplayName = this.state.videoComment !== "" ? S.getLocaleText("buzzView.postCommentCreation.videoRecordingLabel").format(extension) : S.getLocaleText("buzzView.postCommentCreation.audioRecordingLabel").format(extension);
                var fileIcon = Skilltron.app.SimpleFileHelper.getFileIconFromExtension(
                    extension, "staticfile");
                var attachmentItem = (<li className={"list-item attachment-item "}>
                    <AppIcon ctrCls="attachment-file-type-icon" iconCls={fileIcon}/>
                    <div className={"attachment-file-name "}>{fileDisplayName}</div>
                    <AppButton buttonCls={"remove-attachment-btn comment-form-remove-btn deletion-icon"}
                               buttonIconCls="icon-trash" clickHandler={this.removeRecording}/>
                </li>);
                attachmentList = <ul className="buzz-attachments-list comment-attachments-list">{attachmentItem}</ul>;
            }

            postedByDetail = (<div className="posted-by-contain user-thumbnail-list">
                <div className="comment-thumbnail">
                    {this.props.user.userImage === '' ? <div className="round-thumbnail">
                            <div className="thumbnail-name">
                                {nameChar}
                            </div>
                        </div> :
                        <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail"
                                                     imageUrl={this.props.user.userImage}/>
                    }

                </div>
            </div>);
        }
        else {
            commentPlaceHolder = S.getLocaleText("buzzView.postCommentCreation.commentPlaceholderText");
        }


        toRender =
            <div
                className={"col-xs-12 text-uppercase buzz-post-comment " + this.props.formCls + this.props.formModeCls}
                key={this.state.updateKey}>
                {postedByDetail}
                <div className="buzz-post-comment-form">
                    <div className="col-xs-12 text-uppercase buzz-commentbox-container">
                        {attachmentPanel}
                        <div className={"col-xs-12 buzz-post-new-comment "}>
                            <SkilltronUI.util.ExpandingTextArea rows="5" focused={this.props.isTextCommentFocused}
                                                                placeholder={commentPlaceHolder}
                                                                ref="buzzCommentRef"
                                                                onChange={this.requestChange("textComment", "buzzCommentRef")}
                                                                value={this.state.textComment}
                                                                ctrCls="input-item"/>
                        </div>
                    </div>
                    {attachmentList}
                    <div className="comment-form-btns">
                        {mediaComments}
                        {formButtons}
                    </div>
                </div>
            </div>;

        return toRender;
    },

    removeRecording: function () {
        this.setState({
            audioComment: "",
            videoComment: ""
        });
    },

    removeAttachment: function (e, deleteIndex) {
        e.stopPropagation();
        var attachmentFiles = this.state.attachmentFiles;
        var deletedAttachmentIds = this.state.deletedAttachmentIds;
        if (this.props.commentData) {
            var deletedAttachment = attachmentFiles[deleteIndex];
            deletedAttachmentIds.push(deletedAttachment.attachmentId);
        }
        attachmentFiles.splice(deleteIndex, 1);
        this.setState({
            attachmentFiles: attachmentFiles,
            deletedAttachmentIds: deletedAttachmentIds
        });
    },

    captureVideo: function () {
        this.setState({
            isVideoComment: true,
            attachmentFiles: [],
            mediaType: Skilltron.model.MediaTypes.VIDEO,
            videoData: null,
            recordingState: true
        });
    },

    captureAudio: function () {
        this.setState({
            isVideoComment: true,
            attachmentFiles: [],
            mediaType: Skilltron.model.MediaTypes.AUDIO,
            videoData: null,
            recordingState: true
        });
    },

    showFileSelection: function () {
        if (!this.state.localFileSelector) {
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: [],
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.onFileSelectionFailed,
                allowMultiSelect: true
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.state.localFileSelector.openFileBrowser();
        }
    },

    onLocalFileSelected: function () {
        var pickedFile = this.state.localFileSelector.getFile();
        var attachmentFiles = this.state.attachmentFiles;
        attachmentFiles.push(pickedFile);
        this.setState({
            recordingState: false,
            attachmentFiles: attachmentFiles
        });
    },

    onDismiss: function () {
        this.setState({
            isVideoComment: false,
            recordingState: false,
            videoData: null
        });
    },

    onStartRecord: function () {
        this.setState({
            recordingState: true
        });
    },

    onRecordStop: function (blob) {
        this.setState({
            videoData: blob
        });
    },

    commentFormValid: function () {
        var isExistingAudioVideoCommentAvailable = (this.state.audioComment !== "" || this.state.videoComment !== "");
        var isTextOrVideoOrAttachmentAvailable = (this.state.textComment.trim().length > 0 || this.state.videoData !== null || this.state.attachmentFiles.length > 0);
        var isNotRecordingInProgress = (!this.state.recordingState || this.state.videoData !== null);
        return ((isTextOrVideoOrAttachmentAvailable || isExistingAudioVideoCommentAvailable) && isNotRecordingInProgress);
    },

    componentDidUpdate: function () {

    },

    onCancel: function () {
        this.setState({
            isVideoComment: false,
            textComment: '',
            videoComment: '',
            audioComment: '',
            videoData: null,
            recordingState: false,
            updateKey: new Date().valueOf()
        }, function () {
            this.props.onCancel();
        });
    },

    postComment: function () {
        var me = this;
        var commentId = (typeof (this.props.commentId) === 'undefined') ? null : this.props.commentId;
        var editedCommentId = (this.props.commentData) ? this.props.commentData.commentId : 0;
        var isEditMode = editedCommentId !== 0;
        var parameters = {
            commentId: editedCommentId,
            buzzPostId: this.props.buzzPostId,
            textComment: this.state.textComment,
            videoComment: this.state.videoComment,
            audioComment: this.state.audioComment,
            viewId: this.props.viewId,
            replyToCommentId: commentId,
            deletedAttachmentIds: this.state.deletedAttachmentIds
        };

        if (this.state.textComment !== "" && profanity.isMessageDirty(this.state.textComment)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("buzzView.postCommentCreation.onBuzzPostErrorMsg")
            });
        } else {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("buzzView.postBuzzInProgress")});
            var newAttachmentFiles = this.state.attachmentFiles.filter(function (attachment) {
                return typeof attachment.attachmentId === "undefined";
            });
            if (this.state.isVideoComment || newAttachmentFiles.length > 0) {
                var uploadCommentUrl = "api/buzz/uploadComents";
                if (isEditMode) {
                    uploadCommentUrl = "api/buzz/uploadComents?commentId={0}".format(editedCommentId);
                }
                var fileUploadOperation = new Heuristix.AjaxFileUploader({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl(uploadCommentUrl),
                    headers: [
                        {name: "buzzPostId", value: this.props.buzzPostId},
                        {name: "txtComment", value: encodeURIComponent(this.state.textComment)},
                        {name: "viewId", value: this.props.viewId},
                        {name: "type", value: (this.state.videoData !== null) ? "recorded" : "attachment"},
                        {name: "deletedAttachmentIds", value: this.state.deletedAttachmentIds}
                    ],
                    multipleFiles: (newAttachmentFiles.length > 0),
                    fileObj: (this.state.videoData !== null) ? this.state.videoData : newAttachmentFiles,
                    callback: function (uploadResponse) {
                        var result = (uploadResponse.target) ? uploadResponse.target.responseText : uploadResponse;
                        var parsedResult = JSON.parse(result); // parsedResult contains "message" property that is a stringified FileResponse
                        var fileResponse = JSON.parse(parsedResult.message);
                        me.setState({
                            textComment: '',
                            videoComment: '',
                            audioComment: '',
                            isVideoComment: false,
                            videoData: null
                        }, function () {
                            Skilltron.app.AppHelper.hideLoadingMask();
                            var attachments = me.state.attachmentFiles.filter(function (attachment) {
                                return typeof attachment.attachmentId !== "undefined";
                            });
                            this.stopRecordingStream();
                            parameters.commentId = (!isEditMode) ? parseInt(fileResponse.commentId) : parameters.commentId;
                            parameters.replyCount = (isEditMode) ? me.props.commentData.replyCount : 0;
                            parameters.videoComment = fileResponse.videoComment;
                            parameters.audioComment = fileResponse.audioComment;
                            parameters.updatedOn = new Date();
                            parameters.authorId = me.props.user.userId;
                            parameters.commentedUserName = me.props.user.firstName + ' ' + me.props.user.lastName;
                            parameters.commentedUserImage = me.props.user.userImage;
                            parameters.isMediaComment = true;
                            parameters.commentAttachments = attachments.concat(fileResponse.commentAttachments);
                            me.props.onCommentPosted(parameters, !isEditMode);
                        });
                    }
                });
                fileUploadOperation.submitRequest({
                    errorHandler: function (status, statusText, responseText) {
                        var response = JSON.parse(responseText);
                        var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                        me.setState({
                            attachmentFiles: []
                        }, function () {
                            Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                        });
                    }
                });
                return;
            }

            var textCommentUrl = "api/buzz/saveBuzzPostComment";
            if (isEditMode) {
                textCommentUrl = "api/buzz/updateBuzzComment";
            }
            var saveBuzzPostCommentRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(textCommentUrl),
                parameterString: JSON.stringify(parameters),
                callback: function (commentId) {
                    me.setState({
                        textComment: '',
                        videoComment: '',
                        audioComment: ''
                    }, function () {
                        parameters.commentId = (!isEditMode) ? parseInt(commentId) : parameters.commentId;
                        parameters.replyCount = (isEditMode) ? me.props.commentData.replyCount : 0;
                        parameters.updatedOn = new Date();
                        parameters.authorId = me.props.user.userId;
                        parameters.isMediaComment = false;
                        parameters.commentedUserName = me.props.user.firstName + ' ' + me.props.user.lastName;
                        parameters.commentedUserImage = me.props.user.userImage;
                        parameters.commentAttachments = me.state.attachmentFiles;
                        me.props.onCommentPosted(parameters, !isEditMode);
                    });
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            });
            saveBuzzPostCommentRequest.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = (response.error) ? response.error : S.getLocaleText("common.genericErrorMessage");
                    me.setState({
                        attachmentFiles: []
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        }

    },

    stopRecordingStream: function () {
        var MediaStream = window.MediaStream;

        if (typeof MediaStream === 'undefined' && typeof webkitMediaStream !== 'undefined') {
            MediaStream = webkitMediaStream;
        }

        /*global MediaStream:true */
        if (typeof MediaStream !== 'undefined' && !('stop' in MediaStream.prototype)) {
            MediaStream.prototype.stop = function () {
                this.getAudioTracks().forEach(function (track) {
                    track.stop();
                });

                this.getVideoTracks().forEach(function (track) {
                    track.stop();
                });
            };
        }
    }
});
