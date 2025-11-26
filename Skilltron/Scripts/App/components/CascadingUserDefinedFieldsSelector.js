Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CascadingUserDefinedFieldsSelector = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        allFieldsVisible: React.PropTypes.bool,
        userDefinedFields: React.PropTypes.array,
        selectedFieldsAndValues: React.PropTypes.array,
        fieldOrdering: React.PropTypes.array,
        allowValuesMultiSelect: React.PropTypes.bool,
        isSearchable: React.PropTypes.bool,
        onChange: React.PropTypes.func.isRequired,
        ctrCls: React.PropTypes.string,
        containerCls: React.PropTypes.string,
        fieldCls: React.PropTypes.string,
        udfFieldCls: React.PropTypes.string,
        isDisabledEdit: React.PropTypes.bool,
        showMandatory: React.PropTypes.bool,
        onAddBtnClick: React.PropTypes.func,
        showAddBtn: React.PropTypes.bool,
        optionRenderer: React.PropTypes.func,
        valueRenderer: React.PropTypes.func,
        updateOnRender: React.PropTypes.bool,
        disableAdminRestrictions: React.PropTypes.bool,
        additionalCssClassesForFields: React.PropTypes.array,
        allowOnlyRestictedUdf: React.PropTypes.bool,
        isUsingNewApi :React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            allFieldsVisible: false,
            userDefinedFields: [],
            selectedFieldsAndValues: [],
            fieldOrdering: [],
            allowValuesMultiSelect: false,
            isSearchable: false,
            ctrCls: "",
            fieldCls: "",
            containerCls: "",
            udfFieldCls: "",
            isDisabledEdit: false,
            showMandatory: false,
            showAddBtn: false,
            updateOnRender: false,
            onAddBtnClick: Utils.emptyFn,
            disableAdminRestrictions: false,
            additionalCssClassesForFields: [],
            allowOnlyRestictedUdf: false,
            isUsingNewApi:false
        }
    },

    getInitialState: function () {
        return {
            selectedFieldsAndValues: this.props.selectedFieldsAndValues,
            loadedUdfAllowedValues: {},
            loadingUdfFields: {}
        }
    },

    componentDidMount: function () {
        if (!this.props.disableAdminRestrictions) {
            this.getDefaultSelectionsAndUpdateParent();
        }
    },

    handleUdfDropdownFocus: function (udfField) {
        if (!this.state.loadedUdfAllowedValues[udfField.fieldId] && !this.state.loadingUdfFields[udfField.fieldId]) {
            this.setState(prevState => ({
                loadingUdfFields: { ...prevState.loadingUdfFields, [udfField.fieldId]: true }
            }));
            
            Skilltron.app.StaticDataHelper.getUDFFieldsAllowedValues(udfField.fieldId).then((allowedFieldValues) => {
                this.setState(prevState => ({
                    loadedUdfAllowedValues: {
                        ...prevState.loadedUdfAllowedValues,
                        [udfField.fieldId]: allowedFieldValues.allowedValues
                    },
                    loadingUdfFields: { ...prevState.loadingUdfFields, [udfField.fieldId]: false }
                }));
            }).catch(error => {
                console.error("Error loading UDF allowed values:", error);
                this.setState(prevState => ({
                    loadingUdfFields: { ...prevState.loadingUdfFields, [udfField.fieldId]: false }
                }));
            });
        }
    },

    
    getDefaultSelectionsAndUpdateParent: function () {
        if (this.props.user.isRestrictedAdminUser() && this.props.updateOnRender) {
            var udfFields = this.props.userDefinedFields;
            udfFields.forEach(function (field, index) {
                if (field.isListType()) {
                    var selectedValues = [];
                    if (!field.fieldValues || field.fieldValues.length === 0) {
                        field.allowedValues.map(function (value) {
                            if (this.props.user.isRestrictedAdminUser() && field.isListType()) {
                                var adminRestrictionData = JSON.parse(JSON.stringify(this.props.user.restrictedAdminConfiguration));
                                var selectedField = adminRestrictionData.find(function (data) {
                                    return data.fieldId === field.fieldId;
                                });
                                if (selectedField) {
                                    adminRestrictionData.forEach(function (data) {
                                        data.listItemIds.forEach(function (listItemId) {
                                            var selectedItem = field.allowedValues.find(function (allowedValue) {
                                                return allowedValue.listItemId === listItemId;
                                            });
                                            if (selectedItem) {
                                                if (this.props.allowValuesMultiSelect) {
                                                    var existing = selectedValues.find(function (value) {
                                                        return value.value === selectedItem.listItemId;
                                                    });
                                                    if (!existing) {
                                                        selectedValues.push({value: selectedItem.listItemId});
                                                    }
                                                } else {
                                                    selectedValues = [{value: selectedItem.listItemId}];
                                                }
                                            }
                                        }, this);
                                    }, this);
                                }
                            }
                        }, this);
                        if (this.props.allFieldsVisible) {
                            this.setUdfTarget(field, selectedValues, null);
                        }
                    } else if (field.fieldValues) {
                        field.fieldValues.forEach(function (value) {
                            selectedValues.push({value: value});
                        });
                        this.setUdfTarget(field, selectedValues, null);
                    }
                }
            }, this);
        }
    },

    render: function () {
        return <div className={"udf-filters-ctr " + this.props.containerCls}>
            {this.renderUdfOptions()}
        </div>
    },

    renderUdfValueOptions: function (udfField, index) {
        var me = this;
        var selectedValues;
        var conditionValues = [];

        const isUdfFieldLoading = !!this.state.loadingUdfFields[udfField.fieldId];
        const udfAllowedValues = this.state.loadedUdfAllowedValues[udfField.fieldId] || udfField.allowedValues || [];

        var dropDownOptions = udfAllowedValues.map(function (value) {
            var fieldCondition = value.listItemCondition ? JSON.parse(value.listItemCondition) : null;
            if (udfField.dependent && fieldCondition && fieldCondition.criteria) {
                fieldCondition.criteria.forEach(function (criteria) {
                    if (me.props.selectedFieldsAndValues.length > 0) {
                        me.props.selectedFieldsAndValues.forEach(function (field) {
                            if (field.fieldId === criteria.fieldId) {
                                field.fieldValues.forEach(function (value) {
                                    if (!conditionValues.contains(value)) {
                                        conditionValues.push(parseInt(value));
                                    }
                                });
                            }
                        });
                    }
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
                            fieldId: udfField.fieldId
                        };
                    }
                } else {
                    return {
                        value: value.listItemId,
                        label: value.listItemValue,
                        listItemId: value.listItemId,
                        fieldId: udfField.fieldId
                    };
                }
            } else {
                return {
                    value: value.listItemId,
                    label: value.listItemValue,
                    listItemId: value.listItemId,
                    fieldId: udfField.fieldId
                };
            }
        });

        var selectedUDFField = this.props.selectedFieldsAndValues.find(function (currentField) {
            return currentField.fieldId === udfField.fieldId;
        });

        if (!selectedUDFField) {
            if (udfField.isListType() && this.props.allowValuesMultiSelect) {
                selectedValues = [];
            } else {
                selectedValues = "";
            }
        } else {
            if (udfField.isListType() && this.props.allowValuesMultiSelect) {
                selectedValues = selectedUDFField.fieldValues;
            } else {
                selectedValues = (selectedUDFField.fieldValues?.length > 0) ? selectedUDFField.fieldValues[0] : "";
            }
        }

        var cleanedValueItems = [];
        for (var i = 0; i < dropDownOptions.length; i++) {
            if (dropDownOptions[i]) {
                cleanedValueItems.push(dropDownOptions[i])
            }
        }

        if (this.props.user.isRestrictedAdminUser() && udfField.isListType() && (!this.props.disableAdminRestrictions || this.props.allowOnlyRestictedUdf)) {
            var adminRestrictionData = JSON.parse(JSON.stringify(me.props.user.restrictedAdminConfiguration));
            var selectedField = adminRestrictionData.find(function (data) {
                return data.fieldId === udfField.fieldId;
            });
            if (selectedField) {
                if (udfField?.listItemIds) {
                    selectedField.listItemIds = [...selectedField.listItemIds, ...udfField.listItemIds]
                }
                cleanedValueItems = dropDownOptions.filter(function (option) {
                    return option && selectedField.listItemIds.contains(option.listItemId);
                });
                if (!this.props.disableAdminRestrictions && (typeof selectedValues === "undefined" || selectedValues === null || selectedValues.length === 0)) {
                    selectedValues = [];
                    adminRestrictionData.forEach(function (data) {
                        data.listItemIds.forEach(function (listItemId) {
                            var selectedItem = udfField.allowedValues.find(function (allowedValue) {
                                return allowedValue.listItemId === listItemId;
                            });
                            if (selectedItem) {
                                if (this.props.allowValuesMultiSelect) {
                                    if (!selectedValues.contains(selectedItem.listItemId)) {
                                        selectedValues.push(selectedItem.listItemId);
                                    }
                                } else {
                                    selectedValues = selectedItem.listItemId;
                                }
                            }
                        }, this);
                    }, this);
                }
            }
        }

        cleanedValueItems.sort(function (first, second) {
            var firstLabel = first?.label?.trim();
            var secondLabel = second?.label?.trim();
            if (firstLabel < secondLabel) {
                return -1;
            }
            if (firstLabel > secondLabel) {
                return 1;
            }
            return 0;
        });

        var searchTypeInput = "";
        if (udfField.isListType()) {
            searchTypeInput = (
                <SkilltronUI.util.VirtualizedDropdown
                    key={(!this.props.allowValuesMultiSelect) ? new Date().valueOf() : 1}
                    className={"type-selector " + this.props.fieldCls}
                    clearable={this.props.allowValuesMultiSelect}
                    searchable={this.props.allowValuesMultiSelect || this.props.isSearchable}
                    value={selectedValues}
                    optionRenderer={this.props.optionRenderer}
                    valueRenderer={this.props.valueRenderer}
                    disabled={this.props.isDisabledEdit}
                    multi={this.props.allowValuesMultiSelect}
                    closeMenuOnSelect={!this.props.allowValuesMultiSelect}
                    backspaceToRemoveMessage={""}
                    placeholder={S.getLocaleText("common.selectLabel")}
                    onChange={this.setUdfTarget.bind(this, udfField)}
                    loadingMessage={S.getLocaleText("loadingMask.defaultLoadingMessage")}
                    isLoading={isUdfFieldLoading}
                    onFocus={() => this.handleUdfDropdownFocus(udfField)}
                    options={cleanedValueItems}
                    menuPosition={this.props.userDefinedFields.length - 2 <= index ? 'top' : 'bottom'}
                    isUsingNewApi={this.props.isUsingNewApi}
                />)
        } else {
            searchTypeInput = (<input type="text"
                                    key={index}
                                    value={selectedValues}
                                    className={"string-type-input input-item " + this.props.fieldCls}
                                    onChange={this.updateStringTypeUdfValue.bind(this, udfField)}
                                    disabled={this.props.isDisabledEdit}
                                    onBlur={this.setUdfTarget.bind(this, udfField)}
                                    title={udfField.fieldName}
                                    placeholder={S.getLocaleText("admin.common.enterFieldLabel").format(udfField.fieldName)}/>)
        }
        return searchTypeInput;
    },

    updateStringTypeUdfValue: function (field, event) {
        var value = event.currentTarget.value;
        var udfSelectedValues = this.props.selectedFieldsAndValues;
        var existingUDFField = udfSelectedValues.find(function (udfField) {
            return udfField.fieldId === field.fieldId;
        });
        if (value) {
            if (existingUDFField) {
                existingUDFField.fieldValues = [value];
                existingUDFField.fieldValuesWithNames = [{value: 0, label: value}];
            } else {
                udfSelectedValues.push({
                    fieldId: field.fieldId,
                    fieldName: field.fieldName,
                    fieldType: field.fieldType,
                    fieldValues: [value],
                    fieldValuesWithNames: [{value: 0, label: value}]
                });
            }
        } else if (!this.props.allFieldsVisible) {
            udfSelectedValues.findAndRemove(function (udfField) {
                return udfField.fieldId === field.fieldId;
            });
        } else {
            if (existingUDFField) {
                existingUDFField.fieldValues = [value];
                existingUDFField.fieldValuesWithNames = [{value: 0, label: value}];
            }
        }
        this.props.onChange(udfSelectedValues);
    },

    setUdfTarget: function (currentUdfField, selectedFieldValues, event) {
        let restrictedFieldIds = this.props.user.restrictedAdminConfiguration?.map(udfValue => udfValue?.fieldId)
        if (
            this.props.user.isRestrictedAdminUser() &&
            !this.props.disableAdminRestrictions &&
            selectedFieldValues.length == 0 &&
            restrictedFieldIds.contains(currentUdfField?.fieldId)
        ) {
            return;
        }
        var udfSelectedValues = this.props.selectedFieldsAndValues;
        var existingUDFField = udfSelectedValues.find(function (udfField) {
            return udfField.fieldId === currentUdfField.fieldId;
        });
        var values = selectedFieldValues || [];
        var valuesWithNames = selectedFieldValues || [];
        if (!existingUDFField) {
            if (currentUdfField.fieldType.toLowerCase() === "list") {
                if (this.props.allowValuesMultiSelect) {
                    values = values.map(function (data) {
                        return data.value
                    });
                    valuesWithNames = valuesWithNames.map(function (data) {
                        return {value: data.value, label: data.label}
                    });
                } else {
                    values = [selectedFieldValues.value];
                    valuesWithNames = {value: selectedFieldValues.value, label: selectedFieldValues.label}
                }
                udfSelectedValues.push({
                    fieldId: currentUdfField.fieldId,
                    fieldType: currentUdfField.fieldType,
                    fieldName: currentUdfField.fieldName,
                    fieldValues: values,
                    fieldValuesWithNames: valuesWithNames
                })
            }
        } else {
            udfSelectedValues.forEach(function (udfField) {
                if (udfField.fieldId === currentUdfField.fieldId) {
                    if (currentUdfField.fieldType.toLowerCase() === "list") {
                        if (this.props.allowValuesMultiSelect) {
                            values = values.map(function (data) {
                                return data.value
                            });
                            valuesWithNames = valuesWithNames.map(function (data) {
                                return {value: data.value, label: data.label}
                            });
                        } else {
                            values = [selectedFieldValues.value];
                            valuesWithNames = {value: selectedFieldValues.value, label: selectedFieldValues.label}
                        }
                        udfField['fieldValues'] = values;
                        udfField['fieldValuesWithNames'] = valuesWithNames;
                    }
                }
            }, this);
        }

        if (this.props.allFieldsVisible) {
            udfSelectedValues.forEach(function (udfField) {
                if (currentUdfField.fieldType.toLowerCase() === "list" && udfField.fieldValues && udfField.fieldValues.length === 0) {
                    udfSelectedValues.findAndRemove(function (item) {
                        return udfField.fieldId === item.fieldId;
                    });
                }
            });
        }
        if (this.props.user.isRestrictedAdminUser() && !this.props.disableAdminRestrictions) {
            udfSelectedValues.forEach(function (udfField) {
                var restrictedAdminConfiguration = JSON.parse(JSON.stringify(this.props.user.restrictedAdminConfiguration))
                var adminRestrictedFieldData = restrictedAdminConfiguration.find(function (data) {
                    return data.fieldId === udfField.fieldId
                });
                if (adminRestrictedFieldData && udfField.fieldValues.length === 0) {
                    udfField.fieldValues = adminRestrictedFieldData.listItemIds;
                    udfField.fieldValuesWithNames = [];
                }
            }, this);
        }
        this.props.onChange(udfSelectedValues);
    },

    renderUdfOptions: function () {
        var udfFields = this.props.userDefinedFields, udfOptions = [];
        let selectedFieldsIds = this.props.selectedFieldsAndValues.map(udfValue => udfValue?.fieldId);
        let restrictedFieldsIds = this.props.user.restrictedAdminConfiguration?.map(udfValue => udfValue?.fieldId);
        let selectedFields = this.props.selectedFieldsAndValues?.map((field) => {
            return new Skilltron.model.UserDefinedField({
                allowedValues: field?.allowedValues || [],
                fieldId: field?.fieldId,
                fieldName: field?.fieldName,
                fieldType: field?.fieldType,
                fieldValue: field?.fieldValue,
                isMandatory: field?.isMandatory,
                values: field?.listItemIds || []
            });
        });
        let udfFieldsToMap = this.props.allFieldsVisible ? udfFields : selectedFields;
        udfFieldsToMap.forEach(function (field, index) {
            var toAddRestrictedAdminCondition = false;
            if (this.props.user.isRestrictedAdminUser() && !this.props.disableAdminRestrictions) {
                var adminRestrictionData = JSON.parse(JSON.stringify(this.props.user.restrictedAdminConfiguration));
                var restrictionData = adminRestrictionData.find(function (data) {
                    return data.fieldId === field.fieldId;
                });
                if (
                    this.props.selectedFieldsAndValues[index]?.fieldId === adminRestrictionData[index]?.fieldId ||
                    (selectedFieldsIds?.contains(field?.fieldId) && restrictedFieldsIds?.contains(field?.fieldId))
                ) {
                    toAddRestrictedAdminCondition = (typeof restrictionData !== "undefined" && restrictionData !== null);
                }
            }
            var selectedUdfFieldIds = [];
            if (!this.props.allFieldsVisible) {
                selectedUdfFieldIds = this.props.selectedFieldsAndValues.map(function (data) {
                    return data.fieldId;
                });

                // Only Selected Udfs to be displayed
                if (selectedUdfFieldIds.length > 0 && index >= selectedUdfFieldIds.length) {
                    return;
                }
            }

            var selectedValue = 0;
            if (index < this.props.selectedFieldsAndValues.length) {
                selectedValue = this.props.selectedFieldsAndValues[index].fieldId;
            }


            var filteredUdfs = udfFields.filter(function (udfValue) {
                return !selectedUdfFieldIds.contains(udfValue.fieldId) || selectedValue === udfValue.fieldId;
            }, this);

            var selectedField = field;

            if (this.props.selectedFieldsAndValues[index]?.fieldId == 0) {
                selectedField = this.props.selectedFieldsAndValues[index];
            }

            if (selectedValue !== 0 && !this.props.allFieldsVisible) {
                selectedField = udfFields.find(function (field) {
                    return field.fieldId === selectedValue;
                });
            }

            var udfFieldOptions = filteredUdfs.map(function (fieldRecord) {
                return {
                    value: fieldRecord.fieldId,
                    label: fieldRecord.fieldName,
                    dependent: fieldRecord.dependent,
                    fieldId: fieldRecord.fieldId
                };
            });

            var udfOption = "";
            if (this.props.allFieldsVisible) {
                udfOption = <div className={"input-label-item"}>
                    {field.fieldName}
                </div>;
            } else {
                udfOption = <SelectControl className={"udf-field-selector " + this.props.udfFieldCls}
                                           clearable={false}
                                           placeholder={S.getLocaleText("common.selectLabel")}
                                           disabled={toAddRestrictedAdminCondition || this.props.isDisabledEdit}
                                           onChange={this.setUdfField.bind(this, field.fieldId, index)}
                                           value={selectedValue}
                                           options={udfFieldOptions}/>;
            }


            // Acc to https://medium.com/@Carmichaelize/dynamic-tag-names-in-react-and-jsx-17e366a684e9
            var isDisplayComponentNeeded = field.isMandatory && this.props.allFieldsVisible && this.props.showMandatory;
            var MetaDataFieldDisplayComponent = (isDisplayComponentNeeded) ? SkilltronUI.util.RequiredField : "div";
            const udfCss = this.props.additionalCssClassesForFields.find(a => a.fieldId === field.fieldId)?.cssClassName || '';
            var attributes = {};
            attributes[isDisplayComponentNeeded ? "ctrCls" : "className"] =
                "setting-row udf-option {0} {1} {2}".format(this.props.ctrCls, field.curateForCssClassname(), udfCss);

            var addBtn = (this.props.showAddBtn && (this.props.selectedFieldsAndValues.length < udfFields.length) && index === 0 && !this.props.allFieldsVisible) ?
                <div className={"button-container"}>
                    <AppButton buttonCls={"add-btn filled-button"}
                               buttonLabel={"+ {0}".format(S.getLocaleText("common.add"))}
                               clickHandler={this.props.onAddBtnClick}/>
                </div> : "";
            let restrictedFieldIds = this.props.user.restrictedAdminConfiguration?.map(udfValue => udfValue?.fieldId)
            let disableDelete = this.props.user.isRestrictedAdminUser() && !this.props.disableAdminRestrictions && restrictedFieldIds?.contains(selectedField?.fieldId);
            udfOptions.push(<MetaDataFieldDisplayComponent {...attributes} key={"udf" + index}>
                {udfOption}
                {this.renderUdfValueOptions(selectedField, index)}
                {addBtn}
                {(index > 0 && !this.props.allFieldsVisible) && !disableDelete && <div className={"delete-button-container"}>
                    <AppButton buttonCls={"delete-btn filled-button"}
                               buttonIconCls={"icon-close-delete"}
                               clickHandler={this.deleteUdfCondition.bind(this, field.fieldId, index)}/>
                </div>}
            </MetaDataFieldDisplayComponent>);
        }, this);

        return udfOptions;
    },

    setUdfField: function (fieldId, index, selectedUdf) {
        var selectedFieldsAndValues = this.props.selectedFieldsAndValues;
        var selectedField = this.props.userDefinedFields.find(function (criterion) {
            return criterion.fieldId === selectedUdf.value;
        });
        selectedField.listItemIds = [];
        selectedField.fieldValues = [];
        selectedFieldsAndValues[index] = selectedField;
        this.props.onChange(selectedFieldsAndValues, index);
    },

    deleteUdfCondition: function (fieldId, index) {
        var selectedFieldsAndValues = this.props.selectedFieldsAndValues;
        selectedFieldsAndValues.splice(index, 1);
        this.props.onChange(selectedFieldsAndValues);
    }
});
