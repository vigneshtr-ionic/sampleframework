const BuzzPostItem = require("../../../model/buzz/BuzzPostItem");
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";
import BuzzPostModuleTag from "../../buzz/BuzzPostModuleTag";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.buzz");

const MyBuzzPostItem = React.createClass({
    propTypes: {
        buzz: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        buzzTypeCls: React.PropTypes.string,
        onShare: React.PropTypes.func,
        canShare: React.PropTypes.bool,
        index: React.PropTypes.number,
        programId:React.PropTypes.number,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            canShare: false,
            onShare: Utils.emptyFn,
            index: 0,
            programId:0
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            isDeletionInProgress: false,
            isDeleted: false,
            isTextFadeRequired: false
        }
    },

    componentDidUpdate:function() {
        if(!this.state.isTextFadeRequired) {
            var element = this.contentElement;
            var hasOverflowingChildren = element.offsetHeight < element.scrollHeight ||
                element.offsetWidth < element.scrollWidth;
            if(hasOverflowingChildren) {
                this.setState({
                    isTextFadeRequired: hasOverflowingChildren
                })
            }
        }
    },

    render: function () {
        var buzz = this.props.buzz;
        var buzzPostId = this.props.buzz.buzzPostId;
        var isCreatedByMe = (buzz.createdBy === this.props.user.userId);
        var viewCountsText = (buzz.viewCount === 1) ? S.getLocaleText("common.view") : S.getLocaleText("common.views");
        var commentsCountText = (buzz.getTotalResponsesCount() === 1) ? S.getLocaleText("buzzView.response") : S.getLocaleText("buzzView.responses");
        var me = this;
        var toShowVideo = null,
            attachmentPreviews = [], attachmentInfo = "", attachmentId = 0, attachmentList = "", typeCls = "",
            actionButtonsList = "";
        for (var i = 0; i < this.props.buzz.attachments.length; i++) {
            var attachment = this.props.buzz.attachments[i];
            var fileIcon = Skilltron.app.SimpleFileHelper.getFileIconFromExtension(attachment.fileExtension, "staticfile");
            if (attachment.isPreviewable()) {
                if (attachment.isImage()) {
                    typeCls = "image";
                }
                else if (attachment.isDocument()) {
                    typeCls = "document";
                }
                else if (attachment.isVideo()) {
                    typeCls = "video";
                }

                var attachmentToDisplay = new Skilltron.model.BuzzPostItemAttachment(Object.assign({}, attachment));
                attachmentInfo = <div
                    className={"attachment-info {0}".format(typeCls)}>
                    <AppIcon ctrCls="attachment-file-type-icon" iconCls={fileIcon}/>
                </div>;

                if (attachment.isDocument()) {
                    attachmentToDisplay.fileExtension = "jpg";
                }

                attachmentPreviews.push(
                    <SkilltronUI.view.buzz.BuzzPostAttachmentView
                        key={attachment.attachmentId} buzzPostId={buzzPostId} user={me.props.user}
                        isBuzzPostPublished={!me.props.buzz.isDraft()}
                        buzzPostAttachment={attachmentToDisplay}
                        isListView={true}
                        enablePreventDefault={true}
                    />
                );
                attachmentId = attachment.attachmentId;
                break;
            }
        }

        if (attachmentPreviews.length > 0) {
            attachmentList = (
                <div className={"buzz-attachment-container landing-page-list " + typeCls} data-dz-unique-id={`${this.getUniqueId()}-attachments-list`}>
                    {attachmentPreviews}
                    {attachmentInfo}
                </div>);
        }
        
        var buzzPostMetaData = {};
        try {
            buzzPostMetaData = JSON.parse(this.props.buzz.buzzPostMetaData || "{}")
        } catch (err) {}

        var artifactPreviewBox = '';
        var isArtifactView = false;
        if(!!buzzPostMetaData.actionContext){
            actionButtonsList = this.getActionButtons(buzzPostMetaData);
            if((buzzPostMetaData.actionContext == Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT || buzzPostMetaData.actionContext == Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.MODULE)
                && !!buzzPostMetaData.contextMeta
                && !!buzzPostMetaData.contextMeta.title ){
                artifactPreviewBox = (
                    <SkilltronUI.view.buzz.BuzzPostArtifactDisplay artifact={buzzPostMetaData.contextMeta}/>
                );
                isArtifactView = true;
            }
        }

        var userThumbnail = "";
        if (buzz.authorProfileImage == null || buzz.authorProfileImage === "") {
            userThumbnail = (<div className={"user-thumbnail user-thumbnail-list"}>
                <div className="thumbnail-name buzz-user-image" data-dz-unique-id={`${this.getUniqueId()}-buzz-author-img`}>
                    {Skilltron.model.User.getProfileAlias(buzz.authorName)}
                </div>
            </div>);
        } else {
            userThumbnail = (
                <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail buzz-user-image"
                                            uniqueId={`${this.getUniqueId()}-buzz-author-img`}
                                             imageUrl={Skilltron.app.SimpleFileHelper.getThumbnailUrl(buzz.authorProfileImage)}/>
            )
        }

        var buzzContextIcon = (buzz.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) ? "icon-participants" : "";
        var readMoreBtn = (this.props.buzzType === 3) ? <AppButton buttonLabel={S.getLocaleText("buzzView.readMoreButton")}
                                                                   buttonCls="read-more-btn"/> : "";
        var createdOnOrDraft = (
            <div className={"buzz-post-time"} data-dz-unique-id={`${this.getUniqueId()}-buzz-post-time`}>
                <AppIcon iconCls={"icon-clock"} ctrCls={"icon-buzz-clock"}/>
                {moment(moment.utc(buzz.createdOn).toDate()).fromNow()}
            </div>);
        if (buzz.isDraft()) {
            createdOnOrDraft = (
                <div className={"buzz-post-time"} data-dz-unique-id={`${this.getUniqueId()}-buzz-post-time`}>
                    <div className="draft-buttons">
                        <AppButton buttonCls="buzz-post-edit-button" buttonIconCls="icon-edit" />
                        <AppButton buttonCls="buzz-post-trash-button deletion-icon" buttonIconCls="icon-trash"
                                   clickHandler={this.showDeleteConfirmationOverlay}/>
                    </div>
                </div>);
        }
        var unreadIcon = "";
        if (buzz.isUnRead) {
            unreadIcon = <div className={"unread-icon-container"} data-dz-unique-id={`${this.getUniqueId()}-un-read`}>
                <AppIcon iconCls="icon-unread-message" ctrCls={"unread-icon"}/>
            </div>
        }

        var canArchiveForPrivateCollection = false;
        if (buzz.buzzPostMetaData) {
            var metaInfo = JSON.parse(buzz.buzzPostMetaData);
            if (typeof metaInfo.allowPrivateArchiving !== "undefined") {
                canArchiveForPrivateCollection = (metaInfo.allowPrivateArchiving === true && (buzz.createdBy !== this.props.user.userId));
            }
        }

        var shareBtn = (this.props.canShare && !this.isIdapPost() && !canArchiveForPrivateCollection) ?
            <AppButton buttonCls="buzz-post-share-button" buttonIconCls="icon-share2"
                       clickHandler={this.onShare}/> : "";
        var commentText = "";
        var containerCls = "";
        if(buzz.commentedText) {
            commentText = (
                <div className={"buzz-comment-ctr"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comments`}>
                    <div className={"buzz-comment"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comment-item`}>
                        <div className={"commented-by"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comment-by`}>
                            {buzz.commentedText[0].fullName}
                        </div>
                        {"{0}".format(buzz.commentedText[0].commentType === 0 ? " replied" : " commented")}
                    </div>
                    <div className={"commented-on"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comment-on`}>
                        <AppIcon iconCls={"icon-clock"} ctrCls={"icon-buzz-clock"}/>
                        {moment(moment.utc(buzz.commentedText[0].commentedOn).toDate()).fromNow()}
                    </div>
                </div>);
            containerCls = "buzz-details-container"
        }
        var fadeOutCtr = (this.state.isTextFadeRequired && !isArtifactView) ? <div className={"text-fade"} data-dz-unique-id={`${this.getUniqueId()}-text-fade`}></div> : "";

        var clipboardCtrCls="";
        if(!buzz.isUnRead){
            clipboardCtrCls="buzz-unread";
        }
        var copyToClipboard=!me.props.buzz.isDraft() ?<SkilltronUI.util.CopyToClipBoard
                                sharableLinkUrl = {Skilltron.app.AppHelper.getServerUrl("api/buzz/getSharableLinkForBuzz/{0}".format(this.props.buzz.buzzPostId))}
                                ctrCls={clipboardCtrCls}
                                />:'';
        var buzzPostMetaData = JSON.parse(buzz?.buzzPostMetaData || '{}');
        var isModuleShared = !!buzzPostMetaData?.contextMeta?.moduleType;
        var isModuleLevelBuzz = buzz.buzzPostShareType === BuzzPostItem.ShareTypes.SPECIFIC_MODULE
        var shouldDisplayBuzzTag = !!buzz.contextName && !isModuleLevelBuzz;

        return (
            <li className={"buzz-row-item " + this.props.buzzTypeCls} data-index={this.props.index}
                onClick={this.navigateToBuzzPostDetail}>
                {commentText}
                <div className={"buzz-details {0}".format(containerCls)}>
                    <div className={"buzz-user-details"} data-dz-unique-id={`${this.getUniqueId()}-buzz-user-detail`}>
                        {userThumbnail}
                        <div className={"user-details-container"}>
                            <span className={"buzz-user-name"} data-dz-unique-id={`${this.getUniqueId()}-buzz-author-name`}>{buzz.authorName}</span>
                            <span className={"buzz-user-designation"}/>
                        </div>
                        {createdOnOrDraft}
                    </div>
                    {!isModuleShared && isModuleLevelBuzz && <BuzzPostModuleTag buzz={buzz}/>}
                    {actionButtonsList}
                    {attachmentList}
                    <div ref={function(el){me.contentElement = el}} className={"buzz-post-details text"} data-dz-unique-id={`${this.getUniqueId()}-buzz-post-details`}
                         dangerouslySetInnerHTML={{__html: buzz.buzzPostContent.sanitizeForXSS()}}/>
                    {artifactPreviewBox}
                    {fadeOutCtr}
                    {readMoreBtn}
                    {
                        shouldDisplayBuzzTag && <SkilltronUI.util.AppTag title={buzz.contextName} iconCls={buzzContextIcon} uniqueId={`${this.getUniqueId()}-context-name-tag`}/>
                    }

                </div>
                <div className={"views-comments-container"}>
                    <div className={"views-container"} data-dz-unique-id={`${this.getUniqueId()}-buzz-view-container`}>
                        <AppIcon iconCls={"icon-buzz-views"} ctrCls={"icon-buzz-views"}/>
                        <span className={"views-text"} data-dz-unique-id={`${this.getUniqueId()}-buzz-view-count`}>{buzz.viewCount} {viewCountsText}</span>
                    </div>
                    <div className={"comments-container"}>
                        <AppIcon iconCls={"icon-buzz-comments"} ctrCls={"icon-buzz-comments"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comment-container`}/>
                        <span className={"comments-text"} data-dz-unique-id={`${this.getUniqueId()}-buzz-comment-count`}>{buzz.getTotalResponsesCount()} {commentsCountText}</span>
                    </div>
                    {shareBtn}
                    {unreadIcon}
                    {copyToClipboard}
                </div>
                {this.checkAndRenderDeleteConfirmationOverlay()}
            </li>
        );
    },

    getActionButtons: function(buzzMeta){
        if(!this.props.user.hasContext([Skilltron.app.AppHelper.UserContexts.LEARNER])){
            return (null);
        }
        var button = '';
        switch (buzzMeta.actionContext) {
            case Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT:
                button = (
                    <AppButton  buttonLabel={S.getLocaleText("buzzView.viewArticle").format((buzzMeta.contextMeta || {}).artifactType || S.getLocaleText("common.artefact"))}
                                clickHandler={this.onActionButtonClick.bind(this, buzzMeta.actionContext, buzzMeta)} />
                )
                break;
            case Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.MODULE:
                button = (
                    <AppButton  buttonLabel={S.getLocaleText("buzzView.viewModule")}
                                clickHandler={this.onActionButtonClick.bind(this, buzzMeta.actionContext, buzzMeta)} />
                );
                break;
            default:
                break;
        }
        return (
            <div className={"buzzpost-item-action-button-ctr"} data-dz-unique-id={`${this.getUniqueId()}-buzz-post-actions`}>
                {button}
            </div>
        );
    },
    onActionButtonClick: function(actionContext, buzzMeta, event){
        event.stopPropagation();
        switch (actionContext) {
            case Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT:
                var url = Skilltron.model.ArtifactModule.getShareUrl(
                    buzzMeta.contextId,
                    buzzMeta.contextMeta.artifactType,
                    buzzMeta.contextMeta.title,
                    Skilltron.model.Artifact.ViewSource.BUZZ
                );
                Skilltron.app.AppHelper.navigateToUrl(url);
                break;
            case Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.MODULE:
                var url = buzzMeta.actionUrl;
                Skilltron.app.AppHelper.navigateToUrl(url);
                break;
            default:
                break;
        }
    },

    isIdapPost: function () {
        var isIdapPost = false;
        if (this.props.buzz.buzzPostMetaData) {
            var buzzMetaObject = JSON.parse(this.props.buzz.buzzPostMetaData);
            isIdapPost = typeof buzzMetaObject.journeyId !== "undefined";
        }
        return isIdapPost;
    },

    onShare: function (e) {
        e.stopPropagation();
        var buzzPostId = this.props.buzz.buzzPostId;
        this.props.onShare(buzzPostId);
    },

    showDeleteConfirmationOverlay: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: true
        });
    },

    hideDeleteConfirmationOverlay: function (e) {
        e.stopPropagation();
        this.setState({
            showDeleteConfirmation: false
        });
    },

    checkAndRenderDeleteConfirmationOverlay: function () {
        var iconCtrCls = this.props.isDetailedView ? "hide" : "",
            confirmationOverlay = "";
        if (this.state.showDeleteConfirmation) {
            var deleteOverlayContent = (
                <div className="buzz-alert">
                    <AppIcon iconCls="icon-questions" ctrCls={"alert-notification-icon not-themed " + iconCtrCls}/>
                    <div className="text-center confirmation-text">
                        {S.getLocaleText("buzzView.buzzDeleteConfirmation")}
                    </div>
                    <AppButton buttonIconCls="icon-close-delete" buttonCls="negative-button"
                               buttonLabel="common.noButton"
                               clickHandler={this.hideDeleteConfirmationOverlay}/>
                    <AppButton buttonIconCls="icon-okay"
                               buttonLabel="common.yesButton"
                               clickHandler={this.deleteBuzzPost}/>
                </div>);

            if (this.state.isDeletionInProgress) {
                deleteOverlayContent =
                    <div className="buzz-alert">{S.getLocaleText("buzzView.deleteBuzzInProgress")}</div>
            }

            confirmationOverlay = (
                <SkilltronUI.util.LocalizedOverlay>
                    {deleteOverlayContent}
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return confirmationOverlay;
    },

    deleteBuzzPost: function (e) {
        e.stopPropagation();
        var buzzPostId = this.props.buzz.buzzPostId, me = this;
        this.setState({
            isDeletionInProgress: true
        });
        var deleteBuzzPostRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/deleteBuzzPost/{0}".format(buzzPostId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (me.props.isDetailedView) {
                    var landingUrl = me.props.user.getProgramLandingPageUrl(me.props.programId, (Skilltron.model.User.isLearner(me.props.userContext) && !me.props.user.isK12Segment()));
                    if (Skilltron.model.User.isLearner(me.props.userContext) && !me.props.user.isK12Segment()) {
                        Skilltron.app.AppHelper.navigateToUrl(landingUrl + "/fullscreen/buzzView");
                    }
                    else {
                        Skilltron.app.AppHelper.navigateToUrl(landingUrl);
                    }
                    /*Skilltron.app.AppHelper.navigateToUrl("/programs/{0}".format(me.props.programId));*/
                } else {
                    me.setState({
                        isDeletionInProgress: false,
                        showDeleteConfirmation: false,
                        isDeleted: true
                    }, function () {
                        setTimeout(function () {
                            me.setState({
                                isDeleted: false
                            }, function () {
                                me.props.onDelete(buzzPostId);
                            });
                        }, 500); // 500ms is the deletion animation delay [.wipeout-animation-cls]
                    });
                }
            }
        });
        deleteBuzzPostRequest.submitRequest();
    },

    navigateToBuzzPostDetail: function (e, selectedBuzzPost) {
        e.stopPropagation();
        const isLearnerView = this.props.userContext === Skilltron.app.AppHelper.UserContexts.LEARNER ||
                              this.props.userContext === Skilltron.app.AppHelper.UserContexts.STUDENT
        const url = (isLearnerView ? "/l" : "") + "/programs/{0}/buzz/{1}";
        if (!this.props.contextId) {
            Skilltron.app.AppHelper.navigateToUrl(url
                .format(this.props.programId, this.props.buzz.buzzPostId),true);
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}/{1}/buzz/{2}"
                .format(0, this.props.contextId, selectedBuzzPost.buzzPostId));
        }
    },

    getUniqueId: function() {
        return `my-buzz-post-item-1743666429424-${this.props.buzz.buzzPostId}`
    }
});

SkilltronUI.view.corporate.buzz.MyBuzzPostItem = withUniqueId(MyBuzzPostItem);