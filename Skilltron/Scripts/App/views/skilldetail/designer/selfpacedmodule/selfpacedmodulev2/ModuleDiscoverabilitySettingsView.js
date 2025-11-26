import ApprovalWorkflowEntityMapping from "../../../../corporate/approvalWorkflow/ApprovalWorkflowEntityMapping";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleDiscoverabilitySettingsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        discoverabilityData: React.PropTypes.object,
        isMoocModule: React.PropTypes.bool,
        skillId: React.PropTypes.number,
        onSettingsChange: React.PropTypes.func,
        moduleTerm: React.PropTypes.string,
        isTagMandatory: React.PropTypes.bool,
        showUdfOptions: React.PropTypes.bool,
        canShowApprovalWorkflow: React.PropTypes.bool,
        selectedWorkflowId: React.PropTypes.string,
        workflowList: React.PropTypes.array,
        managerTypes: React.PropTypes.array,
        workflowListDetails: React.PropTypes.object,
        onWorkflowChange: React.PropTypes.func,
        onCostChange: React.PropTypes.func,
        entityCost: React.PropTypes.number,
        isVersionEnabled: React.PropTypes.bool,
        isModuleAuthor: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            discoverabilityData: {},
            onSettingsChange: Utils.emptyFn,
            moduleTerm: "",
            isTagMandatory: false,
            showUdfOptions: false,
            canShowApprovalWorkflow: false,
            workflowList: [],
            selectedWorkflowId: "",
            managerTypes: [],
            workflowListDetails: {},
            onWorkflowChange: Utils.emptyFn,
            onCostChange: Utils.emptyFn,
            isVersionEnabled: false,
            isModuleAuthor: false
        };
    },

    getInitialState: function () {
        return {
            userDefinedFields: [],
            competencyLevels: [],
            moduleTags: [],
            discoverabilityData: this.props.discoverabilityData,
            discoverabilityDataMirror: JSON.parse(JSON.stringify(this.props.discoverabilityData)),
            selectedDiscoverabilityData: [],
            moduleAttributes: [],
            descriptionAttribute: null
        };
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.props.showUdfOptions !== nextProps.showUdfOptions && this.state.selectedDiscoverabilityData.length === 0) {
            this.addNextUdf();
        }
    },

    componentDidMount: function () {
        this.getTagsAndCompetencies();
    },

    showEmptyData: function () {

    },

    showFetchingMessage: function () {
        return <div className="loading-spinner"/>;
    },

    showData: function () {
        return (<div className={"discoverablility-container " + this.props.ctrCls} key={this.props.showUdfOptions}>
            {this.renderUserDefinedFieldTargets()}
            {this.renderApprovalWorkflowEntityMapping()}
            {this.renderTagsAndSearchKeyWords()}
            {this.renderModuleAttributes()}
        </div>);
    },

    renderApprovalWorkflowEntityMapping: function () {
        var approvalWorkflowConfig = this.props.user.getApprovalWorkflowConfig(); 
        var toRender = "";
        if(approvalWorkflowConfig?.isEnabled && this.props.canShowApprovalWorkflow){
            toRender = (<div className={"settings-group"}>
                <div className={"settings-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.approvalCriteria")}
                </div>
                <div className={"settings-rows"}>
                <ApprovalWorkflowEntityMapping 
                        user={this.props.user}
                        workflowList={this.props.workflowList}
                        selectedWorkflowId={this.props.selectedWorkflowId}
                        managerTypes={this.props.managerTypes}
                        workflowListDetails={this.props.workflowListDetails}
                        onWorkflowChange={this.props.onWorkflowChange}
                        entityCost={this.props.entityCost}
                        onCostChange={this.props.onCostChange}
                        />
                </div>
            </div>);
        }
        return toRender;
    },

    renderModuleAttributes: function () {
        var toRender = "";
        if (this.state.moduleAttributes.length > 0) {
            var discoverabilityData = this.state.discoverabilityData;
            var moduleAttributeElements = this.state.moduleAttributes.map(function (attribute) {
                var value = "";
                var attributeValueObject = discoverabilityData.moduleAttributeValues.find(function (value) {
                    return value.attributeId === attribute.attributeId;
                });
                if (attributeValueObject) {
                    value = attributeValueObject.attributeValue;
                }
                var toolTip = "";
                if (this.state.descriptionAttribute === attribute.attributeId) {
                    toolTip = <div className={"module-attribute-description-tooltip"}>
                        {attribute.attributeDefinition}
                    </div>;
                }

                var attributeDefinitionAvaialble = attribute.attributeDefinition !== null && attribute.attributeDefinition !== "";
                var toolTipIcon = "";
                if (attributeDefinitionAvaialble) {
                    toolTipIcon = <div className={"tool-tip-icon"} onClick={this.openToolTip.bind(this, attribute)}>
                        <AppIcon iconCls="icon-info" ctrCls={""}/>
                        {toolTip}
                    </div>;
                }

                return <div key={attribute.attributeId} className="setting-row module-attributes">
                    <div className="input-label-item">
                        {attribute.attributeName}
                    </div>
                    <SkilltronUI.util.ExpandingTextArea rows="1" ctrCls="input-item Select"
                                                        onChange={this.onAttributeChange.bind(this, attribute)}
                                                        onBlur={this.onAttributeBlur}
                                                        value={value}/>
                    {toolTipIcon}
                </div>
            }, this);
            toRender = <div className={"settings-group selfenrollment-settings module-attributes"}>
                <div className={"settings-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.attributesHeading")}
                </div>
                <div className={"settings-rows"}>
                    {moduleAttributeElements}
                </div>
            </div>
        }
        return toRender;
    },

    openToolTip: function (attribute, e) {
        var selectedAttributeId = attribute.attributeId;
        if (selectedAttributeId === this.state.descriptionAttribute) {
            selectedAttributeId = null;
        }
        this.setState({
            descriptionAttribute: selectedAttributeId
        });
    },

    onAttributeChange: function (attribute, value, obj) {
        var discoverabilityData = this.state.discoverabilityData;
        var attributeValues = discoverabilityData.moduleAttributeValues;
        var attributeValue = attributeValues.find(function (value) {
            return value.attributeId === attribute.attributeId;
        });
        if (attributeValue) {
            attributeValue.attributeValue = value;
        } else {
            attributeValues.push({
                attributeId: attribute.attributeId,
                attributeName: attribute.attributeName,
                attributeValue: value
            });
        }
    },

    onAttributeBlur: function () {
        var discoverabilityData = this.state.discoverabilityData;
        this.updateDiscoverabilityData(discoverabilityData);
    },

    renderTagsAndSearchKeyWords: function () {
        var competencyLevelOptions = [], defaultOption = [{value: 0, label: S.getLocaleText("common.all")}];
        this.state.competencyLevels.forEach(function (competencyLevel) {
            competencyLevelOptions.push({
                value: competencyLevel.level,
                label: competencyLevel.levelName
            });
        });
        var primaryTagOptions = [], secondaryTagOptions = [];
        this.state.moduleTags.forEach(function (tag) {
            if (tag.isPrimary) {
                primaryTagOptions.push({
                    value: tag.tagId,
                    label: tag.tagName
                });
            } else {
                secondaryTagOptions.push({
                    value: tag.tagId,
                    label: tag.tagName
                });
            }
        });
        competencyLevelOptions = defaultOption.concat(competencyLevelOptions);

        var keyWords = this.state.discoverabilityData.getSearchKeyWords().map(function (keyword, index) {
            return {label: keyword.replaceAll("_", " "), value: index};
        });

        var competencyLevelSelector = "";
        if (this.state.competencyLevels.length > 0) {
            competencyLevelSelector = <div className="setting-row">
                <div className="input-label-item">
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.targetCompetencyLevel")}
                </div>
                <SelectControl ctrCls="col-xs-12 type-selector"
                               clearable={false}
                               searchable={false}
                               onChange={this.setCompetencyLevel}
                               value={this.state.discoverabilityData.competencyLevel}
                               options={competencyLevelOptions}/>
            </div>
        }

        return (<div className={"settings-group selfenrollment-settings tags-search-keyword"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.tagsandSearchKeywords")}
            </div>
            <div className={"settings-rows"}>
                {competencyLevelSelector}
                <div className="setting-row">
                    <div className="input-label-item">
                        {S.getLocaleText("skillDetailedView.creation.moduleTag1")}
                        {this.props.isTagMandatory && <AppIcon iconCls="icon-required-field"/>}
                    </div>
                    <Creatable ctrCls="col-xs-12 type-selector"
                               clearable={true}
                               searchable={true}
                               ignoreCase={true}
                               value={this.state.discoverabilityData.getPrimaryTags()}
                               onNewOptionClick={this.addNewTag.bind(this, true)}
                               onChange={this.updateSelection.bind(this, true)}
                               backspaceToRemoveMessage={""}
                               scrollMenuIntoView={false}
                               noResultsText={S.getLocaleText("skillDetailedView.creation.moduleSettings.noTagsAvailable").format(S.getLocaleText("skillDetailedView.creation.moduleTag1"))}
                               multi={true}
                               placeholder={S.getLocaleText("common.selectLabel")}
                               options={primaryTagOptions}/>
                    <div className="setting-desc">
                        {S.getLocaleText("skillDetailedView.creation.tag1Desc")}
                    </div>
                </div>
                <div className="setting-row">
                    <div className="input-label-item">
                        {S.getLocaleText("skillDetailedView.creation.moduleTag2")}
                    </div>
                    <Creatable ctrCls="col-xs-12 type-selector"
                               clearable={true}
                               searchable={true}
                               ignoreCase={true}
                               value={this.state.discoverabilityData.getSecondaryTags()}
                               onNewOptionClick={this.addNewTag.bind(this, false)}
                               onChange={this.updateSelection.bind(this, false)}
                               backspaceToRemoveMessage={""}
                               scrollMenuIntoView={false}
                               noResultsText={S.getLocaleText("skillDetailedView.creation.moduleSettings.noTagsAvailable").format(S.getLocaleText("skillDetailedView.creation.moduleTag2"))}
                               multi={true}
                               placeholder={S.getLocaleText("common.selectLabel")}
                               options={secondaryTagOptions}/>
                    <div className="setting-desc">
                        {S.getLocaleText("skillDetailedView.creation.tagsDesc")}
                    </div>
                </div>
                <div className="setting-row">
                    <div className="input-label-item">
                        {S.getLocaleText("skillDetailedView.creation.searchKeywordslabel")}
                    </div>
                    <Creatable className="search-key-words"
                               clearable={true}
                               searchable={true}
                               ignoreCase={true}
                               value={keyWords}
                               placeholder={S.getLocaleText("skillDetailedView.creation.moduleSettings.enterSearchKeywords")}
                               onNewOptionClick={this.updateKeyWords.bind(this)}
                               onChange={this.updateKeyWords.bind(this)}
                               backspaceToRemoveMessage={""}
                               scrollMenuIntoView={false}
                               noResultsText={""}
                               multi={true}
                               options={keyWords}/>
                    <div className="setting-desc">
                        {S.getLocaleText("skillDetailedView.creation.keywordsDesc")}
                    </div>
                </div>
            </div>
        </div>);
    },

    isValid: function () {
        var isValid = true;
        if (this.props.isTagMandatory) {
            var primaryTags = this.state.discoverabilityData.getPrimaryTags();
            isValid = (primaryTags.length > 0);
        }
        return isValid;
    },

    updateDiscoverabilityData: function (newDiscoverabilityData) {
        this.props.onSettingsChange(newDiscoverabilityData);
    },

    updateKeyWords: function (selectedOptions) {
        var discoverabilityData = this.state.discoverabilityData;
        if (Array.isArray(selectedOptions)) {
            discoverabilityData.setSearchKeywords(selectedOptions.map(function (option) {
                // Replace multiple spaces with single space and replace with underscore
                return option.label.trim().replace(/\s\s+/g, ' ').replaceAll(" ", "_");
            }));
        } else {
            // Replace multiple spaces with single space and replace with underscore
            var keyWord = selectedOptions.label.trim().replace(/\s\s+/g, ' ').replaceAll(" ", "_");
            if (keyWord !== "") {
                discoverabilityData.setSearchKeywords(discoverabilityData.getSearchKeyWords().concat([keyWord]));
            }
        }
        this.updateDiscoverabilityData(discoverabilityData);
    },

    updateSelection: function (isPrimary, selectedOptions) {
        var discoverabilityData = this.state.discoverabilityData;
        selectedOptions = selectedOptions.map(function (option) {
            option.tagId = option.value;
            option.tagName = option.label;
            option.isPrimary = isPrimary;
            return option;
        });
        if (isPrimary) {
            discoverabilityData.setPrimaryTags(selectedOptions);
        } else {
            discoverabilityData.setSecondaryTags(selectedOptions);
        }
        this.updateDiscoverabilityData(discoverabilityData);
    },

    setSelfEnrollment: function () {
        var discoverabilityData = this.state.discoverabilityData;
        discoverabilityData.isSelfEnrollmentAllowed = !discoverabilityData.isSelfEnrollmentAllowed;
        this.updateDiscoverabilityData(discoverabilityData);
    },

    setCompetencyLevel: function (selectedCompetency) {
        var discoverabilityData = this.state.discoverabilityData;
        discoverabilityData.competencyLevel = selectedCompetency.value;
        this.updateDiscoverabilityData(discoverabilityData);
    },

    setEnforcementOption: function (selectedOption) {
        var discoverabilityData = this.state.discoverabilityData;
        discoverabilityData.strictEnforceDiscoverabilityTargets = selectedOption.value;
        this.updateDiscoverabilityData(discoverabilityData);
    },

    setUdfTarget: function (fieldId, selectedFields) {
        var discoverabilityData = this.state.discoverabilityData;

        var udfValues = [];
        var isAllSelected = selectedFields.find(function (field) {
            return field.value === 0;
        });
        if (isAllSelected) {
            var isChange = (selectedFields[0].value === 0);
            if (isChange) {
                selectedFields.findAndRemove(function (selectedField) {
                    return selectedField.value === 0;
                });
                discoverabilityData["metaField_{0}".format(fieldId)] = selectedFields;
            }
            else {
                discoverabilityData["metaField_{0}".format(fieldId)] = [isAllSelected];
            }
            this.state.userDefinedFields.forEach(function (metaDataField) {
                var discoverablility = this.state.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)];
                discoverablility.forEach(function (udfMap) {
                    udfValues.push(udfMap);
                }, this);
            }, this);
            discoverabilityData.udfValues = udfValues;
        }
        else {
            var previousValues = discoverabilityData["metaField_{0}".format(fieldId)];
            var value = previousValues.find(function (value) {
                return value.value === 0;
            });
            if (!value) {
                discoverabilityData["metaField_{0}".format(fieldId)] = selectedFields;
            }
            else if (selectedFields.length === 0) {
                discoverabilityData["metaField_{0}".format(fieldId)] = selectedFields;
            }
            this.state.userDefinedFields.forEach(function (metaDataField) {
                this.state.discoverabilityData["metaField_{0}".format(metaDataField.fieldId)].forEach(function (udfMap) {
                    udfValues.push(udfMap);
                }, this);
            }, this);
            discoverabilityData.udfValues = udfValues;
        }
        this.updateDiscoverabilityData(discoverabilityData);
    },

    getTagsAndCompetencies: function () {
        var me = this;
        var getTagsAndCompetencyLevels = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getUserDefinedFieldsAndCompetencyLevels/{0}".format(this.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                var competencyLevels = (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") ? data.competencyLevels.filter(function (competencyLevel) {
                    return (competencyLevel.levelName.toLowerCase() !== "priority" && competencyLevel.levelName.toLowerCase() !== "not priority");
                }) : data.competencyLevels;

                me.setState({
                    competencyLevels: competencyLevels,
                    moduleTags: data.moduleTags,
                    moduleAttributes: data.moduleAttributes,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                }, function () {
                    me.getOrganizationMetaFields();
                });
            }
        });
        getTagsAndCompetencyLevels.submitRequest();
    },

    getOrganizationMetaFields: function () {
        var me = this;
        var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUserDefinedFields"),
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
                if (me.props.user.isRestrictedAdminUser() && me.props.isModuleAuthor) {
                    var adminRestrictionDataCollection = me.props.user.restrictedAdminConfiguration;
                    adminRestrictionDataCollection.forEach(function (adminRestrictionData) {
                        var userDefinedField = listUdfs.find(function (udfField) {
                            return udfField.fieldId === adminRestrictionData.fieldId;
                        });
                        adminRestrictionData.listItemIds.forEach(function (listItemId) {
                            var isExistInDiscoverabilitySettings = discoverabilitySettings.udfValues.find(function (settingData) {
                                return settingData.listItemId === listItemId
                            });
                            if (isExistInDiscoverabilitySettings || me.state.discoverabilityDataMirror.udfValues.length === 0) {
                                var udfValue = {fieldId: adminRestrictionData.fieldId};
                                var labelItem = userDefinedField.allowedValues.find(function (allowedValue) {
                                    return allowedValue.listItemId === listItemId;
                                });
                                udfValue.listItemId = listItemId;
                                // udfValue.label = labelItem.listItemValue;
                                udfValue.value = listItemId;
                                discoverabilitySettings.udfValues.push(udfValue);
                            }
                        });
                    });
                }
                var groupedUdfValues = discoverabilitySettings.udfValues.groupBy(function (udfValue) {
                    return udfValue.fieldId;
                });

                var selectedUdfData = [];
                groupedUdfValues.length > 0 && groupedUdfValues.forEach(function (group) {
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
                if (selectedUdfData.length === 0 && listUdfs[0]) {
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
                    if (selectedUdfData.length > 0) {
                        let selectedUdfDataFieldId = selectedUdfData.map(udfData => udfData.fieldId);
                        me.getSelectedUserDefinedFieldList(selectedUdfDataFieldId)  
                    } else {
                        if (me.props.showUdfOptions) {
                            me.addNextUdf();
                        }
                        this.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        })
                    }
                });
            }
        });
        getUserDefinedFieldsOperation.submitRequest();
    },

    getSelectedUserDefinedFieldList(selectedFieldId, selectedIndex) {
        var selectedListUdfs = this.state.selectedDiscoverabilityData;
        var listUdfs = this.state.userDefinedFields;
        var selectedUdf = listUdfs.find(function(udfField){
            return udfField.fieldId === selectedFieldId;
        })
        if(!Array.isArray(selectedFieldId) && selectedUdf?.allowedValues.length > 0) {
            selectedListUdfs[selectedIndex].allowedValues = selectedUdf?.allowedValues;
            this.setState({
                selectedDiscoverabilityData: selectedListUdfs
            })
        } else {
            if(Array.isArray(selectedFieldId)){
                selectedFieldId = selectedFieldId.join();
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                })
            }
            var getSelectedUserDefinedFieldList = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUserDefinedFieldList?fieldId={0}".format(selectedFieldId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: (data) => {
                    var selectedUdfFieldList = JSON.parse(data);
                    selectedUdfFieldList.map(udfField => {
                        selectedListUdfs.find(udfData => {
                            if(udfData.fieldId === udfField.fieldId){
                                udfData.allowedValues = udfField.fieldListValue;
                            }
                        })
                    })
                    
                    this.setState({
                        selectedDiscoverabilityData: selectedListUdfs,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    })
                }
            });
            getSelectedUserDefinedFieldList.submitRequest();
        }
    },

    addNewTag: function (isPrimary, tagOption) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.creatingTags").format(isPrimary ? S.getLocaleText("skillDetailedView.creation.moduleTag1") :
                S.getLocaleText("skillDetailedView.creation.moduleTag1"))
        });
        var saveNewTagOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/createNewModuleTag"),
            parameterString: JSON.stringify({tagName: tagOption.label, isPrimary: isPrimary}),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var tag = JSON.parse(response);
                var discoverabilityData = me.state.discoverabilityData;
                var availableModuleTags = me.state.moduleTags;
                availableModuleTags.push(tag);
                tag.value = tag.tagId;
                tag.label = tag.tagName;
                availableModuleTags.sort((a, b) => a.tagName.localeCompare(b.tagName));

                me.setState({
                    moduleTags: availableModuleTags
                }, function () {
                    discoverabilityData.moduleTags.push(tag);
                    discoverabilityData.moduleTags.sort((a, b) => a.tagName.localeCompare(b.tagName));
                    me.updateDiscoverabilityData(discoverabilityData);
                });
            }
        });
        saveNewTagOperation.submitRequest();
    },


    renderUserDefinedFieldTargets: function () {
        var toRender = "";
        if (this.props.showUdfOptions) {
            let udfOptions = "";
            if (this.state.userDefinedFields?.length > 0) {
                var udfFields = this.state.userDefinedFields;
                udfOptions = <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={false}
                                                                                      key={this.props.showUdfOptions}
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
                                                                                      disableAdminRestrictions={!this.props.isModuleAuthor}
                                                                                      allowOnlyRestictedUdf={true}
                                                                                      onChange={this.updateSelectedUdfValues}/>;
                                                                                             
            } else {
                udfOptions = <div>
                    <div className="no-udf-found-ctr">
                        <AppIcon 
                            iconCls="wavy-info-icon"
                            isNewIcon={true} />
                        {S.getLocaleText("skillDetailedView.creation.noTargetUdfFieldsFound")}
                    </div>
                </div>
            }

            var isUdfForMooc = false;
            const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
            let settingLabel = (this.props.isVersionEnabled && versionConfig?.isVersionEnabled)? 
                               S.getLocaleText("versioning.trainerView.versionSetting.moduleTargetedAt")
                               : S.getLocaleText("skillDetailedView.creation.moduleTargetedAt");

            if (this.props.user.isContentPermissionsEnabled() && this.props.isMoocModule) {
                udfOptions = this.renderUserDefinedFieldTargetsForMooc();
                isUdfForMooc = true;
            }  
            toRender = (<div className={"settings-group selfenrollment-settings udf-fields"}>
                <div className={"settings-heading"}>
                    {settingLabel}
                    {/* {this.renderEnforcingOptions()}*/}
                </div>
                <div className={"settings-rows" + (isUdfForMooc ? " data-input-form " : "")}>
                    {udfOptions}
                </div>
            </div>);
        }
        return toRender;
    },
    renderUserDefinedFieldTargetsForMooc: function () {
        if (this.props.discoverabilityData.contentPermissionUdfValues.length == 0) {
            return (<div>{S.getLocaleText("skillDetailedView.creation.moocModuleTargetedUDFEmpty")}</div>);
        }
        else{
            const contentPermissionUdfValues = [];
            this.props.discoverabilityData.contentPermissionUdfValues.map(obj => {
                if(!contentPermissionUdfValues.some(item=> item.fieldName == obj.fieldName))
                    contentPermissionUdfValues.push ({
                        fieldName : obj.fieldName,
                        fieldValues : this.props.discoverabilityData.contentPermissionUdfValues.filter(a => a.fieldName == obj.fieldName).map(b => b.listItemValue).join(', ')
                    })
            });
            return contentPermissionUdfValues.map(obj => {
                return (<div className="row">
                    <div className="col-xs-4">
                        <input type="text"
                            value={obj.fieldName}
                            className={"string-type-input input-item"}
                            disabled={true}
                        />
                    </div>
                    <div className="col-xs-4">
                        <SkilltronUI.util.Tooltip message={obj.fieldValues} position={"right"}
                            ctrCls={"module-type mooc-type noleft-padding full-width"}>
                            <input type="text"
                                value={obj.fieldValues}
                                className={"string-type-input input-item "}
                                disabled={true}
                            />
                        </SkilltronUI.util.Tooltip>

                    </div>
                </div>);
            });
        }
    },
    updateSelectedUdfValues: function (updatedSelections, index) {
        updatedSelections = updatedSelections.map(function (selection) {
            selection.listItemIds = selection.fieldValues;
            return selection;
        });
        var udfValues = [];
        updatedSelections.forEach(function (selection) {
            selection.listItemIds?.forEach(function (listItemId) {
                udfValues.push({
                    fieldId: selection.fieldId,
                    fieldName: selection.fieldName,
                    listItemId: listItemId
                });
            });
        });
        var discoverabilityData = this.state.discoverabilityData;
        discoverabilityData.udfValues = udfValues;
        this.setState({
            selectedDiscoverabilityData: updatedSelections,
            discoverabilityData: discoverabilityData
        }, function () {
            updatedSelections[index] && this.getSelectedUserDefinedFieldList(updatedSelections[index].fieldId, index);
            this.props.onSettingsChange(discoverabilityData);
        });
    },


    setUdfField: function (fieldId, index, selectedUdf) {
        var discoverabilityData = this.state.selectedDiscoverabilityData;
        discoverabilityData[index] = selectedUdf;
        this.setState({
            selectedDiscoverabilityData: discoverabilityData
        });
    },

    deleteUdfCondition: function (fieldId, index) {
        var discoverabilityData = this.state.selectedDiscoverabilityData;
        discoverabilityData.splice(index, 1);
        this.setState({
            selectedDiscoverabilityData: discoverabilityData
        });
    },

    addNextUdf: function(){
        var discoverabilityData = this.state.selectedDiscoverabilityData,
            discoverabilityFieldIds = discoverabilityData.map(function (data) {
                return data.fieldId;
            }), 
            udfValues = this.state.userDefinedFields;
        let index, nextUnselectedUdf;
        let restrictedIds = this.props.user?.restrictedAdminConfiguration?.map(udfValue => udfValue.fieldId);
        let restrictedUdf = discoverabilityData?.filter(udf => {
            return restrictedIds?.includes(udf.fieldId)
        })
        
        if (this.props.user.isRestrictedAdminUser() && this.props.isModuleAuthor && restrictedUdf.length < this.props.user?.restrictedAdminConfiguration?.length) {
            nextUnselectedUdf = udfValues.find(function (udfValue) {
                return !discoverabilityFieldIds.contains(udfValue.fieldId);
            });
            if (nextUnselectedUdf){
                nextUnselectedUdf.fieldValues = [];
                nextUnselectedUdf.listItemIds = [];
                nextUnselectedUdf.udfValues = [];
                var adminRestrictedFieldData = this.props.user.restrictedAdminConfiguration.find(function (data) {
                    return data.fieldId === nextUnselectedUdf.fieldId
                });
                if (adminRestrictedFieldData && nextUnselectedUdf.fieldValues.length === 0) {
                    nextUnselectedUdf.fieldValues = adminRestrictedFieldData.listItemIds;
                    nextUnselectedUdf.listItemIds = adminRestrictedFieldData.listItemIds;
                    if(adminRestrictedFieldData.listItemIds.length > 0){
                        adminRestrictedFieldData.listItemIds.forEach(function (listItemId) {
                            nextUnselectedUdf.udfValues.push({
                                fieldId: nextUnselectedUdf.fieldId,
                                listItemId: listItemId
                            });
                        });
                    }
                }
                index = discoverabilityData.length;
            }
        } else {
            nextUnselectedUdf =  new Skilltron.model.UserDefinedField({fieldType: Skilltron.model.UserDefinedField.FieldTypes.LIST});
            if (nextUnselectedUdf) {
                nextUnselectedUdf.fieldValues = [];
                nextUnselectedUdf.listItemIds = [];
            }
        }
        discoverabilityData.push(nextUnselectedUdf);
        this.setState({
            selectedDiscoverabilityData: discoverabilityData
        }, function () {
            if (this.props.user.isRestrictedAdminUser()) {
                this.updateSelectedUdfValues(discoverabilityData, index);
            }
        })
    },

    renderUdfValueOptions: function (field, isSelectable) {
        var toRender = "";
        if (this.props.showUdfOptions) {
            var discoverabilityData = this.state.discoverabilityData,
                udfOptions = [];
            var defaultOption = [{
                value: 0,
                label: S.getLocaleText("common.all"),
                fieldId: field.fieldId,
                listItemId: 0
            }];
            var selectedValues = this.state.discoverabilityData["metaField_{0}".format(field.fieldId)];

            var dropDownOptions = field.allowedValues.map(function (value) {
                var fieldCondition = value.listItemCondition ? JSON.parse(value.listItemCondition) : null;

                if (field.dependent && fieldCondition && fieldCondition.criteria) {
                    var conditionValues = [];
                    fieldCondition.criteria.forEach(function (criteria) {
                        var values = discoverabilityData["metaField_" + criteria.fieldId];
                        values.forEach(function (value) {
                            conditionValues.push(value.value);
                        });
                    });
                    if (conditionValues.length > 0) {
                        var availableValues = [];
                        fieldCondition.criteria.map(function (criteria) {
                            criteria.listItemIds.forEach(function (listItemId) {
                                availableValues.push(listItemId);
                            });
                        });

                        var conditionSatisfied = conditionValues.every(function (value) {
                            return (availableValues.indexOf(value) >= 0);
                        });
                        if (conditionSatisfied) {
                            return {
                                value: value.listItemId,
                                label: value.listItemValue,
                                listItemId: value.listItemId,
                                fieldCondition: field.fieldCondition,
                                fieldId: field.fieldId
                            };
                        }
                    } else {
                        return {
                            value: value.listItemId,
                            label: value.listItemValue,
                            listItemId: value.listItemId,
                            fieldCondition: field.fieldCondition,
                            fieldId: field.fieldId
                        };
                    }
                }
                else {
                    return {
                        value: value.listItemId,
                        label: value.listItemValue,
                        listItemId: value.listItemId,
                        fieldId: field.fieldId
                    };
                }
            });


            var cleanedValueItems = [];
            for (var i = 0; i < dropDownOptions.length; i++) {
                if (dropDownOptions[i]) {
                    cleanedValueItems.push(dropDownOptions[i])
                }
            }
            dropDownOptions = defaultOption.concat(cleanedValueItems);
            dropDownOptions.sort(function (first, second) {
                var firstLabel = first.label.trim();
                var secondLabel = second.label.trim();
                if (firstLabel < secondLabel) {
                    return -1;
                }
                if (firstLabel > secondLabel) {
                    return 1;
                }
                return 0;
            });
            if (selectedValues.length === 0) {
                selectedValues = defaultOption;
            }

            var toAddRestrictedAdminCondition = false;
            if (this.props.user.isRestrictedAdminUser()) {
                var adminRestrictionData = this.props.user.restrictedAdminConfiguration;
                var restrictionData = adminRestrictionData.find(function (data) {
                    return data.fieldId === field.fieldId;
                });
                toAddRestrictedAdminCondition = (typeof restrictionData !== "undefined" && restrictionData !== null);
            }

            return (<div className="setting-row udf-option" key={"udf" + field.fieldId}>
                <SelectControl ctrCls="col-xs-12 noleft-padding type-selector"
                               clearable={true}
                               searchable={true}
                               multi={true}
                               disabled={toAddRestrictedAdminCondition || !isSelectable}
                               backspaceToRemoveMessage={""}
                               onChange={this.setUdfTarget.bind(this, field.fieldId)}
                               value={selectedValues}
                               options={dropDownOptions}/>
            </div>);
        }
        return toRender;
    },

    renderEnforcingOptions: function () {
        var options = [
            {
                value: Skilltron.model.skill.DiscoverabilityData.EnforcingOptions.STRICTLY,
                label: "Strictly"
            },
            {
                value: Skilltron.model.skill.DiscoverabilityData.EnforcingOptions.OPTIONALLY,
                label: "Optionally"
            }];
        return <SelectControl clearable={false}
                              searchable={false}
                              className="enforce-selector"
                              onChange={this.setEnforcementOption}
                              value={this.state.discoverabilityData.strictEnforceDiscoverabilityTargets}
                              options={options}/>;
    }

});
