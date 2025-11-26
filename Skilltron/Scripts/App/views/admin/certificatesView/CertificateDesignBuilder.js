Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
import { cloneDeep } from 'lodash';
import getErrorMessage from '../../../errors/baseErrorCode';
import { checkCSPForSandbox, openPdfInNewTab } from '../../../helpers/CheckCSPForSandboxHelper';

const HORIZONDAL_BODY_TEXT_ALIGNMENT = {
    LEFT: "left",
    CENTER: "center",
    RIGHT: "right"
}

SkilltronUI.view.admin.CertificateDesignBuilder = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        user: React.PropTypes.object,
        onConfigure: React.PropTypes.func,
        onSave: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1: template selector listing 2: update Settings
            selectedTemplate: 0,
            selectedTemplateConfiguration: {},
            designsAvailable: [],
            fetchingCertificateUrl: true,
            certificateUrl: "",
            previousDataUrl: "",
            imageSelectionViewState: 0, // 0: no popup, 1: Logo Selection, 2: signature selection
            savingDesign: false,
            dimBackground: false,
            isSandboxEnabled: false,
        };
    },

    getDefaultProps: function () {
        return {
            designsAvailable: []
        };
    },

    componentDidMount: function () {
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
                    me.props.onGetSavedDesigns(response);
                    me.setState({
                        designsAvailable: response,
                        loadingState: 2,
                        viewState: response.length === 0 ? 2 : 1
                    });
                }
            });
        getSavedDesigns.submitRequest();
        checkCSPForSandbox().then(sandboxEnabled => {
            this.setState({
                isSandboxEnabled: sandboxEnabled
            });
        });
    },

    showFetchingMessage: function () {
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
    },

    showData: function () {
        return (
            <div
                className={"full-height certificate-builder-ctr admin-certificate-builder-ctr {0}".format(this.state.viewState === 2 ? 'to-settings-view' : '')}>
                <div className="heading-text">
                    <div>{S.getLocaleText("admin.certificatesView.certificateDesignBuilderHead")}</div>
                    <div className="button-ctr">
                        <AppButton
                            buttonLabel={"common.cancelButton"}
                            buttonIconCls={"icon-close-delete"}
                            clickHandler={this.onCancel}
                            disabled={this.state.imageSelectionViewState !== 0}
                            buttonCls={"increment-step-btn secondary-button {0}".format(this.state.viewState === 2 && !this.state.savingDesign ? "visible" : "")}
                        />
                        <AppButton
                            buttonLabel={this.state.viewState === 1 ? "admin.certificatesView.configureLabel" : (this.state.savingDesign ? "admin.certificatesView.savingCertificateDesignLabel" : "common.saveButton")}
                            buttonIconCls={this.state.viewState === 1 ? "icon-settings" : "icon-save"}
                            clickHandler={this.incrementStep}
                            disabled={this.state.imageSelectionViewState !== 0 || !this.isValidForm()}
                            buttonCls={"increment-step-btn {0}".format(this.state.selectedTemplate === 0 ? "" : "visible")}
                        />
                    </div>
                </div>
                {this.getTemplateSelectorUI()}
                {this.getDesignSettingsUpdater()}
                {this.renderImageCropper()}
            </div>);
    },

    isValidForm: function () {
        const { designConfiguration = {}, name = "" } = this.state.selectedTemplateConfiguration;
        return (designConfiguration?.heading !== "" && designConfiguration?.body !== "" && name.trim() !== "");
    },

    onCancel: function () {
        this.props.onSave();
        this.setState({
            viewState: 1,
            selectedTemplate: 0
        });
    },

    incrementStep: function () {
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
                me.fetchCertificateUrl();
            });
        }
    },

    saveDesign: function () {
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
            savingDesign: true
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

                me.props.onSave();
                me.setState({
                    savingDesign: false,
                    viewState: 1,
                    selectedTemplate: 0,
                    designsAvailable: designsAvailable
                });
            }
        });
        saveDesign.submitRequest({
            errorHandler: this.showDuplicateNameFoundErrorMessage
        });
    },

    showDuplicateNameFoundErrorMessage (status, statusText, responseText) {
        const response = JSON.parse(responseText || "{}");
        const errorMessage = getErrorMessage(response?.errorCode) || response?.message;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: errorMessage
        });
        this.setState({
            savingDesign: false
        })
    },

    getDesignSettingsUpdater: function () {
        var iframeElement = this.state.fetchingCertificateUrl
            ? [
                <div key="spinner" className="spinner"/>,
                <div key="loading-message" className="loading-message">{S.getLocaleText("admin.certificatesView.loadingCertificateDesignLabel")}</div>
            ]
            : this.state.isSandboxEnabled ? (
                <div className='certificate-preview-unavailable-message'>
                     <div>{S.getLocaleText("common.certificatePreviewUnavailableMessage")}</div>
                     <AppButton buttonCls={"secondary-button open-pdf-btn"} buttonLabel={S.getLocaleText("common.openPdf")} clickHandler={() => openPdfInNewTab(this.state.certificateUrl)}/>
                </div>) 
            : (<div className="iframe-element">
                <iframe id="certificate-preview" key={this.state.certificateUrl} src={this.state.certificateUrl}
                        className={"embedded-iframe"} />
                <AppButton
                    buttonLabel={"admin.certificatesView.updateCertificateDesignLabel"}
                    buttonIconCls={"icon-refresh"}
                    disabled={!this.isValidForm()}
                    clickHandler={this.refreshCertificateDesign}
                    buttonCls={"refresh-btn"}
                />
            </div>);

        var templateDesigner = (
            <div
                className={'card update-settings-ctr {0}'.format(this.state.imageSelectionViewState !== 0 ? 'blur-bg' : '')}>
                <div className="iframe-ctr">
                    {iframeElement}
                </div>
                {this.getSettingsFields()}
            </div>
        );
        return this.state.viewState === 2 ? templateDesigner : null;
    },

    refreshCertificateDesign: function () {
        this.setState({
            fetchingCertificateUrl: true
        });
        this.fetchCertificateUrl();
    },

    fetchCertificateUrl: function () {
        if (this.state.viewState === 2) {
            var me =  this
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
                    })
                }
            });
        }
    },

    renderCertificateNameField () {
        return (
            <div className="field-ctr">
                <p className="field-label">
                    {S.getLocaleText("admin.certificatesView.templateName")}
                    <span className="required-icon">*</span>
                </p>
                <SkilltronUI.util.InputWithIcon
                    ctrCls="input-field"
                    value={this.state.selectedTemplateConfiguration?.name}
                    maxLength={30}
                    onChange={(value) => this.onTemplateNameChange(value)}
                    placeholder={S.getLocaleText("admin.certificatesView.addCertificateTemplateName")}/>
            </div>
        );
    },

    renderCertificateHeadingField () {
        return (
            <div className="field-ctr">
                <p className="field-label">
                    {S.getLocaleText("admin.certificatesView.certificateHeading")}
                    <span className="required-icon">*</span>
                </p>
                <SkilltronUI.util.InputWithIcon
                    ctrCls="input-field"
                    value={this.state.selectedTemplateConfiguration?.designConfiguration?.heading}
                    onChange={(value) => this.setSelectedTemplateConfigurationValue("heading", value)}
                    placeholder={S.getLocaleText("admin.certificatesView.addTextForCertificationHeading")}/>
            </div>
        );
    },

    renderCertificateBodyField () {
        const certificateTooltipPosition = "right";
        const udfHeaders = this.props.user.organizationalMetaDataFields?.map(metaField => "{" + metaField.fieldName + "}");
        return (
            <div className="body-text-content-ctr field-ctr">
                <div className="body-label-ctr">
                    <div className="label-tooltip-ctr">
                        <p className="field-label">
                            {S.getLocaleText("admin.certificatesView.certificateBody")}
                            <span className="required-icon">*</span>
                        </p>
                        <SkilltronUI.util.Tooltip
                            message={S.getLocaleText("coursesView.certification.certificateTooltip").format(udfHeaders.join(","))}
                            position={certificateTooltipPosition}
                        >
                            <AppIcon iconCls="info-new-icon" />
                        </SkilltronUI.util.Tooltip>
                    </div>
                    {this.renderAlignmentSetting()}
                </div>
                <div className="combined-icons">
                    <SkilltronUI.util.ExpandingTextArea
                        placeholder={S.getLocaleText("admin.certificatesView.addTextForCertificationBody")}
                        focused={false}
                        ctrCls="combined-input certificate-body-text input-field"
                        onChange={(value) => this.setSelectedTemplateConfigurationValue("body", value)}
                        value={this.state.selectedTemplateConfiguration?.designConfiguration?.body} />
                </div>
            </div>
        );
    },

    renderSigningAuthorityNameField () {
        return (
            <div className="field-ctr">
                <p className="field-label">{S.getLocaleText("admin.certificatesView.signingAuthorityName")}</p>
                <SkilltronUI.util.InputWithIcon
                    ctrCls="required-field signing-authority input-field"
                    value={this.state.selectedTemplateConfiguration?.designConfiguration?.signingAuthorityName}
                    onChange={(value) => this.setSelectedTemplateConfigurationValue("signingAuthorityName", value)}
                    placeholder={S.getLocaleText("admin.certificatesView.addAuthorityName")}/>
            </div>
        );
    },

    renderSettingFieldButtons () {
        const { designConfiguration = {} } = this.state.selectedTemplateConfiguration;
        return (
            <div className="buttons-ctr">
                <div className={"image-upload-trigger-ctr {0}".format(designConfiguration.logoImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.certificatesView.logoButtonLabel").format(designConfiguration.logoImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                        buttonIconCls={"icon-image"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 1)}
                        buttonCls={"refresh-btn secondary-button"}
                        isNewIcon={true}/>
                    {designConfiguration.logoImageUrl && <span className="certificate-builder-image-ctr">
                        <img src={designConfiguration.logoImageUrl} className="certificate-builder-image-display"/>
                    </span>}
                </div>
                <div className={"image-upload-trigger-ctr {0}".format(designConfiguration.signatureImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.certificatesView.signatureButtonLabel").format(designConfiguration.signatureImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                        buttonIconCls={"icon-pencil"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 2)}
                        buttonCls={"refresh-btn secondary-button"}
                        isNewIcon={true}/>
                    {designConfiguration.signatureImageUrl && <span className="certificate-builder-image-ctr">
                        <img src={designConfiguration.signatureImageUrl} className="certificate-builder-image-display"/>
                    </span>}
                </div>
            </div>
        );
    },

    getSettingsFields: function () {
        return (
            <div className="design-input-fields-ctr">
                <Scrollbars className={"design-input-fields-scroll-ctr"}>
                    <div className="heading">
                        {S.getLocaleText("admin.certificatesView.configureCertificateLabel")}
                    </div>
                    <div className="input-fields-ctr">
                        {this.renderCertificateNameField()}
                        {this.renderCertificateHeadingField()}
                        {this.renderCertificateBodyField()}
                        {this.renderSigningAuthorityNameField()}
                        {this.renderSettingFieldButtons()}
                    </div>
                </Scrollbars>
            </div>
        )
    },

    renderAlignmentSetting () {
        const alignmentElements = Object.values(HORIZONDAL_BODY_TEXT_ALIGNMENT);
        return (
            <div className="alignment-setting-ctr">
                {alignmentElements.map(alignment => this.renderAlignmentIcons(alignment) )}
            </div>
        )
    },

    renderAlignmentIcons (alignment) {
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
        )
    },

    updateImageUploaderViewState: function (viewState) {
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
                previousDataUrl: designConfiguration[viewState === 1 ? 'logoImageUrl' : 'signatureImageUrl'] || ""
            });
        }
    },

    renderImageCropper: function () {
        const logoSelectionMode = this.state.imageSelectionViewState === 1;
        const designConfiguration = this.state.selectedTemplateConfiguration?.designConfiguration;
        const imageUrl = designConfiguration ? designConfiguration[logoSelectionMode ? 'logoImageUrl' : 'signatureImageUrl'] : "";
        const onReadyOrCancelFunc = this[logoSelectionMode ? 'setLogoImage' : 'setSignatureImage'];

        var renderUI = (
            <div className={"image-selector-overlay-bg {0}".format(this.state.dimBackground ? 'darken' : '')}>
                <div className="image-uploader-ctr">
                    <SkilltronUI.util.ImageSelectorAndCropper
                        limitCropAreaToImage={false}
                        defaultImageUrl={imageUrl}
                        label={S.getLocaleText("admin.certificatesView.uploadImageText").format(!logoSelectionMode ? S.getLocaleText("admin.certificatesView.signingAuthorityLabel") : S.getLocaleText("admin.certificatesView.logoLabel"))}
                        allowedAspectRatio={(4 / 3)}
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
    },

    cancelImageSelection: function () {
        var updatedState = {
            imageSelectionViewState: 0,
            previousDataUrl: "",
            dimBackground: false,
            selectedTemplateConfiguration: this.state.selectedTemplateConfiguration
        };

        if (this.state.imageSelectionViewState === 1) {
            updatedState.selectedTemplateConfiguration.designConfiguration.logoImageUrl = this.state.previousDataUrl;
        } else {
            updatedState.selectedTemplateConfiguration.designConfiguration.signatureImageUrl = this.state.previousDataUrl;
        }

        this.setState(updatedState);
    },

    setLogoImage: function (dataUrl = "") {
        const selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration.designConfiguration.logoImageUrl = dataUrl;
        this.setState({
            selectedTemplateConfiguration
        });
    },

    setSignatureImage: function (dataUrl = "") {
        const selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration.designConfiguration.signatureImageUrl = dataUrl;
        this.setState({
            selectedTemplateConfiguration
        });
    },

    getTemplateSelectorUI: function () {
        var renderAvailabletemplates = this.state.designsAvailable.map(function (designData) {
            var configureMessage = (!designData.designConfiguration.isConfigured) ?
                <div className={"not-configured"}>{S.getLocaleText("admin.certificatesView.openSaveTemplateLabel")}</div> : "";
            return (
                <div key={designData.templateId}
                     className={"template-element-ctr {0}".format(this.state.selectedTemplate === designData.templateId ? "selected" : "")}
                     onClick={() => this.selectTemplate(designData)}>
                    <div title="configured"
                         className={"configured-icon-ctr {0}".format(designData.designConfiguration.isConfigured ? "configured" : "")}>
                        <AppIcon iconCls={"icon-correct"}/>
                    </div>
                    <img src={designData.thumbnailImageUrl}/>
                    <div>{designData?.name || ""}</div>
                    {configureMessage}
                </div>
            )
        }, this);

        return this.state.viewState === 1 ? (
            <Scrollbars className={"template-listing-ctr"}> {renderAvailabletemplates}</Scrollbars>) : null;
    },

    selectTemplate: function (selectedTemplate) {
        var me = this;
        this.setState({
            selectedTemplateConfiguration: cloneDeep(selectedTemplate),
            selectedTemplate: me.state.selectedTemplate === selectedTemplate.templateId ? 0 : selectedTemplate.templateId,
        }, me.incrementStep());
    },

    showEmptyData: function () {
        return (
            <div className="admin-feedback live-class-analytics full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("admin.certificatesView.noTemplateAvailableMsg")}
                    iconCls="icon-feedback"
                />
            </div>
        );
    },

    onTemplateNameChange (value) {
        let selectedTemplateConfiguration = { ...this.state.selectedTemplateConfiguration };
        selectedTemplateConfiguration["name"] = value;
        this.setState({
            selectedTemplateConfiguration
        })
    },

    setSelectedTemplateConfigurationValue (name, value) {
        let { designConfiguration = {} } = this.state.selectedTemplateConfiguration;
        designConfiguration[name] = value;
        this.setState({
            selectedTemplateConfiguration: {
                ...this.state.selectedTemplateConfiguration,
                designConfiguration
            }
        })
    },

    getDesignConfiguration (isConfigured) {
        const { designConfiguration } = this.state.selectedTemplateConfiguration;
        return {
            body: designConfiguration?.body,
            heading: designConfiguration?.heading,
            signingAuthorityName: designConfiguration?.signingAuthorityName,
            signatureImageConfiguration: designConfiguration?.signatureImageConfiguration,
            logoImageConfiguration: designConfiguration?.logoImageConfiguration,
            headerTextConfiguration: designConfiguration?.headerTextConfiguration,
            bodyTextConfiguration: designConfiguration?.bodyTextConfiguration,
            fontConfiguration: designConfiguration?.fontConfiguration,
            logoImageUrl: designConfiguration?.logoImageUrl,
            signatureImageUrl: designConfiguration?.signatureImageUrl,
            bodyTextAlignment: designConfiguration?.bodyTextAlignment || HORIZONDAL_BODY_TEXT_ALIGNMENT.CENTER,
            dateFormat : designConfiguration?.dateFormat,
            ...(isConfigured && { isConfigured: true })
        }
    }

});
