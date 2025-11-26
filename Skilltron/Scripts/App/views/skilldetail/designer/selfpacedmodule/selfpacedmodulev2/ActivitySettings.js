Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");
import DisprzTextField from "../../../../../components/disprz-components/TextField/DisprzTextField";
import InfoIconTooltip from "../../../../../components/InfoIconTooltip";
import { getCertificateError } from "../../../../../helpers/CertificateHelper";
import { checkCSPForSandbox, openPdfInNewTab } from "../../../../../helpers/CheckCSPForSandboxHelper";
const CertificateExpiryTextFieldType = 'text';

SkilltronUI.view.skilldetail.designer.ActivitySettings = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        canEdit: React.PropTypes.bool,
        onStatusUpdate: React.PropTypes.func,
        onSurveyEdit: React.PropTypes.func,
        showCreateSurvey: React.PropTypes.bool,
        fetchingEvaluationDetail: React.PropTypes.bool,
        isSurveyAvailableWithQuestion: React.PropTypes.bool,
        showCertificate :  React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            onStatusUpdate: Utils.emptyFn,
            onSurveyEdit: Utils.emptyFn,
            showCreateSurvey: true,
            fetchingEvaluationDetail: false,
            isSurveyAvailableWithQuestion: false,
            showCertificate : true
        }
    },

    getInitialState: function () {
        return {
            availableCertificates: [],
            showCertificatePreview: false,
            certificateUrl: "",
            isUpdatingCertificate: false,
            fetchingEvaluationDetail: this.props.fetchingEvaluationDetail,
            updatingSurveyAvailable: false,
            updatingSurveyMandatory: false,
            evaluationId: 0,
            isSandboxEnabled: false,
            certificateExpiry: this.props.moduleData?.certificateExpiry ?? 0,
            typingTimeout : null
        }
    },

    componentDidMount: function () {
        checkCSPForSandbox().then(sandboxEnabled => {
            this.setState({
                isSandboxEnabled: sandboxEnabled
            });
          });

        this.getAvailableCertificates();
    },

    componentWillReceiveProps: function(nextProps){
        if(nextProps.moduleData.evaluationId != 0 && nextProps.moduleData.evaluationId != this.state.evaluationId){
            this.setState({
                evaluationId: nextProps.moduleData.evaluationId
            })
        }
    },

    render: function () {
        var isSurveyAvailable = this.props.moduleData.evaluationId !== 0 && this.props.isSurveyAvailableWithQuestion;
        var isSurveyEnabled = isSurveyAvailable && this.props.moduleData.isSurveyEnabled;
        var surveyBtn = "", surveyEle = "", themeEle = "";
        var headingText = S.getLocaleText("skillDetailedView.creation.activityCompletionSettingHeading"),
            headingEle = "";
        if (this.props.moduleData.isSelfPaced()) {
            themeEle = (<div className={"order-setting"}>
                <SkilltronUI.util.RadioGroup options={this.getSequenceSettingOptions()}
                                             value={this.props.moduleData.maintainSequence}
                                             onChange={this.setActivityOrderPreference}
                                             ctrCls={"sequence-setting"}/>
                {this.renderThemeOptions()}
            </div>);
        }
        else if (this.props.moduleData.isLiveModule()) {
            headingText = S.getLocaleText("skillDetailedView.liveModuleItem.basicView.completionSettingHeading");
        }
        if (!this.props.moduleData.isLiveModule() || this.props.moduleData.toRenderCertificateOption(this.props.user.getModuleCertificateConfiguration())) {
            headingEle = (<div className={"completion-settings-heading"}>
                {headingText}
            </div>)
        }
        if (this.props.showCreateSurvey) {
            var surveyMandatoryCheckBox = "";
            var surveyCheckBox = <SkilltronUI.util.Checkbox
                checkBoxLabel={S.getLocaleText("skillDetailedView.creation.feedbacksurvey")}
                isProcessing={this.state.updatingSurveyAvailable}
                onCheckboxChange={this.setFeedbackPreference}
                disabled={!isSurveyAvailable}
                checked={isSurveyEnabled}
                ctrCls={"setting-row certificate"}/>;

            if (isSurveyEnabled && !this.props.moduleData.isLiveModule()) {
                surveyMandatoryCheckBox =
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.makeMandatoryLabel")}
                        isProcessing={this.state.updatingSurveyMandatory}
                        onCheckboxChange={this.setMandatoryPreference}
                        checked={this.props.moduleData.isSurveyMandatory}
                        ctrCls={"setting-row certificate"}/>;
            }
            if (isSurveyAvailable) {
                if (this.props.moduleData.isDraft() && !this.props.moduleData.audienceCompleted && !(this.props.moduleData.completedLearnersCount > 0)) {
                    surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                           buttonIconCls={"icon-edit"}
                                           buttonLabel={S.getLocaleText("skillDetailedView.creation.editSurvey")}
                                           buttonData={1}
                                           clickHandler={this.props.onSurveyEdit}/>
                }
                else {
                    surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                           buttonIconCls={"icon-preview"}
                                           buttonLabel={S.getLocaleText("common.preview")}
                                           buttonData={2}
                                           clickHandler={this.props.onSurveyEdit}/>
                }
            } else {
                surveyBtn = <AppButton buttonCls={"close-icon cta-button"}
                                       buttonIconCls={"icon-add"}
                                       buttonLabel={S.getLocaleText("skillDetailedView.creation.addSurvey")}
                                       disabled={(!this.props.moduleData.isDraft() && !this.props.moduleData.isInReOpenedState()) || this.state.fetchingEvaluationDetail}
                                       buttonData={1}
                                       clickHandler={this.props.onSurveyEdit}/>
            }
            surveyEle = (<div className={"completion-setting-row survey-settings-container"}>
                {surveyCheckBox}
                {surveyBtn}
            </div>);
        }

        var mandatoryNote = "";
        if (isSurveyEnabled && this.props.moduleData.isSurveyMandatory) {
            mandatoryNote = <div className={"mandatory-note"}>
                <span className={"mandatory-icon"}>
                    {"*"}
                </span>
                {S.getLocaleText("skillDetailedView.creation.mandatorySurveyNote")}
            </div>
        }

        return <div className={"activity-settings"}>
            {themeEle}
            <div className={"certificate-feedback-setting"}>
                {headingEle}
                <div className={"completion-settings-container"}>
                    {this.renderCertificateOptions()}
                    {surveyEle}
                    {surveyMandatoryCheckBox}
                    {mandatoryNote}
                </div>
            </div>
            {this.renderCertificatePreview()}
        </div>;
    },

    renderCertificateOptions: function () {
        if (!this.props.canEdit || !this.props.showCertificate) {
            return "";
        }
        var certificateOptions = "", certificateSelector = "";
        let toRenderCertificateExpiry = (this.state.availableCertificates || [])?.find((certificate) => certificate.templateId === this.props.moduleData?.selectedCertificateDesign && certificate.designConfiguration?.isCertificateExpiryEnabled) && this.props.moduleData.isCertificateAvailable;
        if (this.props.moduleData.toRenderCertificateOption(this.props.user.getModuleCertificateConfiguration())) {
            if (this.props.moduleData.isCertificateAvailable) {
                certificateSelector = this.renderCertificateThumbnails();
            }
            certificateOptions = <div className={"completion-setting-row certificate-settings-container"}>
                <div className={"checkbox-row"}>
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.certificateLabel")}
                        onCheckboxChange={this.setCertificatePreference}
                        checked={this.props.moduleData.isCertificateAvailable}
                        ctrCls={"setting-row certificate"}/>
                    <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.quickPreviewLabel")}
                               buttonCls="preview-btn secondary-button"
                               disabled={!this.props.moduleData.isCertificateAvailable || this.props.moduleData.selectedCertificateDesign === 0
                               || this.state.isUpdatingCertificate}
                               clickHandler={this.showCertificatePreview}/>
                </div>
                {certificateSelector}
                {toRenderCertificateExpiry && this.renderCertificateExpiryOption()}
            </div>
        }
        return certificateOptions;
    },

    renderCertificateExpiryOption :function (){
        var me = this;
        return (
            <div className="certificate-expiry-container">
                <div className="certificate-expiry-label-container">
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.setCertificateExpiryLabel")}</div>
                    <InfoIconTooltip
                        tooltipCls={"certificate-expiry-tooltip"}
                        position={Skilltron.model.PositionTypes.TOP}
                        tooltipMessage={S.getLocaleText("skillDetailedView.creation.certificateExpiryInfo")}
                    />
                </div>    
                <div className="certificate-expiry-description">{S.getLocaleText("skillDetailedView.creation.certificateExpiryDescription")}</div>
                <div className="certificate-expiry-textbox-container">
                    <DisprzTextField
                    ctrCls="input-field certificate-expiry-text-field"
                    type={CertificateExpiryTextFieldType}
                    value={this.state.certificateExpiry ?? ''}
                    maxLength={4}
                    onChange={this.handleCertificateExpiryInputChange}
                    uniqueId={1749557298660}
                    label={""}
                    placeholder={S.getLocaleText("skillDetailedView.creation.certificateExpiryPlaceholder")}/>
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.days")}</div>
                </div>
            </div>
        );
    },

    handleCertificateExpiryInputChange : function (e, value) {
        if(/^\d*$/.test(value)) // Regex validation for int value only
        {
            value = value === '' ? '0' : String(Number(value));
            let expiryDay = parseInt(value);
            if(expiryDay > -1 && expiryDay <= 9999) // Value range validation
            {
                this.setState({ certificateExpiry: value });
                this.setCertificateExpiry(expiryDay);
            }
        }
    },

    renderCertificateThumbnails: function () {
        var availableCertificates = "";
        if (this.state.availableCertificates.length > 0 && this.props.moduleData.isCertificateAvailable) {
            var availableTemplates = this.state.availableCertificates.map(function (designData) {
                var loadingMask = (this.state.isUpdatingCertificate && (this.props.moduleData.selectedCertificateDesign === designData.templateId)) ?
                    <div className={"loading-mask"}>
                        <div className={"loading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.updatingCertificatesLabel")}
                        </div>
                    </div> : "";
                return (
                    <div key={designData.templateId}
                         className={"template-element-ctr {0}".format(this.props.moduleData.selectedCertificateDesign === designData.templateId ? "configured" : "")}
                         onClick={this.setSelectedCertificate.bind(null, designData)}>
                        <div title="configured"
                             className={"configured-icon-ctr {0}".format(this.props.moduleData.selectedCertificateDesign === designData.templateId ? "configured" : "")}>
                            <AppIcon iconCls={"icon-correct"}/>
                        </div>
                        <img src={designData.thumbnailImageUrl}/>
                        <div>{designData?.name || ""}</div>
                        {designData?.designConfiguration?.isCertificateExpiryEnabled && <div className="certificate-expiry-available-text">{S.getLocaleText("skillDetailedView.creation.certificateExpiryAvailableText")}</div>}
                        {loadingMask}
                    </div>
                )
            }, this);
            availableCertificates = <div className={"certificate-thumbnail-options"}>
                <Scrollbars className={"template-listing-ctr card"} autoHide={true}>
                    {availableTemplates}
                </Scrollbars>
            </div>
        }
        return availableCertificates;
    },

    renderThemeOptions: function () {
        var themeConfiguration = this.props.user.getModuleThemesConfiguration();
        var themeSelector = "", themeInfo = "";
        if (themeConfiguration && themeConfiguration.length > 0) {
            if (this.props.moduleData.selectedTheme !== 0) {
                themeInfo = <AppIcon iconCls={"icon-required-field"} ctrCls={"note-icon"}/>;
            }
            themeSelector = <div className={"completion-setting-row certificate-settings-container themes-container"}>
                <div className={"setting-row theme"}>
                    <SkilltronUI.util.Checkbox checkBoxLabel={S.getLocaleText("skillDetailedView.creation.selectTheme")}
                                               onCheckboxChange={this.setThemePreference}
                                               checked={(this.props.moduleData.selectedTheme !== 0)}
                                               ctrCls={"setting-row theme"}/>
                    {themeInfo}
                </div>
                {this.renderThemeThumbnails()}
            </div>
        }
        return themeSelector;
    },

    renderThemeThumbnails: function () {
        var themeConfiguration = this.props.user.getModuleThemesConfiguration();
        var availableThemes = "";
        if (this.props.moduleData.selectedTheme !== 0) {
            var availableTemplates = themeConfiguration.map(function (designData) {
                const themeName = designData?.localeKey ? S.getLocaleText(designData.localeKey, true) : designData.themeName;
                return (
                    <div key={designData.themeId}
                         className={"template-element-ctr {0}".format(this.props.moduleData.selectedTheme === designData.themeId ? "configured" : "")}
                         onClick={this.setSelectedTheme.bind(null, designData)}>
                        <div title={S.getLocaleText("skillDetailedView.creation.configuredLabel")}
                             className={"configured-icon-ctr {0}".format(this.props.moduleData.selectedTheme === designData.themeId ? "configured" : "")}>
                            <AppIcon iconCls={"icon-correct"}/>
                        </div>
                        <img src={designData.thumbnail}/>
                        <div>{themeName || designData.themeName}</div>
                    </div>
                )
            }, this);
            availableThemes = <div className={"certificate-thumbnail-options theme-options"}>
                <Scrollbars className={"template-listing-ctr card"} autoHide={true}>
                    {availableTemplates}
                </Scrollbars>
                <span className={"theme-note"}>
                    <AppIcon iconCls={"icon-required-field"} ctrCls={"note-icon"}/>
                    {S.getLocaleText("skillDetailedView.creation.themeMobileOnly")}
                </span>
            </div>
        }
        return availableThemes;
    },

    renderCertificatePreview: function () {
        var toReturn = "";
        if (this.state.showCertificatePreview) {
            if (this.state.fetchingCertificate) {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert user-selection-alert publish-alert">
                        <div className="rendering-rows-ctr">
                            <div className="animated-spinner-2"/>
                            <div>{S.getLocaleText("skillDetailedView.creation.preparingCertificateLabel")}</div>
                        </div>
                    </div>
                </div>
            }
            else if(this.state.isSandboxEnabled){
                toReturn = <div className={"setting-overlay"}>
                     <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <div className="rendering-rows-ctr">
                            <div>{S.getLocaleText("common.certificatePreviewUnavailableMessage")}</div>
                            <AppButton buttonCls={"secondary-button open-pdf-btn"} buttonLabel={S.getLocaleText("common.openPdf")}
                                           clickHandler={() => openPdfInNewTab(this.state.certificateUrl)}/>
                        </div>
                    </div>
            </div>
            }
            else if (this.state.certificateUrl) {
                var iframeAttributes = {};
                iframeAttributes.src = this.state.certificateUrl;
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <iframe {...iframeAttributes} id="surveypreview" ref="surveypreviewRef" className="survey-prview-iframe" />
                    </div>
                </div>
            }
            else {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                           clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <div className="rendering-rows-ctr">
                            <div>{S.getLocaleText("skillDetailedView.creation.certificatePreviewNotAvailable")}</div>
                        </div>
                    </div>
                </div>
            }
        }
        return toReturn;
    },

    getSequenceSettingOptions: function () {
        return [
            {
                value: true,
                label: S.getLocaleText("skillDetailedView.creation.activityOrderSetting")
            },
            {
                value: false,
                label: S.getLocaleText("skillDetailedView.creation.activityNoOrderSetting")
            }
        ];
    },

    showCertificatePreview: function () {
        this.setState({
            showCertificatePreview: true,
            fetchingCertificate: true
        }, function () {
            this.getCertificatePreview();
        });
    },

    hideCertificatePreview: function () {
        this.setState({
            showCertificatePreview: false
        });
    },

    getCertificatePreview: function () {
        var me = this;
        var gradeObject = {
            courseId: this.props.moduleData.moduleId
        };
        var selectedDesign =  this.props.moduleData.selectedCertificateDesign;
        var getMyCertificateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificateForPreview?certificateType={0}&selectedCertificateDesign={1}".format(Skilltron.model.UserCertificate.CertificateTypes.INTERNAL,selectedDesign)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(gradeObject),
            suppressEvents: true,
            callback: function (data) {
                if (JSON.parse(data) !== null) {
                    var filePaths = JSON.parse(data);
                    me.setState({
                        certificateUrl: filePaths.pdfPath,
                        imagePath: filePaths.imagePath,
                        fetchingCertificate: false
                    });
                } else {
                    me.setState({
                        certificateUrl: null,
                        fetchingCertificate: false
                    });
                }
            }
        });
        getMyCertificateOperation.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                getCertificateError(errorMessage);
                me.hideCertificatePreview();
            }
        });
    },

    setCertificatePreference: function (isChecked) {
        this.props.moduleData.setIsCertificateAvailable(!isChecked);
        if (isChecked) {
            this.props.moduleData.setSelectedCertificate(0);
        }
        this.updateState();
    },

    setSelectedCertificate: function (selectedCertificate) {
        this.props.moduleData.setSelectedCertificate(selectedCertificate.templateId);
        this.props.moduleData.setCertificateExpiry(0);
        this.setState({
            isUpdatingCertificate: false,
            certificateExpiry: 0
        });
    },

    setCertificateExpiry: function (certificateExpiryValue) {
        this.props.moduleData.setCertificateExpiry(certificateExpiryValue);
        this.setState({
            isUpdatingCertificate: false
        });
    },

    setMandatoryPreference: function (isChecked) {
        var me = this;
        this.setState({
            updatingSurveyMandatory: true
        }, function () {
            var updateSurveyAvailabilityOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/setEvaluationMandatoryStatus"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                parameterString: JSON.stringify({
                    EvaluationId: this.props.moduleData.evaluationId,
                    IsMandatory: !isChecked ? 1 : 0
                }),
                callback: function (data) {
                    me.setState({
                        updatingSurveyMandatory: false
                    }, function () {
                        me.props.moduleData.setIsSurveyIsMandatory(!isChecked);
                        me.updateState();
                    });
                }
            });
            updateSurveyAvailabilityOperation.submitRequest();
        });

    },

    setFeedbackPreference: function (isChecked) {
        var me = this;
        var moduleData = this.props.moduleData;
        moduleData.setSurveyEnabled(!isChecked);
        moduleData.metaInformation = JSON.stringify(moduleData.getMetaInformationObjectBasedOnType());
        this.setState({
            updatingSurveyAvailable: true
        }, function () {
            var saveCertificateOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
                parameterString: JSON.stringify(moduleData),
                callback: function (response) {
                    me.setState({
                        updatingSurveyAvailable: false,
                    }, function () {
                        if (isChecked) {
                            me.props.moduleData.setIsSurveyIsMandatory(false);
                        }
                        me.updateState();
                    });
                }
            });
            saveCertificateOperation.submitRequest();
        });
    },

    updateSurveyStateInEvaluation: function (isChecked) {
        var me = this;
        var moduleData = this.props.moduleData;
        var updateSurveyAvailabilityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/updatePublishStatusOfEvaluation"),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            parameterString: JSON.stringify({
                EvaluationId: moduleData.evaluationId,
                Status: !isChecked ? 1 : 0
            }),
            callback: function (data) {
                me.setState({
                    updatingSurveyAvailable: false
                }, function () {
                    moduleData.setSurveyEnabled(!isChecked);
                    me.updateState();
                });
            }
        });
        updateSurveyAvailabilityOperation.submitRequest();
    },

    setActivityOrderPreference: function (selectedOption) {

        this.props.moduleData.setSequenceSetting(selectedOption.value);
        this.updateState();
    },

    setThemePreference: function () {
        var themeConfiguration = this.props.user.getModuleThemesConfiguration();
        var selectedThemeId = (this.props.moduleData.selectedTheme === 0) ? themeConfiguration[0].themeId : 0;
        this.props.moduleData.setSelectedTheme(selectedThemeId);
        this.updateState();
    },

    setSelectedTheme: function (selectedTheme) {
        this.props.moduleData.setSelectedTheme(selectedTheme.themeId);
        this.updateState();
    },

    updateState: function () {
        this.props.onStatusUpdate();
    },

    getAvailableCertificates: function () {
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
                    var certificatePreference = me.props.user.getModuleCertificateConfiguration();
                    var defaultCertificatePreference = certificatePreference.find(function (certificate) {
                        return certificate.moduleType === me.props.moduleData.moduleType;
                    });
                    if (defaultCertificatePreference && defaultCertificatePreference.preferredCertificateDesignIds.length > 0) {
                        if (me.props.moduleData.selectedCertificateDesign === 0) {
                            me.props.moduleData.setSelectedCertificate(defaultCertificatePreference.preferredCertificateDesignIds[0]);
                        }
                    }
                    me.setState({
                        availableCertificates: response
                    });
                }
            });
        getSavedDesigns.submitRequest();
    }
});
