/**
 * Created by ragu on 30-08-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.BuzzPostAttachmentDisplay = React.createClass({
    mixins: [SkilltronUI.mixin.ContentFileDownloadMixin],
    propTypes: {
        buzzPostAttachment: React.PropTypes.object.isRequired,
        onAttachmentSelection: React.PropTypes.func,
        onRemoveAttachment: React.PropTypes.func,
        isSelected: React.PropTypes.bool,
        user: React.PropTypes.object.isRequired,
        notSelectable: React.PropTypes.bool,
        notDeletable: React.PropTypes.bool,
        isDownloadable: React.PropTypes.bool,
        canArchiveForPrivateCollection: React.PropTypes.bool,
        renderVisually: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isSelected: false,
            onAttachmentSelection: Utils.emptyFn,
            onRemoveAttachment: Utils.emptyFn,
            canArchiveForPrivateCollection: false,
            renderVisually: false
        }
    },

    getInitialState: function () {
        return {
            isDeleting: false,
            isDownloadable: this.props.buzzPostAttachment.isDownloadable || false
        };
    },

    render: function () {
        if (this.props.renderVisually === true && this.props.buzzPostAttachment.isPreviewable(true)) {
            var attachmentDownloadUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/downloadAttachment/{0}"
                .format(this.props.buzzPostAttachment.attachmentId));
            return <SkilltronUI.view.attachment.VisualAttachmentViewer attachmentData={this.props.buzzPostAttachment}
                                                                       ctrCls={"buzz-post-level-visual-attachment"}
                                                                       attachmentDownloadUrl={attachmentDownloadUrl}
                                                                       user={this.props.user}/>;
        }
        var fileIcon = Skilltron.app.SimpleFileHelper.getFileIconFromExtension(
            this.props.buzzPostAttachment.fileExtension, "staticfile");

        var ctrCls = this.props.isSelected ? "selected-attachment not-clickable" : "";
        var hiddenCls = this.props.isSelected ? "" : "invisible";

        if (this.props.notSelectable || this.state.isDeleting) {
            ctrCls += " not-clickable";
        }

        var deleteHandle = "";
        if (this.state.isDeleting) {
            deleteHandle = <div className="loading-spinner" />;
        } else {
            deleteHandle =
                <AppButton buttonCls={"remove-attachment-btn deletion-icon " + (this.props.notDeletable ? "invisible" : "")}
                           buttonIconCls="icon-trash" clickHandler={this.removeAttachment}/>;
        }

        var downloadOption = "", updateDocumentOption = "";
        if (!this.props.notDeletable && !this.props.buzzPostAttachment.isNew()) {
            var saveBuzzAttachmentDownloadState = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/updateAttachmentState/{0}/{1}"
                    .format(this.props.buzzPostAttachment.attachmentId, !this.state.isDownloadable)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET
            });
            downloadOption = <SkilltronUI.view.activity.OptionManipulator isOptionAllowed={this.state.isDownloadable}
                                                                          optionText={S.getLocaleText("commonActivitiesView.allowDownload")}
                                                                          callBack={this.updateDownloadState}
                                                                          saveOperation={saveBuzzAttachmentDownloadState}/>;
        } else {
            if (!this.props.notSelectable) {
                var visibleCls = (this.state.isDownloadable && Skilltron.app.SimpleFileHelper.isDownloadSupported()) ? "" : "invisible";
                downloadOption = <AppButton buttonCls={"download-attachment-btn " + visibleCls}
                                            buttonIconCls="icon-download" clickHandler={this.downloadAttachment}/>;
            }
        }

        var attachmentFileNameCls = "";
        if (!this.props.buzzPostAttachment.isNew()) { // File not selected yet
            attachmentFileNameCls += " attachment-chosen";
        }

        if (this.props.canArchiveForPrivateCollection) {
            updateDocumentOption = <AppButton buttonCls={"download-attachment-btn "}
                                              tooltipText={"Add to my Private Collection"}
                                              buttonIconCls="icon-run-in-bg"
                                              clickHandler={this.updateDocumentToUserProfile}/>
        }

        return (
            <li className={" attachment-item " + ctrCls} onClick={this.triggerAttachmentSelection}>
                <AppIcon ctrCls="attachment-file-type-icon" iconCls={fileIcon}/>
                <div
                    className={"attachment-file-name " + attachmentFileNameCls}>{this.getAttachmentFileNameText()}</div>
                {updateDocumentOption}
                {downloadOption}
                <AppIcon ctrCls={"selected-pointer " + hiddenCls} iconCls="icon-chevron"/>
                {deleteHandle}
            </li>);
    },

    updateDocumentToUserProfile: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showLoadingMask({text: "Adding document to your private collection..."});
        var updateProfileDocumentCollectionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/addAttachmentToProfileDocumentCollection/{0}"
                .format(this.props.buzzPostAttachment.attachmentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({messageText: "The attachment has been saved to your Private Document collection, under your Profile."});
            }
        });
        updateProfileDocumentCollectionOperation.submitRequest();
    },

    getAttachmentFileNameText: function () {
        var fileName = "";
        if (!this.props.buzzPostAttachment.fileUrl) {
            if (this.props.buzzPostAttachment.attachmentType === 1) {
                fileName = S.getLocaleText("buzzView.detailedView.selectFile");
            } else {
                if (this.props.buzzPostAttachment.mediaType === 1) {
                    fileName = S.getLocaleText("buzzView.recordView");
                } else {
                    fileName = S.getLocaleText("buzzView.recordAudio");
                }
            }
        } else {
            fileName = Skilltron.app.SimpleFileHelper.getFileNameFromPath(this.props.buzzPostAttachment.fileUrl);
        }

        return fileName;
    },

    removeAttachment: function (e) {
        e.stopPropagation();
        this.setState({
            isDeleting: true
        }, function () {
            this.props.onRemoveAttachment(this.props.buzzPostAttachment.attachmentId, this.props.buzzPostAttachment.isNew());
        });
    },

    triggerAttachmentSelection: function (e) {
        if (this.props.notSelectable) { // Dont stop eventPropagation when this item is notSelectable
            return;
        }

        e.stopPropagation();
        if (this.props.isSelected) {
            return;
        }

        this.props.onAttachmentSelection(this.props.buzzPostAttachment.attachmentId);
    },

    downloadAttachment: function (e) {
        e.stopPropagation();
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/buzz/downloadAttachment/{0}"
            .format(this.props.buzzPostAttachment.attachmentId));
        if (Skilltron.app.NativeAppHelper.isNativeApp()) {
            var downloadUrl = "{0}/{1}/{2}".format(documentFileUrl, this.props.user.dbPointer, this.props.user.userId);
            Skilltron.app.NativeAppHelper.downloadResourceContent(downloadUrl);
        }
        else {
            this.contentFileDownload(documentFileUrl);
        }
    },

    updateDownloadState: function (checkedState) {
        this.setState({
            isDownloadable: checkedState
        });
    }

});