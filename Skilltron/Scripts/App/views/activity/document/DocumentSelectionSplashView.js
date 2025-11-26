Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.document")

import FloatingMessageBox from '../../../components/FloatingMessageBox';
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { attachmentIconsList } from '../../../helpers/IconsHelper';

SkilltronUI.view.document.DocumentSelectionSplashView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        onReadyForUpload: React.PropTypes.func,
        onReadyFromContentVault: React.PropTypes.func,
        user: React.PropTypes.object.isRequired,
        fileCategory: React.PropTypes.oneOf([0, 1, 2, 3]),
        contentVaultConfig: React.PropTypes.object,
        allowContentVaultUpload: React.PropTypes.bool,
        onClosePanel: React.PropTypes.func,
        isCloseBtnNeeded: React.PropTypes.bool,
        selectionMessage: React.PropTypes.string,
        activity: React.PropTypes.object,
        activities: React.PropTypes.array,
        retriveActivity: React.PropTypes.func,
        reUpload: React.PropTypes.bool,
        documentActivity: React.PropTypes.object,
        maxFileSizeInMB: React.PropTypes.number,
        maxFileSizeInMBByExtension: React.PropTypes.object,
        fileUploadType : React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onReadyForUpload: Utils.emptyFn,
            onReadyFromContentVault: Utils.emptyFn,
            onClosePanel: Utils.emptyFn,
            contentVaultConfig: {},
            allowContentVaultUpload: false,
            fileCategory: 1, // 0 - Any file type, 1 - Document, 2 - Video, 3 - ZIP (for interactive)
            isCloseBtnNeeded: false,
            selectionMessage: "",
            activity:{},
            activities:[],
            retriveActivity: Utils.emptyFn,
            reUpload: false,
            documentActivity: {},
            maxFileSizeInMB: 0,///`maxFileSizeInMB` = 0 for no max file size restriction for all file formats.
            maxFileSizeInMBByExtension: {}/// `maxFileSizeInMBByExtension` used to enforce max size restrictions for specific file types.For example {mp3:50}
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - File selection, 2 - File selected 3 - content vault
            localFileSelector: null,
            fileSelectionFailureMessage: null,
            showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE,
        };
    },

    componentDidMount: function () {
        window.addEventListener("message", this.receiveVaultResponse, false);
        Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", null);
    },

    componentWillUnmount: function () {
        window.removeEventListener("message", this.receiveVaultResponse, false);
    },
    getAllowedFileTypeKey: function(){
        var UploadType = Skilltron.model.FileAttachment.UploadType
        switch(this.props.fileUploadType){
            case UploadType.Buzz:
                return "Buzz";
            case UploadType.Assignment:
                return "Assignment";
            default:
                return;
        }
    },

    getRespectiveFileFormats: function () {
        var allowedFileKeyName =  this.getAllowedFileTypeKey()
        if (!allowedFileKeyName) return [];
        const securitySettings = this.props.user.applicationSettings.find(function (settingData) {
            return (settingData.settingId === Skilltron.model.ApplicationSettingTypes.SECURITY_SETTINGS);
        })
        return JSON.parse(securitySettings?.settingValue || "{}" )?.allowedFileTypes?.[allowedFileKeyName] || []
    },
    
    getFilteredIcons: function () {
        const allowedFileTypes = this.getRespectiveFileFormats()
        let filteredIcons = attachmentIconsList
        if(allowedFileTypes.length>0) {
            filteredIcons = attachmentIconsList.filter(attachmentIcon => {
                if(allowedFileTypes.includes(attachmentIcon.type)){
                    return attachmentIcon
                }
            })
        }
      return filteredIcons;
    },

    getIcons () {
       return [...this.getFilteredIcons()].map(filterdIcon => filterdIcon.icon);
    },

    getIconsWithMaxFileSize  (){
        var me  = this
        return [...me.getFilteredIcons()].map(fileIcon =>{
            const maxSize = me.props.maxFileSizeInMBByExtension ? me.getFileSizeDisplay(me.props.maxFileSizeInMBByExtension[fileIcon.type]) :""
            return (
                <div className={`fileIcon-maxsize-wrapper ${fileIcon.type}-file`}>
                    {fileIcon.icon}
                    <div className="max-size-text">{S.getLocaleText("splashView.documentSelectionSplashView.maxFileSize")}</div>
                    <div className="file-max-size">{maxSize}</div>
                </div>
            )
        })
    },

    getAttachmentIcons () {
        if (this.props.fileCategory === 3){
            return this.getIconsWithMaxFileSize()
        } else {
            return this.getIcons();
        }
    },

    render: function () {
        if (this.state.viewState === 3) {
            return this.renderContentVault();
        }
        var selectionMessage = this.props.selectionMessage || S.getLocaleText("splashView.documentSelectionSplashView.chooseFile");
        if(this.props.reUpload){
            let language = this.props.activity.contentLanguage;
            if(this.props.activity.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO
                || this.props.activity.activityType === Skilltron.model.Activity.ActivityTypes.INTERACTIVE){
                language=this.props.activities.find(({activityId})=>activityId === this.props.activity.activityId).contentLanguage;
            }
            language = Skilltron.app.AppHelper.getLanguageOptions().find(({lang})=>lang===language)?.display;
            selectionMessage = S.getLocaleText("splashView.documentSelectionSplashView.chooseFileText").format(language);
        }
        var label = this.state.viewState === 2 ? this.state.localFileSelector.getFileName() :
            (this.state.fileSelectionFailureMessage || selectionMessage);
        var buttons = [], closeBtn = "";

        if (this.state.viewState === 1) {
            buttons.push(<AppButton buttonLabel="common.localDisk"
                                    buttonCls="large-button file-source-button text-uppercase"
                                    buttonIconCls="icon-local-disk" key={1}
                                    clickHandler={this.selectFileFromLocalDisk}/>);
            if (this.props.allowContentVaultUpload) {
                buttons.push(<AppButton buttonLabel="common.contentVault"
                                        buttonCls="large-button file-source-button text-uppercase"
                                        buttonIconCls="icon-vault" key={4}
                                        clickHandler={this.showContentVault}/>);
            }
        } else {
            buttons.push(<AppButton
                buttonLabel={S.getLocaleText("splashView.documentSelectionSplashView.uploadNowButtonLabel")}
                buttonCls="action large-button file-source-button text-uppercase"
                buttonIconCls="icon-reupload" key={2} clickHandler={this.proceedToUploadFile}/>);
            buttons.push(<AppButton
                buttonLabel={S.getLocaleText("splashView.documentSelectionSplashView.wrongFileButtonLabel")}
                buttonCls="secondary-button large-button file-source-button text-uppercase"
                buttonIconCls="icon-close-delete" key={3} clickHandler={this.goBackToSelection}/>);
        }

        var fileCategoryCls = "file-category-any",
            supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.supportedFormats");
        if (this.props.fileCategory === 1) {
            fileCategoryCls = "file-category-document";
        } else if (this.props.fileCategory === 2 && this.props.user.canAddAudioInVideoActivity()) {
            fileCategoryCls = "file-category-video-with-audio";
        } else if (this.props.fileCategory === 2) {
            fileCategoryCls = "file-category-video";
        } else if (this.props.fileCategory === 3) {
            fileCategoryCls = "file-category-interactive";
            supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.supportFiles");
        } else {
            supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.allFormatsWithPreviews")
        }

        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        const piiAlert = isPrivacyControlEnabled
                                ? (<div className="pii-alert-container">
                                    <FloatingMessageBox
                                        ctrCls="pii-message-udf"
                                        type = "info"
                                        messageTitle={piiMessageDetails.messageTitle}
                                        message={piiMessageDetails.messageForAsset}
                                    />
                                </div>)
                                : null;

        if (this.props.isCloseBtnNeeded) {
            closeBtn = <AppButton buttonCls="close-alert-button"
                                  buttonIconCls="icon-close-delete"
                                  clickHandler={this.props.onClosePanel}/>
        }
        
        let properties = (
            <div className={"supported-filetype-icons-ctr text-center " + fileCategoryCls}>
                {this.getAttachmentIcons()}
            </div>
        );

        if(this.props.reUpload){
            switch(this.props.activity.activityType){
                case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                    supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.expectedProperties").format(S.getLocaleText("common.document").toLowerCase());
                    properties = (<div className={"supported-filetype-icons-ctr text-center" + fileCategoryCls}>
                        <div className="property-container">
                            <div> {S.getLocaleText("splashView.documentSelectionSplashView.format")}</div>
                            <div>:</div>
                            <div>{this.props.activity.documentFileExtension.toLowerCase()}</div>
                            <div> {S.getLocaleText("common.pages")}</div>
                            <div>:</div>
                            <div>{this.props.documentActivity?.convertedPagesInfo?.length}</div>
                        </div>
                    </div>);
                    break;
                case Skilltron.model.Activity.ActivityTypes.VIDEO:
                    supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.expectedProperties").format(S.getLocaleText("common.video").toLowerCase());
                    const estimatedDuration = this.props.activities.find(({activityId})=>activityId === this.props.activity.activityId).estimatedDuration;
                    const duration = SkilltronUI.view.ActivityAssetReuploadHelper.getRequiredVideoDurationRange(estimatedDuration);
                    const formatTime = (value) => String(Math.floor(value)).padStart(2,'0');
                    const formatTimeStr = (dura) => ("{0}:{1}:{2}".format(formatTime(dura / 3600),formatTime(dura % 3600 / 60),formatTime(dura % 60)));
                    const minDuration = formatTimeStr(duration.minValue);
                    const maxDuration = formatTimeStr(duration.maxValue);
                    properties = (<div className={"supported-filetype-icons-ctr text-center" + fileCategoryCls}>
                                    <div className="property-container video-property">
                                        <div> {S.getLocaleText("splashView.documentSelectionSplashView.format")}</div>
                                        <div>:</div>
                                        <div>{this.props.activity.extension.toLowerCase()}</div>
                                        <div> {S.getLocaleText("splashView.documentSelectionSplashView.minLength")}</div>
                                        <div>:</div>
                                        <div>{minDuration}</div>
                                        <div> {S.getLocaleText("splashView.documentSelectionSplashView.maxLength")}</div>
                                        <div>:</div>
                                        <div>{maxDuration}</div>
                                    </div>
                                </div>);
                break;
                case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
                    supportedFormatsMessage = S.getLocaleText("splashView.documentSelectionSplashView.expectedProperties").format(S.getLocaleText("common.scorm"));
                    properties = (<div className={"supported-filetype-icons-ctr text-center" + fileCategoryCls}>
                                    <div className="property-container">
                                        <div> {S.getLocaleText("splashView.documentSelectionSplashView.format")}</div>
                                        <div>:</div>
                                        <div>{this.props.activity.extension.toLowerCase()}</div>
                                    </div>
                                </div>);
                    break;
            }
        }
        return (
            <div className={this.props.ctrCls}>
                <div className="document-selector">
                    {closeBtn}
                    {SkilltronUI.view.ActivityAssetReuploadHelper.reUploadAlert(this.props.reUpload,this.props.activity?.activityType)}
                    <div className="heading-text text-center">{label}</div>
                    <div className="text-center file-selection-buttons">{buttons}</div>
                    <div className="supported-filetypes-message text-center">
                        {supportedFormatsMessage}
                    </div>
                    {properties}
                    {piiAlert}
                </div>
                {(this.state.showReUploadAlert != SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE)
                    && SkilltronUI.view.ActivityAssetReuploadHelper.activityStatusAlert(this.state.showReUploadAlert, this.onAlertClose, _, this.props.activity.activityType)}
            </div>);
    },

    selectFileFromLocalDisk: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = [];
            const { SupportedDocumentFileExtensions,
                SupportedImageExtensions,
                SupportedVideoFileExtensions,
                SupportedInteractiveFileExtensions,
                SupportedAudioFileExtensions } = Skilltron.model.FileProcessing;
                
            if (this.props.reUpload){
                switch(this.props.activity.activityType){
                    case Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD:
                        allowedFileTypes.push(this.props.activity.documentFileExtension.toLowerCase().replace(".",""));
                        break;
                    case Skilltron.model.Activity.ActivityTypes.VIDEO:
                    case Skilltron.model.Activity.ActivityTypes.INTERACTIVE:
                        allowedFileTypes.push(this.props.activity.extension.toLowerCase().replace(".",""));
                        break;
                }
            } else if (this.props.fileCategory === 1) {
                allowedFileTypes = SupportedDocumentFileExtensions.concat(SupportedImageExtensions);
            } else if (this.props.fileCategory === 2) {
                if(this.props.activity.activityType == Skilltron.model.Activity.ActivityTypes.VIDEO && this.props.user.canAddAudioInVideoActivity()){
                    allowedFileTypes = SupportedVideoFileExtensions.concat(SupportedAudioFileExtensions);
                } else {
                    allowedFileTypes = SupportedVideoFileExtensions;
                }
            } else if (this.props.fileCategory === 3) {
                allowedFileTypes = SupportedInteractiveFileExtensions;
            }

            var {Buzz,Assignment} = Skilltron.model.FileAttachment.UploadType

            if(this.props.fileUploadType === Buzz || this.props.fileUploadType === Assignment ){
                allowedFileTypes = this.getRespectiveFileFormats()
            }

            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.state.localFileSelector.openFileBrowser();
        }
    },

    showContentVault: function () {
        this.setState({
            viewState: 3
        });
    },

    renderContentVault: function () {
        var contentSrc = Skilltron.app.SimpleFileHelper.getContentVaultUrl(this.props.user, this.props.contentVaultConfig);
        return (<div className={this.props.ctrCls}>
            <div className="document-selector">
                <iframe src={contentSrc} className="content-vault-frame"/>
            </div>
        </div>);
    },

    receiveVaultResponse: function (event) {
        if (typeof event.data != "object") {
            var data = JSON.parse(event.data);
            if (data.contentUrl) {
                this.props.onReadyFromContentVault(data);
            }
        }
    },

    onLocalFileSelected: function () {
        let currentFileType = this.state.localFileSelector.getFileName().split('.').pop();
        let sameGroupActivity = this.props.activity && this.props.activities.find(({activityId,groupId,documentFileExtension,volume}) => activityId != this.props.activity.activityId &&  groupId === this.props.activity.groupId &&( this.props.fileCategory !=1 || ( volume !=0 || documentFileExtension)));
        let me = this;
        let formatString = S.getLocaleText("splashView.documentSelectionSplashView."+(this.props.fileCategory === 1 ? "documentFileFormats": (this.props.fileCategory === 2 ? "VideoFileFormats" : "InteractiveActivityFileFormats" )))
        const { VIDEO } = Skilltron.model.Activity.ActivityTypes;

        let failFun = ()=> {
            if (me.props.reUpload) {
                me.setState({
                    showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.FAIL
                })
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("splashView.documentSelectionSplashView.InvalidFileFormat").format(formatString),
                    okButtonClickHandler: ()=>{
                        me.setState({
                            viewState: 1,
                            fileSelectionFailureMessage: null
                        });
                    }
                });
            }
        };

        let successFun = ()=> {
            if (this.isFileSizeAcceptable(currentFileType,  me.state.localFileSelector.getFile().size)) {
                me.setState({
                    viewState: 2,
                    fileSelectionFailureMessage: null
                });
            }
        }

        if (this.props.reUpload) {
            if (this.props.activity.activityType === VIDEO) {
                const estimatedDuration = this.props.activities.find(({activityId})=>activityId === this.props.activity.activityId).estimatedDuration;
                const duration = SkilltronUI.view.ActivityAssetReuploadHelper.getRequiredVideoDurationRange(estimatedDuration);
                const video = document.createElement('video');
                video.preload = 'metadata';
                video.onloadedmetadata = ()=>{
                    window.URL.revokeObjectURL(video.src);
                    const videoDuration = Math.ceil(video.duration);
                    if (videoDuration >= duration.minValue && videoDuration <= duration.maxValue) {
                        successFun();
                    } else {
                        failFun();
                    }
                }
                video.src = URL.createObjectURL(this.state.localFileSelector.getFile());
            } else {
                successFun();
            }
        } else if (this.props.fileCategory === 1 && sameGroupActivity && currentFileType !== sameGroupActivity.documentFileExtension.replace(".","") ){
            failFun();
        } else if ((this.props.fileCategory === 2 || this.props.fileCategory === 3) && sameGroupActivity?.activityId) {
            new Promise((resolve,reject)=>this.props.retriveActivity(sameGroupActivity.activityId,resolve)).then(data =>{
                let activityData = JSON.parse(data);
                if (activityData.extension === null || activityData.extension.replace(".","") === currentFileType) {
                    successFun();
                } else {
                    failFun();
                }
            })
        } else {
            successFun();
        }
    },

    onFileSelectionFailed: function (fileformat) {
        this.setState({
            viewState: 1,
            fileSelectionFailureMessage: S.getLocaleText("splashView.documentSelectionSplashView.invalidFileSelectionMessage").format(fileformat.toUpperCase()),
            ...(this.props.reUpload ? {
                showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.FAIL
            }:{})
        });
    },

    goBackToSelection: function () {
        this.setState({
            viewState: 1,
            fileSelectionFailureMessage: null
        });
        Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", null);
    },

    proceedToUploadFile: function () {
        const fileObject = this.state.localFileSelector.getFile();
        this.updateAssetMetaData(fileObject);
        this.props.onReadyForUpload(fileObject);
    },

    onAlertClose(){
        this.setState({
            viewState: 1,
            localFileSelector: null,
            showReUploadAlert: SkilltronUI.view.ActivityAssetReuploadHelper.ALERT_STATE.HIDE,
        });
    },

    updateAssetMetaData(file){
        if(this.props.activity && [Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD,Skilltron.model.Activity.ActivityTypes.VIDEO,Skilltron.model.Activity.ActivityTypes.INTERACTIVE].includes(this.props.activity.activityType)){
            let size;
            if(this.props.activity.activityType !== Skilltron.model.Activity.ActivityTypes.VIDEO){
               size = +(file.size/(1024 * 1024)).toFixed(2);
               size = size ? "{0} MB".format(size) : "{0} KB".format(+(file.size/1024).toFixed(2));
            }
            const metaData = {
                fileName: file.name.replace(/\s/g,''),
                size
            }
            Skilltron.app.AppHelper.fire("corporateflow:onAssetDetailsUpdate", metaData);
        }
    },

    getFileSizeDisplay(maxFileSizeInMB) {
        if (!maxFileSizeInMB){
            return ''
        }
        if (maxFileSizeInMB > 1024) {
            return `${Math.floor(maxFileSizeInMB / 1024)} GB`;
        } 
        return `${Math.floor(maxFileSizeInMB)} MB`
    },

    showMaxFileSizeLimitPopup (alertDescription){
        const alertTitle = S.getLocaleText("splashView.documentSelectionSplashView.fileSizeToLarge");
        Skilltron.app.AppHelper.showUserAlert({
             messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay activity-max-file-size user-alert-overlay"}>
                 <CorporateUserConfirmationAlertV2
                     ctrCls={"file-size-alert"}
                     messageText={alertDescription}
                     yesButtonText={S.getLocaleText("common.closeButton")}
                     onSubmit={() => { 
                        Skilltron.app.AppHelper.hideUserAlert(); 
                    }}
                    displayNoButton= {false}
                    headerText={alertTitle}
                 />
             </SkilltronUI.util.LocalizedOverlay>
         })
    },

    isFileSizeAcceptable(fileExtension, fileSizeInBytes) {
        const {maxFileSizeInMB, maxFileSizeInMBByExtension} = this.props;
        const maxFileSize = (maxFileSizeInMBByExtension && maxFileSizeInMBByExtension[fileExtension])
                                || maxFileSizeInMB;
        const maxFileSizeInBytes = maxFileSize * 1024 * 1024;

        if ((maxFileSize === 0) || (maxFileSizeInBytes >= fileSizeInBytes)){
            return true;
        } else {
            if (this.props.fileCategory === 3){
                let popupDescription =  S.getLocaleText("splashView.documentSelectionSplashView.interactivePPTMaxFileSize");
                if (fileExtension == "zip"){
                    popupDescription =  S.getLocaleText("splashView.documentSelectionSplashView.scormMaxFileSize");
                }
                this.showMaxFileSizeLimitPopup(popupDescription)
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("splashView.documentSelectionSplashView.invalidFileSizeMsg").format(maxFileSize),
                okButtonClickHandler: () => {
                    this.setState({
                        viewState: 1,
                        fileSelectionFailureMessage: null
                    })
                }
            });
            }
            return false;
        }
    }

});
