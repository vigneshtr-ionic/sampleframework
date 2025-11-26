Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.attachment");

SkilltronUI.view.attachment.VisualAttachmentViewer = React.createClass({
    mixins: [SkilltronUI.mixin.ContentFileDownloadMixin],

    propTypes: {
        attachmentData: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        ctrCls: React.PropTypes.string,
        attachmentDownloadUrl: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            attachmentDownloadUrl: ""
        }
    },

    getInitialState: function () {
        return {
            toEnlarge: false
        };
     },

    render: function () {
        var itemToRender = null, itemCls = "";
        if (this.props.attachmentData.isImage()) {
            itemToRender = [
                <SkilltronUI.util.SlickImage ctrCls={"attachment-image"} imageUrl={this.props.attachmentData.getDirectFileUrl()}
                                             key={1} />,
                <div className={"clickable-overlay"} key={2} onClick={this.openImageForView}/>
            ];
        } else if (this.props.attachmentData.isVideo()) {
            itemCls = "video-type-attachment";
            var dummyVideoModel = new Skilltron.model.video.VideoActivity({
                activityId: this.props.attachmentData.attachmentId,
                convertedPagesInfo: [
                    { pageUrl: this.props.attachmentData.getDirectFileUrl(), previewUrl: this.props.attachmentData.getDirectFileUrl() }
                ],
                // isDownloadable: true,
                isEmbedded: true
            });
            itemToRender = (
                <SkilltronUI.view.video.FlowPlayerViewer ctrCls="attachment-content attachment-video"
                                                         videoActivity={dummyVideoModel}
                                                         user={this.props.user}
                                                         showProgress={false}
                                                         canEdit={false}
                                                         canEditSettings={false}
                                                         allowDownload={false} />);
        }
        return (
            <li className={"visual-attachment-item-ctr " + this.props.ctrCls}>
                <div className={"visual-attachment-item " + itemCls}>
                    {itemToRender}
                    {this.renderDownloadButton()}
                </div>
                {this.checkAndRenderEnlargedView()}
            </li>
        );
    },

    openImageForView: function () {
        this.setState({
            toEnlarge: true
        });
    },

    checkAndRenderEnlargedView: function () {
        if (!this.state.toEnlarge) {
            return null;
        }
        var me = this;
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"enlarged-attachment-viewer"}>
                <div className="enlarged-view">
                    <SkilltronUI.util.SlickImage ctrCls={"large-attachment-image"} imageUrl={this.props.attachmentData.getDirectFileUrl()} />
                </div>
                <AppButton buttonCls="close-btn"
                           buttonIconCls="icon-close-delete"
                           clickHandler={function () {
                               me.setState({
                                   toEnlarge: false
                               });
                           }}/>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    renderDownloadButton: function () {
        var downloadOption = null;
        if (this.props.attachmentDownloadUrl && this.props.attachmentData.isDownloadable && Skilltron.app.SimpleFileHelper.isDownloadSupported()) {
            if (this.state.isDownloading) {
                downloadOption = <div className="loading-spinner"/>;
            } else {
                downloadOption = <AppButton buttonCls="download-attachment-btn " buttonIconCls="icon-download" clickHandler={this.downloadAttachment}/>;
            }
        }
        return downloadOption;
    },

    downloadAttachment: function (e) {
        e.stopPropagation();
        this.contentFileDownload(this.props.attachmentDownloadUrl);
    }


});
