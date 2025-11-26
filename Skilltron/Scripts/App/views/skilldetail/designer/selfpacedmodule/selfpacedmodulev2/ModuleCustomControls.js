Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");
import ViewAttachmentModal from "../../classroommodule/ViewAttachmentModal";

SkilltronUI.view.module.ModuleCustomControls = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        moduleData: React.PropTypes.any,
        onModuleDataUpdate: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            attachmentSelector: null,
            showAttachmentsList: false
        };
    },

    render: function () {
        return <div className={"ilt-controls"}>
            {this.renderILTTypeSelector()}
            {this.renderFileAttachmentsControl()}
            {this.renderAttachmentsList()}
        </div>
    },

    renderILTTypeSelector: function () {
        var toRender = "";
        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        if (iltFeatureCheck.toEnableTrainingType()) {
            var trainingTypeOptions = [
                {
                    value: Skilltron.model.skill.ClassRoomModule.trainingTypes.INTERNAL,
                    label: S.getLocaleText("skillDetailedView.creation.internalLabel")
                },
                {
                    value: Skilltron.model.skill.ClassRoomModule.trainingTypes.EXTERNAL,
                    label: S.getLocaleText("skillDetailedView.creation.externalLabel")
                }
            ];

            toRender = <div className={"col-xs-12 attachments-container"}>
                <div className={"input-label-item attachments-title"}>
                    {S.getLocaleText("skillDetailedView.creation.trainingTypeLabel")}
                </div>
                <SkilltronUI.util.RadioGroup ctrCls={"ilt-type"}
                                             onChange={this.setILTType}
                                             value={this.props.moduleData.trainingType}
                                             options={trainingTypeOptions}/>
            </div>
        }
        return toRender;
    },

    renderFileAttachmentsControl: function () {
        return <div className={"col-xs-12 attachments-container"}>
            <div className={"input-label-item attachments-title"}>
                {S.getLocaleText("skillDetailedView.creation.attachmentsLabel")}
            </div>
            <div className={"batch-attachments"}>
                {this.renderAttachments()}
            </div>
        </div>
    },

    renderAttachments: function () {
        var batchAttachments = this.props.moduleData.attachments;
        var btnCls = batchAttachments.length > 0 ? "action-button" : "";
        var attachmentsCountLink = (batchAttachments.length > 0) ?
            <div className={"attachments-count"} onClick={this.openAttachmentsList}>
                {"{0} {1}".format(batchAttachments.length, batchAttachments.length === 1 ? S.getLocaleText("skillDetailedView.creation.attachmentCountLabel.singular") : S.getLocaleText("skillDetailedView.creation.attachmentCountLabel.plural"))}
            </div> : "";
        return <div className={"attachments-container"}>
            {attachmentsCountLink}
            <AppButton buttonCls={btnCls} buttonLabel={S.getLocaleText("skillDetailedView.creation.addAttachmentLabel")}
                       clickHandler={this.selectAttachment}/>
        </div>
    },

    openAttachmentsList: function () {
        this.setState({
            showAttachmentsList: true
        });
    },

    hideAttachmentsList: function () {
        this.setState({
            showAttachmentsList: false
        });
    },

    renderAttachmentsList: function () {
        var toRender = "";
        var localAttachments = this.props.moduleData.attachments.filter(function (attachment) {
            return attachment.isNewFile;
        });
        if (this.state.showAttachmentsList) {
            toRender = <div className={"setting-overlay attachment-overlay"}>
                <ViewAttachmentModal    localAttachments={localAttachments}
                                        fetchAttachments={localAttachments.length === 0}
                                        user={this.props.user}
                                        attachmentContextId={this.props.moduleData.moduleId}
                                        onAttachmentDelete={this.deleteAttachment}
                                        onClose={this.hideAttachmentsList}
                                        contextType={Skilltron.model.FileAttachment.ContextTypes.MODULE_ATTACHMENT}/>
            </div>
        }
        return toRender;
    },

    deleteAttachment: function (attachments) {
        var moduleData = this.props.moduleData;
        moduleData.attachments = attachments;
        this.props.onModuleDataUpdate(moduleData);
    },

    selectAttachment: function () {
        if (!this.state.attachmentSelector) {
            var attachmentSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: [],
                onFileSelectChange: this.onAttachmentSelection,
                onFileSelectionFailed: this.onAttachmentFileFailed
            });
            this.setState({
                attachmentSelector: attachmentSelector
            }, function () {
                attachmentSelector.openFileBrowser();
            });
        } else {
            this.state.attachmentSelector.openFileBrowser();
        }
    },

    onAttachmentFileFailed: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("skillDetailedView.creation.executablefilesErrorMsg")
        });
    },

    onAttachmentSelection: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processInProgress")});
        var moduleData = this.props.moduleData;
        var fileSize = this.state.attachmentSelector.getFileSize();
        var totalAttachmentsSize = fileSize;
        moduleData.attachments.forEach(function (attachment) {
            totalAttachmentsSize += attachment.fileSize;
        });
        if (totalAttachmentsSize / (1024 * 1024) <= 4) {
            var attachment = new Skilltron.model.FileAttachment({
                file: this.state.attachmentSelector.getFile(),
                fileUrl: this.state.attachmentSelector.getFileName(),
                fileExtension: Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(this.state.attachmentSelector.getFileName()),
                isNewFile: true,
                fileSize: fileSize,
                name: this.state.attachmentSelector.getFileName(),
                attachmentId: new Date().valueOf(),
                isDownloadable: true
            });
            moduleData.attachments = moduleData.attachments.concat([attachment]);
            this.props.onModuleDataUpdate(moduleData);
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.creation.maxAttachmentSizeMsg")
            });
        }
    },

    setILTType: function (selectedOption) {
        var moduleData = this.props.moduleData;
        moduleData.trainingType = selectedOption.value;
        this.props.onModuleDataUpdate(moduleData);
    }
});