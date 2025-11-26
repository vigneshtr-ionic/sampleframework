/**
 * Created by ragu on 03-04-2017.
 */
import AttachmentItem from "./AttachmentItem";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.attachment");

SkilltronUI.view.attachment.AttachmentItemDisplay = React.createClass({
    mixins: [SkilltronUI.mixin.ContentFileDownloadMixin],
    propTypes: {
        attachmentData: React.PropTypes.object.isRequired,
        onAttachmentSelection: React.PropTypes.func,
        onRemoveAttachment: React.PropTypes.func,
        isSelected: React.PropTypes.bool,
        user: React.PropTypes.object.isRequired,
        notSelectable: React.PropTypes.bool,
        notDeletable: React.PropTypes.bool,
        showDownloadSettings: React.PropTypes.bool,
        onDownloadStateUpdate: React.PropTypes.func,
        contextId: React.PropTypes.number,
        renderVisually: React.PropTypes.bool,
        isILTAttachmentView: React.PropTypes.bool,
        isILTModuleLevelAttachment: React.PropTypes.bool,
        isBatchCompleted: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isSelected: false,
            onAttachmentSelection: Utils.emptyFn,
            onRemoveAttachment: Utils.emptyFn,
            showDownloadSettings: false,
            onDownloadStateUpdate: Utils.emptyFn,
            contextId: 0,
            renderVisually: false,
            isILTAttachmentView: false,
            isILTModuleLevelAttachment: false
        }
    },

    getInitialState: function () {
        return {
            isDeleting: false,
            isDownloadable: this.props.attachmentData.isDownloadable || false
        };
    },

    render: function () {
        if (this.props.renderVisually === true && this.props.attachmentData.isPreviewable(true)) {
            return this.renderVisualAttachmentViewer();
        }
        return this.renderAttachmentItem();
    },

    getAttachmentFileNameText: function () {
        var fileName = "";
        if (!this.props.attachmentData.fileUrl) {
            if (this.props.attachmentData.attachmentType === Skilltron.model.FileAttachment.AttachmentTypes.FILE) {
                fileName = S.getLocaleText("assignmentView.attachView.attachItemView.selectFileLabel");
            } else {
                if (this.props.attachmentData.mediaType === Skilltron.model.FileAttachment.MediaTypes.VIDEO) {
                    fileName = S.getLocaleText("assignmentView.attachView.attachItemView.recordVideoLabel");
                } else {
                    fileName = S.getLocaleText("assignmentView.attachView.attachItemView.recordAudioLabel");
                }
            }
        } else {
            fileName = Skilltron.app.SimpleFileHelper.getFileNameFromPath(this.props.attachmentData.fileUrl);
        }

        return fileName;
    },

    removeAttachment: function (e) {
        e.stopPropagation();
        this.setState({
            isDeleting: true
        }, function () {
            this.props.onRemoveAttachment(this.props.attachmentData.attachmentId, this.props.attachmentData.isNew(), this.props.attachmentData);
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

        this.props.onAttachmentSelection(this.props.attachmentData);
    },

    downloadAttachment: function (e) {
        e.stopPropagation();
        var documentFileUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
            .format(this.props.attachmentData.attachmentId));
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
        }, function () {
            var attachmentData = this.props.attachmentData;
            attachmentData.isDownloadable = checkedState;
            this.props.onDownloadStateUpdate(this.props.contextId, attachmentData);
        });
    },

    downloadModuleLevelAttachment: function(e){
        e.stopPropagation();
        const file = this.props.attachmentData.file;
        const fileUrl=URL.createObjectURL(file);
        Skilltron.app.SimpleFileHelper.downloadUrlAsFileWithName(fileUrl, file.name)
        URL.revokeObjectURL(fileUrl);
    },

    renderVisualAttachmentViewer: function(){
        let attachmentDownloadUrl = Skilltron.app.AppHelper.getServerUrl("api/fileattachment/downloadAttachment/{0}"
                                                                .format(this.props.attachmentData.attachmentId));
        return <SkilltronUI.view.attachment.VisualAttachmentViewer attachmentData={this.props.attachmentData}
                                                               user={this.props.user}
                                                               attachmentDownloadUrl={attachmentDownloadUrl}/>;
    },
    
    renderAttachmentItem: function() {          
        const downloadAttachmentFunc = this.props.isILTModuleLevelAttachment? 
                                            this.downloadModuleLevelAttachment : this.downloadAttachment;
        return <AttachmentItem  isDeletingState={this.state.isDeleting}
                                isDownloadableState={this.state.isDownloadable}
                                isDownloadingState={this.state.isDownloading}
                                isILTAttachmentView = {this.props.isILTAttachmentView}
                                attachmentData = {this.props.attachmentData}
                                isSelected = {this.props.isSelected}
                                notSelectable = {this.props.notSelectable}
                                notDeletable = {this.props.notDeletable}
                                showDownloadSettings = {this.props.showDownloadSettings}
                                removeAttachment = {this.removeAttachment}
                                updateDownloadState = {this.updateDownloadState}
                                downloadAttachment = {downloadAttachmentFunc}
                                triggerAttachmentSelection = {this.triggerAttachmentSelection}
                                getAttachmentFileNameText = {this.getAttachmentFileNameText}
                                isBatchCompleted = {this.props.isBatchCompleted}
                                />
    }

});
