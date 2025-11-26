Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

import getErrorMessage from '../../../../errors/baseErrorCode';
import NetworkResponseCode from '../../../../model/enum/NetworkResponseCode';
import FloatingMessageBox from '../../../../components/FloatingMessageBox';

SkilltronUI.view.quiz.QuizCreationSplashView = React.createClass({
    propTypes: {
        onManualAddition: React.PropTypes.func.isRequired,
        quizExcelImportQuestions: React.PropTypes.func.isRequired,
        onClosePanel: React.PropTypes.func,
        isCloseBtnNeeded: React.PropTypes.bool,
        user: React.PropTypes.object,
        manualAddLabel: React.PropTypes.string,
        isFirstActivity: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            manualAddLabel: "",
            isFirstActivity: false
        }
    },

    getInitialState: function () {
        return {
            localFileSelector: null,
            assetsFileSelector: null,
            viewState: 1, // 1 - Choosing Excel file, 2 - Choosing assets file, 3 - display the selected name of assets file
            fileSelectionFailureMessage: null,
            isParsing: false,
            isCloseBtnNeeded: false,
            onClosePanel: Utils.emptyFn,
            isMultiLanguageError: false
        };
    },

    render: function () {
        if (this.state.isParsing) {
            return (
                <div className="col-xs-12 v-span-viewport-below-top-bar full-height">
                    <div className="text-center center-message">
                        <div className="loading-spinner"/>
                        <br/>
                        {S.getLocaleText("common.readFileInProgress")}
                    </div>
                </div>);
        }

        var isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();
        var assetsArchiveSelectionUI = [], excelTemplateDownloadMessage = "";

        if (this.state.viewState === 1) {
            excelTemplateDownloadMessage = (
                <div className="display-item">
                    {S.getLocaleText("common.excelTemplateNote")}
                    <a onClick={this.downloadExcelTemplate}>{S.getLocaleText("common.downloadHere")}</a>
                </div>);
        } else if (this.state.viewState === 2 || this.state.viewState === 3) {
            if (this.state.localFileSelector.getFile()) {
                assetsArchiveSelectionUI.push(
                    <div className="display-item chosen-excel-file" key="assets-selection-0">
                        {S.getLocaleText("quizView.questionView.importQuestionInProgress").format(this.state.localFileSelector.getFile().name)}
                    </div>);
            }

            var assetsFileLabel = this.state.viewState === 3 ? this.state.assetsFileSelector.getFile().name :
                S.getLocaleText("quizView.questionView.selectAssetArchiveLabel");
            assetsArchiveSelectionUI.push(
                <div className="text-center display-item" key="assets-selection-1">
                    <AppButton buttonLabel={assetsFileLabel} buttonIconCls="icon-zipped-file"
                               buttonCls={(isMobileDevice ? "hide" : "")}
                               clickHandler={this.selectAssetsFile}/>
                </div>);

            assetsArchiveSelectionUI.push(
                <div className="display-item" key="assets-selection-2">
                    {S.getLocaleText("quizView.questionView.selectAssetOne")}
                </div>);
            if (this.state.localFileSelector.isFileSelected())
            {
            assetsArchiveSelectionUI.push(
                <div className="text-center display-item" key="assets-selection-3">
                    <AppButton buttonLabel="common.proceed" buttonIconCls="icon-join"
                               buttonCls={"action " + (isMobileDevice ? "hide" : "")}
                               clickHandler={this.parseFiles}/>
                </div>);
            }
        }

        var fileSelectionError = !this.state.fileSelectionFailureMessage ? "" :
            <div className="file-selection-error">
                <AppIcon ctrCls="user-warning" iconCls="icon-alert"/>
                <span className="error-text">{this.state.fileSelectionFailureMessage}</span>
            </div>;

        var closeBtn = null;
        if (this.props.isCloseBtnNeeded) {
            closeBtn = <AppButton buttonCls="close-alert-button"
                                  buttonIconCls="icon-close-delete"
                                  clickHandler={this.props.onClosePanel}/>
        }

        var multiLangEnabled = this.props.user.isMultiContentLanguageEnabled();
        var multiLangNote = "";
        if (!this.props.isFirstActivity && this.state.viewState === 1 && multiLangEnabled) {
            multiLangNote = <div className={"col-xs-8 col-xs-offset-2 multi-lang-import-note"}>
                <div className={"note-heading"}>
                    {S.getLocaleText("quizView.questionView.multilangnotehead")}
                </div>
                <div className={"note-content"}>
                    {S.getLocaleText("quizView.questionView.multilangnotecontent")}
                </div>
            </div>
        }
        var MultiLanguageImportError = !this.state.isMultiLanguageError ? "" : <div className="col-xs-8 col-xs-offset-2 file-selection-error">
            <AppIcon ctrCls="user-warning" iconCls="icon-alert"/>
            <span className="error-text"><div className={"multi-lang-import-note"}>
                <div className={"note-heading"}>
                    {S.getLocaleText("quizView.questionView.multilangnotehead")}
                </div>
                <div className={"note-content"}>
                    {S.getLocaleText("quizView.questionView.multilangnotecontent")}
                </div>
            </div></span>
        </div>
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
        var manualAddButton = "";
        if (!multiLangEnabled) {
            manualAddButton = <AppButton buttonLabel={S.getLocaleText("quizView.questionView.addManualButtonLabel")}
                                         buttonIconCls="icon-add"
                                         buttonCls="large-button quiz-source-button text-uppercase"
                                         clickHandler={this.props.onManualAddition}/>;
        }

        return (
                <div className="col-xs-12 v-span-viewport-below-top-bar quiz-creator position-relative">
                    <div className="heading-text text-center">{this.props.manualAddLabel || S.getLocaleText("quizView.questionView.addManualButtonLabel")}</div>
                    <div className="text-center">
                        {manualAddButton}
                        <AppButton buttonLabel={S.getLocaleText("quizView.questionView.importFromExcelButtonLabel")}
                            buttonIconCls="icon-excel"
                            buttonCls={"large-button quiz-source-button text-uppercase " + (isMobileDevice ? "hide" : "")}
                            clickHandler={this.selectFile} />
                    </div>
                    {assetsArchiveSelectionUI}
                    {excelTemplateDownloadMessage}
                    {fileSelectionError}
                    {multiLangNote}
                    {MultiLanguageImportError}
                    {piiAlert}
                    {closeBtn}
            </div>);
    },

    selectFile: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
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
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
                this.setState({ viewState: this.state.viewState })
            });
        }
    },

    selectAssetsFile: function () {
        if (!this.state.assetsFileSelector) {
            var allowedFileTypes = ["zip"];
            var assetsFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onAssetsFileSelected,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
                assetsFileSelector: assetsFileSelector
            }, function () {
                assetsFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.assetsFileSelector.openFileBrowser();
                this.setState({ viewState: this.state.viewState })
            });
        }
    },

    onLocalFileSelected: function () {
        this.setState({
            viewState: 2
        });
    },

    onAssetsFileSelected: function () {
        this.setState({
            viewState: 3
        });
    },

    parseFiles: function () {
        this.setState({
            isParsing: true
        }, function () {
            var me = this;
            var selectedFiles = [];
            selectedFiles.push(this.state.localFileSelector.getFile());
            if (this.state.assetsFileSelector && this.state.assetsFileSelector.isFileSelected()) {
                selectedFiles.push(this.state.assetsFileSelector.getFile());
            }
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/quiz/importQuizFromExcel?quizId={0}".format(this.props.quizId)),
                fileObj: selectedFiles,
                multipleFiles: true,
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    if (parsedResult.message) {
                        me.setState({
                            fileSelectionFailureMessage: S.getLocaleText("quizView.questionView.fileSelectionFailed"),
                            isParsing: false,
                            isMultiLanguageError: false,
                        });
                    } else {
                        var quizQuestions = JSON.parse(parsedResult);
                        var setImportError  = function () {
                            me.setState({
                                isMultiLanguageError: true,
                                isParsing: false
                            })
                        }

                        me.props.quizExcelImportQuestions(quizQuestions, setImportError);
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    const errorMessage = me.getErrorMessage(status, responseText);
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: errorMessage,
                            okButtonClickHandler: ()=>{
                                me.setState({
                                    isParsing: false,
                                    viewState: 1
                                });
                            }
                        });
                }
            });
        });
    },

    onFileSelectionFailed: function (fileformat) {
        this.setState({
            fileSelectionFailureMessage: S.getLocaleText("quizView.questionView.invalidFileSelectionMessage").format(fileformat.toUpperCase()),
            viewState: 1
        });
    },

    downloadExcelTemplate: function (e) {
        e.stopPropagation();
        var excelTemplateUrl = "https://heuristixapac.blob.core.windows.net/skilltronassets/Excel-Template-For-Quiz-Questions-Import.xlsx";
        if (this.props.user.isQuizMultiSelectEnabled()) {
            excelTemplateUrl = "https://heuristixapac.blob.core.windows.net/skilltronassets/QuizActivityQuestionsTemplate-multiple-answers.xlsx";
        }
        window.open(excelTemplateUrl);
    },

    getErrorMessage: function (statusCode, response) {
        let errorMessage="";

        if(statusCode === NetworkResponseCode.EXPECTATION_FAILED){
            const errorResponse = response? JSON.parse(JSON.parse(response)?.message) : null;
            errorMessage = getErrorMessage(errorResponse?.errorCode) || errorResponse?.message;
        }
        else{
            const errorResponse = response? JSON.parse(response) : null;
            errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(errorResponse)
        }

        return errorMessage
    }



});
