import {Component} from "react";

import VIEW_STATE from "../../../model/certificate/CertificateBulkImportViewState";
import BULK_IMPORT_ERROR from "../../../model/certificate/CertificateBulkImportError";

class CertificateBulkImportView extends Component {

    constructor(props) {
        super(props);
        this.resumableRef = null;
        this.uploadProgressBar = null;
        this.FileSelectionError= {
            INVALID_EXCEL_TYPE: S.getLocaleText("admin.certificatesView.invalidExcel"),
            INVALID_ASSET_TYPE: S.getLocaleText("admin.certificatesView.invalidAsset"),
            INVALID_ASSET_SIZE: S.getLocaleText("admin.certificatesView.invalidFileSize"),
            INVALID_DATE_FIELD: S.getLocaleText("admin.certificatesView.invalidDate"),
            INVALID_FILE_PATH_FIELD: S.getLocaleText("admin.certificatesView.invalidFilePath"),
            INVALID_TEMPLATE: S.getLocaleText("admin.certificatesView.invalidTemplate"),
            ASSET_REQUIRED: S.getLocaleText("admin.certificatesView.zipRequired"),
            INVALID_FORMAT:S.getLocaleText("admin.certificatesView.invalidFormat"),
        };

        const {viewState} = this.props;
        this.initialState = {
            viewState: viewState,
            excelFile: null,
            assetFile : null,
            excelFileError: null,
            assetFileError: null,
            assetFileUrl: "",
            userCertificates:[],
            selectedCertificates: [],
            pageNo: 1,
            uploadProgressPercentage: 0
        }

        this.state = { ...this.initialState};
    }

    componentWillReceiveProps (nextProps) {
        if(this.state.viewState != nextProps.viewState){
            this.setState({
                viewState: nextProps.viewState
            })
        }
    }

    onExcelFileSelectChange() {
        this.setState({
            excelFileError: null
        });
    }

    onExcelFileSelectionFailed(error = this.FileSelectionError.INVALID_EXCEL_TYPE) {
        this.setState({
            viewState: VIEW_STATE.FILE_SELECTION_VIEW,
            excelFileError: error
        });
    }

    onExcelFileRemove() {
        this.setState({
            excelFile: null,
            excelFileError: null
        });
    }

    onExcelFileSelect() {
        const allowedFileTypes = Skilltron.model.FileProcessing.SupportedExcelImportFileExtensions;
        const excelFile = new Skilltron.ui.file.LocalFileSelector({
            allowedFileTypes: allowedFileTypes,
            onFileSelectChange: ()=> this.onExcelFileSelectChange(),
            onFileSelectionFailed: ()=> this.onExcelFileSelectionFailed()
        });

        this.setState({
            excelFile: excelFile
        },()=> {
            excelFile.openFileBrowser();
        });
    }

    onAssetFileSelectChange() {
        const fileSize = this.state.assetFile.getFileSize();
        const fileSizeInGB = Math.ceil(fileSize / (1024 * 1024 * 1024));
        const assetFileError = (fileSizeInGB > 1)
                                    ? this.FileSelectionError.INVALID_ASSET_SIZE
                                    : null;
        this.onAssetFileSelectionFailed(assetFileError);
    }

    onAssetFileSelectionFailed(error) {
        this.setState({
            viewState: VIEW_STATE.FILE_SELECTION_VIEW,
            assetFileError: error
        });
    }

    onAssetFileRemove() {
        this.setState({
            assetFile: null,
            assetFileError: null
        });
    }

    onUploadProgress(percentage) {
        this.setState({
            uploadProgressPercentage: percentage
        })
    }

