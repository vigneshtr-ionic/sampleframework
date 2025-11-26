/**
 * Created by ragu on 30-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostItemDisplay = React.createClass({
    propTypes: {
        isDetailedView: React.PropTypes.bool.isRequired,
        selectedAttachmentNumber: React.PropTypes.number,
        onClick: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        onAttachmentSelection: React.PropTypes.func,
        buzzItem: React.PropTypes.object.isRequired,
        onProfileSelect: React.PropTypes.func,
        programId: React.PropTypes.number,
        userContext: React.PropTypes.number,
        buzzTypeCls: React.PropTypes.string,
        onShare: React.PropTypes.func,
        canShare: React.PropTypes.bool,
        authorInfoSettings: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            selectedAttachmentNumber: 0,
            onClick: Utils.emptyFn,
            onAttachmentSelection: Utils.emptyFn,
            onProfileSelect: Utils.emptyFn,
            onShare: Utils.emptyFn,
            canShare: false
        }
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false,
            isDeletionInProgress: false,
            isDeleted: false,
            profileDocumentLink: "",
            showCopyThis: false,
            displayCopiedMessage: false
        };
    },

    render: function () {
        var recentViewers = [], andSoOn = "", recentViewedIds = [];
        var recentViewersData = this.props.buzzItem.recentViewers;
        var unReadIconCls = "";
        var isCreatedByMe = (this.props.buzzItem.createdBy === this.props.user.userId);
        var artifactPreviewBox = "";
        if (recentViewersData.length > 0) {
            for (var i = 0; (i < 3 && i < recentViewersData.length); i++) {
                var viewerInitials = (recentViewersData[i].viewedUserImage === null || recentViewersData[i].viewedUserImage === "") ? Skilltron.model.User.getProfileAlias(recentViewersData[i].viewedUserName) : "";
                var profileImage = (recentViewersData[i].viewedUserImage === null || recentViewersData[i].viewedUserImage === "") ?
                    <div className="round-thumbnail user-thumbnail-list" key={i}>
                        <div className="thumbnail-name">
                            {viewerInitials}
                        </div>
                    </div> : <SkilltronUI.util.SlickImage key={i} ctrCls="user-thumbnail round-thumbnail"
                                                          imageUrl={recentViewersData[i].viewedUserImage}/>;
                recentViewers.push(profileImage);
            }
            if (recentViewersData.length > 3) {
                andSoOn = <AppButton buttonCls="recent-view-expand" buttonLabel="..."/>;
            }
            recentViewedIds = recentViewersData.map(function (recentViewer) {
                return recentViewer.userId;
            }, this);
        }

        unReadIconCls = (this.props.buzzItem.isUnRead) ? "" : " invisible";
        unReadIconCls = (this.props.isDetailedView) ? " hide" : unReadIconCls;
        var responseSummary = "",
            createdOnOrDraft = (
                <div className="posted-date">
                    {moment(moment.utc(this.props.buzzItem.createdOn).toDate()).fromNow()}
                </div>);
        var canArchiveForPrivateCollection = false;
        if (this.props.buzzItem.buzzPostMetaData) {
            var metaInfo = JSON.parse(this.props.buzzItem.buzzPostMetaData);
            if (typeof metaInfo.allowPrivateArchiving !== "undefined") {
                canArchiveForPrivateCollection = (metaInfo.allowPrivateArchiving === true && (this.props.buzzItem.createdBy !== this.props.user.userId));
            }
        }
        var shareBtn = (this.props.canShare && !this.isIdapPost() && !canArchiveForPrivateCollection) ?
            <AppButton buttonCls="buzz-post-share-button" buttonIconCls="icon-share2"
                       clickHandler={this.onShare}/> : "";
        if (this.props.buzzItem.isDraft()) {
            createdOnOrDraft = (
                <div className="draft-buttons">
                    <AppButton buttonCls="buzz-post-edit-button" buttonIconCls="icon-edit"/>
                    <AppButton buttonCls="buzz-post-trash-button deletion-icon" buttonIconCls="icon-trash"
                               clickHandler={this.showDeleteConfirmationOverlay}/>
                </div>);
        } else if (this.props.buzzItem.viewCount > 0) {
            var viewsText = (this.props.buzzItem.viewCount === 1) ? S.getLocaleText("common.view") : S.getLocaleText("common.views");
            var responsesBreakup = "",
                responseText = this.props.buzzItem.getTotalResponsesCount() === 1 ? S.getLocaleText("buzzView.response") : S.getLocaleText("buzzView.responses");

            if (this.props.buzzItem.textReplyCount > 0 || this.props.buzzItem.getMediaResponsesCount() > 0) {
                responsesBreakup = (
                    <div className="response-buttons">
                        <SkilltronUI.util.ScalarDisplay ctrCls="text-comment" clsName="icon-text-reply"
                                                        displayValue={this.props.buzzItem.textReplyCount.toString()}
                                                        caption=""/>
                        <SkilltronUI.util.ScalarDisplay ctrCls="video-comment" clsName="icon-video-reply"
                                                        displayValue={this.props.buzzItem.getMediaResponsesCount().toString()}
                                                        caption=""/>
                    </div>);
            }

            var artifactViewButton = "";

            if (this.props.buzzItem.buzzPostMetaData) {
                var metaInfo = JSON.parse(this.props.buzzItem.buzzPostMetaData);
                if (metaInfo.actionContext == Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT) {
                    var artifact = metaInfo.contextMeta || {};
                    artifactPreviewBox = (
                        <div className={"col-xs-12"}>
                            <SkilltronUI.view.buzz.BuzzPostArtifactDisplay artifact={artifact}/>
                        </div>
                    )
                    if(this.props.user.hasContext([Skilltron.app.AppHelper.UserContexts.LEARNER])) {
                        artifactViewButton = <div className={"artifact-view-btn"}>
                            <AppButton
                                buttonLabel={S.getLocaleText("buzzView.viewArticle").format((metaInfo.contextMeta || {}).artifactType || S.getLocaleText("common.artefact"))}
                                clickHandler={this.viewArtifact.bind(null, metaInfo)}/>
                        </div>
                    }
                }
            }


            responseSummary = (
                <div className="footer-container">
                    <div className="view-count-text">
                        <span className="view-count">{this.props.buzzItem.viewCount}</span>
                        <span>{viewsText}</span>
                    </div>
                    <div className="recent-viewed-user-pics">
                        {recentViewers}
                        {andSoOn}
                    </div>
                    {artifactViewButton}
                    <div className="response-highlights">
                        <div
                            className="total-response view-count">{this.props.buzzItem.getTotalResponsesCount()}</div>
                        <div className="response-text view-count-text">{responseText}</div>
                    </div>
                    {responsesBreakup}
                </div>);
        }

        var ctrCls = this.state.isDeleted ? " deletion-animation-cls" : "", bottomLine = "",
            buzzPostContentDisplayValue = String.lineBreakToNewline(this.props.buzzItem.buzzPostContent);
        if (this.state.isDeleted) {
            ctrCls += " deletion-animation-cls";
        }
        if (this.props.isDetailedView) {
            ctrCls += " detailed-view not-clickable";
        } else {
            bottomLine = <span className="bottom-line"/>;
        }


        if (isCreatedByMe || this.props.user.canPerformAdministration()) {
            ctrCls += " is-deletable"
        }

        var nameChar = (this.props.buzzItem.authorProfileImage === '') ? Skilltron.model.User.getProfileAlias(this.props.buzzItem.authorName) : "";


        var buzzContentText = "";
        if (this.props.allowRichText) {
            buzzContentText = <div className="feed-text"
                                   dangerouslySetInnerHTML={{__html: buzzPostContentDisplayValue.sanitizeForXSS()}}></div>;
        } else {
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
            buzzContentText = <Linkify tagName="div" className="feed-text"
                                       options={linkProps}
                                       onClick={this.showCopyButton}>{buzzPostContentDisplayValue}</Linkify>;
        }
        var readMoreBtn = (this.props.buzzType === 3) ? <AppButton buttonLabel={S.getLocaleText("buzzView.readMoreButton")}
                                                                   buttonCls="read-more-btn"/> : "";
        var authorMetaString = "", authorMeta = "";
        if (this.props.isDetailedView && (this.props.authorInfoSettings && this.props.authorInfoSettings.isRequired)) {
            this.props.authorInfoSettings.allowedFields.forEach(function (fieldId) {
                authorMetaString += this.props.buzzItem.authorMetaData[fieldId];
            }, this);
            authorMeta = <div className="buzz-author-udf"> {authorMetaString}</div>;
        }


        var mainContent = (
                <div className="full-height">
                    <AppIcon iconCls="icon-unread-message" ctrCls={"unread-icon" + unReadIconCls}/>
                    <div className="buzz-item-author">
                        {(this.props.buzzItem.authorProfileImage === '') ?
                            <div className="round-thumbnail large-thumbnail name-thumbnail">
                                <div className="thumbnail-name">
                                    {nameChar}
                                </div>
                            </div> :
                            <SkilltronUI.util.SlickImage ctrCls="user-thumbnail round-thumbnail large-thumbnail"
                                                         imageUrl={this.props.buzzItem.getThumbnailUrl()}/>}
                        <div className="buzz-posted-by">{this.props.buzzItem.authorName}</div>
                        {authorMeta}
                    </div>
                    <div className="buzz-content">
                        {shareBtn}
                        {createdOnOrDraft}
                        <div className="buzz-post-content-text">
                            {buzzContentText}
                            {artifactPreviewBox}
                            {readMoreBtn}
                        </div>
                        {this.checkAndShowAttachments()}
                        {responseSummary}
                        {this.showAudienceInfoForDetailedView()}
                        {this.props.isDetailedView ? "" : this.checkAndRenderDeleteConfirmationOverlay()}
                    </div>
                </div>
        );
        if (this.props.isDetailedView) {
            mainContent = <Scrollbars className="scrollbar-ctr">{mainContent}</Scrollbars>;
        }

        return (
            <li className={"col-xs-12 buzz-item-container user-thumbnail-list " + this.props.buzzTypeCls + ctrCls}
                onClick={this.openDetailedView}>
                <div className="buzz-item-detailed-view">
                    {mainContent}
                </div>
                {this.showDeleteButtonArea()}
            </li>);
    },

    onShare: function (e) {
        e.stopPropagation();
        var buzzPostId = this.props.buzzItem.buzzPostId;
        this.props.onShare(buzzPostId);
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

    checkAndShowAttachments: function () {
        var attachmentsDisplay = "";
        if (this.props.buzzItem.attachments.length > 0) {
            var attachmentItems = [];
            var canArchiveForPrivateCollection = false;
            if (this.props.buzzItem.buzzPostMetaData) {
                var metaInfo = JSON.parse(this.props.buzzItem.buzzPostMetaData);
                if (typeof metaInfo.allowPrivateArchiving !== "undefined") {
                    canArchiveForPrivateCollection = (metaInfo.allowPrivateArchiving === true && (this.props.buzzItem.createdBy !== this.props.user.userId));
                }
            }
            this.props.buzzItem.attachments.forEach(function (attachment, index) {
                attachmentItems.push(
                    <SkilltronUI.view.buzz.BuzzPostAttachmentDisplay key={attachment.attachmentId}
                                                                     canArchiveForPrivateCollection={canArchiveForPrivateCollection}
                                                                     notSelectable={!this.props.isDetailedView}
                                                                     isSelected={this.props.selectedAttachmentNumber === index + 1}
                                                                     onAttachmentSelection={this.props.onAttachmentSelection}
                                                                     notDeletable={true}
                                                                     renderVisually={true}
                                                                     user={this.props.user}
                                                                     buzzPostAttachment={attachment}/>);
            }, this);

            attachmentsDisplay =
                <ul className="buzz-attachments-list attachment-panel">
                    {attachmentItems}
                </ul>;
        }

        return attachmentsDisplay;
    },

    isIdapPost: function () {
        var isIdapPost = false;
        if (this.props.buzzItem.buzzPostMetaData) {
            isIdapPost = typeof this.props.buzzItem.buzzPostMetaData.journeyId !== "undefined";
        }
        return isIdapPost;
    },

    showDeleteButtonArea: function () {
        var toReturn = "";
        if (!this.props.isDetailedView) {
            toReturn = "";
        } else if (this.props.buzzItem.createdBy === this.props.user.userId || this.props.user.isSuperAdmin()) {
            toReturn = (
                <div className="delete-button-container">
                    <AppButton buttonCls="buzz-post-trash-button" buttonIconCls="icon-trash"
                               buttonLabel={S.getLocaleText("buzzView.deleteBuzzPost")} clickHandler={this.showDeleteConfirmationOverlay}/>
                    {this.checkAndRenderDeleteConfirmationOverlay()}
                </div>);
            var commentsCount = this.props.buzzItem.getTotalResponsesCount();
            var isk12AndCommentsAvailable = (this.props.user.isK12Segment() && (commentsCount > 0));
            if (isk12AndCommentsAvailable && !this.props.user.canPerformAdministration()) {
                toReturn = "";
            }
        }
        return toReturn;
    },

    showAudienceInfoForDetailedView: function () {
        var toRender = "", sharedWith;
        if (this.props.isDetailedView) {
            var message;
            switch (this.props.buzzItem.buzzPostShareType) {
                case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT:
                    var shareText = this.props.buzzItem.contextName;
                    if (this.props.buzzItem.batchName !== "") {
                        shareText = "{0} - {1}".format(shareText, this.props.buzzItem.batchName);
                    }
                    message =
                        <span>{S.getLocaleText("buzzView.sharedCollegues.specificUsersOfContext").format(shareText)}</span>;
                    break;
                case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE:
                case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC:
                    message = this.renderSharedColleagues();
                    sharedWith = <SkilltronUI.util.UserListingWidget ctrCls="hidden-xs" canSelectUser={true}
                                                                     userSelectHandler={this.showUserProfileDocument}
                                                                     userList={this.props.audiencesDetail}/>;
                    break;
                case 1:
                    message = S.getLocaleText("buzzView.sharedCollegues.withAll");
                    break;
                case Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM:
                    message = S.getLocaleText("buzzView.sharedCollegues.withTeam").format(this.props.buzzItem.contextName);
                    break;
            }
            toRender = (
                <div className="shared-with">
                    {message}
                    {sharedWith}
                </div>);

        } else if (this.props.buzzItem.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT && this.props.buzzItem.contextName !== "") {
            var tagText = this.props.buzzItem.contextName;
            if (this.props.buzzItem.batchName !== "") {
                tagText = "{0} - {1}".format(tagText, this.props.buzzItem.batchName);
            }
            toRender = <SkilltronUI.view.buzz.TagDisplay tagText={tagText}/>;
        }
        return toRender;
    },

    renderSharedColleagues: function () {
        var shareString = "";
        var colleagues = this.props.audiencesDetail;
        if (colleagues.length === 1) {
            shareString = S.getLocaleText("buzzView.sharedCollegues.withOne").format(colleagues[0].userFullName);
        }

        if (colleagues.length === 2) {
            shareString = S.getLocaleText("buzzView.sharedCollegues.withTwo").format(colleagues[0].userFullName, colleagues[1].userFullName);
        }

        if (colleagues.length === 3) {
            shareString = S.getLocaleText("buzzView.sharedCollegues.withThree").format(colleagues[0].userFullName, colleagues[1].userFullName, colleagues[2].userFullName);
        }

        if (colleagues.length > 3) {
            shareString = S.getLocaleText("buzzView.sharedCollegues.withMore").format(colleagues[0].userFullName, colleagues[1].userFullName, colleagues.length - 2);
        }
        return shareString;
    },

    openDetailedView: function () {
        if (this.props.isDetailedView) {
            return;
        }
        this.props.onClick(this.props.buzzItem);
    },

    deleteBuzzPost: function (e) {
        e.stopPropagation();
        var buzzPostId = this.props.buzzItem.buzzPostId, me = this;
        this.setState({
            isDeletionInProgress: true
        });
        var deleteBuzzPostRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/deleteBuzzPost/{0}".format(buzzPostId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (me.props.isDetailedView) {
                    Skilltron.app.AppHelper.hideUserAlert();
                    if (Skilltron.model.User.isLearner(me.props.userContext) && !me.props.user.isK12Segment()) {
                        var landingUrl = me.props.user.getProgramLandingPageUrl(me.props.programId, true);
                        var prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
                        var landHistoryUrl = landingUrl + "/fullscreen/buzzView";
                        if (landHistoryUrl === prevHistoryUrl) {
                            Skilltron.app.AppHelper.clearPrevHistory(prevHistoryUrl);
                            Skilltron.app.AppHelper.navigateToUrl(prevHistoryUrl);
                        }
                        else if (!(prevHistoryUrl.includes('/teams/') || prevHistoryUrl.includes('/module/'))) {
                            Skilltron.app.AppHelper.navigateToUrl(landHistoryUrl, false, true);
                        }
                        else {
                            me.props.onBack();
                        }
                    } else {       
                        var currentUrl =  Skilltron.app.AppHelper.getCurrentHashPath();
                        var prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
                        Skilltron.app.AppHelper.clearHistory(currentUrl);
                        Skilltron.app.AppHelper.replaceUrl(prevHistoryUrl);
                    }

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
    showUserProfileDocument: function (user) {
        if (user.profileDocumentLink) {
            this.props.onProfileSelect(user);
        } else if (this.state.profileDocumentLink) {
            this.props.onProfileSelect("");
        }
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

    copyBuzzText: function () {
        var textToCopy = String.lineBreakToNewline(this.props.buzzItem.buzzPostContent);
        if (this.props.buzzItem.buzzPostMetaData) {
            var metaInfo = JSON.parse(this.props.buzzItem.buzzPostMetaData || "{}");
            if (metaInfo.actionContext == Skilltron.model.BuzzPostItem.BuzzPostActionContextTypes.ARTIFACT) {
                textToCopy = metaInfo.actionUrl;
            }
        }
        copyToClipboard(textToCopy);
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
    },

    viewArtifact: function (buzzMeta) {
        var url = Skilltron.model.ArtifactModule.getShareUrl(
            buzzMeta.contextId,
            buzzMeta.contextMeta.artifactType,
            buzzMeta.contextMeta.title,
            Skilltron.model.Artifact.ViewSource.BUZZ
        );
        Skilltron.app.AppHelper.navigateToUrl(url);
    }
});
