import React, {Proptypes} from "react";

class ViewAttachmentModal extends React.Component{
    constructor(props) {
        super(props);

        const localAttachments = this.getLocalAttachments();
        this.state = {
            loadingState: this.dataLoadingStates.FETCHING,
            attachments: localAttachments
        };
    }

    componentDidMount(){
        this.fetchAttachment()
    }

    getLocalAttachments = () =>{
        return this.props.localAttachments?.reduce((localAttachments,attachment) => {
            if(typeof (attachment.attachmentContextType) === "undefined" || attachment.attachmentContextType === 0)
                {
                    localAttachments.push(new Skilltron.model.FileAttachment(attachment))
                }
            return localAttachments;
        }, [])
    }

    fetchAttachment = () =>{             
        const apiUrl = this.getApiUrlWithParams("api/module/getFileAttachments?contextId={0}&contextType={1}&learnerModuleId={2}",this.props.attachmentContextId, this.props.contextType, this.props.learnerModuleId)
        const getAttachmentsOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: response => {
                var attachments = JSON.parse(response);
                attachments = attachments.map( (attachment) => {
                    const isAttachmentDownloadable = this.props.contextType === 0 
                                                        || attachment.attachmentContextType === Skilltron.model.FileAttachment.ContextTypes.BATCH_ATTACHMENT
                                                            || attachment.attachmentContextType === Skilltron.model.FileAttachment.ContextTypes.MODULE_ATTACHMENT
                    attachment.isDownloadable = isAttachmentDownloadable
                    return new Skilltron.model.FileAttachment(attachment);
                });
                attachments = this.state.attachments.concat(attachments);
                this.setState({
                    attachments: attachments,
                    loadingState: (attachments.length > 0) ?
                        this.dataLoadingStates.FETCHED_AND_AVAILABLE : this.dataLoadingStates.FETCHED_BUT_EMPTY
                });
            }
        });
        getAttachmentsOperation.submitRequest();
    }

    deleteAttachment = (attachmentId, isNew, attachment) => {
        if (typeof (attachment.attachmentContextType) !== "undefined" && attachment.attachmentContextType !== 0) {            
            Skilltron.app.AppHelper.showLoadingMask({text: "Deleting attachment..."});
            const apiUrl = this.getApiUrlWithParams("api/assignment/deleteFileAttachment/{0}",attachmentId)
            var deleteQuestionAttachment = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: data => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var attachments = this.state.attachments;
                    var deletedAttachment = attachments.findAndRemove( (attachment)=>{
                        return attachment.attachmentId === attachmentId;
                    });
                    if (deletedAttachment) {
                        this.setState({
                            attachments: attachments
                        }, () => {
                            this.props.onAttachmentDelete(attachments);
                            if (attachments.length === 0) {
                                this.props.onClose();
                            }
                        });
                    }

                }
            });
            deleteQuestionAttachment.submitRequest();
        } else {
            var attachments = this.state.attachments;
            var deletedAttachment = attachments.findAndRemove( (attachment) =>{
                return attachment.attachmentId === attachmentId;
            });
            if (deletedAttachment) {
                this.setState({
                    attachments: attachments
                },() => {
                    this.props.onAttachmentDelete(attachments);
                    if (attachments.length === 0) {
                        this.props.onClose();
                    }
                });
            }
        }
    }

    getApiUrlWithParams = (url, ...args) =>{
        return Skilltron.app.AppHelper.getServerUrl(url.format(...args))
    }

    renderCloseButton = () => {
        return (
            <AppButton buttonCls="attachment-modal-close-btn"
                buttonIconCls="icon-popup-close"
                isNewIcon={true}
                iconCls="wavy-info-icon"
                clickHandler={this.props.onClose}
            />
        )
    }

    renderModalHeader = () => {
        return (
            <div className={"modal-header"}>
                {S.getLocaleText("skillDetailedView.creation.attachmentsLabel")}
            </div>
        )
    }

    renderEmptyView = () =>{
        return (
            <div className="attachment-container">
                <div className={"empty-view-container"}>                    
                    <div>{S.getLocaleText("skillDetailedView.creation.noAttachmentFetched")}</div>
                </div>
            </div>
        )
    }

    renderFetchingView = () =>{
        return (
            <div className="attachment-container">
                <div className={"empty-view-container"}>
                    <div className="animated-spinner-2"/>
                    <div>{S.getLocaleText("skillDetailedView.creation.fetchAttachmentsList")}</div>
                </div>
            </div>
        )
    }

    getAttachmentList = () =>{

        const attachmentList = this.state.attachments.map( (attachment)=> {
            const isILTModuleLevelAttachment = this.props.contextType === Skilltron.model.FileAttachment.ContextTypes.MODULE_ATTACHMENT 
                                                    && attachment.isNewFile;
            return <SkilltronUI.view.attachment.AttachmentItemDisplay key={attachment.attachmentId}
                                                                      attachmentData={attachment}
                                                                      notDeletable={this.props.contextType === 0}
                                                                      user={this.props.user}
                                                                      onRemoveAttachment={this.deleteAttachment}
                                                                      isSelected={false} showDownloadSettings={false}
                                                                      isILTAttachmentView={true}
                                                                      isILTModuleLevelAttachment = {isILTModuleLevelAttachment}
                                                                      isBatchCompleted = {this.props.isBatchCompleted}/>
        }, this);
        return attachmentList
    }

    renderAttachmentList = () =>{
        const attachmentList =  this.getAttachmentList()
        return (
            <div className="attachment-container">
                <Scrollbars>
                    <div className="attachment-files">
                        {attachmentList}
                    </div>
                </Scrollbars>
            </div>
        )
    }

    renderContent = () =>{
        let content = "";
        switch(this.state.loadingState){
            case this.dataLoadingStates.FETCHING:
                content = this.renderFetchingView()
                break;
            case this.dataLoadingStates.FETCHED_BUT_EMPTY:
                content = this.renderEmptyView()
                break;
            case this.dataLoadingStates.FETCHED_AND_AVAILABLE:
                content = this.renderAttachmentList()
                break;
        }
        return content;
    }

    renderAttachmentModal = () => {
        return (
            <div className="attachment-modal-ctr" >
                {this.renderCloseButton()}
                <div className="attachment-modal">
                    {this.renderModalHeader()}
                    {this.renderContent()}
                </div>
            </div>
        )
    }

    render(){
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls='full-app-overlay attachment-overlay-ctr'>
                {this.renderAttachmentModal()}
            </SkilltronUI.util.LocalizedOverlay>
        )
    }

    dataLoadingStates = {
        FETCHING: 1,
        FETCHED_BUT_EMPTY: 2,
        FETCHED_AND_AVAILABLE: 3
    }
}

ViewAttachmentModal.Proptypes = {
    user: React.PropTypes.object,
    attachmentContextId: React.PropTypes.number,
    contextType: React.PropTypes.number,
    learnerModuleId: React.PropTypes.number,
    onClose: React.PropTypes.func,
    localAttachments: React.PropTypes.array,
    fetchAttachments: React.PropTypes.bool,
    onAttachmentDelete: React.PropTypes.func,
    isBatchCompleted: React.PropTypes.bool
}

ViewAttachmentModal.defaultProps = {
    attachmentContextId: 0,
    contextType: 0,
    learnerModuleId: 0,
    onClose: Utils.emptyFn,
    localAttachments: [],
    fetchAttachments: true,
    onAttachmentDelete: Utils.emptyFn,
    isBatchCompleted: false
}

export default ViewAttachmentModal;
