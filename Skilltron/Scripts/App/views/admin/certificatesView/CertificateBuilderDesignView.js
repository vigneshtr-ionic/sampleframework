import { cloneDeep } from 'lodash';
import getErrorMessage from '../../../errors/baseErrorCode';
import DisprzDialogBox from "../../../components/disprz-components/DialogBox/DisprzDialogBox";
import DisprzTextField from "../../../components/disprz-components/TextField/DisprzTextField";
import DisprzSnackbar from "../../../components/disprz-components/SnackBar/DisprzSnackbar";
import DisprzDropdown from "../../../components/disprz-components/Dropdown/DisprzDropdown";
import DraggableElement from '../../../components/DraggableComponent';
import { getDefaultTemplateConfig } from './TemplateDefaults';
import moment from 'moment';
import ToggleSwitch from '../../../components/ToggleSwitch';
import InfoIconTooltip from '../../../components/InfoIconTooltip';
import PositionTypes from '../../../model/enum/PositionTypes';

const HORIZONDAL_BODY_TEXT_ALIGNMENT = {
    LEFT: "left",
    CENTER: "center",
    RIGHT: "right"
};

class CertificateBuilderDesignView extends React.Component {
    constructor(props) {
        super(props);
        this.snackbarRef = null;
        this.state = {
            viewState: 1, // 1: template selector listing 2: update Settings
            selectedTemplate: 0,
            selectedTemplateConfiguration: {},
            designsAvailable: [],
            fetchingCertificateUrl: true,
            certificateUrl: "",
            previousDataUrl: "",
            imageSelectionViewState: 0, // 0: no popup, 1: Logo Selection, 2: signature selection, 3: background image selection
            savingDesign: false,
            dimBackground: false,
            content: "",
            optionsClicked: false,
            expandedOptionIds: {},
            showPreviewPopup: false,
            showUpdateConfirmation: false,
            previewTemplateId: 0,
            toastMessage: "",
            isLoadingTemplateDesigns: true
        };
        
        // Bind methods
        this.getSavedDesigns = this.getSavedDesigns.bind(this);
        this.showFetchingMessage = this.showFetchingMessage.bind(this);
        this.showUpdateDesign = this.showUpdateDesign.bind(this);
        this.onShowUpdateConfirmation = this.onShowUpdateConfirmation.bind(this);
        this.getPreviewTemplate = this.getPreviewTemplate.bind(this);
        this.showPreviewPopup = this.showPreviewPopup.bind(this);
        this.renderUpdateConfirmation = this.renderUpdateConfirmation.bind(this);
        this.showData = this.showData.bind(this);
        this.insertValueAtCursor = this.insertValueAtCursor.bind(this);
        this.handleCertificateContentChange = this.handleCertificateContentChange.bind(this);
        this.isValidForm = this.isValidForm.bind(this);
        this.onCancel = this.onCancel.bind(this);
        this.incrementStep = this.incrementStep.bind(this);
        this.saveDesign = this.saveDesign.bind(this);
        this.showSnackbar = this.showSnackbar.bind(this);
        this.showDuplicateNameFoundErrorMessage = this.showDuplicateNameFoundErrorMessage.bind(this);
        this.handleDragStop = this.handleDragStop.bind(this);
        this.renderCertificatePreview = this.renderCertificatePreview.bind(this);
        this.getDesignSettingsUpdater = this.getDesignSettingsUpdater.bind(this);
        this.refreshCertificateDesign = this.refreshCertificateDesign.bind(this);
        this.fetchCertificateUrl = this.fetchCertificateUrl.bind(this);
        this.renderCertificateNameField = this.renderCertificateNameField.bind(this);
        this.renderCertificateHeadingField = this.renderCertificateHeadingField.bind(this);
        this.renderCertificateBodyField = this.renderCertificateBodyField.bind(this);
        this.renderSigningAuthorityNameField = this.renderSigningAuthorityNameField.bind(this);
        this.renderSettingFieldButtons = this.renderSettingFieldButtons.bind(this);
        this.getSettingsFields = this.getSettingsFields.bind(this);
        this.renderAlignmentIcons = this.renderAlignmentIcons.bind(this);
        this.updateImageUploaderViewState = this.updateImageUploaderViewState.bind(this);
        this.getUploadKeyToUpdate = this.getUploadKeyToUpdate.bind(this);
        this.getReadyOrCancelFunction = this.getReadyOrCancelFunction.bind(this);
        this.renderImageCropper = this.renderImageCropper.bind(this);
        this.cancelImageSelection = this.cancelImageSelection.bind(this);
        this.setLogoImage = this.setLogoImage.bind(this);
        this.setBackgroundImage = this.setBackgroundImage.bind(this);
        this.compressImage = this.compressImage.bind(this);
        this.setSignatureImage = this.setSignatureImage.bind(this);
        this.handleDocumentClick = this.handleDocumentClick.bind(this);
        this.expandOptions = this.expandOptions.bind(this);
        this.getExpandedOptions = this.getExpandedOptions.bind(this);
        this.handleOptionAction = this.handleOptionAction.bind(this);
        this.getTemplateSelectorUI = this.getTemplateSelectorUI.bind(this);
        this.selectTemplate = this.selectTemplate.bind(this);
        this.createTemplate = this.createTemplate.bind(this);
        this.showEmptyData = this.showEmptyData.bind(this);
        this.onTemplateNameChange = this.onTemplateNameChange.bind(this);
        this.setSelectedTemplateConfigurationValue = this.setSelectedTemplateConfigurationValue.bind(this);
        this.getDesignConfiguration = this.getDesignConfiguration.bind(this);
        this.renderSnackbar = this.renderSnackbar.bind(this);
    }

    componentDidUpdate(prevProps, prevState) {
        // Always update when quickPreviewTemplateId changes or is set again
        if (this.props.quickPreviewTemplateId !== 0) {
            const newShowPreviewPopup = true;
            const newPreviewTemplateId = this.props.quickPreviewTemplateId;
            
            // Use a flag to prevent infinite loop
            if (!this._updatingFromProps) {
                this._updatingFromProps = true;
                this.setState({
                    showPreviewPopup: newShowPreviewPopup,
                    previewTemplateId: newPreviewTemplateId
                }, () => {
                    // Clear the flag after state update is complete
                    this._updatingFromProps = false;
                });
            }
        } else if (prevProps.quickPreviewTemplateId !== 0 && this.props.quickPreviewTemplateId === 0) {
            // Handle closing the preview when quickPreviewTemplateId is reset to 0
            this.setState({
                showPreviewPopup: false,
                previewTemplateId: 0
            });
        }
    }

    componentDidMount() {
        this.getSavedDesigns();
    }

    componentWillUnmount() {
        document.removeEventListener('click', this.handleDocumentClick);
    }

