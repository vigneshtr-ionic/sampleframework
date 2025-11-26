/**
 * Created by ragu on 23-02-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ProfileDocDisplay = React.createClass({
    propTypes: {
        fileUrl: React.PropTypes.string.isRequired,
        consumableLink: React.PropTypes.string.isRequired,
        onDeleteDocument: React.PropTypes.func,
        onViewDocument: React.PropTypes.func,
        canDelete: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            fileUrl: "",
            consumableUrl: "",
            canDelete: false
        };
    },

    getInitialState: function () {
        return {
            showDeleteConfirmation: false
        };
    },

    render: function () {
        var deletionOverlay = "", deleteDocBtn = "";
        if (this.props.canDelete) {
            deleteDocBtn = <AppButton buttonCls={"deletion-icon"} buttonIconCls="icon-trash" clickHandler={this.showDeleteConfirmation}/>;
        }
        if (this.state.showDeleteConfirmation) {
            deletionOverlay = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="restriction-row list-item not-clickable">
                    <div className="delete-confirmation">
                        <div className="confirmation-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonIconCls="icon-okay" buttonLabel="common.yesButton"
                                   clickHandler={this.removeDocument}/>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="common.noButton"
                                   buttonCls="negative-button" clickHandler={this.hideDeletionConfirmation}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        var previewText = (this.isPreviewable(this.props.fileUrl)) ? "" : S.getLocaleText("admin.common.PreviewNotAvailableText");

        return (
            <div className="profile-link-display">
                {deletionOverlay}
                <span className="profile-link-label" onClick={this.showProfilePdf}>
                    {Skilltron.app.SimpleFileHelper.getFileNameFromPath(this.props.fileUrl)}
                    {previewText}
                </span>
                {deleteDocBtn}
            </div>);
    },

    isPreviewable: function (fileUrl) {
        var fileExtension = Skilltron.app.SimpleFileHelper.getFileExtensionFromFileUrl(fileUrl);
        var previewableTypes = [].concat(
            Skilltron.model.FileProcessing.SupportedDocumentFileExtensions,
            Skilltron.model.FileProcessing.SupportedVideoFileExtensions,
            Skilltron.model.FileProcessing.SupportedImageExtensions
        );
        var result = previewableTypes.contains(fileExtension.toLowerCase());
        return result;
    },

    showDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: true
        });
    },

    removeDocument: function () {
        this.props.onDeleteDocument(this.props.consumableLink);
        this.hideDeletionConfirmation();
    },

    hideDeletionConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    showProfilePdf: function () {
        this.props.onViewDocument(this.props.consumableLink);
    }
});