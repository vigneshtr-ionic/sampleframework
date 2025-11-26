import React, {Component, PropTypes} from "react";

class InteractiveUploadProcessView extends Component {
    constructor(props) {
        super(props);
        const {NOT_STARTED} = Skilltron.model.document.FileProcessResponse.ConversionStatus
        this.state = {
            conversionProgress: 0,
            fileName: props.fileName,
            fileProcessResponse: props.fileProcessResponse,
            showSpinner: props.conversionStatus !== NOT_STARTED
        }
    }

    componentDidMount() {
        const {conversionStatus} = this.props;
        const {NOT_STARTED} = Skilltron.model.document.FileProcessResponse.ConversionStatus
        if (conversionStatus === NOT_STARTED) {
            this.pollGetStatus(3000, conversionStatus);
        } else {
            this.getStatus(true)
        }
    }

    pollGetStatus = (timeout) => {
        setTimeout(() => {
            this.getStatus(false)
        }, timeout)
    }

    createConversionTokenBasedOnActivityId = (dbPointer, activityId) => {
        return `${dbPointer.toLowerCase()}-${activityId}`;
    }

    getFileResponse = () => {
        let {fileProcessResponse, conversionStatus} = this.state;
        const {activityId, dbPointer} = this.props;
        const conversionToken = this.createConversionTokenBasedOnActivityId(dbPointer, activityId);
        if (fileProcessResponse === null) {
            fileProcessResponse = {
                contextId: 2077,
                contextType: 1,
                attachmentId: 0,
                fileName: "",
                filePath: "",
                conversationStatus: conversionStatus,
                fileType: 9,
                pagesConverted: 0,
                noOfPages: 0,
                conversionToken: conversionToken,
                activityId: 0,
                isConversionRequired: true,
                errorCode: 0,
                convertedPagesInfo: [],
                actualContentPaths: [],
                previewContentPaths: []
            }
        }
        return fileProcessResponse;
    }

    getStatus = (addPrefixRegion = false) => {
        const me = this;
        const fileProcessResponse = this.getFileResponse();
        const {COMPLETED, IN_PROGRESS} = Skilltron.model.document.FileProcessResponse.ConversionStatus
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(`api/fileupload/getStatus?addPrefixRegion=${addPrefixRegion}`),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            parameterString: JSON.stringify(fileProcessResponse),
            callback: function (fileResponseMessage) {
                const fileResponse = new Skilltron.model.document.FileProcessResponse(JSON.parse(fileResponseMessage));
                if (fileResponse.conversationStatus === COMPLETED) {
                    setTimeout(() => {
                        me.props.onComplete();
                        Skilltron.app.AppHelper.fire("corporateflow:refreshModuleActivities");
                    }, 3000);
                } else {
                    let progress = (fileResponse.getPagesConverted() / fileResponse.getTotalPageCount()) * 100 || 0;
                    progress = fileResponse.conversationStatus === IN_PROGRESS && progress === 0 ? 1 : progress
                    me.setState({
                        fileName: fileResponse.fileName,
                        conversionProgress: Math.round(progress),
                        fileProcessResponse: fileResponse,
                        showSpinner: false
                    }, () => me.pollGetStatus(3000, Skilltron.model.document.FileProcessResponse.ConversionStatus.IN_PROGRESS))
                }
            }
        }).submitRequest();
    }

    getStatusText = () => {
        const {conversionProgress} = this.state
        switch (conversionProgress) {
            case 0:
                return S.getLocaleText("fileProcessor.fileIsInQueue");
            case 1:
                return S.getLocaleText("fileProcessor.inProgress");
            case 100:
                return S.getLocaleText("fileProcessor.embedInProgress");
            default:
                return S.getLocaleText("fileProcessor.conversionInProgress").format(conversionProgress);
        }
    }

    renderFileNameAndStatus = () => {
        const {fileName} = this.state;
        return <div className={"progress-inner-container"}>
            <div className={"file-name"}> {fileName} </div>
            <div className={"progress-text"}> {this.getStatusText()} </div>
        </div>
    }

    renderFileProgressContainer = () => {
        if (!this.state.showSpinner) {
            const {conversionProgress} = this.state
            return <div className={"progress-container"}>
                <div className={"loading-bar"} style={{width: `${conversionProgress}%`}}/>
                <img className={"ppt-icon"}
                     src="Images/ppt.svg" alt=" "/>
                {this.renderFileNameAndStatus()}
            </div>
        }
    }

    renderLoadingMask = () => {
        if (this.state.showSpinner) {
            return <div className={"loading-spinner-container"}>
                <div className="loading-spinner "/>
            </div>
        }
    }

    render() {
        return (
            <div className={"interactive-upload-progress-container"}>
                <img className={"in-progress-icon"}
                     src="Images/illustrations/InProgressAvatar.svg" alt=" "/>
                <span className={"message-top"}> {S.getLocaleText("fileProcessor.weAppreciateYourPatience")} </span>
                <span className={"message-bottom"}> {S.getLocaleText("fileProcessor.uploadingInProgress")} </span>
                {this.renderFileProgressContainer()}
                {this.renderLoadingMask()}
            </div>
        )
    }
}

InteractiveUploadProcessView
    .propTypes = {
    fileName: PropTypes.string,
    fileProcessResponse: PropTypes.object,
    conversionStatus: PropTypes.number,
    dbPointer: PropTypes.string,
    activityId: PropTypes.number,
    onComplete: PropTypes.func
}

export default InteractiveUploadProcessView;
