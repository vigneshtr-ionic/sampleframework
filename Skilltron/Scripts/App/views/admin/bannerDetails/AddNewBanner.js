/**
 * Created by shanu on 01-04-2020.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.AddNewBanner = React.createClass({

    propTypes: {
        bannerObject: React.PropTypes.object,
        onSave: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        user: React.PropTypes.object,
        targetAudienceCriteria: React.PropTypes.array,
        validateBannerName: React.PropTypes.func,
        doesBannerNameCheckInProgress: React.PropTypes.bool,
        doesBannerNameExists: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onSave: Utils.emptyFn,
            onCancel: Utils.emptyFn,
            targetAudienceCriteria: [],
            validateBannerName: Utils.emptyFn,
            doesBannerNameCheckInProgress: false,
            doesBannerNameExists: false
        };
    },

    getInitialState: function () {
        return {
            bannerName: (this.props.bannerObject && this.props.bannerObject.bannerName ? this.props.bannerObject.bannerName : S.getLocaleText("admin.bannerManagement.defaultBannerName")),
            bannerImage: (this.props.bannerObject ? this.props.bannerObject.imageUrl : ""),
            mobileBannerImage: (this.props.bannerObject ? this.props.bannerObject.mobileImageUrl : ""),
            bannerAction: (this.props.bannerObject && this.props.bannerObject.actionConfig ? JSON.stringify(this.props.bannerObject.actionConfig) : "{}"),
            discoverabilityData: this.props.targetAudienceCriteria
        };
    },

    componentDidMount: function () {
        this.getOrganizationMetaFields();
        this.validateBannerName(this.state.bannerName);
    },

    render: function () {
        var iconCls, invalidBannerMessage = "";
        var contentCollectionConfig = this.props.user.getContentCollectionConfig();
        if (!this.state.bannerName.trim()) {
            iconCls = "icon-xxx"; // Random icon cls to display empty icon
        } else if (this.props.doesBannerNameExists) {
            iconCls = "icon-alert";
            invalidBannerMessage = S.getLocaleText("admin.common.alreadyExists").format(this.state.bannerName);
        } else {
            iconCls = "icon-correct";
        }
        return (
            <Scrollbars>
                <div className={"banner-add-form col-md-10 col-md-offset-1 data-input-form"} id={this.props.bannerObject ? this.props.bannerObject.bannerId : ""}>
                    <div className={"form-heading top-heading"}>{S.getLocaleText("admin.bannerManagement.bannerDetailsLabel")}</div>
                    <div className={"banner-creation-form"}>
                    <SkilltronUI.util.RequiredField
                        ctrCls={"input-item banner-name"}
                        labelItem={S.getLocaleText("admin.bannerManagement.bannerNameLabel")}
                        invalidMessage={invalidBannerMessage}>
                        <SkilltronUI.util.InputWithIcon
                            iconCls={iconCls}
                            placeholder={S.getLocaleText("admin.bannerManagement.bannerNamePlaceholder")}
                            value={this.state.bannerName}
                            onChange={this.updateBannerName}
                            showLoading={this.props.doesBannerNameCheckInProgress} />
                    </SkilltronUI.util.RequiredField>
                    <SkilltronUI.util.RequiredField
                            labelItem={S.getLocaleText("admin.bannerManagement.bannerImageLabel")}
                            ctrCls={"input-item web-banner-upload"}>
                            <SkilltronUI.util.ImageSelectorAndCropper
                                label={S.getLocaleText("admin.bannerManagement.imageUploadLabel")}
                                defaultImageUrl={this.state.bannerImage}
                                allowedAspectRatio={16 / 5}
                                ctrCls={"input-item "}
                                isRequired={true}
                                autoCropArea={1} onReady={this.setBannerImage}
                                onSelectionCancelled={this.removeBannerImage}
                                onImageError={this.removeBannerImage}/>
                        </SkilltronUI.util.RequiredField>
                        <div className="input-item mobile-banner-upload">
                            <div
                                className="input-label-item">{S.getLocaleText("admin.bannerManagement.mobileBannerImageLabel")}</div>
                            <SkilltronUI.util.ImageSelectorAndCropper
                                label={S.getLocaleText("admin.bannerManagement.mobileImageUploadLabel")}
                                defaultImageUrl={this.state.mobileBannerImage}
                                allowedAspectRatio={3 / 2}
                                ctrCls={"input-item mobile-image-selector"}
                                isRequired={true}
                                autoCropArea={1} onReady={this.setMobileBannerImage}
                                onSelectionCancelled={this.removeMobileBannerImage}
                                onImageError={this.removeMobileBannerImage}/>
                        </div>
                        <div className={"input-item target-audience-settings"}>
                            <div className="input-label-item">{S.getLocaleText("admin.bannerManagement.addForm.targetAudienceLabel")}</div>
                            <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={false}
                                                                                 userDefinedFields={this.state.userDefinedFields}
                                                                                 allowValuesMultiSelect={true}
                                                                                 showAddBtn={true}
                                                                                 updateOnRender={true}
                                                                                 selectedFieldsAndValues={this.state.selectedDiscoverabilityData}
                                                                                 user={this.props.user}
                                                                                 ctrCls={"col-xs-12 no-padding"}
                                                                                 fieldCls={"col-xs-12 no-padding"}
                                                                                 udfFieldCls={"col-xs-4 no-padding"}
                                                                                 onAddBtnClick={this.addNextUdf}
                                                                                 containerCls={"user-search-udf-filter"}
                                                                                 onChange={this.updateSelectedUdfValues}/>
                        </div>
                        <div className="input-item click-settings">
                            <div className="input-label-item">{S.getLocaleText("admin.bannerManagement.url")}</div>
                            <SkilltronUI.util.ExpandingTextArea rows="1" ctrCls="half-width"
                                                                onChange={this.onUrlChange}
                                                                placeholder={S.getLocaleText("admin.bannerManagement.urlPlaceholder")}
                                                                value={this.state.bannerAction}/>
                            <div className={"banner-action-info half-width"}>
                                <div
                                    className={"label-heading"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.heading")}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.moduleScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({moduleId: 50})}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.moduleSearchScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({searchString: "learning"})}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.publicUrlScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({url: "https://google.com"})}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.internalBuzzUrlScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({
                                    url: "/programs/0/buzz/100",
                                    buzzId: 100
                                })}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.internalSkillUrlScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({
                                    url: "/skill/100/1/0",
                                    skillId: 100
                                })}</div>
                                <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.internalJourneyUrlScenario")}</div>
                                <div className={"scenario-value"}>{JSON.stringify({
                                    url: "/landingpage/journey/100",
                                    journeyId: 100
                                })}</div>
                                
                                {contentCollectionConfig.isEnabled && <div
                                    className={"scenario-label"}>{S.getLocaleText("admin.bannerManagement.addForm.actionInfoExamples.internalCollectionUrlScenario")}</div>}
                                {contentCollectionConfig.isEnabled && <div className={"scenario-value"}>{JSON.stringify({
                                    url: "/l/contentCollection/100",
                                    contentCollectionId: 100
                                })}</div>}
                            </div>
                        </div>
                    </div>
                    <div className="button-container text-center">
                        <AppButton buttonLabel={"common.saveButton"}
                                   buttonCls="action text-uppercase" buttonIconCls="icon-save"
                                   disabled={!this.canSave()}
                                   clickHandler={this.saveBanner}/>
                        <AppButton buttonLabel={"common.cancelButton"}
                                   buttonCls={"classroom-main-btn secondary-button"} buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.onCancel}/>
                    </div>
                </div>
            </Scrollbars>);
    },

    updateBannerName: function (bannerName) {
        this.setState({
            bannerName: bannerName
        });
        this.validateBannerName(bannerName);
    },

    validateBannerName: function (bannerName) {
        if (bannerName.trim().length > 0) {
            if (this.props.bannerObject) {     //Edit mode
                var selectedBannerId = this.props.bannerObject.bannerId;
                this.props.validateBannerName(bannerName, selectedBannerId);
            }
            else {
                this.props.validateBannerName(bannerName, null);
            }
    }
    },

    onUrlChange: function (newText) {
        this.setState({
            bannerAction: newText ? newText : ""
        });
    },

    canSave: function () {
        const isBannerImageExists = this.state.bannerImage && this.state.bannerImage.length > 0;
        const isValidBannerName = this.state.bannerName.trim().length > 0 && !this.props.doesBannerNameExists;
        const canSaveBanner = isBannerImageExists && isValidBannerName && !this.props.doesBannerNameCheckInProgress;
        return canSaveBanner;
    },

    saveBanner: function () {
        var msg = S.getLocaleText("admin.bannerManagement.saveBannerInProgess");
        Skilltron.app.AppHelper.showLoadingMask({text: msg});

        var me = this, isCreation = true;
        var bannerCreationRequest = {
            bannerData: {
                bannerName: this.state.bannerName,
                imageUrl: this.state.bannerImage,
                mobileImageUrl: this.state.mobileBannerImage,
                actionConfig: this.state.bannerAction ? JSON.parse(this.state.bannerAction) : {},
                text: "",
                textStyle: null
            },
            udfAssociations: this.state.discoverabilityData,
            imageUrlToDelete: ""
        };
        if (this.props.bannerObject) { // Edit mode
            bannerCreationRequest.bannerData.bannerId = this.props.bannerObject.bannerId;
            bannerCreationRequest.bannerData.text = this.props.bannerObject.text;
            bannerCreationRequest.bannerData.textStyle = this.props.bannerObject.textStyle;
            bannerCreationRequest.imageUrlToDelete = this.props.bannerObject.imageUrl;
            bannerCreationRequest.bannerData.bannerOrder = this.props.bannerObject.bannerOrder;
            isCreation = false;
        }

        var saveModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/bannermanagement/saveBanner"),
            parameterString: JSON.stringify(bannerCreationRequest),
            callback: function (data) {
                var updatedBannersList = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();

                // Get the updated banner ID, new banner's ID is that of the last banner
                var updatedBannerId = !isCreation ? me.props.bannerObject.bannerId : updatedBannersList[updatedBannersList.length - 1].bannerId;
                me.props.user.updateBannersUnderLearnerLandingPageConfiguration(updatedBannersList, updatedBannerId, me.state.discoverabilityData);
                me.props.onSave(updatedBannersList);
            }
        });
        saveModuleOperation.submitRequest();
    },

    setBannerImage: function (imageDataUrl) {
        this.setState({
            bannerImage: imageDataUrl
        });
    },

    removeBannerImage: function () {
        this.setBannerImage("");
    },

    setMobileBannerImage: function (imageDataUrl) {
        this.setState({
            mobileBannerImage: imageDataUrl
        });
    },

    removeMobileBannerImage: function () {
        this.setMobileBannerImage("");
    },

    getOrganizationMetaFields: function () {
        var me = this;
        var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getOrganizationMetaFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var udfFieldData = JSON.parse(data);
                var listUdfs = [];
                udfFieldData.forEach(function (field) {
                    var udf = new Skilltron.model.UserDefinedField(field);
                    if (udf.isListType()) {
                        listUdfs.push(udf);
                    }
                });

                var discoverabilitySettings = me.state.discoverabilityData;
                // If an admin users has restricted admin access like, particular company, those restrictions will be populated and cannot change those in Discoverability
                if (me.props.user.isRestrictedAdminUser()) {
                    var adminRestrictionDataCollection = me.props.user.restrictedAdminConfiguration;
                    adminRestrictionDataCollection.forEach(function (adminRestrictionData) {
                        var userDefinedField = listUdfs.find(function (udfField) {
                            return udfField.fieldId === adminRestrictionData.fieldId;
                        });
                        adminRestrictionData.listItemIds.forEach(function (listItemId) {
                            var isExistInDiscoverabilitySettings = discoverabilitySettings.find(function (settingData) {
                                return settingData.listItemId === listItemId
                            });
                            if (isExistInDiscoverabilitySettings) {
                                var udfValue = {fieldId: adminRestrictionData.fieldId};
                                var labelItem = userDefinedField.allowedValues.find(function (allowedValue) {
                                    return allowedValue.listItemId === listItemId;
                                });
                                udfValue.listItemId = listItemId;
                                udfValue.label = labelItem.listItemValue;
                                udfValue.value = listItemId;
                                discoverabilitySettings.push(udfValue);
                            }
                        });
                    });
                }
                var groupedUdfValues = discoverabilitySettings.groupBy(function (udfValue) {
                    return udfValue.fieldId;
                });

                var selectedUdfData = [];
                groupedUdfValues.forEach(function (group) {
                    var udfValue = listUdfs.find(function (udf) {
                        return parseInt(group.key) === udf.fieldId;
                    });

                    if (udfValue) {
                        if (typeof udfValue.listItemIds === "undefined") {
                            udfValue.listItemIds = [];
                        }
                        if (typeof udfValue.fieldValues === "undefined") {
                            udfValue.fieldValues = [];
                        }

                        group.values.forEach(function (value) {
                            if (!udfValue.listItemIds.contains(value.listItemId)) {
                                udfValue.listItemIds.push(value.listItemId);
                            }
                            if (!udfValue.fieldValues.contains(value.listItemId)) {
                                udfValue.fieldValues.push(value.listItemId);
                            }
                        });
                        selectedUdfData.push(udfValue);
                    }
                });
                if (selectedUdfData.length === 0) {
                    var discoverabilityObject = listUdfs[0];
                    discoverabilityObject.listItemIds = [];
                    discoverabilityObject.fieldValues = [];
                    selectedUdfData = [discoverabilityObject];
                }

                me.setState({
                    selectedDiscoverabilityData: selectedUdfData,
                    userDefinedFields: listUdfs,
                    discoverabilityData: discoverabilitySettings
                }, function () {
                    if (selectedUdfData.length === 0) {
                        me.addNextUdf();
                    }
                });
            }
        });
        getUserDefinedFieldsOperation.submitRequest();
    },

    addNextUdf: function () {
        var discoverabilityData = this.state.selectedDiscoverabilityData,
            discoverabilityFieldIds = discoverabilityData.map(function (data) {
                return data.fieldId;
            }), udfValues = this.state.userDefinedFields;
        var nextUnselectedUdf = udfValues.find(function (udfValue) {
            return !discoverabilityFieldIds.contains(udfValue.fieldId);
        });
        if (nextUnselectedUdf) {
            nextUnselectedUdf.fieldValues = [];
            nextUnselectedUdf.listItemIds = [];
            var adminRestrictedFieldData = this.props.user.restrictedAdminConfiguration.find(function (data) {
                return data.fieldId === nextUnselectedUdf.fieldId
            });
            if (this.props.user.isRestrictedAdminUser()) {
                if (adminRestrictedFieldData && nextUnselectedUdf.fieldValues.length === 0) {
                    nextUnselectedUdf.fieldValues = adminRestrictedFieldData.listItemIds;
                    nextUnselectedUdf.listItemIds = adminRestrictedFieldData.listItemIds;
                }
            }
            discoverabilityData.push(nextUnselectedUdf);
            this.setState({
                selectedDiscoverabilityData: discoverabilityData
            }, function () {
                if (this.props.user.isRestrictedAdminUser() && adminRestrictedFieldData) {
                    this.updateSelectedUdfValues(discoverabilityData);
                }
            });
        }
    },
    updateSelectedUdfValues: function (updatedSelections) {
        updatedSelections = updatedSelections.map(function (selection) {
            selection.listItemIds = selection.fieldValues;
            return selection;
        });
        var udfValues = [];
        updatedSelections.forEach(function (selection) {
            selection.listItemIds.forEach(function (listItemId) {
                udfValues.push({
                    fieldId: selection.fieldId,
                    fieldName: selection.fieldName,
                    listItemId: listItemId
                });
            });
        });
        this.setState({
            selectedDiscoverabilityData: updatedSelections,
            discoverabilityData: udfValues
        });
    },
});