    onAssetFileUploadComplete(fileInfo = null) {
        this.toggleViewState(VIEW_STATE.FILE_VALIDATION_VIEW);

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.processingExcel")
        });
        const me = this;
        const assetFileUrl = fileInfo == null ? "" :fileInfo.consumableUrl;

        const apiUrl = new URL(Skilltron.app.AppHelper.getServerUrl("api/user/parseExcelOfUserCertificates"));
        const queryParam = {
            assetFileUrl: assetFileUrl
        };
        apiUrl.search = new URLSearchParams(queryParam).toString();

        const parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: apiUrl,
            fileObj: this.state.excelFile.getFile(),
            callback: (data)=> {
                Skilltron.app.AppHelper.hideLoadingMask();
                const result = (data.target) ? data.target.responseText : data;
                const parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                if (parsedResult.message !== "[]") // parsedResult.message is not available
                {
                    const userCertificates = JSON.parse(parsedResult);
                    const userCertificatesToImport = userCertificates.map((userData)=> {
                        return new Skilltron.model.UserCertificate(userData);
                    });

                    me.setState({
                        viewState: VIEW_STATE.CERTIFICATE_SELECTION_VIEW,
                        userCertificates: userCertificatesToImport,
                        assetFileUrl: assetFileUrl
                    });
                }
                else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.emptyExcel")
                    });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: (status, statusText, responseText)=> {
                const response = JSON.parse(responseText);
                Skilltron.app.AppHelper.hideLoadingMask();
                if(status === 417){
                    const error = JSON.parse(response.message);
                    switch (error.errorCode) {
                        case BULK_IMPORT_ERROR.ASSET_FILE_MISSING:
                            me.onAssetFileSelectionFailed(me.FileSelectionError.ASSET_REQUIRED);
                            break;

                        case BULK_IMPORT_ERROR.INVALID_DATE:
                            me.onExcelFileSelectionFailed(me.FileSelectionError.INVALID_DATE_FIELD);
                            break;

                        case BULK_IMPORT_ERROR.INVALID_TEMPLATE:
                            me.onExcelFileSelectionFailed(me.FileSelectionError.INVALID_TEMPLATE);
                            break;

                        case BULK_IMPORT_ERROR.INVALID_FILE_PATH:
                            const errorText = me.FileSelectionError.INVALID_FILE_PATH_FIELD.format(error.errorValue)
                            me.onExcelFileSelectionFailed(errorText);
                            break;

                        case BULK_IMPORT_ERROR.INVALID_FORMAT:
                            me.onExcelFileSelectionFailed(me.FileSelectionError.INVALID_FORMAT.format(error.errorValue));
                            break;

                        default:
                            break;
                    }

                }
                else{
                    me.setState({
                        viewState: VIEW_STATE.ERROR_VIEW,
                        excelFile: null,
                        assetFile : null,
                        excelFileError: null,
                        assetFileError: null,
                    })
                }
            }
        });
    }

    saveSelectedCertificates(selectedCertificate) {
        this.toggleViewState(VIEW_STATE.FINAL_VIEW);

        const {assetFileUrl, selectedCertificates} = this.state;
        const recordsToSave = selectedCertificates;
        const apiUrl = new URL(Skilltron.app.AppHelper.getServerUrl("api/user/importUserCertificates"));
        const queryParam = {
            assetFileUrl: assetFileUrl
        };
        apiUrl.search = new URLSearchParams(queryParam).toString();

        const saveImportedRecordsOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            parameterString: JSON.stringify(recordsToSave),
        });
        saveImportedRecordsOperation.submitRequest();
    }

    onAssetFileSelect() {
        const allowedFileTypes = Skilltron.model.FileProcessing.SupportedCompressedImportFileExtensions;
        const assetFile = new Skilltron.ui.file.LocalFileSelector({
            allowedFileTypes: allowedFileTypes,
            onFileSelectChange: ()=> this.onAssetFileSelectChange(),
            onFileSelectionFailed: ()=> this.onAssetFileSelectionFailed(this.FileSelectionError.INVALID_ASSET_TYPE)
        });

        this.setState({
            assetFile: assetFile
        },()=> {
            assetFile.openFileBrowser();
        });
    }

    onPrimaryBtnClick() {
        switch (this.state.viewState) {
            case VIEW_STATE.INITIAL_VIEW:
                break;

            case VIEW_STATE.FILE_SELECTION_VIEW:
                if(this.state.assetFile != null && this.state.assetFile.getFileName()){
                    this.toggleViewState(VIEW_STATE.FILE_UPLOAD_PROGRESS_VIEW)
                    const assetFile = this.state.assetFile.getFile();
                    this.resumableRef.addFile(assetFile);
                }
                else{
                    this.onAssetFileUploadComplete();
                }
                break;

            case VIEW_STATE.FILE_UPLOAD_PROGRESS_VIEW:
                this.onModalClose();
                this.resumableRef.cancel();
                break;

            case VIEW_STATE.FINAL_VIEW:
                this.onModalClose();
                break;

            default:
                break;
        }
    }

    onModalClose(){
        this.setState({
            ...this.initialState
        },()=> this.props.onClose())
    }

    renderModal(modalBody, primaryBtnLabel, secondaryBtnLabel, disablePrimaryBtn) {
        return(
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay bulk-upload-certificate-overlay">
                <div className="bulk-upload-modal">
                    <div className="modal-header">
                        <div>{S.getLocaleText("admin.certificatesView.bulkImportCertificatesLabel")}</div>
                    </div>
                    <div className="modal-body">
                        {modalBody}
                    </div>
                    <div className="modal-footer">
                        <AppButton
                            buttonLabel={primaryBtnLabel}
                            clickHandler={()=> this.onPrimaryBtnClick()}
                            disabled={disablePrimaryBtn}
                        />
                        {secondaryBtnLabel && (
                            <AppButton
                                buttonCls="secondary-button"
                                buttonLabel={secondaryBtnLabel}
                                clickHandler={()=> this.onModalClose()}
                            />
                        )}

                    </div>

                </div>
            </SkilltronUI.util.LocalizedOverlay>
        )
    }

    renderFileSelector(fileName, onAdd, onRemove, additionalText = null) {
        return (
            (fileName)
                ? (
                    <div className="file-ctr">
                        <AppIcon
                            iconCls={additionalText ? "icon-zip" :"icon-excel"}
                            ctrCls={"excel-file-icon"}
                            isNewIcon={true}
                        />
                        <div className="file-name" title={fileName}>
                            {fileName}
                        </div>
                        <div className="delete-icon-ctr" onClick={onRemove}>
                            <AppIcon
                                iconCls={"icon-delete"}
                                ctrCls={"delete-icon"}
                                isNewIcon={true}
                            />
                        </div>
                    </div>
                )
                : (
                    <div className="file-selection">
                        <AppIcon
                            iconCls="icon-attachment"
                            ctrCls="attachment-icon"
                            isNewIcon={true}
                            onClick={onAdd}
                        />
                        <div onClick={onAdd}>
                            {S.getLocaleText("admin.certificatesView.addAttachment")}
                            {additionalText && <span>{S.getLocaleText("admin.certificatesView.maxFileSize")}</span>}
                        </div>
                    </div>
                )
        );
    }

    animateProgressBar (percentageCompleted) {
        const me = this;
        if (me.uploadProgressBar) {
            me.uploadProgressBar.animate(percentageCompleted / 100, {
                    duration: 250,
                    step:  (state, line)=> {
                        line.setText("{0}%".format(percentageCompleted));
                    },

                }, ()=> me.onUploadProgress(percentageCompleted)
            )
        }
    }

    renderFileSelectionView(primaryBtnLabel, secondaryBtnLabel, disablePrimaryBtn) {
        const { excelFile, assetFile, excelFileError, assetFileError } = this.state;
        const onTemplateDownload = ()=> {
            const excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getUserCertificatesImportTemplate");
            window.open(excelTemplateUrl);
        }
        const modalBody = (
            <div className="file-selection-ctr">
                <div className="file-desc">
                    {S.getLocaleText("admin.certificatesView.excelImportLabel")}
                    {" "}
                    <span onClick={onTemplateDownload}>
                        {S.getLocaleText("common.downloadHere")}
                    </span>
                </div>
                {this.renderFileSelector(excelFile?.getFileName(), ()=> this.onExcelFileSelect(), ()=> this.onExcelFileRemove())}
                {excelFileError && (<div className="file-alert">
                    {excelFileError}
                </div>)}
                <div className="file-desc zip-file-desc">
                    {S.getLocaleText("admin.certificatesView.zipImportLabel")}
                </div>
                {this.renderFileSelector(assetFile?.getFileName(),
                                            ()=> this.onAssetFileSelect(),
                                            ()=> this.onAssetFileRemove(),
                                            true
                                            )}
                {assetFileError && (<div className="file-alert">
                    {assetFileError}
                </div>)}
            </div>
        );
        return(this.renderModal(modalBody, primaryBtnLabel, secondaryBtnLabel, disablePrimaryBtn))
    }

    renderFileUploadView(primaryBtnLabel, secondaryBtnLabel, disablePrimaryBtn) {
        const modalBody = (
            <div className="progress-ctr">
                <div id="progress-circle" className="progress-circle">
                </div>
                <div className="upload-text">
                    {S.getLocaleText("admin.certificatesView.uploadText")}
                </div>
            </div>
        );

        return(this.renderModal(modalBody, primaryBtnLabel, secondaryBtnLabel, disablePrimaryBtn));
    }

    renderCertificateSelectionView() {
        const pageSize = 10;
        const {pageNo, selectedCertificates, userCertificates} = this.state;
        const selectedCertificateIds = selectedCertificates.map(c => c.id);
        const columns = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "userEmail",
                name: S.getLocaleText("common.userEmail"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "issuingAuthority",
                name: S.getLocaleText("admin.certificatesView.issuingAuthorityLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "courseAccreditationName",
                name: S.getLocaleText("admin.certificatesView.accreditationLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "issuedOn",
                name: S.getLocaleText("admin.certificatesView.issuedOnLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    return row.issuedOn ? moment(row.issuedOn).format("MMM Do, YYYY") : null;
                }
            },
            {
                key: "validUntil",
                name: S.getLocaleText("admin.certificatesView.validUntilLabel"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (row) {
                    return row.validUntil ? moment(row.validUntil).format("MMM Do, YYYY") : null;
                }
            },
            {
                key: "filePath",
                name: S.getLocaleText("admin.certificatesView.filePath"),
                cls: "break-long-text half-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING
            },
        ];

        const isSelectable = (data)=> {
            if (data.excelImportStatus === Skilltron.model.UserCertificate.ExcelImportStatus.DUPLICATE_FOUND
                || data.excelImportStatus === Skilltron.model.UserCertificate.ExcelImportStatus.INVALID_INPUT) {
                return false;
            } else {
                return true;
            }
        };

        const rowsToRender = userCertificates.map(
            (row, index)=> {
                row.id = index + 1;
                row.isSelectable = isSelectable;
                row.notSelectableReason = (data)=> {
                    if (data.excelImportStatus === Skilltron.model.UserCertificate.ExcelImportStatus.DUPLICATE_FOUND) {
                        return S.getLocaleText("admin.certificatesView.duplicateRowMsg");
                    }
                    if (data.excelImportStatus === Skilltron.model.UserCertificate.ExcelImportStatus.INVALID_INPUT) {
                        return S.getLocaleText("admin.certificatesView.notValidUserMsg");
                    }
                    return "";
                }
                return row;
            });

        const curPageRows = rowsToRender.slice(pageSize*(pageNo-1),(pageSize*pageNo));

        const onPageChanges = (nextPageNo)=> {
            this.setState({
                pageNo: nextPageNo
            });
        }

        const renderImportLabel = (selectedRowsCount)=> {
            const certificateText = selectedRowsCount === 1
                                                ? S.getLocaleText("admin.certificatesView.certificateLabel.singular")
                                                    : S.getLocaleText("admin.certificatesView.certificateLabel.plural");
            return S.getLocaleText("admin.certificatesView.importLabel").format(selectedRowsCount, S.getLocaleText("common.singleUser"), certificateText);
        }

        const onRowSelect = (selectedRows, affectedRows, isChecked)=> {
            let newSelectedCertificates;
            if(isChecked){
                newSelectedCertificates = selectedCertificates.concat(Array.isArray(affectedRows) ? affectedRows.map(r=> r.data): [affectedRows.data]);
            }
            else{
                const removedRowIds = Array.isArray(affectedRows) ? affectedRows?.map(r=> r.identifier) : [affectedRows.identifier];
                newSelectedCertificates = selectedCertificates.filter(r=> !removedRowIds.includes(r.id));
            }
            this.setState({
                selectedCertificates: newSelectedCertificates
            })
        }
        const onAllRowSelect = (callBack)=> {
            const selectedCertificates = rowsToRender.filter(r=> isSelectable(r));
            this.setState({
                selectedCertificates: selectedCertificates
            },()=> callBack(selectedCertificates.map(r => r.id)));
        };

        const onClearAllSelection = ()=> {
            this.setState({
                selectedCertificates: []
            })
        }

        return(
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay bulk-upload-certificate-overlay">
                <div className="bulk-upload-modal import-listing-ctr">
                    <div className="modal-header">
                        <div>{S.getLocaleText("admin.certificatesView.importTitle")}</div>
                    </div>
                    <div className="modal-body">
                        <SkilltronUI.util.SearchWidgetV2
                            ctrCls={"user-import-listing"}
                            nonSelectable={false}
                            columns={columns}
                            defaultSelectedList={selectedCertificateIds}
                            rowsData={curPageRows}
                            totalCount={userCertificates.length}
                            identifierColumn="id"
                            pageSize={pageSize}
                            isPagingNeeded={true}
                            serverSidePaging={true}
                            hasNextPage={pageNo*pageSize < userCertificates.length}
                            currentPaginationIndex={pageNo}
                            proceedButtonLabel={renderImportLabel}
                            pagingType={Skilltron.model.PagingType.NUMBERED}
                            onRowChecked={onRowSelect}
                            onCancel={()=> this.onModalClose()}
                            onClearAllSelection={onClearAllSelection}
                            onFetchAllRecordsForSelection={onAllRowSelect}
                            onPageIndexChange={(pageNo)=>onPageChanges(pageNo)}
                            onProcessSelection={(v)=> this.saveSelectedCertificates(v)}
                        />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    }

    renderFinalView(primaryBtnLabel, disablePrimaryBtn) {
        const modalBody = (
            <div className="completion-ctr">
                <div className="img-ctr">
                    <img src={"Images/Success.svg"} className={"success-img"} />
                </div>
                <span className="primary-text">{S.getLocaleText("admin.certificatesView.uploadSuccess")}</span>
                <span>{S.getLocaleText("admin.certificatesView.backgroundProcessMsg")}</span>
            </div>
        );

        return(this.renderModal(modalBody, primaryBtnLabel, null, disablePrimaryBtn));
    }

    toggleViewState(nextViewSate = VIEW_STATE.INITIAL_VIEW) {
        this.setState({
            viewState: nextViewSate
        },() => {
            if(nextViewSate === VIEW_STATE.FILE_UPLOAD_PROGRESS_VIEW){
                const progressBar = new ProgressBar.Circle("#progress-circle", {
                    color: "#3AB876",
                    strokeWidth: 5,
                    trailWidth: 5,
                    duration: 1500,
                    svgStyle: {
                        "height": "150px",
                    }
                })
                this.uploadProgressBar = progressBar;
                this.animateProgressBar(0);
            }
        })
    }

    renderErrorView(){
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay bulk-upload-certificate-error">
                <div className="error-modal">
                    <div className="error-modal-heading">
                        {S.getLocaleText("admin.certificatesView.invalidExcelPopupTitle")}
                    </div>
                    <div className="error-modal-body">
                        {S.getLocaleText("admin.certificatesView.invalidExcelPopupMsg")}
                    </div>
                    <div className="error-modal-footer">
                        <AppButton
                            buttonLabel="common.closeButton"
                            clickHandler={()=>this.toggleViewState(VIEW_STATE.INITIAL_VIEW)}
                        />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>)
    }

    renderViewState() {
        const {viewState, excelFile, excelFileError, assetFileError, uploadProgressPercentage, userCertificates} = this.state;
        let elementToRender = null, disablePrimaryBtn = false;
        switch (viewState) {
            case VIEW_STATE.INITIAL_VIEW:
                break;

            case VIEW_STATE.FILE_SELECTION_VIEW:
                disablePrimaryBtn = (excelFile == null
                                        || (excelFile != null && !(excelFile?.getFileName()))
                                        || excelFileError != null
                                        || assetFileError != null);
                elementToRender = this.renderFileSelectionView("common.proceed", "common.cancelButton", disablePrimaryBtn);
                break;

            case VIEW_STATE.FILE_UPLOAD_PROGRESS_VIEW:
                disablePrimaryBtn = (uploadProgressPercentage === 100);
                elementToRender = this.renderFileUploadView("common.cancelUpload", null, disablePrimaryBtn);
                break;

            case VIEW_STATE.FILE_VALIDATION_VIEW:
                break;

            case VIEW_STATE.CERTIFICATE_SELECTION_VIEW:
                disablePrimaryBtn = (userCertificates.length === 0);
                elementToRender = this.renderCertificateSelectionView();
                break;

            case VIEW_STATE.FINAL_VIEW:
                elementToRender = this.renderFinalView("common.okay", disablePrimaryBtn);
                break;

            case VIEW_STATE.ERROR_VIEW:
                elementToRender = this.renderErrorView();
                break;

            default:
                break;
        }
        return elementToRender;
    }

    render() {
        return (
            <div>
                <SkilltronUI.util.ResumableJS
                    ref={(ref) => this.resumableRef = ref}
                    onUploadProgress={(v)=> this.animateProgressBar(v)}
                    onUploadComplete={(fileInfo)=> this.onAssetFileUploadComplete(fileInfo)}
                    contextType={Skilltron.model.FileProcessing.FileContextTypes.BULK_CERTIFICATE_CREATION}
                />
                {this.renderViewState()}
            </div>
        );
    }
};

CertificateBulkImportView.propTypes = {
    viewState: React.PropTypes.number.isRequired,
    onClose: React.PropTypes.func.isRequired,
}

export default CertificateBulkImportView;
