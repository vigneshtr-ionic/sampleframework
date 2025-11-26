import getErrorMessage from "../../../../errors/baseErrorCode";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.CourseCertificatesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        selectedCourseId: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Listing 2 - Detail
            availableCertificates: [],
            fetchingCertificateUrl: true,
            courseCertificates: [],
            selectedTemplate: null,
            previousDataUrl: "",
            selectedDesignId: 0,
            imageSelectionViewState: 0, // 0: no popup, 1: Logo Selection, 2: signature selection
            showDeleteConfirmation: false,
            showCloneConfirmation: false
        };
    },

    componentDidMount: function () {
        this.getAvailableCertificates();
    },

    showFetchingMessage: function () {
        return <SkilltronUI.util.EmptyDataView
            ctrCls={"certificates-view {0}".format(this.state.viewState === 2 ? 'to-settings-view' : '')}
            displayMsg={S.getLocaleText("coursesView.certification.fetchingCertificateMessage")}
            displayAddBtn={false} />
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={"certificates-view "}
            displayMsg={S.getLocaleText("coursesView.certification.emptyCertificatesMessage")}
            displayAddBtn={false} />
    },

    showData: function () {
        var settingUpdater = "", imageCropper = "", templateSelector = "", gradeSettings = "";
        if (this.state.viewState === 1) {
            templateSelector = this.getTemplateSelectorUI();
            gradeSettings = this.getGradeAssignmentUI();
        }
        else if (this.state.viewState === 2) {
            settingUpdater = this.getDesignSettingsUpdater();
            imageCropper = this.renderImageCropper();
        }

        return <div
            className={"course-certificates-view full-height  certificate-builder-ctr {0}".format(this.state.viewState === 2 ? 'to-settings-view' : '')}>
            {this.getActionButtons()}
            {templateSelector}
            {gradeSettings}
            {settingUpdater}
            {imageCropper}
            {this.renderCloneConfirmation()}
            {this.renderDeleteConfirmation()}
        </div>
    },

    getGradeAssignmentUI: function () {
        var certificateSettings = this.state.courseCertificates.map(function (certificate) {
            return <div className={"certificate-row"} key={certificate.templateId}>
                <div className={"certificate-name"}>
                    {certificate.name}
                </div>
                <div className={"grade-options"}>
                    {S.getLocaleText("admin.certificatesView.assignToUsersWithGradeLabel")}
                    {this.renderGradeSelector(certificate)}
                </div>
            </div>
        }, this);
        return <div className={"certificate-settings"}>
            <div className={"courses-selection-container settings-heading"}>
                {S.getLocaleText("admin.certificatesView.certificateSettingLabel")}
                <AppButton
                    buttonLabel={"common.saveButton"}
                    buttonIconCls={"icon-save"}
                    clickHandler={this.saveCertificateGradeSettings}
                    buttonCls={"certificate-save-btn"}
                />
            </div>
            <div className={"col-xs-10 col-xs-offset-1 certificates-options"}>
                {certificateSettings}
            </div>
        </div>;
    },

    renderGradeSelector: function (certificateConfiguration) {
        var gradeSettings = JSON.parse(this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION));
        var otherCertificates = this.state.courseCertificates.filter(function (certificate) {
            return certificate.templateId !== certificateConfiguration.templateId;
        });

        var assignedGrades = [];
        otherCertificates.forEach(function (certificate) {
            if (certificate.designConfiguration.grades && certificate.designConfiguration.grades.length > 0) {
                assignedGrades = assignedGrades.concat(certificate.designConfiguration.grades);
            }
        });

        var filteredGrades = gradeSettings.gradeConfiguration.filter(function (config) {
            return !assignedGrades.contains(config.grade);
        });

        var gradeOptions = filteredGrades.map(function (grade) {
            return { value: grade.grade, label: grade.grade };
        });

        gradeOptions = gradeOptions.sort(function (a1, a2) {
            return (a1.value < a2.value) ? -1 : (a1.value > a2.value) ? 1 : 0;
        });

        var selectedGrades = (certificateConfiguration.designConfiguration.grades) ? certificateConfiguration.designConfiguration.grades : [];
        return <SelectControl
            className={"grade-selector"}
            value={selectedGrades}
            searchable={false}
            clearable={false}
            multi={true}
            options={gradeOptions}
            onChange={this.updateGradeSelection.bind(null, certificateConfiguration)}
        />
    },

    updateGradeSelection: function (certificateConfiguration, selectedGrades) {
        var availableCertificates = this.state.availableCertificates;
        var changedCertificate = availableCertificates.find(function (certificate) {
            return certificate.templateId === certificateConfiguration.templateId;
        });
        changedCertificate.designConfiguration["grades"] = (selectedGrades.length > 0) ? selectedGrades.map(function (grade) {
            return grade.value;
        }) : [];

        this.setState({
            availableCertificates: availableCertificates
        }, function () {
            this.filterCourseCertificates();
        });
    },

    getActionButtons: function () {
        var toRender = "";
        if (this.state.viewState === 1) {
            toRender = <div className="button-ctr">
                <AppButton
                    buttonLabel={"admin.certificatesView.addCertificateLabel"}
                    buttonIconCls={"icon-add2"}
                    buttonData={0}
                    clickHandler={this.addNewCertificate}
                    buttonCls={"increment-step-btn"}
                />
            </div>;
        }
        else if (this.state.viewState === 2) {
            toRender = <div className="button-ctr">
                <AppButton
                    buttonLabel={"common.cancelButton"}
                    buttonIconCls={"icon-close-delete"}
                    clickHandler={this.onCancel}
                    disabled={this.state.imageSelectionViewState !== 0 || this.state.savingDesign}
                    buttonCls={"increment-step-btn"}
                />
                <AppButton
                    buttonLabel={(this.state.savingDesign ? "admin.certificatesView.savingCertificateDesignLabel" : "common.saveButton")}
                    buttonIconCls={"icon-save"}
                    clickHandler={this.incrementStep}
                    disabled={this.state.imageSelectionViewState !== 0 || this.state.savingDesign}
                    buttonCls={"increment-step-btn"}
                />
            </div>;
        }

        return toRender;
    },

    getDesignSettingsUpdater: function () {
        var iframeElement = this.state.fetchingCertificateUrl
            ? [<div className="spinner" />, <div className="loading-message">{S.getLocaleText("admin.certificatesView.loadingCertificateDesignLabel")}</div>]
            : (<div className="iframe-element">
                <iframe id="certificate-preview" key={this.state.certificateUrl} src={this.state.certificateUrl}
                    width="100%" height="100%" />
                <AppButton
                    buttonLabel={"admin.certificatesView.updateCertificateDesignLabel"}
                    buttonIconCls={"icon-refresh"}
                    clickHandler={this.refreshCertificateDesign}
                    buttonCls={"refresh-btn"}
                />
            </div>)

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

    getSettingsFields: function () {
        var udfHeaders = this.props.user.organizationalMetaDataFields.map(function (metaField) {
            return "{" + metaField.fieldName + "}";
        });
        var certificateTooltipPosition = Skilltron.app.AppHelper.isRtl() ? "right" : "left";
        return (
            <div className="design-input-fields-ctr">
                <div className="heading">{S.getLocaleText("admin.certificatesView.configureCertificateLabel")}</div>
                <SkilltronUI.util.InputWithIcon ctrCls="" iconCls="icon-required-field"
                    value={this.state.selectedTemplate.designConfiguration.heading}
                    onChange={this.onHeadingTextChange}
                    placeholder={S.getLocaleText("admin.certificatesView.addTextForCertificationHeading")} />
                <div className="combined-icons">
                    <SkilltronUI.util.ExpandingTextArea
                        placeholder={S.getLocaleText("admin.certificatesView.addTextForCertificationBody")}
                        isRequired={true} focused={true} ctrCls="combined-input certificate-body-text"
                        onChange={this.onBodyTextChange}
                        value={this.state.selectedTemplate.designConfiguration.body} />
                    <SkilltronUI.util.Tooltip
                            message={S.getLocaleText("coursesView.certification.certificateTooltip").format(udfHeaders.join(","))} position={certificateTooltipPosition}>
                            <AppIcon iconCls="icon-info" />
                    </SkilltronUI.util.Tooltip>
                </div>
                <SkilltronUI.util.InputWithIcon ctrCls="" iconCls="icon-required-field"
                    value={this.state.selectedTemplate.designConfiguration.signingAuthorityName}
                    ref="signingAuthorityNameRef"
                    onChange={this.onSigningAuthorityChange}
                    placeholder={S.getLocaleText("admin.certificatesView.addAuthorityName")} />
                <div
                    className={"image-upload-trigger-ctr {0}".format(this.state.selectedTemplate.designConfiguration.signatureImageUrl ? 'image-selected' : '')}>
                    <AppButton
                        buttonLabel={S.getLocaleText("admin.certificatesView.signatureLabel").format(this.state.selectedTemplate.designConfiguration.signatureImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                        buttonIconCls={"icon-save"}
                        clickHandler={this.updateImageUploaderViewState.bind(null, 2)}
                        buttonCls={"refresh-btn"} />
                    {this.state.selectedTemplate.designConfiguration.signatureImageUrl ? (
                        <img src={this.state.selectedTemplate.designConfiguration.signatureImageUrl}
                            className="certificate-builder-image-display" />) : null}
                </div>
                <div
                    className={"image-upload-trigger-ctr logo-trigger {0}".format(this.state.selectedTemplate.designConfiguration.logoImageUrl ? 'image-selected' : '')}>
                    <div className={"upload-image-btn"}>
                        <AppButton
                            buttonLabel={S.getLocaleText("admin.certificatesView.logoImageLabel").format(this.state.selectedTemplate.designConfiguration.logoImageUrl ? S.getLocaleText("admin.certificatesView.updateLabel") : S.getLocaleText("admin.certificatesView.selectLabel"))}
                            buttonIconCls={"icon-save"}
                            clickHandler={this.updateImageUploaderViewState.bind(null, 1)}
                            buttonCls={"refresh-btn"} />
                        <span className={"image-size-hint"}>
                            {"(1400 x 186)"}</span>
                    </div>
                    {this.state.selectedTemplate.designConfiguration.logoImageUrl ? (
                        <img src={this.state.selectedTemplate.designConfiguration.logoImageUrl}
                            className="certificate-builder-image-display" />) : null}
                </div>
            </div>
        )
    },

    updateSelectedCertificate: function (updatedValue) {
        this.setState({
            selectedTemplate: updatedValue
        });
    },

    incrementStep: function () {
        if (this.state.viewState === 2) {
            this.saveDesign();
        } else {
            var updatedStep = this.state.viewState + 1;
            var me = this;
            this.setState({
                viewState: updatedStep,
                fetchingCertificateUrl: true
            }, function () {
                me.fetchCertificateUrl();
            });
        }
    },

    onCancel: function () {
        this.setState({
            viewState: 1,
            selectedTemplate: null
        });
    },

    onHeadingTextChange: function (updatedText) {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.heading = updatedText;
        this.updateSelectedCertificate(selectedCertificate);
    },

    onSigningAuthorityChange: function (updatedText) {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.signingAuthorityName = updatedText;
        this.updateSelectedCertificate(selectedCertificate);
    },

    onBodyTextChange: function (updatedText) {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.body = updatedText;
        this.updateSelectedCertificate(selectedCertificate);
    },

    refreshCertificateDesign: function () {
        this.setState({
            fetchingCertificateUrl: true
        });
        this.fetchCertificateUrl();
    },

    fetchCertificateUrl: function () {
        var me = this;

        if (this.state.viewState === 2) {
            var params = JSON.stringify(this.state.selectedTemplate.designConfiguration);
            var getSavedDesigns = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificatePreview/{0}".format(me.state.selectedTemplate.templateId)),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: params,
                suppressEvents: true,
                callback: function (data) {
                    me.setState({
                        fetchingCertificateUrl: false,
                        certificateUrl: JSON.parse(data)
                    });
                }
            });
            getSavedDesigns.submitRequest();
        }
    },

    updateImageUploaderViewState: function (viewState) {
        var me = this;
        this.setState({
            imageSelectionViewState: viewState
        },
            function () {
                setTimeout(function () {
                    me.setState({
                        dimBackground: viewState !== 0
                    });
                }, 200);
            });
        if (viewState === 0) {
            this.refreshCertificateDesign();
        } else {
            this.setState({
                previousDataUrl: this.state.selectedTemplate.designConfiguration[viewState === 1 ? 'logoImageUrl' : 'signatureImageUrl']
            });
        }
    },


    renderImageCropper: function () {
        var logoSelectionMode = this.state.imageSelectionViewState === 1;

        var renderUI = (
            <div className={"image-selector-overlay-bg {0}".format(this.state.dimBackground ? 'darken' : '')}>
                <div className="image-uploader-ctr">
                    <SkilltronUI.util.ImageSelectorAndCropper
                        limitCropAreaToImage={false}
                        defaultImageUrl={this.state.selectedTemplate.designConfiguration[logoSelectionMode ? 'logoImageUrl' : 'signatureImageUrl']}
                        label={S.getLocaleText("admin.certificatesView.uploadImageText").format(!logoSelectionMode ? S.getLocaleText("admin.certificatesView.signingAuthorityLabel") : S.getLocaleText("admin.certificatesView.logoLabel"))}
                        allowedAspectRatio={(logoSelectionMode) ? (15 / 2) : (4 / 3)}
                        onReady={this[logoSelectionMode ? 'setLogoImage' : 'setSignatureImage']}
                        autoCropArea={1}
                        onSelectionCancelled={this[logoSelectionMode ? 'removeLogoImage' : 'removeSignatureImage']}
                        onImageError={this[logoSelectionMode ? 'removeLogoImage' : 'removeSignatureImage']} />

                    <div
                        className="tip">{S.getLocaleText("admin.certificatesView.scrollOverImageTip")}</div>
                    <div>
                        <AppButton
                            buttonLabel={"admin.certificatesView.saveSelectionLabel"}
                            buttonIconCls={"icon-save"}
                            disabled={!this.state.selectedTemplate.designConfiguration[logoSelectionMode ? 'logoImageUrl' : 'signatureImageUrl']}
                            clickHandler={this.updateImageUploaderViewState.bind(null, 0)} />
                        <AppButton
                            buttonLabel={"common.cancelButton"}
                            buttonIconCls={"icon-wrong"}
                            clickHandler={this.cancelImageSelection} />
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
            dimBackground: false
        };
        this.state.selectedTemplate.designConfiguration[this.state.imageSelectionViewState === 1 ? 'logoImageUrl' : 'signatureImageUrl'] = this.state.previousDataUrl;

        this.setState(updatedState);
    },

    setLogoImage: function (dataUrl) {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.logoImageUrl = dataUrl;
        this.updateSelectedCertificate(selectedCertificate);
    },

    removeLogoImage: function () {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.logoImageUrl = "";
        this.updateSelectedCertificate(selectedCertificate);
    },

    setSignatureImage: function (dataUrl) {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.signatureImageUrl = dataUrl;
        this.updateSelectedCertificate(selectedCertificate);
    },

    removeSignatureImage: function () {
        var selectedCertificate = this.state.selectedTemplate;
        selectedCertificate.designConfiguration.signatureImageUrl = "";
        this.updateSelectedCertificate(selectedCertificate);
    },

    getTemplateSelectorUI: function () {
        var renderAvailabletemplates = this.state.courseCertificates.map(function (designData) {
            return (
                <div key={designData.templateId}
                    className={"template-element-ctr "}
                    onClick={this.selectTemplate.bind(null, designData)}>
                    <div title="configured"
                        className={"configured-icon-ctr {0}".format(designData.designConfiguration.isConfigured ? "configured" : "")}>
                        <AppButton
                            buttonIconCls={"icon-trash"}
                            tooltipText={S.getLocaleText("common.delete")}
                            buttonData={designData.templateId}
                            clickHandler={this.showDeleteConfirmation} />
                        <AppButton
                            buttonIconCls={"icon-run-in-bg"}
                            tooltipText={S.getLocaleText("admin.certificatesView.cloneButtonLabel")}
                            buttonData={designData.templateId}
                            clickHandler={this.showCloneConfirmation} />
                    </div>
                    <img src={designData.thumbnailImageUrl} />
                    <div>{designData.name}</div>
                </div>
            )
        }, this);

        return this.state.viewState === 1 ? (
            <Scrollbars className={"template-listing-ctr card"}> {renderAvailabletemplates}</Scrollbars>) : null;
    },

    hideDeleteConfirmation: function () {
        this.setState({
            selectedDesignId: 0,
            showDeleteConfirmation: false
        });
    },

    showDeleteConfirmation: function (e, templateId) {
        e.stopPropagation();
        this.setState({
            selectedDesignId: templateId,
            showDeleteConfirmation: true
        });
    },

    hideCloneConfirmation: function () {
        this.setState({
            selectedDesignId: 0,
            showCloneConfirmation: false
        });
    },

    showCloneConfirmation: function (e, templateId) {
        e.stopPropagation();
        this.setState({
            selectedDesignId: templateId,
            showCloneConfirmation: true
        });
    },

    renderDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.showDeleteConfirmation) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"certificate-alert notify-alert"}
                        onCancel={this.hideDeleteConfirmation}
                        onSubmit={this.deleteCertificate}
                        messageText={S.getLocaleText("admin.certificatesView.deleteCertificateConfirmationMsg")} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    renderCloneConfirmation: function () {
        var toRender = "";
        if (this.state.showCloneConfirmation) {
            toRender = (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"certificate-alert notify-alert"}
                    onCancel={this.hideCloneConfirmation}
                    onSubmit={this.cloneCertificate}
                    messageText={S.getLocaleText("admin.certificatesView.cloneCertificateConfirmationMsg")} />
            </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return toRender;
    },

    deleteCertificate: function () {
        this.setState({
            showDeleteConfirmation: false
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("admin.certificatesView.deletingCertificateMsg")
            });
            var me = this,
                deleteCertificateOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/deleteCertificate/{0}".format(this.state.selectedDesignId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    suppressEvents: true,
                    callback: function (data) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        var availableTemplates = me.state.availableCertificates;
                        availableTemplates.findAndRemove(function (template) {
                            return template.templateId === me.state.selectedDesignId;
                        });
                        me.setState({
                            availableCertificates: availableTemplates,
                            selectedDesignId: 0,
                            loadingState: (availableTemplates.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        }, function () {
                            me.filterCourseCertificates();
                        });
                    }
                });
            deleteCertificateOperation.submitRequest();
        });
    },

    cloneCertificate: function () {
        this.setState({
            showCloneConfirmation: false
        }, function () {
            this.createNewCertificateForCourse(this.state.selectedDesignId);
        });
    },

    getAvailableCertificates: function () {
        var me = this,
            getCertificateDesignsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getCertificationDesigns"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    response.forEach(function (data) {
                        data.designConfiguration = JSON.parse(data.designConfiguration);
                    });
                    me.setState({
                        availableCertificates: response,
                        loadingState: (response.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    }, function () {
                        me.filterCourseCertificates();
                    });
                }
            });
        getCertificateDesignsOperation.submitRequest();
    },

    filterCourseCertificates: function () {
        var courseCertificates = this.state.availableCertificates.filter(function (certificate) {
            return certificate.designConfiguration.courseId === this.props.selectedCourseId;
        }, this);
        if (courseCertificates.length > 0) {
            this.setState({
                courseCertificates: courseCertificates
            });
        } else {
            this.createNewCertificateForCourse(0);
        }
    },

    addNewCertificate: function () {
        this.createNewCertificateForCourse(0);
    },

    createNewCertificateForCourse: function (templateId) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("admin.certificatesView.creatingCertificateMsg")
        });
        var me = this,
            createNewCertificateForCourse = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/cloneCertificateAndAssignToCourse/{0}/{1}".format(this.props.selectedCourseId, templateId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(data);
                    response.designConfiguration = JSON.parse(response.designConfiguration);
                    var availableCertificates = me.state.availableCertificates;
                    availableCertificates.push(response);
                    me.setState({
                        availableCertificates: availableCertificates,
                        selectedDesignId: 0,
                        loadingState: (availableCertificates.length > 0) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    }, function () {
                        me.filterCourseCertificates();
                    });
                }
            });
        createNewCertificateForCourse.submitRequest();
    },

    saveDesign: function () {

        var me = this,
            params = JSON.stringify({
                name: this.state.selectedTemplate.name,
                templateId: this.state.selectedTemplate.templateId,
                thumbnailImageUrl: this.state.selectedTemplate.thumbnailImageUrl,
                templateUrl: this.state.selectedTemplate.templateUrl,
                designConfiguration: JSON.stringify(this.state.selectedTemplate.designConfiguration)
            });

        this.setState({
            savingDesign: true
        });

        var saveDesign = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveCertificationDesign/{0}".format(me.state.selectedTemplate.templateId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: params,
            suppressEvents: true,
            callback: function (data) {
                var designsAvailable = me.state.availableCertificates;
                designsAvailable.forEach(function (designData) {
                    if (designData.templateId === me.state.selectedTemplate.templateId) {
                        const parsedParams = JSON.parse(params || "{}");
                        designData.designConfiguration = JSON.parse(parsedParams.designConfiguration);
                        designData.name = designData.designConfiguration.heading;
                    }
                });

                me.setState({
                    savingDesign: false,
                    viewState: 1,
                    selectedTemplate: null,
                    availableCertificates: designsAvailable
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

    saveCertificateGradeSettings: function () {
        var courseCertificates = this.state.courseCertificates.map(function (certificate) {
            return Object.assign({}, certificate);
        });

        courseCertificates.forEach(function (certificate) {
            certificate.designConfiguration = JSON.stringify(certificate.designConfiguration);
        });

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("admin.certificatesView.savingCertificateMsg")
        });

        var saveCertificateGrades = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/saveCertificateGradeSettings"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(courseCertificates),
            suppressEvents: true,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveCertificateGrades.submitRequest();
    },

    selectTemplate: function (selectedTemplate) {
        this.setState({
            selectedTemplate: selectedTemplate
        }, function () {
            this.incrementStep();
        });
    }
});