    getSavedDesigns() {
        var me = this,
        getSavedDesigns = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getCertificationDesigns"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);
                response.forEach(function (data) {
                    data.designConfiguration = JSON.parse(data.designConfiguration);
                });
                me.setState({
                    designsAvailable: response,
                    loadingState: 2,
                    viewState: response.length === 0 ? 2 : 1,
                    isLoadingTemplateDesigns: false
                }, function() {
                    me.props.onGetSavedDesigns(response);
                });
            }
        });
        getSavedDesigns.submitRequest({
            errorHandler: function (errorCode,errorText,erroMsg) {
                var response = JSON.parse(erroMsg);
                var errorMsg = S.getLocaleText("connectivityHelper.somethingWentWrong");
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: response?.message || errorMsg
                });
                me.setState({
                    designsAvailable: [],
                    loadingState: 3,
                    viewState: 2
                });
            }
        });
    }

    renderSnackbar() {
        return (
            <DisprzSnackbar
                snackbarRef={(element) => this.snackbarRef = element}
                uniqueId={1750750297080}
                message={this.state.toastMessage}
                canShowDismiss={true}
                title="Template Created Successfully"
                type="success"
                ctrCls={"certificate-builder-snackbar"}
            />
        );
    }

    showFetchingMessage() {
        return (
            <div
                className={"full-height certificate-builder-ctr {0}".format(this.state.viewState === 2 ? 'to-settings-view' : '')}>
                <div className="heading-text">
                    <div>{S.getLocaleText("admin.certificatesView.certificateDesignBuilderHead")}</div>
                </div>
                <div className="center-loading-message">
                    <div className="spinner"/>
                    <div className="loading-message">{S.getLocaleText("admin.certificatesView.loadingTemplateDesignLabel")}</div>
                </div>
            </div>
        );
    }
    
    showUpdateDesign() {
        return (
            <div className='certificate-design-view-ctr'>
                <div className='settings-view-ctr certificate-builder-ctr admin-certificate-builder-ctr certificate-template-view-ctr'>
                    <div className='certificate-settings-ctr visible'>
                        {this.getSettingsFields()}
                    </div>
                    <div className='full-height certificate-builder-ctr admin-certificate-builder-ctr'>    
                        <div className="certificate-builder-header layout-config">
                            <div className="icon-holder">
                                <AppIcon iconCls="certificate-layout-icon"
                                        isNewIcon={true} />
                            </div>
                            <div className="heading-text">{S.getLocaleText("admin.certificatesBuilder.layoutConfigLabel")}</div>
                        </div>
                        {this.getDesignSettingsUpdater()}
                    </div>
                    <div className='full-height certificate-builder-ctr admin-certificate-builder-ctr certificate-images-ctr'>    
                        <div className="certificate-builder-header upload-ctr">
                            <div className="icon-holder">
                                <AppIcon iconCls="certificate-upload-icon"
                                        isNewIcon={true} />
                            </div>
                            <div className="heading-text">{S.getLocaleText("admin.certificatesBuilder.certificateImageLabel")}</div>
                        </div>
                        <div className='update-settings-ctr'>
                            <div className='upload-ctr'>
                                {this.renderSettingFieldButtons()}
                            </div>
                        </div>
                        {this.renderImageCropper()}
                    </div>
                </div>
                <div className="certificate-footer">
                    <div className="button-ctr">
                        <AppButton
                            buttonLabel={"common.cancelButton"}
                            buttonIconCls={"icon-close-delete"}
                            clickHandler={this.onCancel}
                            disabled={this.state.imageSelectionViewState !== 0}
                            buttonCls={"increment-step-btn secondary-button {0}".format(this.state.viewState === 2 && !this.state.savingDesign ? "visible" : "")}
                        />
                        <AppButton
                            buttonLabel={this.state.savingDesign ? S.getLocaleText("admin.certificatesView.savingCertificateDesignLabel") : this.state.selectedTemplateConfiguration?.templateId === 0 ? S.getLocaleText("admin.certificatesBuilder.createTemplateLabel") : S.getLocaleText("admin.certificatesBuilder.updateTemplateLabel")}
                            buttonIconCls={this.state.viewState === 1 ? "icon-settings" : "icon-save"}
                            clickHandler={this.state.selectedTemplateConfiguration?.templateId === 0 ? this.incrementStep : this.onShowUpdateConfirmation}
                            disabled={this.state.imageSelectionViewState !== 0 || !this.isValidForm()}
                            buttonCls={"increment-step-btn {0}".format(this.state.selectedTemplate === 0 ? "" : "visible")}
                        />
                    </div>
                </div>
                {this.renderUpdateConfirmation()}
            </div>
        );
    }

    onShowUpdateConfirmation() {
        this.setState({
            showUpdateConfirmation: true,
        });
    }

    getPreviewTemplate() {
        let templateId = this.state.previewTemplateId;
        
        if (!templateId && this.props.quickPreviewTemplateId) {
            templateId = this.props.quickPreviewTemplateId;
        }
        
        if (!templateId) {
            const expandedId = Object.keys(this.state.expandedOptionIds)[0];
            if (expandedId) {
                templateId = parseInt(expandedId);
            }
        }
        
        const previewTemplate = this.state.designsAvailable.find(function (template) {
            return template.templateId === parseInt(templateId);
        });
        
        return previewTemplate || null;
    }

    showPreviewPopup() {
        const template = this.getPreviewTemplate();
        
        if (!template) {
            return null;
        }
        
        return <DisprzDialogBox
            bodyCtrCls="dialogbox"
            uniqueId={1750055829324}
            title={template.name}
            children={
                <div className={`certificate-preview-ctr ${!template.thumbnailImageUrl ? 'no-preview-image' : ''}`}>
                    {template.thumbnailImageUrl ? (
                        <img src={`${template.thumbnailImageUrl}${template.thumbnailImageUrl.includes('?') ? '&' : '?'}v=${new Date().getTime()}`} alt={template.name} />
                    ) : (
                        <p>{S.getLocaleText("admin.certificatesBuilder.noPreviewMsg")}</p>
                    )}
                </div>
            }
            canShowCloseButton={false}
            canShowOkButton={false}
            isVisible={this.state.showPreviewPopup}
            onDismissDialogBox={() => {
                this.setState({
                    showPreviewPopup: false,
                    previewTemplateId: 0
                });
                this.props.onPreviewClose(); 
                }   
            }
        />;
    }

    renderUpdateConfirmation() {
        return <DisprzDialogBox
            bodyCtrCls="dialogbox"
            uniqueId={1750757210506}
            title={S.getLocaleText("admin.certificatesBuilder.updateTemplateLabel")}
            children={
                <div className='certificate-update-confirmation'>
                    <p>{S.getLocaleText("admin.certificatesBuilder.updateTemplateConfirmationQuery")}</p>
                    <p>{S.getLocaleText("admin.certificatesBuilder.updateTemplateConfirmationMsg")}</p>
                </div>
            }
            canShowOkButton={true}
            canShowCloseButton={true}
            okButtonLabel={"Yes, Update"}
            onOkButtonClick={this.incrementStep}
            isVisible={this.state.showUpdateConfirmation}
            onDismissDialogBox={() =>
                this.setState({
                    showUpdateConfirmation: false,
                })
            }
            onCloseButtonClick={() => 
                this.setState({
                    showUpdateConfirmation: false,
                })
            }
        />;
    }

    showData() {
        return this.state.viewState === 1 ? (
            <div className={"full-height certificate-builder-ctr admin-certificate-builder-ctr"}>
                {!!this.state.isLoadingTemplateDesigns ? (<div className="certificate-template-loader">
                <div className="spinner"/>
                <div className="loading-message">
                    {S.getLocaleText("admin.certificatesView.loadingTemplateDesignLabel")}
                </div>
            </div>) : <div className='full-height'>
                {this.getTemplateSelectorUI()}
                {this.showPreviewPopup()}
                {this.renderSnackbar()}
            </div>}
            </div>) : this.showUpdateDesign();
    }

    getEditor = () => {
        const certificationObject = this.refs["certificateEditor"];
        return certificationObject && certificationObject.$element && certificationObject.$element.data('froala.editor');
    };

    insertValueAtCursor(value) {
        if (!value) return;

        var certificationObject = this.refs["certificateEditor"];

        if (certificationObject && certificationObject.$element) {
            var $froala = certificationObject.$element;

            if ($froala.data('froala.editor')) {
                //$froala.froalaEditor('events.focus');
                $froala.froalaEditor('selection.restore');
                $froala.froalaEditor('html.insert', value, true);
            } else {
                console.warn('Froala Editor not initialized on $element.');
            }
        } else {
            console.warn('Editor ref or $element not available.');
        }
    }

    handleCertificateContentChange(name, html) {
        const EMPTY_SPACE_REGEX=/<p>(?:&nbsp;\s*)+<\/p>/;
        let { designConfiguration = {} } = this.state.selectedTemplateConfiguration;
        designConfiguration[name] = html.match(EMPTY_SPACE_REGEX) === null ? html : '';
        this.setState({
            selectedTemplateConfiguration: {
                ...this.state.selectedTemplateConfiguration,
                designConfiguration
            }
        });
    }

    isValidForm() {
        const { designConfiguration = {}, name = "", templateId = 0 } = this.state.selectedTemplateConfiguration;
        return (designConfiguration?.heading !== "" && designConfiguration?.body !== "" && name.trim() !== "" && designConfiguration?.signingAuthorityName.trim() !== "" && (templateId > 0 || designConfiguration?.backgroundImageUrl !== null && designConfiguration?.backgroundImageUrl.trim() !== ""));
    }

    onCancel() {
        this.props.onSave(true);
        this.setState({
            viewState: 1,
            selectedTemplate: 0
        });
    }

    incrementStep() {
        if (this.state.viewState === 2) {
            this.saveDesign();
        } else {
            var updatedStep = this.state.viewState + 1;
            this.props.onConfigure();
            var me = this;
            this.setState({
                viewState: updatedStep,
                fetchingCertificateUrl: true
            }, function () {
                //me.fetchCertificateUrl();
            });
        }
    }

    saveDesign() {
        const { thumbnailImageUrl = "", templateUrl = "", templateId, name = "" } = this.state.selectedTemplateConfiguration;
        var me = this,
            params = JSON.stringify({
                name: name?.trim(),
                templateId,
                thumbnailImageUrl,
                templateUrl,
                designConfiguration: JSON.stringify(this.getDesignConfiguration(true))
            });

        this.setState({
            savingDesign: true,
            showUpdateConfirmation: false
        }, function() {
            Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("admin.certificatesView.savingCertificateDesignLabel") });
        });

        var saveDesign = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveCertificationDesign/{0}".format(me.state.selectedTemplate)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: params,
            suppressEvents: true,
            callback: function (data) {
                var designsAvailable = me.state.designsAvailable;
                designsAvailable.forEach(function (designData) {
                    if (designData.templateId === me.state.selectedTemplate) {
                        const parsedParams = JSON.parse(params);
                        designData.designConfiguration = JSON.parse(parsedParams.designConfiguration);
                        designData.name = parsedParams.name;
                    }
                });
                me.showSnackbar();
                me.setState({
                    savingDesign: false,
                    viewState: 1,
                    selectedTemplate: 0,
                    designsAvailable: designsAvailable,
                    isLoadingTemplateDesigns: true
                }, function () {
                    me.props.onSave();
                    me.getSavedDesigns();
                    Skilltron.app.AppHelper.hideLoadingMask();
                });
            }
        });
        saveDesign.submitRequest({
            errorHandler: this.showDuplicateNameFoundErrorMessage
        });
    }

    showSnackbar() {
        var me = this;
        this.setState({
            toastMessage: S.getLocaleText("admin.certificatesBuilder.createdTemplateToastMsg"),
        }, () => {
            if (me.snackbarRef) {
                me.snackbarRef.show();
            }
        });
    }

    showDuplicateNameFoundErrorMessage(status, statusText, responseText) {
        const response = JSON.parse(responseText || "{}");
        const errorMessage = getErrorMessage(response?.errorCode) || response?.message;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: errorMessage
        });
        this.setState({
            savingDesign: false
        }, function(){
            Skilltron.app.AppHelper.hideLoadingMask();
        });
    }

    handleDragStop(data, key) {
        const updatedConfig = { ...this.state.selectedTemplateConfiguration };
        if (!updatedConfig.designConfiguration) {
            updatedConfig.designConfiguration = {};
        }
        if (!updatedConfig.designConfiguration[key]) {
            updatedConfig.designConfiguration[key] = {};
        }
    
        updatedConfig.designConfiguration[key].left = data.x;
        updatedConfig.designConfiguration[key].top = data.y;
    
        this.setState({ selectedTemplateConfiguration: updatedConfig });
    }      

    renderCertificatePreview() {
        const { selectedTemplateConfiguration = {} } = this.state;
        const designConfig = selectedTemplateConfiguration.designConfiguration || {};
        const containerWidth = 860;
        const containerHeight = 600;
    
        // Internal variables to hold DOM references
        let headerEl, bodyEl, logoEl, signatureEl, signingAuthorityNameEl, certificateExpiryEl;
    
        const defaultStyle = (config, fallback = {}) => ({
            top: config?.top ?? fallback.top ?? 0,
            left: config?.left ?? fallback.left ?? 0,
            fontSize: config?.fontSize ?? fallback.fontSize ?? 16,
            fontWeight: config?.fontWeight ?? fallback.fontWeight ?? "normal",
            color: config?.color ?? fallback.color ?? "#000",
            position: "absolute"
        });
    
        const backgroundStyle = designConfig.backgroundImageUrl
            ? {
                  background: `url(${designConfig.backgroundImageUrl}) center center / 100% 100% no-repeat`
              }
            : {};
    
        const onDragStop = (key, elGetter) => (position) => {
            const updatedDesign = { ...this.state.selectedTemplateConfiguration };
            const keyMap = {
                header: "headerTextConfiguration",
                body: "bodyTextConfiguration",
                logo: "logoImageConfiguration",
                signature: "signatureImageConfiguration",
                signingAuthorityName: "signingAuthorityNameConfiguration",
                certificateExpiry: "certificateExpiryConfiguration"
            };
    
            const el = elGetter?.();
            const width = el?.offsetWidth || 0;
            const height = el?.offsetHeight || 0;
    
            if (updatedDesign && keyMap && key && keyMap[key]) {
                updatedDesign.designConfiguration = updatedDesign.designConfiguration || {};
                updatedDesign.designConfiguration[keyMap[key]] = {
                    ...(updatedDesign.designConfiguration[keyMap[key]] || {}),
                    top: position?.top || 0,
                    left: position?.left || 0,
                    width: width || 0,
                    height: height || 0
                };
            }
    
            this.setState({
                selectedTemplateConfiguration: updatedDesign
            });
        };
    
        // Replace tokens in body text
        let bodyText = designConfig.body || "";
        bodyText = bodyText
            .replace("{userName}", "John Doe")
            .replace("{moduleName}", "Advanced Concepts")
            .replace("{Arabic Name}", "اختبار التطبيق")
            .replace("{completionDate}", new Date().toLocaleDateString());
    
        const bodyLines = bodyText.split("\n");

        //Replay token in certificate expiry
        let certificateExpiryText = designConfig?.certificateExpiry || "";
        let certificateExpiryDate = new Date(new Date().setMonth(new Date().getMonth()+6));
        certificateExpiryText = certificateExpiryText.replace('{certificateExpiry}', `${certificateExpiryDate.getMonth()}/${certificateExpiryDate.getDate()}/${certificateExpiryDate.getFullYear()}`);

        const certificateExpirylines = certificateExpiryText.split("\n");
    
        return (
            <div
                className="certificate-preview-container"
                style={{
                    width: containerWidth,
                    height: containerHeight,
                    position: "relative",
                    border: "1px solid #ccc",
                    margin: "auto",
                    ...backgroundStyle
                }}
            >
                {/* Header */}
                {designConfig.heading && (
                    <DraggableElement
                        style={defaultStyle(designConfig.headerTextConfiguration, { top: 60, left: 0 })}
                        onDragStop={onDragStop("header", () => headerEl)}
                    >
                        <div 
                            ref={(el) => (headerEl = el)} 
                            dangerouslySetInnerHTML={{ __html: designConfig.heading }}
                        />
                    </DraggableElement>
                )}
    
                {/* Body */}
                {bodyText && (
                    <DraggableElement
                        style={defaultStyle(designConfig.bodyTextConfiguration, { top: 100, left: 0 })}
                        onDragStop={onDragStop("body", () => bodyEl)}
                    >
                        <div ref={(el) => (bodyEl = el)}>
                            {bodyLines.map((line, i) => (
                                <div key={i} dangerouslySetInnerHTML={{ __html: line }} />
                            ))}
                        </div>
                    </DraggableElement>
                )}
    
                {/* Logo */}
                {designConfig.logoImageUrl && (
                    <DraggableElement
                        style={{
                            ...defaultStyle(designConfig.logoImageConfiguration),
                            width: 100
                        }}
                        onDragStop={onDragStop("logo", () => logoEl)}
                    >
                        <img
                            ref={(el) => (logoEl = el)}
                            src={designConfig.logoImageUrl}
                            style={{ maxWidth: "100%", height: "auto" }}
                        />
                    </DraggableElement>
                )}
    
                {/* Signature */}
                {designConfig.signatureImageUrl && (
                    <DraggableElement
                        style={{
                            ...defaultStyle(designConfig.signatureImageConfiguration),
                            width: 150
                        }}
                        onDragStop={onDragStop("signature", () => signatureEl)}
                    >
                        <img
                            ref={(el) => (signatureEl = el)}
                            src={designConfig.signatureImageUrl}
                            style={{ maxWidth: "100%", height: "auto" }}
                        />
                    </DraggableElement>
                )}

                {designConfig.signingAuthorityName && (
                    <DraggableElement
                        style={{
                            ...defaultStyle(designConfig.signingAuthorityNameConfiguration),
                            width: 100
                        }}
                        onDragStop={onDragStop("signingAuthorityName", () => signingAuthorityNameEl)}
                    >
                        <div 
                            ref={(el) => (signingAuthorityNameEl = el)} 
                            dangerouslySetInnerHTML={{ __html: designConfig.signingAuthorityName }}
                        />
                    </DraggableElement>
                )}

                {/* { Certificate expiry } */}
                {certificateExpirylines && (
                    <DraggableElement
                        style={{
                            ...defaultStyle(designConfig?.certificateExpiryConfiguration, { top: 400, left: 0 }),
                            containerWidth: "max"
                        }}
                        onDragStop={onDragStop("certificateExpiry", () => certificateExpiryEl)}
                    >
                        <div ref={(el) => (certificateExpiryEl = el)}>
                            {certificateExpirylines.map((line, i) => (
                                <div key={i}  dangerouslySetInnerHTML={{ __html: line }} />
                            ))}
                        </div>
                    </DraggableElement>
                )}
            </div>
        );
    }

    getDesignSettingsUpdater() {
        var iframeElement = (<div className="iframe-element">
                <div className="preview-area">
                    {this.renderCertificatePreview()}
                </div>
            </div>);

        var templateDesigner = (
            <div
                className={'card update-settings-ctr {0}'.format(this.state.imageSelectionViewState !== 0 ? 'blur-bg' : '')}>
                <div className="iframe-ctr">
                    {iframeElement}
                </div>
            </div>
        );
        return this.state.viewState === 2 ? templateDesigner : null;
    }

    refreshCertificateDesign() {
        this.setState({
            fetchingCertificateUrl: this.state.selectedTemplate !== 0
        }, function() {
            //this.fetchCertificateUrl();
        });
    }

    fetchCertificateUrl() {
        if (this.state.viewState === 2 && this.state.selectedTemplate !== 0) {
            var me = this;
            var params = JSON.stringify(this.getDesignConfiguration());
            var getSavedDesigns = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificatePreview/{0}"
                    .format(this.state.selectedTemplate)),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: params,
                suppressEvents: true,
                callback: (data) => {
                    me.setState({
                        fetchingCertificateUrl: false,
                        certificateUrl: JSON.parse(data)
                    });
                }
            });
            getSavedDesigns.submitRequest({
                errorHandler: function(){
                    me.setState({
                         fetchingCertificateUrl: false,
                    });
                }
            });
        }
    }

    renderCertificateNameField() {
        return (
            <div className="field-ctr">
                <p className="field-label">
                    {S.getLocaleText("admin.certificatesView.templateName")}
                    <span className="required-icon">*</span>
                </p>
                <DisprzTextField
                    ctrCls="input-field"
                    value={this.state.selectedTemplateConfiguration?.name}
                    maxLength={30}
                    onChange={(e, value) => this.onTemplateNameChange(value)}
                    uniqueId={1749557295660}
                    label={""}
                    placeholder={S.getLocaleText("admin.certificatesView.addCertificateTemplateName")}/>
            </div>
        );
    }

    renderCertificateHeadingField() {
        return (
            <div className="field-ctr">
                <p className="field-label">
                    {S.getLocaleText("admin.certificatesView.certificateHeading")}
                    <span className="required-icon">*</span>
                </p>
                <div className='certificate-body-editor'>
                    <FroalaEditor
                        tag='textarea'
                        config={{height: 100,
                            toolbarSticky: false,
                            scrollableContainer: '.certificate-body-editor',
                            toolbarButtons: ['bold', 'italic', 'fontFamily', 'fontSize', 'color', 'align'],
                            charCounterCount: false,
                            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname)}
                        }
                        model={this.state.selectedTemplateConfiguration?.designConfiguration?.heading}
                        onModelChange={(value) => this.handleCertificateContentChange("heading", value)}/>
                </div>
            </div>
        );
    }

    renderCertificateBodyField() {
        const insertValueOptions = [
            { label: S.getLocaleText("admin.certificatesBuilder.insertValueLabel"), value: "" },
            { label: "{userName}", value: "{userName}" },
            { label: "{moduleName}", value: "{moduleName}" },
            { label: "{completionDate}", value: "{completionDate}" },
            ...(this.props.user.organizationalMetaDataFields?.map(metaField => ({
                label: `{${metaField.fieldName}}`,
                value: `{${metaField.fieldName}}`
            })) || [])
        ];
        return (
            <div className="body-text-content-ctr field-ctr">
                <div className="body-label-ctr">
                    <div className="label-tooltip-ctr">
                        <p className="field-label">
                            {S.getLocaleText("admin.certificatesView.certificateBody")}
                            <span className="required-icon">*</span>
                        </p>
                        <div
                            onMouseDownCapture={() => {
                                const ed = this.getEditor();
                                if (ed) {
                                ed.selection.save();      // save BEFORE blur
                                ed.events.disableBlur();  // keep selection while menu is open
                                }
                            }}
                            onMouseUpCapture={() => {
                                const ed = this.getEditor();
                                if (ed) ed.events.enableBlur();
                            }}
                            >
                            <DisprzDropdown
                                uniqueId={1750923317671}
                                items={insertValueOptions}
                                onChange={(item) => {
                                if (!item?.value) return;
                                const ed = this.getEditor();
                                if (!ed) return;

                                ed.events.focus(true);     // focus back
                                ed.selection.restore();    // restore saved caret
                                ed.html.insert(item.value, false); // insert at caret
                                ed.events.trigger('contentChanged');
                                ed.events.enableBlur();    // re-enable blur just in case
                                }}
                                ctrCls="insert-temp-field-dropdown"
                                canShowTickIcon
                                isDisabled={false}
                                menuPlacement="bottom"
                                placeholder={S.getLocaleText("admin.certificatesBuilder.insertValueLabel")}
                                value=""
                            />
                        </div>
                    </div>
                </div>
                <div className='certificate-body-editor'>
                    <FroalaEditor
                        tag='textarea'
                        ref="certificateEditor"
                        config={{
                            height: 200,
                            charCounterMax: 200,
                            charCounterCount: true,
                            toolbarSticky: false,
                            scrollableContainer: '.certificate-body-editor',
                            toolbarButtons: ['bold', 'italic', 'fontFamily', 'fontSize', 'color', 'align', 'lineHeight'],
                            charCounterCount: false,
                            lineHeights: {
                                "0.5": "0.5",
                                "1": "1",
                                "1.15": "1.15",
                                "1.5": "1.5",
                                "2": "2",
                                "2.5": "2.5"
                            },
                            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname),
                            events: {
                                'keyup': function () {
                                    this.selection.save();
                                },
                                'mouseup': function () {
                                    this.selection.save();
                                }
                            }
                        }}
                        model={this.state.selectedTemplateConfiguration?.designConfiguration?.body}
                        onModelChange={(value) => this.handleCertificateContentChange("body", value)}/>
                </div>
            </div>
        );
    }

    renderSigningAuthorityNameField() {
        return (
            <div className="field-ctr">
                <p className="field-label">
                    {S.getLocaleText("admin.certificatesView.signingAuthorityName")}
                    <span className="required-icon">*</span>
                </p>
                <div className='certificate-body-editor'>
                    <FroalaEditor
                        tag='textarea'
                        config={{height: 80,
                            toolbarSticky: false,
                            scrollableContainer: '.certificate-body-editor',
                            toolbarButtons: ['bold', 'italic', 'fontFamily', 'fontSize', 'color', 'align'],
                            charCounterCount: false,
                            key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname)}
                        }
                        model={this.state.selectedTemplateConfiguration?.designConfiguration?.signingAuthorityName}
                        onModelChange={(value) => this.handleCertificateContentChange("signingAuthorityName", value)}/>
                </div>
            </div>
        );
    }

    renderSettingFieldButtons() {
        const { designConfiguration = {} } = this.state.selectedTemplateConfiguration;
        return (
            <div className="buttons-ctr">
                <div className={"image-upload-trigger-ctr {0}".format(designConfiguration.backgroundImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={"Upload Background Image"}
                        buttonIconCls={"icon-image"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 3)}
                        buttonCls={"refresh-btn secondary-button"}
                        isNewIcon={true}/>
                    <span className='upload-label'>{S.getLocaleText("admin.certificatesBuilder.certificateBackgroundLabel")} <span className="bg-required-icon">*</span></span>
                    <span className="certificate-builder-image-ctr">
                        {designConfiguration.backgroundImageUrl ? <img src={designConfiguration.backgroundImageUrl} className="certificate-builder-image-display"/>
                                                                : <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                    imageUrl={"Images/illustrations/upload-frame.svg"} />}
                    </span>
                </div>
                <div className={"image-upload-trigger-ctr {0}".format(designConfiguration.logoImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.certificatesView.logoButtonLabel").format(designConfiguration.logoImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                        buttonIconCls={"icon-image"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 1)}
                        buttonCls={"refresh-btn secondary-button"}
                        isNewIcon={true}/>
                    <span className='upload-label'>{S.getLocaleText("admin.certificatesBuilder.logoLabel")}</span>
                    <span className="certificate-builder-image-ctr">
                        {designConfiguration.logoImageUrl ? <img src={designConfiguration.logoImageUrl} className="certificate-builder-image-display"/>
                                                                : <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                    imageUrl={"Images/illustrations/upload-frame.svg"} />}
                    </span>
                </div>
                <div className={"image-upload-trigger-ctr {0}".format(designConfiguration.signatureImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.certificatesView.signatureButtonLabel").format(designConfiguration.signatureImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                        buttonIconCls={"icon-pencil"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 2)}
                        buttonCls={"refresh-btn secondary-button"}
                        isNewIcon={true}/>
                    <span className='upload-label'>{S.getLocaleText("admin.certificatesBuilder.signatureLabel")}</span>
                    <span className="certificate-builder-image-ctr">
                        {designConfiguration.signatureImageUrl ? <img src={designConfiguration.signatureImageUrl} className="certificate-builder-image-display"/>
                                                                : <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                    imageUrl={"Images/illustrations/upload-frame.svg"} />}
                    </span>
                </div>
            </div>
        );
    }

    getSettingsFields() {
        return (
            <div className="design-input-fields-ctr">
                <div className="certificate-builder-header certificate-content">
                    <div className="icon-holder">
                        <AppIcon iconCls="certificate-content-icon"
                                isNewIcon={true} />
                    </div>
                    <div className="heading-text">{S.getLocaleText("admin.certificatesBuilder.certificateContentLabel")}</div>
                </div>
                <div className="input-fields-ctr">
                    {this.renderCertificateNameField()}
                    {this.renderCertificateHeadingField()}
                    {this.renderCertificateBodyField()}
                    {this.renderSigningAuthorityNameField()}
                    {this.renderCertificateExpiry()}
                </div>
            </div>
        );
    }

    renderAlignmentIcons(alignment) {
        const selectedAlignment = this.state.selectedTemplateConfiguration?.designConfiguration?.bodyTextAlignment || HORIZONDAL_BODY_TEXT_ALIGNMENT.CENTER;
        const activeCls = selectedAlignment.toLowerCase() === alignment.toLowerCase() ? "active" : "";
        const tooltipMessage = S.getLocaleText(`admin.certificatesView.${alignment.toLowerCase()}AlignBodyText`);
        return (
            <SkilltronUI.util.Tooltip
                key={alignment}
                ctrCls={"tooltip-dark text-align-tooltip"}
                message={tooltipMessage}
                position={Skilltron.model.PositionTypes.LEFT}
            >
                <span
                    className={`alignment-icon ${activeCls}`}
                    onClick={() => this.setSelectedTemplateConfigurationValue("bodyTextAlignment", alignment)}
                >
                    <AppIcon isNewIcon={true} iconCls={`icon-${alignment}-align`}/>
                </span>
            </SkilltronUI.util.Tooltip>
        );
    }

    renderCertificateExpiry()
    {
        return(
            <div className="field-ctr">
                <div className='certificate-expiry-label-container'>
                    <p className="field-label">
                        {S.getLocaleText("admin.certificatesView.certificateExpiry")}
                    </p>
                    <InfoIconTooltip
                        tooltipCls={"certificate-expiry-tooltip"}
                        position={PositionTypes.RIGHT}
                        tooltipMessage={S.getLocaleText("admin.certificatesView.certificateExpiryInfoText")}
                    />
                </div>
                <div className='certificate-expiry-toggle-container'>
                    <ToggleSwitch 
                        ctrCls={'certificate-expiry-toggle'}
                        onChange={this.handleCertificateExpiryToggle}
                        isChecked={this.state.selectedTemplateConfiguration?.designConfiguration?.isCertificateExpiryEnabled}
                        isDisabled={false}
                    ></ToggleSwitch><span>{this.state.selectedTemplateConfiguration?.designConfiguration?.isCertificateExpiryEnabled ? 'Enabled' : 'Disabled'}</span>
                </div>
                {this.state.selectedTemplateConfiguration?.designConfiguration?.isCertificateExpiryEnabled && 
                    <div className='certificate-expiry-editor'>
                        <FroalaEditor
                            tag='textarea'
                            config={{
                                height: 200,
                                charCounterMax: 200,
                                charCounterCount: true,
                                toolbarSticky: false,
                                scrollableContainer: '.certificate-body-editor',
                                toolbarButtons: ['bold', 'italic', 'fontFamily', 'fontSize', 'color', 'align', 'lineHeight'],
                                charCounterCount: false,
                                lineHeights: {
                                    "0.5": "0.5",
                                    "1": "1",
                                    "1.15": "1.15",
                                    "1.5": "1.5",
                                    "2": "2",
                                    "2.5": "2.5"
                                },
                                key: Skilltron.app.AppHelper.getFroalaEditorKey(location.hostname)
                            }}
                            model={this.state.selectedTemplateConfiguration?.designConfiguration?.certificateExpiry}
                            onModelChange={(value) => this.handleCertificateContentChange("certificateExpiry", value)}
                        />
                    </div>
                }
            </div>
        )
    }

    handleCertificateExpiryToggle = () => {
        const { designConfiguration } = this.state.selectedTemplateConfiguration;
    
        // Update designConfiguration state based on toggle status
        if(!this.state.selectedTemplateConfiguration?.designConfiguration?.isCertificateExpiryEnabled)
        {
            designConfiguration['certificateExpiry'] = designConfiguration['certificateExpiry']
              ? designConfiguration['certificateExpiry']
              : `<span>This certificate will expire on </span><span contenteditable="false">{certificateExpiry}</span>`;
            designConfiguration['isCertificateExpiryEnabled'] = true;
        }
        else {
            designConfiguration['certificateExpiry'] = '';
            designConfiguration['certificateExpiryConfiguration'] = null;
            designConfiguration['isCertificateExpiryEnabled'] = false;
        }

        this.setState({
          selectedTemplateConfiguration: {
            ...this.state.selectedTemplateConfiguration,
            designConfiguration
          }
        });
    }

    updateImageUploaderViewState(viewState) {
        const { designConfiguration = {} } = this.state.selectedTemplateConfiguration;

        this.setState({
            imageSelectionViewState: viewState
        }, () => {
            setTimeout(() => this.setState({ dimBackground: viewState === 0 ? false : true }), 200);
        });

        if (viewState === 0) {
            this.refreshCertificateDesign();
        } else {
            this.setState({
                previousDataUrl: designConfiguration[this.getUploadKeyToUpdate(viewState)] || ""
            });
        }
    }

    getUploadKeyToUpdate(viewState) {
        if (viewState === 3) {
            return "backgroundImageUrl";
        } else if (viewState === 1) {
            return "logoImageUrl";
        } else if (viewState === 2) {
            return "signatureImageUrl";
        } else {
            return "";
        }
    }

    getReadyOrCancelFunction(viewState) {
        if (viewState === 3) {
            return this.setBackgroundImage;
        } else if (viewState === 1) {
            return this.setLogoImage;
        } else if (viewState === 2) {
            return this.setSignatureImage;
        } else {
            return null; // Or a default function if needed
        }
    }

    renderImageCropper() {
        const logoSelectionMode = this.state.imageSelectionViewState === 1;
        const designConfiguration = this.state.selectedTemplateConfiguration?.designConfiguration;
        const imageUrl = designConfiguration ? designConfiguration[this.getUploadKeyToUpdate(this.state.imageSelectionViewState)] : "";
        const onReadyOrCancelFunc = this.getReadyOrCancelFunction(this.state.imageSelectionViewState);

        var renderUI = (
            <div className={"image-selector-overlay-bg {0}".format(this.state.dimBackground ? 'darken' : '')}>
                <div className="image-uploader-ctr">
                    <SkilltronUI.util.ImageSelectorAndCropper
                        limitCropAreaToImage={false}
                        defaultImageUrl={imageUrl}
                        label={S.getLocaleText("admin.certificatesView.uploadImageText").format(!logoSelectionMode ? S.getLocaleText("admin.certificatesView.signingAuthorityLabel") : S.getLocaleText("admin.certificatesView.logoLabel"))}
                        allowedAspectRatio={(4 / 3)}
                        validateImageSize={this.state.imageSelectionViewState === 3}
                        minImageWidth={842}
                        minImageHeight={630}
                        onReady={onReadyOrCancelFunc}
                        autoCropArea={1}
                        onSelectionCancelled={onReadyOrCancelFunc}
                        onImageError={onReadyOrCancelFunc}/>
                    <div
                        className="tip">{S.getLocaleText("admin.certificatesView.scrollOverImageTip")}</div>
                    <div>
                        <AppButton
                            buttonLabel={"admin.certificatesView.saveSelectionLabel"}
                            buttonIconCls={"icon-save"}
                            disabled={!imageUrl}
                            clickHandler={this.updateImageUploaderViewState.bind(null, 0)}/>
                        <AppButton
                            buttonLabel={"common.cancelButton"}
                            buttonIconCls={"icon-wrong"}
                            buttonCls={"secondary-button"}
                            clickHandler={this.cancelImageSelection}/>
                    </div>
                </div>
            </div>
        );

        return this.state.imageSelectionViewState !== 0 ? renderUI : null;
    }

    cancelImageSelection() {
        var updatedState = {
            imageSelectionViewState: 0,
            previousDataUrl: "",
            dimBackground: false,
            selectedTemplateConfiguration: this.state.selectedTemplateConfiguration
        };

        if (this.state.imageSelectionViewState === 1) {
            updatedState.selectedTemplateConfiguration.designConfiguration.logoImageUrl = this.state.previousDataUrl;
        } else if (this.state.imageSelectionViewState === 2) {
            updatedState.selectedTemplateConfiguration.designConfiguration.signatureImageUrl = this.state.previousDataUrl;
        } else if (this.state.imageSelectionViewState === 3) {
            updatedState.selectedTemplateConfiguration.designConfiguration.backgroundImageUrl = this.state.previousDataUrl;
        } else {
            // do nothing
        }

        this.setState(updatedState);
    }

    setLogoImage(dataUrl = "") {
        const selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration.designConfiguration.logoImageUrl = dataUrl;
        this.setState({
            selectedTemplateConfiguration
        });
    }

    setBackgroundImage(dataUrl = "") {
        // If there's no data URL, just update the state
        const selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        const isDesignConfigurationAvailable = selectedTemplateConfiguration && selectedTemplateConfiguration.designConfiguration;
        if (dataUrl) {
            // Compress the image before storing
            this.compressImage(dataUrl, 0.7, 1200, 800).then(compressedDataUrl => {
                if (isDesignConfigurationAvailable) {
                    selectedTemplateConfiguration.designConfiguration.backgroundImageUrl = compressedDataUrl;
                    this.setState({
                        selectedTemplateConfiguration
                    });
                }
            });
        }
        else {
            if (isDesignConfigurationAvailable) {
                selectedTemplateConfiguration.designConfiguration.backgroundImageUrl = dataUrl;
                this.setState({
                    selectedTemplateConfiguration
                });
            }
        }
    }

    // Add this helper method for image compression
    compressImage(dataUrl, quality, maxWidth, maxHeight) {
        return new Promise((resolve, reject) => {
            const img = new Image();
            img.onload = function() {
                // Calculate new dimensions while maintaining aspect ratio
                let width = img.width;
                let height = img.height;
                
                if (width > maxWidth) {
                    height = (height * maxWidth) / width;
                    width = maxWidth;
                }
                
                if (height > maxHeight) {
                    width = (width * maxHeight) / height;
                    height = maxHeight;
                }
                
                // Create canvas and draw resized image
                const canvas = document.createElement('canvas');
                canvas.width = width;
                canvas.height = height;
                const ctx = canvas.getContext('2d');
                ctx.drawImage(img, 0, 0, width, height);
                
                // Get compressed data URL
                const compressedDataUrl = canvas.toDataURL('image/jpeg', quality);
                resolve(compressedDataUrl);
            };
            img.onerror = reject;
            img.src = dataUrl;
        });
    }

    setSignatureImage(dataUrl = "") {
        const selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration.designConfiguration.signatureImageUrl = dataUrl;
        this.setState({
            selectedTemplateConfiguration
        });
    }

    handleDocumentClick() {
        if (Object.keys(this.state.expandedOptionIds).length > 0) {
            this.setState({ expandedOptionIds: {} });
            document.removeEventListener('click', this.handleDocumentClick);
        }
    }

    expandOptions(id, event) {
        event.stopPropagation();
        
        const expandedOptionIds = { ...this.state.expandedOptionIds };
        
        if (expandedOptionIds[id]) {
            delete expandedOptionIds[id];
        } else {
            this.setState({ expandedOptionIds: { [id]: true } });
            document.addEventListener('click', this.handleDocumentClick);
            return;
        }
        
        this.setState({ expandedOptionIds });
        
        if (Object.keys(expandedOptionIds).length === 0) {
            document.removeEventListener('click', this.handleDocumentClick);
        }
    }

    getExpandedOptions(id, isEditable = false) {
        return (
            <div className="options-dropdown">
                {isEditable && (
                    <div className="option-item" onClick={() => this.handleOptionAction(id, 'edit')}>
                        Edit
                    </div>
                )}
                <div className="option-item" onClick={() => this.handleOptionAction(id, 'preview')}>
                    Preview
                </div>
            </div>
        );
    }

    handleOptionAction(id, action) {
        switch (action) {
            case 'edit':
                var editData = this.state.designsAvailable.find(function (template) {
                    return template.templateId === parseInt(id);
                });
                this.selectTemplate(editData);
                break;
            case 'preview':
                this.setState({
                    showPreviewPopup: true,
                    previewTemplateId: id
                });
                break;
        }
    }

    isDesignConfigEdittable(config) {
        return config.isConfiguredByBuilder === true;
    }

    getTemplateSelectorUI() {
        var renderAvailabletemplates = this.state.designsAvailable.map((designData) => {
            const isEditable = this.isDesignConfigEdittable(designData.designConfiguration);
            const templateCls = `template-element-ctr ${this.state.selectedTemplate === designData.templateId ? "selected" : ""} ${!isEditable ? "non-editable" : ""}`;
            const clickHandler = isEditable 
            ? () => this.selectTemplate(designData)
            : null;
            return (
                <div key={designData.templateId}
                     data-template-id={designData.templateId}
                     className={templateCls}
                     onClick={clickHandler}>
                        <SkilltronUI.util.Tooltip
                        key={designData.templateId}
                        ctrCls={"tooltip-dark"}
                        message={S.getLocaleText("admin.certificatesBuilder.nonEditableInfo")}
                        position={Skilltron.model.PositionTypes.BOTTOM}
                        hideTooltip={!!isEditable}
                        >
                            <div className='template-thumbnail-ctr'>
                                <img 
                                    src={`${designData.thumbnailImageUrl}${designData.thumbnailImageUrl.includes('?') ? '&' : '?'}v=${new Date().getTime()}`} 
                                    key={`thumb-${designData.templateId}`}
                                    onError={(e) => {
                                        e.target.onerror = null;
                                    }}
                                    onLoad={(e) => {
                                        e.target.classList.add('loaded');
                                    }}
                                    className="template-thumbnail"
                                />
                            </div>
                        </SkilltronUI.util.Tooltip>
                    
                    <div className='template-details-ctr'>
                        <div className='template-prime-details'>
                            <div className='template-name'>{designData?.name || ""}</div>
                            <div className='template-last-modified-date'>{`${S.getLocaleText("admin.certificatesBuilder.lastModifiedLabel")}:`} {!!designData && designData.updatedOn ? moment.utc(designData.updatedOn).local().format(Skilltron.app.StaticDataHelper.getReportDateFormat()) : ""}</div>
                        </div>
                        <div className="options-button-container corp-options-button-container"
                             onClick={(e) => this.expandOptions(designData.templateId, e)} 
                             tabIndex={0}>
                            <AppIcon ctrCls="three-dots-icon corp-three-dots-icon" iconCls="icon-more" tabIndex={0}/>
                            {this.state.expandedOptionIds[designData.templateId] ? this.getExpandedOptions(designData.templateId, isEditable) : ""}
                        </div>
                    </div>
                </div>
            );
        });

        return (<div className='full-height'>
            <div className="certificate-builder-header template-list">
                <div className="icon-holder">
                    <AppIcon iconCls={"certificate-templete-icon"} 
                            ctrCls={"certificate-icon"}
                            isNewIcon={true}/>
                </div>
                <div className="heading-text header-with-info">
                    <span>{S.getLocaleText("admin.certificatesBuilder.certificateTemplateLabel")}</span>
                    <span className='template-counter'>{this.state.designsAvailable.length}</span>
                </div>
                <AppButton
                    buttonLabel={S.getLocaleText("admin.certificatesBuilder.createTemplateLabel")}
                    clickHandler={this.createTemplate}
                    buttonCls={"create-template"}
                />
            </div>
            <Scrollbars className={"template-listing-ctr"}> {renderAvailabletemplates}</Scrollbars>
        </div>);
    }

    selectTemplate(selectedTemplate) {
        var me = this;
        this.setState({
            selectedTemplateConfiguration: cloneDeep(selectedTemplate),
            selectedTemplate: me.state.selectedTemplate === selectedTemplate.templateId ? 0 : selectedTemplate.templateId,
        }, me.incrementStep());
    }

    createTemplate() {
        var me = this;
        var templateToCreate = getDefaultTemplateConfig(me.state.designsAvailable.length);  
        this.setState({
            selectedTemplateConfiguration: cloneDeep(templateToCreate),
            selectedTemplate: 0,
            fetchingCertificateUrl: false
        }, me.incrementStep());
    }

    showEmptyData() {
        return (
            <div className="admin-feedback live-class-analytics full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("admin.certificatesView.noTemplateAvailableMsg")}
                    iconCls="icon-feedback"
                />
            </div>
        );
    }

    onTemplateNameChange(value) {
        let selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration["name"] = value;
        this.setState({
            selectedTemplateConfiguration
        });
    }

    setSelectedTemplateConfigurationValue(name, value) {
        let { designConfiguration = {} } = this.state.selectedTemplateConfiguration;
        designConfiguration[name] = value;
        this.setState({
            selectedTemplateConfiguration: {
                ...this.state.selectedTemplateConfiguration,
                designConfiguration
            }
        });
    }

    getDesignConfiguration(isConfigured) {
        const { designConfiguration } = this.state.selectedTemplateConfiguration;
        return {
            body: designConfiguration?.body,
            heading: designConfiguration?.heading,
            signingAuthorityName: designConfiguration?.signingAuthorityName,
            signatureImageConfiguration: designConfiguration?.signatureImageConfiguration,
            logoImageConfiguration: designConfiguration?.logoImageConfiguration,
            headerTextConfiguration: designConfiguration?.headerTextConfiguration,
            bodyTextConfiguration: designConfiguration?.bodyTextConfiguration,
            signingAuthorityNameConfiguration: designConfiguration?.signingAuthorityNameConfiguration,
            fontConfiguration: designConfiguration?.fontConfiguration,
            logoImageUrl: designConfiguration?.logoImageUrl,
            backgroundImageUrl: designConfiguration?.backgroundImageUrl,
            signatureImageUrl: designConfiguration?.signatureImageUrl,
            bodyTextAlignment: designConfiguration?.bodyTextAlignment || HORIZONDAL_BODY_TEXT_ALIGNMENT.CENTER,
            dateFormat: designConfiguration?.dateFormat,
            isConfiguredByBuilder: designConfiguration?.isConfiguredByBuilder,
            certificateExpiry: designConfiguration?.certificateExpiry,
            certificateExpiryConfiguration: designConfiguration?.certificateExpiryConfiguration,
            isCertificateExpiryEnabled: designConfiguration?.isCertificateExpiryEnabled ?? false,
            ...(isConfigured && { isConfigured: true })
        };
    }

    render() {
        return this.state.loadingState === 1 ? this.showFetchingMessage() : this.showData();
    }
}

export default CertificateBuilderDesignView;