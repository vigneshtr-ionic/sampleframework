Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UDFSkillsMappingManipulationScreen = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        mappingToManipulate: React.PropTypes.object,
        userDefinedFields: React.PropTypes.array,
        onUpdate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            mappingToManipulate: null,
            onUpdate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var preferredField, criteria;
        if (this.props.mappingToManipulate.qualifyingFields.length > 0) {
            preferredField = this.props.mappingToManipulate.qualifyingFields[0];
            preferredField['inputIndex'] = 0;
            criteria = this.props.mappingToManipulate.qualifyingFields.map(function (criterionData, index) {
                criterionData['listItemIds'] = criterionData.values;
                criterionData['fieldValues'] = criterionData.values;
                criterionData['inputIndex'] = index;
                return criterionData;
            });
        } else {
            preferredField = Object.assign({}, this.props.userDefinedFields[0]);
            preferredField['listItemIds'] = [];
            preferredField['fieldValues'] = [];
            preferredField['inputIndex'] = 0;
            criteria = [Object.assign({}, preferredField)];
        }

        var selectedSkills = this.props.mappingToManipulate.defaultSkills.length === 0 ? [] :
            this.props.mappingToManipulate.defaultSkills.map(function (skill) {
                var programName = skill.programName ? ` (${skill.programName.toUpperCase()})` : "";
                return {
                    imageUrl: skill.imageUrl,
                    label: "{0}{1}".format(skill.name, programName),
                    value: skill.skillId,
                    isMandatory: skill.isMandatory
                };
            });

        var skillAssignmentMandatoryOption = 1;
        if (this.props.mappingToManipulate.defaultSkills.length > 0) {
            if (!this.props.mappingToManipulate.defaultSkills[0].isMandatory) {
                skillAssignmentMandatoryOption = 2;
            }
        }

        return {
            skillsData: [],
            selectedSkills: selectedSkills,
            preferredUserDefinedFieldId: preferredField.fieldId,
            criteria: criteria,
            skillAssignmentMandatoryOption: skillAssignmentMandatoryOption // 1 - compulsory, 2 - optional
        };
    },

    componentDidMount: function () {
        var me = this;
        var getSkillsForSkillMaster = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getAllSkills"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillData = JSON.parse(data);
                me.setState({
                    skillsData: skillData
                });
            }
        });
        getSkillsForSkillMaster.submitRequest();
    },

    render: function () {
        var labelText = this.props.mappingToManipulate.isNew() ?
            S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.createLabelText") :
            S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.editLabelText");


        return (
            <div className="col-sm-12 udfskills-mapping-ctr udfskills-mapping-manipulation">
                <div className="header-ctr">
                    <div className="text-center form-heading">{labelText}</div>
                    <div className="buttons-ctr">
                        <AppButton buttonLabel={S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.addCriterion")}
                                   buttonIconCls="icon-add2"
                                   clickHandler={this.addCriteria}
                                   disabled={this.state.criteria.length === this.props.userDefinedFields.length}/>
                        <AppButton buttonLabel="common.saveButton"
                                   buttonCls="action"
                                   buttonIconCls="icon-save"
                                   clickHandler={this.onUpdate}
                                   disabled={!this.canSave()}/>
                        <AppButton buttonLabel="common.cancelButton"
                                   buttonCls="secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.props.onCancel}/>
                    </div>
                </div>

                {this.renderCriteriaInputs()}
                <div className="input-item">
                    <div className="label-text">
                        {S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.followingSkillsText")}
                    </div>
                    {this.displayMandatoryDropdown()}
                </div>
                {this.displaySkillMultiSelect()}
            </div>
        );
    },

    deleteCriteria: function (index) {
        var criteria = [];
        Object.assign(criteria, this.state.criteria);
        var newCriteria = criteria.filter(function (item, ind) {
            return ind !== index;
        });

        this.setState({
            criteria: newCriteria
        });
    },

    renderCriteriaInputs: function () {
        var whenText = S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.whenText");
        return <div className="input-item">
            <div className="label-text">
                {whenText}
            </div>
            <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={false}
                                                                 userDefinedFields={this.props.userDefinedFields}
                                                                 allowValuesMultiSelect={true}
                                                                 selectedFieldsAndValues={this.state.criteria}
                                                                 user={this.props.user}
                                                                 ctrCls={"col-xs-12 no-padding"}
                                                                 fieldCls={"col-xs-12 no-padding"}
                                                                 udfFieldCls={"col-xs-4 no-padding"}
                                                                 containerCls={"user-search-udf-filter"}
                                                                 onChange={this.updateSelectedUdfValues}/>
        </div>
    },

    updateSelectedUdfValues: function (updatedSelections) {
        updatedSelections = updatedSelections.map(function (selection) {
            selection.listItemIds = selection.fieldValues;
            return selection;
        });
        this.setState({
            udfSelectedValues: updatedSelections
        });
    },

    addCriteria: function () {
        var newCriterion = null;
        this.props.userDefinedFields.forEach(function (field) {
            this.state.criteria.forEach(function (criterionData) {
                if (criterionData.fieldId !== field.fieldId && (newCriterion === null || newCriterion.fieldId === criterionData.fieldId)) {
                    newCriterion = field;
                }
            });
        }, this);
        newCriterion['listItemIds'] = [];
        var updatedCriteria = this.state.criteria;
        updatedCriteria.push(newCriterion);
        this.setState({
            criteria: updatedCriteria
        });
    },

    displayUserDefinedFieldDropdown: function (index) {
        var fieldNameItems = [];
        this.props.userDefinedFields.forEach(function (field) {
            var fieldInCriteria = this.state.criteria.find(function (fieldData) {
                return fieldData.fieldId === field.fieldId;
            });

            if (!fieldInCriteria) {
                fieldNameItems.push({value: field.fieldId, label: field.fieldName, inputIndex: index});
            }
        }, this);

        fieldNameItems.sort(function (a, b) {
            var x = a.label.toLowerCase();
            var y = b.label.toLowerCase();
            if (x < y) {
                return -1;
            }
            if (x > y) {
                return 1;
            }
            return 0;
        });

        var criteriaData = this.state.criteria.find(function (criterionInfo) {
            return criterionInfo.inputIndex === index;
        });

        var value = {value: criteriaData.fieldId, label: criteriaData.fieldName};

        return (
            <div className={"dropdown list-type-udf-dropdown criterion-field"}>
                <SelectControl placeholder={S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.selectFieldLabel")}
                               options={fieldNameItems}
                               value={value}
                               key={new Date().valueOf()}
                               onChange={this.setUserDefinedFieldPreference}/>
            </div>);
    },

    resetSelections: function () {
        this.setState({
            skillAssignmentMandatoryOption: 1,
            selectedSkills: [],
            criteria: [Object.assign({}, this.props.mappingToManipulate.qualifyingFields[0])]
        });
    },

    setUserDefinedFieldPreference: function (selectedField) {
        var newCriterion = this.props.userDefinedFields.find(function (criterion) {
            return criterion.fieldId === selectedField.value;
        });

        newCriterion['inputIndex'] = selectedField['inputIndex'];
        newCriterion['listItemIds'] = [];

        var updateCriteria = this.state.criteria.map(function (criteriaData) {
            if (criteriaData.inputIndex === newCriterion.inputIndex) {
                return newCriterion;
            } else {
                return criteriaData;
            }
        }, this);

        var criterion = updateCriteria.find(function (criterionData) {
            return criterionData.inputIndex === selectedField.inputIndex;
        });

        if (!criterion) {
            updateCriteria.push(Object.assign({}, newCriterion));
        }

        this.setState({
            criteria: updateCriteria
        });

    },

    handleUserDefinedFieldValuesSelection: function (currentField, selectedFieldValue, event, index) {
        var values = selectedFieldValue || [];
        var criteriaData = this.state.criteria;
        criteriaData.forEach(function (criteriaInfo) {
            if (criteriaInfo.inputIndex === index) {
                criteriaInfo['listItemIds'] = values.map(function (criterionData) {
                    return criterionData.value
                });
            }
        });

        this.setState({
            criteria: criteriaData
        });
    },

    displayMandatoryDropdown: function () {
        var assignmentOptions = [
            {
                value: 1,
                display: S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.mandatorySkillAssignmentText")
            },
            {
                value: 2,
                display: S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.optionalSkillAssignmentText")
            }
        ];
        var selectedIndex = assignmentOptions.findIndex(function (option) {
            return option.value === this.state.skillAssignmentMandatoryOption;
        }, this);
        return <SkilltronUI.util.Dropdown ctrCls="list-type-udf-dropdown criterion-field mandatory-dropdown"
                                          items={assignmentOptions}
                                          key={new Date().valueOf()}
                                          defaultItemIndex={selectedIndex >= 0 ? selectedIndex : 0}
                                          onSelect={this.setSkillAssignmentMandatoryOption}/>;
    },

    setSkillAssignmentMandatoryOption: function (selection) {
        this.setState({
            skillAssignmentMandatoryOption: selection.value
        });
    },

    displaySkillMultiSelect: function () {
        var programOptions = [];
        this.state.skillsData.forEach(function (skillInfo) {
            programOptions.push({
                label: "{0} ({1})".format(skillInfo.name, skillInfo.programName.toUpperCase()),
                value: skillInfo.skillId
            });
        });

        programOptions.sort(function (a, b) {
            var x = a.label.toLowerCase();
            var y = b.label.toLowerCase();
            if (x < y) {
                return -1;
            }
            if (x > y) {
                return 1;
            }
            return 0;
        });

        programOptions.unshift({
            value: 0,
            label: S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.allSkills")
        });  // to display all skills entry at the top of the list

        return (
            <div className="input-item">
                <SelectControl className="feedback-widget text-left"
                               placeholder={S.getLocaleText("admin.udfAndSkillsMapping.mappingManipulationScreen.newFiledNamePlaceholder")}
                               multi={true} backspaceToRemoveMessage="" value={this.state.selectedSkills}
                               options={programOptions}
                               closeOnSelect={false}
                               onChange={this.handleSkillSelection}/>
            </div>);
    },

    handleSkillSelection: function (currentSelections) {
        currentSelections = currentSelections || [];

        var currentSelectedIds = currentSelections.map(function (currentSelection) {
            return currentSelection.value;
        });

        var selectedSkills = [];
        if (currentSelectedIds.contains(0)) {
            selectedSkills = [currentSelections.find(function (currentSelection) {
                return currentSelection.value === 0;
            })];
        } else {
            selectedSkills = currentSelections;
        }
        this.setState({
            selectedSkills: selectedSkills
        });
    },

    canSave: function () {
        var hasSelectedCriteria = true;
        this.state.criteria.forEach(function (criteria) {
            if (criteria.listItemIds.length === 0) {
                hasSelectedCriteria = false;
            }
        });

        return (hasSelectedCriteria && this.state.selectedSkills.length !== 0);

    },

    onUpdate: function () {
        var selectedSkills = this.state.selectedSkills;
        var skills = (selectedSkills.length === 1 && selectedSkills[0].value === 0) ?
            this.state.skillsData.map(function (skill) {
                return skill;
            }) :
            this.state.selectedSkills.map(function (skill) {
                return {skillId: skill.value, name: skill.label};
            });

        // Setting the mandatory assignment option for each skill
        skills.forEach(function (skill) {
            skill.isMandatory = (this.state.skillAssignmentMandatoryOption === 1);
        }, this);


        var criteria = this.state.criteria.map(function (criterionData) {
            return new Skilltron.model.UserDefinedField({
                allowedValues: criterionData.allowedValues,
                fieldId: criterionData.fieldId,
                fieldName: criterionData.fieldName,
                fieldType: criterionData.fieldType,
                fieldValue: criterionData.fieldValue,
                isMandatory: criterionData.isMandatory,
                values: criterionData.listItemIds
            });
        });

        // var preferredField = this.props.userDefinedFields.find(function (field) {
        //     return field.fieldId === this.state.preferredUserDefinedFieldId;
        // }, this);
        // preferredField.values = this.state.preferredUserDefinedFieldValues.map(function (userDefinedFieldValue) {
        //     return userDefinedFieldValue.value;
        // });

        var updatedData = {
            mappingId: this.props.mappingToManipulate.mappingId,
            defaultSkills: skills,
            qualifyingFields: criteria
        };

        this.props.onUpdate(updatedData);
    }

});
