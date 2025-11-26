import BuzzPostModuleTag from "../../buzz/BuzzPostModuleTag";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.buzz");

SkilltronUI.view.corporate.buzz.CorpBuzzPostItem = React.createClass({
    propTypes: {
        buzz: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        buzzTypeCls: React.PropTypes.string,
        onShare: React.PropTypes.func,
        canShare: React.PropTypes.bool,
        index: React.PropTypes.number,
        programId:React.PropTypes.number,
        isLoading: React.PropTypes.bool,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            canShare: false,
            index: 0,
            onShare: Utils.emptyFn,
            programId:0,
            isLoading: false
        };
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

    getInitialState: function () {
        return {
            isTextFadeRequired: false
        }
    },

    render: function () {
        var buzz = this.props.buzz;
        var buzzPostId = this.props.buzz.buzzPostId;
        var commentText = "";
        var containerCls="";
        var viewCountsText = (buzz.viewCount === 1) ? S.getLocaleText("common.view") : S.getLocaleText("common.views");
        var commentsCountText = (buzz.getTotalResponsesCount() === 1) ? S.getLocaleText("buzzView.response") : S.getLocaleText("buzzView.responses");
        var me = this;
        var toShowVideo = "",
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
                    toShowVideo = "expanded-item"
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
                <div className={"buzz-attachment-container landing-page-list " + typeCls}>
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

        var userThumbnail = <SkilltronUI.util.ThumbnailImage key={buzz.buzzPostId}
                                         imageUrl={buzz.authorProfileImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(buzz.authorProfileImage) : null}
                                         renderText={buzz.authorName}
                                         ctrCls={"user-thumbnail round-thumbnail buzz-user-image show-loading-placeholder"} />

        var canArchiveForPrivateCollection = false;
        if (buzz.buzzPostMetaData) {
            var metaInfo = JSON.parse(buzz.buzzPostMetaData);
            if (typeof metaInfo.allowPrivateArchiving !== "undefined") {
                canArchiveForPrivateCollection = (metaInfo.allowPrivateArchiving === true && (buzz.createdBy !== this.props.user.userId));
            }
        }

        var buzzContextIcon = (buzz.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM) ? "icon-participants" : "";
        var readMoreBtn = (this.props.buzzType === 3) ? <AppButton buttonLabel={S.getLocaleText("buzzView.readMoreButton")}
                                                                   buttonCls="read-more-btn"/> : "";
        var createdOnOrDraft = (
            <div className={"buzz-post-time show-loading-placeholder"}>
                <AppIcon iconCls={"icon-clock"} ctrCls={"icon-buzz-clock"}/>
                {moment(moment.utc(buzz.createdOn).toDate()).fromNow()}
            </div>);

        var unreadIcon = "";
        if (buzz.isUnRead) {
            unreadIcon = <div className={"unread-icon-container"}>
                <AppIcon iconCls="icon-unread-message" ctrCls={"unread-icon"}/>
            </div>
        }
        var shareBtn = (this.props.canShare && !this.isIdapPost() && !canArchiveForPrivateCollection) ?
            <AppButton buttonCls={"buzz-post-share-button {0}".format(buzz.isUnRead ? "remove-left" : "")} buttonIconCls="icon-share2"
                       clickHandler={this.onShare}/> : "";

        var canArchiveForPrivateCollection = false;
        if (buzz.buzzPostMetaData) {
            var metaInfo = JSON.parse(buzz.buzzPostMetaData);
            if (typeof metaInfo.allowPrivateArchiving !== "undefined") {
                canArchiveForPrivateCollection = (metaInfo.allowPrivateArchiving === true && (buzz.createdBy !== this.props.user.userId));
            }
        }

        if(buzz.commentedText) {
            commentText = (
                <div className={"buzz-comment-ctr"}>
                    <div className={"buzz-comment"}>
                        <div className={"commented-by"}>
                            {buzz.commentedText[0].fullName}
                        </div>
                            {"{0}".format(buzz.commentedText[0].commentType === 0 ? " replied" : " commented")}
                    </div>
                    <div className={"commented-on"}>
                        <AppIcon iconCls={"icon-clock"} ctrCls={"icon-buzz-clock"}/>
                        {moment(moment.utc(buzz.commentedText[0].commentedOn).toDate()).fromNow()}
                    </div>
                </div>);
            containerCls = "buzz-details-container"
        }

        var fadeOutCtr = (this.state.isTextFadeRequired && !isArtifactView) ? <div className={"text-fade"}></div> : "";
        
        var CopyToClipboard= !me.props.buzz.isDraft() ?<SkilltronUI.util.CopyToClipBoard
                                sharableLinkUrl = {Skilltron.app.AppHelper.getServerUrl("api/buzz/getSharableLinkForBuzz/{0}".format(this.props.buzz.buzzPostId))}
                                ctrCls="show-loading-placeholder"
                                />:'';
        var buzzPostMetaData = JSON.parse(buzz?.buzzPostMetaData || '{}');
        var isModuleShared = !!buzzPostMetaData?.contextMeta?.moduleType;
        var isModuleLevelBuzz = buzz.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE
        var shouldDisplayBuzzTag = !!buzz.contextName && !isModuleLevelBuzz;
        
        return (
            <li className={"buzz-row-item item-differentiator {0} {1} {2}".format(this.props.buzzTypeCls,toShowVideo,this.props.isLoading ? "loading-view" :"")} data-index={this.props.index}
                onClick={this.props.isLoading ? Utils.emptyFn : this.navigateToBuzzPostDetail}>
                {commentText}
                <div className={"buzz-details {0}".format(containerCls)}>
                    <div className={"buzz-user-details"}>
                        {userThumbnail}
                        <div className={"user-details-container"}>
                            <span className={"buzz-user-name show-loading-placeholder"}>{buzz.authorName}</span>
                            {createdOnOrDraft}
                        </div>
                    </div>
                    {CopyToClipboard}
                    {!isModuleShared && isModuleLevelBuzz && <BuzzPostModuleTag buzz={buzz}/>}
                    {actionButtonsList}
                    {attachmentList}
                    {
                        shouldDisplayBuzzTag && <SkilltronUI.util.AppTag title={buzz.contextName} iconCls={buzzContextIcon}/>
                    }
                </div>
                <div className={"buzz-post-details-ctr"}>
                    <div ref={
                        function(el){
                            me.contentElement = el}} className={"buzz-post-details text show-loading-placeholder {0} {1}".format(typeCls,isArtifactView? "artifact-item" : "")}
                         dangerouslySetInnerHTML={{__html: buzz.buzzPostContent.sanitizeForXSS()}}/>
                    {artifactPreviewBox}
                    {fadeOutCtr}
                    {readMoreBtn}
                </div>
                {!me.props.buzz.isDraft() ? <div className={"views-comments-container"}>
                     <div className={"views-container"}>
                        <AppIcon iconCls={"icon-buzz-views"} ctrCls={"icon-buzz-views"}/>
                        <span className={"views-text show-loading-placeholder"}>{buzz.viewCount} {viewCountsText}</span>
                    </div>
                    <div className={"comments-container"}>
                        <AppIcon iconCls={"icon-buzz-comments"} ctrCls={"icon-buzz-comments"}/>
                        <span className={"comments-text show-loading-placeholder"}>{buzz.getTotalResponsesCount()} {commentsCountText}</span>
                    </div>
                    {unreadIcon}
                    {shareBtn}
                </div> :<div className={"views-comments-container show-loading-placeholder"}>
                    <SkilltronUI.util.AppTag ctrCls="buzz-type type-tag" title={S.getLocaleText("buzzView.tagDraft")} />
                </div>}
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
                );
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
            <div className={"buzzpost-item-action-button-ctr"}>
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
    }
});
