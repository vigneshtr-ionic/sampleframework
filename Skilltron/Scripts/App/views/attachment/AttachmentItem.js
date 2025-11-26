const AttachmentItem = ({  
                          isDeletingState,
                          isDownloadableState,
                          isDownloadingState,
                          isILTAttachmentView, 
                          attachmentData, 
                          isSelected, 
                          notSelectable, 
                          notDeletable, 
                          showDownloadSettings,
                          removeAttachment, 
                          updateDownloadState, 
                          downloadAttachment, 
                          triggerAttachmentSelection, 
                          getAttachmentFileNameText,
                          isBatchCompleted 
                        })=>{

    const getCtrlCls = () =>{
        let ctrCls = isSelected ? "selected-attachment not-clickable" : "";
    
        if (notSelectable || isDeletingState) {
            ctrCls += " not-clickable";
        }

        if (!attachmentData.isBuzzCommentAttachment()) {
            ctrCls +=  " list-item ";
        }
        return ctrCls
    }

    const renderFileIcon = () => {
        const fileIcon = isILTAttachmentView ? 
                            Skilltron.app.SimpleFileHelper.getFileIconFromExtensionV2(attachmentData.fileExtension, "doc")
                                : Skilltron.app.SimpleFileHelper.getFileIconFromExtension(attachmentData.fileExtension, "staticfile");
        return <AppIcon ctrCls="attachment-file-type-icon" iconCls={fileIcon} isNewIcon={isILTAttachmentView}/>
    }

    const renderDeleteButton = () =>{
        let deleteHandle = "";
        if (isDeletingState) {
            deleteHandle = <div className="loading-spinner" />;
        } else {
            const iconCls = isILTAttachmentView ? "icon-delete" : "icon-trash"
            let ctrCls = notDeletable ? " hide" : ""
            ctrCls += isBatchCompleted ? " disable-delete-icon" : "" ;
            deleteHandle =
                <AppButton buttonCls={`remove-attachment-btn deletion-icon ${ctrCls}`}
                           buttonIconCls={iconCls} clickHandler={removeAttachment} isNewIcon={isILTAttachmentView}/>;
        }
        return deleteHandle;
    }

    const renderOptionManipulator = () =>{
        var updateAttachmentDownloadState = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/updateAttachmentState/{0}/{1}"
                .format(attachmentData.attachmentId, !isDownloadableState)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET
        });
        return <SkilltronUI.view.activity.OptionManipulator isOptionAllowed={isDownloadableState}
                                                                      optionText={S.getLocaleText("commonActivitiesView.allowDownload")}
                                                                      ctrCls="file-attachment-download"
                                                                      callBack={updateDownloadState}
                                                                      saveOperation={updateAttachmentDownloadState}/>;
    }

    const renderDownloadButton = () =>{
        let downloadOption = "";
        if (!attachmentData.isNew() && showDownloadSettings) {
            downloadOption = renderOptionManipulator()
            if (isDownloadableState && Skilltron.app.SimpleFileHelper.isDownloadSupported()) {
                if (isDownloadingState) {
                    downloadOption = <div className="loading-spinner"/>;
                } else {
                    downloadOption = (<div className="download-option-container">
                        {downloadOption}
                        <AppButton buttonCls="download-attachment-btn " buttonIconCls="icon-download"
                                   clickHandler={downloadAttachment}/>
                    </div>);
                }
            }
        } else {
            if (!attachmentData.isNew() && !notSelectable) {                
                var visibleCls = (isDownloadableState && Skilltron.app.SimpleFileHelper.isDownloadSupported()) ? "" : "invisible";
                if (isDownloadingState) {
                    downloadOption = <div className="loading-spinner"/>;
                } else {
                    const buttonCLs = isILTAttachmentView? "download-icon-v2" : "icon-download"
                    downloadOption = <AppButton buttonCls={"download-attachment-btn " + visibleCls} isNewIcon={isILTAttachmentView}
                                                buttonIconCls={buttonCLs} clickHandler={downloadAttachment}/>;
                }
            }
        }
        return downloadOption;
    }
    
    const renderAttachmentFileName = () =>{
        let attachmentFileNameCls = "";
        if (!attachmentData.isNew()) { // File not selected yet
            attachmentFileNameCls += " attachment-chosen";
        }
        return <div className={"attachment-file-name " + attachmentFileNameCls}>{getAttachmentFileNameText()}</div>
    }

    const renderFileSizeText = () =>{
        const sizeDisplayFormat= isILTAttachmentView ? "{0} MB" : "({0}) MB"
        let fileSizeText = "";
        let fileSize = attachmentData.getFileSizeInMb()

        if(isILTAttachmentView){
            fileSize = Number(fileSize).toFixed(1);
        }

        if (attachmentData.fileSize > 0) {
            fileSizeText = <div className={"file-size"}>
                {sizeDisplayFormat.format(fileSize)}
            </div>;
        }
        return fileSizeText;
    }
    
    const renderChevron = () =>{
        const hiddenCls = isSelected ? "" : "invisible";
        return <AppIcon ctrCls={"selected-pointer " + hiddenCls} iconCls="icon-chevron"/>         
    }

    const getAttachmentItemView = () =>{
        const ctrCls = getCtrlCls()
        return (
        <li className={"attachment-item " + ctrCls} onClick={triggerAttachmentSelection}>
                {renderFileIcon()}
                {renderAttachmentFileName()}
                {renderFileSizeText()}
                {renderChevron()}
                {renderDownloadButton()}
                {renderDeleteButton()}
        </li>
        )
    }
    
    const getILTAttachmentItemView = () =>{
        const ctrCls = getCtrlCls()
        return ( 
            <li className={"attachment-item " + ctrCls}>
                <div className="file-item-ctr">
                    <div className="file-ctr">
                        <div className="file-content">
                            {renderFileIcon()}
                            {renderAttachmentFileName()}
                        </div>
                        {renderFileSizeText()}
                    </div>
                    <div className="file-ctr-btn">
                        <div className="file-btn">
                            {renderDownloadButton()}
                        </div>
                        <div className="file-btn">
                            {renderDeleteButton()}
                        </div>
                    </div>
                </div>
            </li>
        )
    }

    if(isILTAttachmentView){
       return getILTAttachmentItemView()
    }
    else{
       return getAttachmentItemView()
    }

}

export default AttachmentItem;