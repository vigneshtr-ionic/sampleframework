const { getUdfFilterValues } = require('../../helpers/MySkillsHelper');

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.explore");

SkilltronUI.view.explore.ResultsFilter = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        modules: React.PropTypes.array.isRequired,
        competencyLevels: React.PropTypes.array,
        onModuleTypeSelection: React.PropTypes.func,
        onModuleDateOptionSelection: React.PropTypes.func,
        onUDFListItemSelection: React.PropTypes.func,
        onModuleTagSelection: React.PropTypes.func,
        onSkillSelection: React.PropTypes.func,
        onProgramSelection: React.PropTypes.func,
        onReleventFilterSelection: React.PropTypes.func,
        onProgramOnlySelection: React.PropTypes.func,
        onProgramCategorySelection: React.PropTypes.func,
        selectedProgramIds: React.PropTypes.array,
        skillFacets: React.PropTypes.array,
        programFacets: React.PropTypes.array,
        title: React.PropTypes.string,
        toIncludeRelavanceFilter: React.PropTypes.bool,
        toIncludeCompletionFilter: React.PropTypes.bool,
        toIncludeLockedModuleFilter: React.PropTypes.bool,
        onCompletionStatusOptionSelection: React.PropTypes.func,
        isTrainerSearchView: React.PropTypes.bool,
        selectedFilters: React.PropTypes.object,
        isSkillListingView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            modules: [],
            competencyLevels: [],
            title: null,
            onModuleTypeSelection: Utils.emptyFn,
            onModuleDateOptionSelection: Utils.emptyFn,
            onModuleTagSelection: Utils.emptyFn,
            onUDFListItemSelection: Utils.emptyFn,
            onSkillSelection: Utils.emptyFn,
            onProgramSelection: Utils.emptyFn,
            onReleventFilterSelection: Utils.emptyFn,
            onProgramOnlySelection: Utils.emptyFn,
            onProgramCategorySelection: Utils.emptyFn,
            selectedProgramIds: null,
            skillFacets: [],
            programFacets: [],
            toIncludeRelavanceFilter: false,
            toIncludeCompletionFilter: false,
            toIncludeLockedModuleFilter: false,
            onCompletionStatusOptionSelection: Utils.emptyFn,
            isTrainerSearchView: false,
            selectedFilters: {},
            isSkillListingView: false
        };
    },

    getInitialState: function () {
        var selectableModuleTypes = [];
        this.getModuleTypeOptions().forEach(function (moduleTypeOption) {
            var count = this.props.modules.filter(function (module) {
                return module.moduleType === moduleTypeOption.moduleType && module.moocPartnerId === moduleTypeOption.moocPartnerId;
            }).length;
            if (count > 0) {
                selectableModuleTypes.push({
                    moduleType: moduleTypeOption.moduleType,
                    moocPartnerId: moduleTypeOption.moocPartnerId
                });
            }
        }, this);

        var selectableUDFListItemIds = [];
        this.getAllUserDefinedFields().forEach(function (field) {
            var listItemsForField = this.getAllFieldValuesForField(field.fieldId);
            listItemsForField.forEach(function (listItem) {
                selectableUDFListItemIds.push({listItemId: listItem.listItemId, fieldId: listItem.fieldId});
            });
        }, this);

        return {
            /*selectedModuleTypes: selectableModuleTypes,
            selectedModuleDateOptions: this.getAllModuleDateOptions().map(function (moduleDateOption) {
                return moduleDateOption;
            }),
            selectedModuleTagIds: this.getAllModuleTags().map(function (tag) {
                return tag.tagId;
            }),
            selectedUDFListItemIds: selectableUDFListItemIds,
            selectedSkillIds: this.getAllSkills().map(function (skill) {
                return skill.skillId;
            }),
            selectedProgramIds: this.props.selectedProgramIds ? [].concat(this.props.selectedProgramIds) :
                this.getAllPrograms().map(function (program) {
                    return program.programId;
                })*/
            selectedModuleTypes: [],
            selectedModuleDateOptions: [],
            selectedModuleTagIds: [],
            selectedUDFListItemIds: [],
            selectedSkillIds: [],
            selectedFilters: this.props.isTrainerSearchView ? this.props.selectedFilters : {},
            selectedProgramIds: this.props.selectedProgramIds ? [].concat(this.props.selectedProgramIds) :
                this.getAllPrograms().map(function (program) {
                    return program.programId;
                }) // Setting this to all programs as this will be used in Skills Exploration.
        }
    },

    // Below method is not needed as, passing a correctly-formed key can address the necessary re-render
    /*componentWillReceiveProps: function (nextProps) {
        if (nextProps.selectedProgramIds && this.state.selectedProgramIds) {
            var isChanged = false;
            if (nextProps.selectedProgramIds.length !== this.state.selectedProgramIds.length) {
                isChanged = true;
            } else {
                for (var i = 0; i < nextProps.selectedProgramIds.length; i++) {
                    if (!this.state.selectedProgramIds.contains(nextProps.selectedProgramIds[i])){
                        isChanged = true;
                        break;
                    }
                }
            }
            if (isChanged) {
                this.setState({
                    selectedProgramIds: [].concat(nextProps.selectedProgramIds)
                });
            }
        }
    },*/


    render: function () {
        const isTrainerSearchView = this.props.isTrainerSearchView;
        var moduleTypeOptions = this.getModuleTypeOptions().map(function (moduleTypeOption) {
            var moduleTypeOptionPicker = function (module) {
                return module.moduleType === moduleTypeOption.moduleType && module.moocPartnerId === moduleTypeOption.moocPartnerId;
            };

            var count = this.props.modules.filter(moduleTypeOptionPicker).length;

            return {
                label: moduleTypeOption.typeName + (count > 0 ? " ({0})".format(count) : ""),
                value: "module-type-{0}-{1}".format(moduleTypeOption.moduleType, moduleTypeOption.moocPartnerId),
                moduleType: moduleTypeOption.moduleType,
                moocPartnerId: moduleTypeOption.moocPartnerId,
                isSelectable: count > 0,
                count: count
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });

        var moduleDateOptions = this.getAllModuleDateOptions().map(function (moduleDateOption) {
            var count = this.props.modules.filter(function (module) {
                var moduleDates = module.getModuleDatesForFilteration();
                var modulesOnDateOption = [];
                if (moduleDates) {
                    modulesOnDateOption = moduleDates.filter(function (moduleDate) {
                        var display = moment(moduleDate).format("MMM YYYY");
                        return display === moduleDateOption;
                    });
                }
                return modulesOnDateOption.length > 0;
            }).length;

            return {
                label: moduleDateOption + (count > 0 ? " ({0})".format(count) : ""),
                value: moduleDateOption,
                isSelectable: count > 0,
                count: count
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });

        var allModuleTags = this.getAllModuleTags(), primaryTags = [], secondaryTags = [];
        allModuleTags.forEach(function (moduleTag) {
            if (moduleTag.isPrimary) {
                primaryTags.push(moduleTag);
            } else {
                secondaryTags.push(moduleTag);
            }
        });
        var moduleTag1Options = this.getModuleTagOptions(primaryTags, true),
            moduleTag2Options = this.getModuleTagOptions(secondaryTags, false);
        var releventFilterOptions = this.getReleventFilterOptions();
        var moduleTag1Filters = null, moduleTag2Filters = null, moduleDateFilters = null, relevanceFilter = null;
        if (moduleTag1Options.length > 0) {
            moduleTag1Filters = (
                <SkilltronUI.util.FilterFacet
                    ctrCls="module-tag1-filters-ctr"
                    titleCtrCls="module-tags"
                    optionCtrCls="module-tag-option"
                    title={S.getLocaleText("exploreView.resultsFilter.tag1Heading")}
                    options={moduleTag1Options}
                    sortByField="count"
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedModuleTagIds, moduleTag1Options) : []}                     
                    onSelectionChange={function (options) {
                        var selectedModuleTagIds = options.map(function (opt) {
                            return opt.value;
                        });
                        this.props.onModuleTagSelection(selectedModuleTagIds);
                    }.bind(this)}
                />);
        }
        if (moduleTag2Options.length > 0) {
            moduleTag2Filters = (
                <SkilltronUI.util.FilterFacet
                    ctrCls="module-tag2-filters-ctr"
                    titleCtrCls="module-tags"
                    optionCtrCls="module-tag-option"
                    title={S.getLocaleText("exploreView.resultsFilter.tag2Heading")}
                    options={moduleTag2Options}
                    sortByField="count"
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedModuleTagIds, moduleTag2Options) : []} 
                    onSelectionChange={function (options) {
                        var selectedModuleTagIds = options.map(function (opt) {
                            return opt.value;
                        });
                        this.props.onModuleTagSelection(selectedModuleTagIds);
                    }.bind(this)}
                />);
        }
        if (moduleDateOptions.length > 0) {
            moduleDateFilters = (
                <SkilltronUI.util.FilterFacet
                    ctrCls="module-date-filters-ctr"
                    titleCtrCls="module-date-options"
                    optionCtrCls="module-date-option"
                    title={S.getLocaleText("exploreView.resultsFilter.moduleDatesHeading")}
                    options={moduleDateOptions}
                    sortByField="count"
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedModuleDateOptions, moduleDateOptions, true) : []} 
                    onSelectionChange={function (options) {
                        var selectedModuleTagDateOptions = options.map(function (opt) {
                            return opt.value;
                        });
                        this.props.onModuleDateOptionSelection(selectedModuleTagDateOptions);
                    }.bind(this)}
                />);
        }
        if (this.props.toIncludeRelavanceFilter) {
            relevanceFilter = <SkilltronUI.util.FilterFacet
                ctrCls="relevent-filters-ctr"
                titleCtrCls="relevent-filter-title"
                optionCtrCls="relevent-filter-option"
                title={S.getLocaleText("exploreView.resultsFilter.relevanceHeading")}
                options={releventFilterOptions}
                selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedReleventFilters, releventFilterOptions) : []}
                sortByField="count"
                sortOrder={Skilltron.model.SortOrder.DESC}
                onSelectionChange={function (option) {
                    this.setState({
                        selectedFilters: {
                            ...this.state.selectedFilters, 
                            selectedReleventFilters: option
                        }
                    })
                    this.props.onReleventFilterSelection(option);
                }.bind(this)}
            />;
        }

        var renderCompletionFilter = "";
        if(this.props.toIncludeCompletionFilter) {
            renderCompletionFilter = <SkilltronUI.util.FilterFacet
                ctrCls="relevent-filters-ctr"
                titleCtrCls="relevent-filter-title"
                optionCtrCls="relevent-filter-option"
                title={S.getLocaleText("personalisedSkillsView.completionStatus")}
                options={this.getModuleCompletionOptions()}
                sortByField="count"
                sortOrder={Skilltron.model.SortOrder.DESC}
                onSelectionChange={function (options) {
                    var values = options.map(function(option){
                        return option.value;
                    })
                    this.props.onCompletionStatusOptionSelection(values);
                }.bind(this)}
            />;
        }

        return (
            <div className={"filter-options-container " + this.props.ctrCls}>
                <div className="filter-heading">{this.props.title || S.getLocaleText("exploreView.resultsFilter.heading")}</div>
                {relevanceFilter}
                {renderCompletionFilter}
                <SkilltronUI.util.FilterFacet
                    ctrCls="module-type-filters-ctr"
                    titleCtrCls="module-types"
                    optionCtrCls="module-type-option"
                    title={S.getLocaleText("exploreView.resultsFilter.moduleSegmentHeading")}
                    options={moduleTypeOptions}
                    sortByField="count"
                    selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedModuleTypes, moduleTypeOptions) : []}                     
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    onSelectionChange={function (options) {
                        var selectedModuleTypes = options.map(function (opt) {
                            return {moduleType: opt.moduleType, moocPartnerId: opt.moocPartnerId, value: opt?.value}
                        });
                        this.props.onModuleTypeSelection(selectedModuleTypes);
                    }.bind(this)}
                />
                {moduleTag1Filters}
                {moduleTag2Filters}
                {moduleDateFilters}
                {this.checkAndRenderSkillOptions()}
                {this.checkAndRenderProgramCategoryOptions()}
                {this.checkAndRenderProgramOnlyOptions()}
                {this.checkAndRenderUDFOptions()}
                {this.checkAndRenderProgramOptions()}
            </div>
        );
    },

    getSelectedOptions (stateValues, options, isCovertNumber = false) {
        stateValues = typeof stateValues == "string" ? stateValues.split(",") : stateValues;
        const values = stateValues?.map(item => item?.value || (isCovertNumber ? item : +item)) || [];
        const selectedOptions = options.filter(option => values.includes(option?.value));
        return selectedOptions;
    },

    getModuleTagOptions: function (moduleTags, isPrimary) {
        if (moduleTags.length === 1 && (isPrimary ? moduleTags[0].tagId === -1 : moduleTags[0].tagId === -2)) {
            return [];
        }

        return moduleTags.map(function (moduleTag) {
            var count = this.props.modules.filter(function (module) {
                var moduleTagsForModule = module.getAllModuleTagsForFilteration().filter(function (tag) {
                    return tag.isPrimary === isPrimary;
                });
                if (moduleTagsForModule.length === 0 && (isPrimary ? moduleTag.tagId === -1 : moduleTag.tagId === -2)) {
                    return true;
                } else {
                    var tagsMatchingModuleTags = moduleTagsForModule.filter(function (tagForModule) {
                        return tagForModule.tagId === moduleTag.tagId;
                    });
                    return tagsMatchingModuleTags.length > 0;
                }
            }).length;

            return {
                label: moduleTag.tagName + (count > 0 ? " ({0})".format(count) : ""),
                value: moduleTag.tagId,
                isSelectable: count > 0,
                count: count
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });
    },

    isCreatedByCurrentUser: function (moduleItem) {
        return this.props.user.userId === moduleItem.authorUserId
    },

    getReleventFilterOptions: function () {
        return this.getReleventFilterData().map(function (releventFilter) {
            var count = 0;
            if (this.props.skillFacets.length > 0) {
                count = releventFilter.value === -1 ? this.props.skillFacets[0].createdByOthersCount : this.props.skillFacets[0].createdByMeCount;
            }
            else if (this.props.programFacets.length > 0) {
                count = releventFilter.value === -1 ? this.props.programFacets[0].createdByOthersCount : this.props.programFacets[0].createdByMeCount;
            }
            else {
                count = this.props.modules.filter(function (moduleItem) {
                    return releventFilter.value === -1 ? !this.isCreatedByCurrentUser(moduleItem) : this.isCreatedByCurrentUser(moduleItem)
                }, this).length;
            }
            return {
                label: releventFilter.label + (count > 0 ? " ({0})".format(count) : ""),
                value: releventFilter.value,
                isSelectable: count > 0,
                count: count
            }
        }, this);
    },

    getReleventFilterData: function () {
        return [{
                    label: S.getLocaleText("exploreView.resultsFilter.relevant.createdByMeLbl"),
                    value: this.props.user.userId
                },
                {
                    label: S.getLocaleText("exploreView.resultsFilter.relevant.createdByOthersLbl"),
                    value: -1
                }];
    },

    checkAndRenderUDFOptions: function () {
        var toRender = [], userDefinedFields = this.getAllUserDefinedFields();
        if (userDefinedFields.length > 0) {
            userDefinedFields.forEach(function (field, i) {
                var fieldValues = this.getAllFieldValuesForField(field.fieldId);
                const canRenderFilter = this.props.isSkillListingView ? fieldValues.length > 0 : fieldValues.length > 1
                if (fieldValues.length === 1 && fieldValues[0].listItemId === 0) {
                    // means that ALL is the only option and is not needed to be shown at all
                } else if (canRenderFilter) {
                    toRender.push(
                        <SkilltronUI.util.FilterFacet
                            key={"udf-{0}".format(i)}
                            ctrCls="module-udf-filters-ctr"
                            titleCtrCls="user-defined-field"
                            optionCtrCls="field-list-item-option"
                            title={S.getLocaleText("exploreView.resultsFilter.targetUDFheading").format(field.fieldName)}
                            options={this.getUDFValuesAsOptions(fieldValues)}
                            ref={"udf-{0}".format(i)}
                            sortByField="count"
                            sortOrder={Skilltron.model.SortOrder.DESC}
                            onSelectionChange={function (options) {
                                var selectedUDFListItems = userDefinedFields
                                    .map(function (field, index) {
                                        if (!this.refs["udf-{0}".format(index)]) {
                                            return [];
                                        }
                                        return this.refs["udf-{0}".format(index)].getSelectedOptions();
                                    }, this)
                                    .reduce(function (allSelectedOptions, selectedOptions) {
                                        return allSelectedOptions.concat(selectedOptions);
                                    }, [])
                                    .map(function (opt) {
                                        return {listItemId: opt.listItemId, fieldId: opt.fieldId}
                                    });
                                this.props.onUDFListItemSelection(selectedUDFListItems);
                            }.bind(this)}
                        />);
                }
            }, this);
        }
        return toRender;
    },

    getUDFValuesAsOptions: function (fieldValues) {
        return fieldValues.map(function (fieldValue) {
            return {
                label: fieldValue.listItemValue + (fieldValue.moduleCount > 0 ? " ({0})".format(fieldValue.moduleCount) : ""),
                value: "{0}-{1}".format(fieldValue.listItemId, fieldValue.fieldId),
                listItemId: fieldValue.listItemId,
                fieldId: fieldValue.fieldId,
                isSelectable: fieldValue.moduleCount > 0,
                count: fieldValue.moduleCount
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });
    },

    checkAndRenderSkillOptions: function () {
        const isTrainerSearchView = this.props.isTrainerSearchView;
        var toRender = [], allSkills = this.getAllSkills(),
            competencyLevels = [].concat(this.props.competencyLevels);
        var parent = this;
        if (competencyLevels.length > 0) {
            competencyLevels.splice(0, 0, {level: 0, levelName: "", associatedSkillId: 0});
            competencyLevels.forEach(function (levelInfo, i) {
                var skills = allSkills.filter(function (skill) {
                    // Second condition is added for Skill filters to work for Mahindra
                    return skill.skillCompetencyLevel === levelInfo.level && levelInfo.associatedSkillId === 0;
                });
                if (skills.length > 0) {
                    skills.sort(this.skillSortfunction);
                    toRender.push(
                        //add facet here
                        <SkilltronUI.util.FilterFacet
                            ctrCls={"skill-filters-ctr skill-filters-ctr-level-{0}".format(levelInfo.level)} key={"level-" + i}
                            titleCtrCls="skills competency-level"
                            optionCtrCls="skill-option"
                            title={"{0} {1}".format(levelInfo.levelName, S.getLocaleText("common.conditionalSkills"))}
                            options={this.getSkillsAsOptions(skills)}
                            ref={"skill-{0}".format(i)}
                            sortByField="count"
                            sortOrder={Skilltron.model.SortOrder.DESC}
                            selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedSkillIds, this.getSkillsAsOptions(skills)) : []}
                            onSelectionChange={function (options) {
                                var selectedSkillIds = competencyLevels
                                    .map(function (level, index) {
                                        if (!this.refs["skill-{0}".format(index)]) {
                                            return [];
                                        }
                                        return this.refs["skill-{0}".format(index)].getSelectedOptions();
                                    }, this)
                                    .reduce(function (allSelectedOptions, selectedOptions) {
                                        return allSelectedOptions.concat(selectedOptions);
                                    }, [])
                                    .map(function (opt) {
                                        return opt.value;
                                    });
                                this.props.onSkillSelection(selectedSkillIds);
                            }.bind(this)}
                        />
                    );
                }
            }, this);
        } else {
            allSkills.sort(this.skillSortfunction);
            toRender.push(
                <SkilltronUI.util.FilterFacet
                    key={"skill-filter"}
                    ctrCls="skill-filters-ctr"
                    titleCtrCls="skills"
                    title={S.getLocaleText("common.skills")}
                    options={this.getSkillsAsOptions(allSkills)}
                    sortByField="count"
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    selectedOptions={isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedSkillIds, this.getSkillsAsOptions(allSkills)) : []}                    
                    onSelectionChange={function (options) {
                        var selectedSkillIds = options.map(function (opt) {
                            return opt.value
                        });
                        this.props.onSkillSelection(selectedSkillIds);
                    }.bind(this)}
                />);
        }
        return toRender;
    },

    checkAndRenderProgramOnlyOptions: function () {
        var toRender = "";
        var title = this.props.user.isPersonalisedSkillEnabled() ? (this.props.isTrainerSearchView ? S.getLocaleText("common.conditionalProgram") : S.getLocaleText("personalisedSkillsView.skillFamily")) : S.getLocaleText("common.programs");
        if (this.props.programFacets.length === 0) {
            toRender = <SkilltronUI.util.FilterFacet
                key={"program-filter"}
                ctrCls="program-filters-ctr"
                titleCtrCls="programs"
                title={title}
                options={this.getProgramOnlyAsOptions()}
                selectedOptions={this.props.isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedProgramIds, this.getProgramOnlyAsOptions()) : []}                    
                sortByField="count"
                sortOrder={Skilltron.model.SortOrder.DESC}
                onSelectionChange={function (options) {
                    var selectedSkillIds = options.map(function (opt) {
                        return opt.value
                    });
                    this.setState({
                        selectedFilters: {
                            ...this.state.selectedFilters, 
                            selectedProgramIds: selectedSkillIds
                        }
                    })
                    this.props.onProgramOnlySelection(selectedSkillIds);
                }.bind(this)}
            />
        }
        return toRender;
    },

    checkAndRenderProgramCategoryOptions: function () {
        var toRender = <SkilltronUI.util.FilterFacet
            key={"program-category-filter"}
            ctrCls="program-category-filters-ctr"
            selectedOptions={this.props.isTrainerSearchView ? this.getSelectedOptions(this.state.selectedFilters?.selectedProgramCategory?.category, this.getProgramCategoryAsOptions()) : []}                    
            titleCtrCls="programs"
            title={S.getLocaleText("exploreView.resultsFilter.categoryFilterLabel").format(this.props.skillFacets.length > 0 ? S.getLocaleText("common.conditionalSkill") : S.getLocaleText("common.conditionalProgram"))}
            options={this.getProgramCategoryAsOptions()}
            sortByField="count"
            sortOrder={Skilltron.model.SortOrder.DESC}
            onSelectionChange={function (options) {
                var selectedSkillIds = options.map(function (opt) {
                    return opt.value
                });
                this.setState({
                    selectedFilters: {
                        ...this.state.selectedFilters, 
                        selectedProgramCategory: {
                            ...this.state.selectedFilters?.selectedProgramCategory?.category || [],
                            category: selectedSkillIds
                        }
                    }
                })
                this.props.onProgramCategorySelection(selectedSkillIds);
            }.bind(this)}
        />
        return toRender;
    },

    skillSortfunction: function (skillA, skillB) {
        var skillNameA = skillA.skillName.toLowerCase(),
            skillNameB = skillB.skillName.toLowerCase();
        return skillNameA < skillNameB ? -1 : skillNameA > skillNameB ? 1 : 0;
    },

    getSkillsAsOptions: function (skills) {
        return skills.map(function (skill) {
            var count = this.props.modules.filter(function (module) {
                return module.skillId === skill.skillId;
            }).length;
            return {
                label: "{0} ({1})".format(skill.skillName, count),
                value: skill.skillId,
                isSelectable: count > 0,
                count: count
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });
    },

    getProgramOnlyAsOptions: function () {
        return this.props.skillFacets.map(function (skill) {
            return {
                label: "{0} ({1})".format(skill.programName, skill.programCount),
                value: skill.programId,
                isSelectable: skill.programCount > 0,
                count: 0
            };
        }, this).filter(function (opt) {
            return opt.isSelectable;
        });
    },

    getProgramCategoryAsOptions: function () {
        var categoryOption = this.props.skillFacets.length > 0 ? this.props.skillFacets : this.props.programFacets;
        return categoryOption.map(function (skill) {
            return {
                label: skill.programCategoryId === 0 ? "{0} ({1})".format(S.getLocaleText("categorizedSkillsView.otherProgramCategoryLabel"), skill.programCategoriesCount) : "{0} ({1})".format(skill.programCategoryName , skill.programCategoriesCount),
                value: skill.programCategoryId,
                isSelectable: skill.programCategoriesCount > 0,
                count: 0
            };
        }, this).filter(function (opt, index, self) {
            return opt.isSelectable && index === self.findIndex(function (currentOpt) {
                return currentOpt.value === opt.value
            });
        });
    },

    checkAndRenderProgramOptions: function () {
        var toRender = [], allPrograms = this.getAllPrograms(true),
            programCategories = this.props.modules.length > 0 ? [].concat(this.props.modules[0].getProgramCategories()) : [];
        if (programCategories.length > 0) {
            programCategories.splice(0, 0, {categoryId: 0, categoryName: ""});
            programCategories.forEach(function (programCategory, i) {
                var programsUnderCategory = allPrograms.filter(function (program) {
                    return program.programCategoryId === programCategory.categoryId;
                });
                if (programsUnderCategory.length > 0) {
                    programsUnderCategory.sort(this.programSortfunction);
                    var programOptions = this.getProgramsAsOptions(programsUnderCategory);
                    var selectedProgramOptions = programOptions.filter(function (opt) {
                        return (this.props.selectedProgramIds || []).indexOf(opt.value) > -1
                    }, this);
                    toRender.push(
                        <SkilltronUI.util.FilterFacet
                            ctrCls={"program-filters-ctr-category-{0}".format(programCategory.categoryId)}
                            key={"category-" + i}
                            titleCtrCls="programs competency-level"
                            optionCtrCls="program-option"
                            title={"{0} {1}".format(programCategory.categoryName, S.getLocaleText("common.programs"))}
                            options={programOptions}
                            selectedOptions={selectedProgramOptions}
                            ref={"program-{0}".format(i)}
                            sortByField="count"
                            sortOrder={Skilltron.model.SortOrder.DESC}
                            onSelectionChange={function (options) {
                                var selectedProgramIds = programCategories
                                    .map(function (programCat, index) {
                                        if (!this.refs["program-{0}".format(index)]) {
                                            return [];
                                        }
                                        return this.refs["program-{0}".format(index)].getSelectedOptions();
                                    }, this)
                                    .reduce(function (allSelectedOptions, selectedOptions) {
                                        return allSelectedOptions.concat(selectedOptions);
                                    }, [])
                                    .map(function (opt) {
                                        return opt.value;
                                    });
                                this.props.onProgramSelection(selectedProgramIds);
                            }.bind(this)}
                        />);
                }
            }, this);
        } else {
            allPrograms.sort(this.programSortfunction);
            var programOptions = this.getProgramsAsOptions(allPrograms);
            var selectedProgramOptions = programOptions.filter(function (opt) {
                return (this.props.selectedProgramIds || []).indexOf(opt.value) > -1
            }, this);
            toRender.push(
                <SkilltronUI.util.FilterFacet
                    key={"program-filter"}
                    ctrCls="program-filters-ctr"
                    title={S.getLocaleText("common.conditionalPrograms")}
                    titleCtrCls="programs"
                    optionCtrCls="program-option"
                    options={programOptions}
                    selectedOptions={selectedProgramOptions}
                    sortByField="count"
                    sortOrder={Skilltron.model.SortOrder.DESC}
                    onSelectionChange={function (options) {
                        var selectedProgramIds = options.map(function (opt) {
                            return opt.value
                        });
                        this.props.onProgramSelection(selectedProgramIds);
                    }.bind(this)}
                />);
        }
        return toRender;
    },

    programSortfunction: function (programA, programB) {
        var programNameA = programA.programName.toLowerCase(),
            programNameB = programB.programName.toLowerCase();
        return programNameA < programNameB ? -1 : programNameA > programNameB ? 1 : 0;
    },

    getProgramsAsOptions: function (programs) {
        return programs.map(function (program) {
            var count = this.props.modules.filter(function (module) {
                return module.programId === program.programId;
            }).length;
            return {
                label: "{0} ({1})".format(program.programName, count > 0 ? count : ""),
                value: program.programId,
                count: count
            };
        }, this);
    },

    renderReverseFilter: function (selectionTypeId, handler) {
        return <div className={"reverse-filter"}
                    onClick={this.reverseFilterClick.bind(this, selectionTypeId, handler)}>{"(Only)"}</div>;
    },

    reverseFilterClick: function (selectionTypeId, handler, e) {
        e.stopPropagation();
        handler(selectionTypeId);
    },

    getModuleTypeOptions: function () {
        var moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        moduleTypes.forEach(function (m) {
            m.moocPartnerId = 0;
        });
        this.props.modules.forEach(function (module) {
            if (module.moocPartnerId) {
                var existingModuleType = moduleTypes.find(function (type) {
                    return type.moduleType === module.moduleType && type.moocPartnerId === module.moocPartnerId;
                });
                if (!existingModuleType) {
                    moduleTypes.push({
                        moduleType: module.moduleType,
                        typeName: module.moocCourseProviderName,
                        moocPartnerId: module.moocPartnerId
                    });
                }
            }
        });
        /*moduleTypes.findAndRemove(function (moduleTypeOption) { // MOOC will be listed separately
            return moduleTypeOption.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC
        });*/
        return moduleTypes;
    },

    getAllSkills: function () {
        var skillIds = [], skills = [];
        this.props.modules.forEach(function (moduleItem) {
            if (!skillIds.contains(moduleItem.skillId)) {
                skillIds.push(moduleItem.skillId);
                skills.push({
                    skillId: moduleItem.skillId,
                    skillName: moduleItem.skillName || moduleItem.name,
                    skillCompetencyLevel: moduleItem.skillCompetencyLevel
                });
            }
        });
        return skills;
    },

    getAllUserDefinedFields: function () {
        var udfValues=[];
        if (this.props.modules.length > 0) {
            if(this.props.isSkillListingView)
                udfValues = getUdfFilterValues(this.props.modules)
            else{
                udfValues = this.props.modules[0].getAllUserDefinedFieldsForFilteration();
            } 
        }
        var fieldIds = [], fields = [];
        if (udfValues && udfValues.length > 0) {
            udfValues.forEach(function (udfValue) {
                if (!fieldIds.contains(udfValue.fieldId)) {
                    fieldIds.push(udfValue.fieldId);
                    fields.push({
                        fieldId: udfValue.fieldId,
                        fieldName: udfValue.fieldName
                    });
                }
            });
            if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
                fields = this.reOrderUdfFields(fields);
            }
        }
        return fields;
    },

    reOrderUdfFields: function (udfList) {
        var orderedUdfList = [];
        var mnmOrder = [7, 10, 9, 12, 2, 6, 3];
        mnmOrder.forEach(function (orderId) {
            udfList.forEach(function (udf) {
                if (udf.fieldId === orderId) {
                    orderedUdfList.push(udf);
                }
            });
        });
        return orderedUdfList;
    },

    getAllFieldValuesForField: function (fieldId) {
        var listItems = [];
        this.props.modules.forEach(function (moduleItem) {
            var udfValues = moduleItem.getAllUserDefinedFieldsForFilteration();
            var udfValuesForField = udfValues.filter(function (udfValue) {
                return udfValue.fieldId === fieldId;
            });
            udfValuesForField.forEach(function (udfValueForField) {
                // check if this udfValueForField has been counted already
                var listItem = listItems.find(function (existingListItem) {
                    return existingListItem.listItemId === udfValueForField.listItemId;
                });

                if (!listItem) {
                    listItems.push({
                        fieldId: fieldId,
                        listItemId: udfValueForField.listItemId,
                        listItemValue: udfValueForField.listItemId === 0 ? "All" : udfValueForField.listItemValue,
                        moduleCount: 1
                    });
                } else {
                    listItem.moduleCount += 1;
                }
            });
        });
        return listItems;
    },

    getAllPrograms: function (toSort) {
        var programIds = [], programs = [];
        this.props.modules.forEach(function (moduleItem) {
            if (!programIds.contains(moduleItem.programId)) {
                programIds.push(moduleItem.programId);
                programs.push({
                    programId: moduleItem.programId,
                    programName: moduleItem.programName,
                    programCategoryId: moduleItem.programCategoryId
                });
            }
        });

        // No need sorting by selected-first
        /*if (toSort) {
            var me = this;
            programs.sort(function (programA, programB) {
                var isFirstExpanded = me.state.selectedProgramIds.contains(programA.programId),
                    isNextExpanded = me.state.selectedProgramIds.contains(programB.programId);
                if (isFirstExpanded && !isNextExpanded) {
                    return -1;
                }
                if (isNextExpanded && !isFirstExpanded) {
                    return 1;
                }

                var programNameA = programA.programName.toLowerCase(),
                    programNameB = programB.programName.toLowerCase();
                // console.log("programNameA = {0}; programNameB = {1}".format(programNameA, programNameB));
                return programNameA < programNameB ? -1 : programNameA > programNameB ? 1 : 0;
            });
        }*/

        return programs;
    },

    getAllModuleTags: function () {
        var visitedTagIds = [0], tags = [
            {
                tagId: -1,
                tagName: "None",
                isPrimary: true
            },
            {
                tagId: -2,
                tagName: "None",
                isPrimary: false
            }
        ];
        this.props.modules.forEach(function (moduleItem) {
            var moduleTags = moduleItem.getAllModuleTagsForFilteration();
            moduleTags.forEach(function (moduleTag) {
                if (!visitedTagIds.contains(moduleTag.tagId)) {
                    visitedTagIds.push(moduleTag.tagId);
                    tags.push({
                        tagId: moduleTag.tagId,
                        tagName: moduleTag.tagName,
                        isPrimary: moduleTag.isPrimary
                    });
                }
            });
        });
        return tags;
    },

    getAllModuleDateOptions: function () {
        var moduleDateOptions = [];
        this.props.modules.forEach(function (moduleItem) {
            var moduleDates = moduleItem.getModuleDatesForFilteration();
            if (moduleDates) {
                moduleDates.forEach(function (moduleDate) {
                    var display = moment(moduleDate).format("MMM YYYY");
                    if (!moduleDateOptions.contains(display)) {
                        moduleDateOptions.push(display);
                    }
                });
            }
        });
        return moduleDateOptions;
    },

    getModuleCompletionOptions: function () {
        var filtersBasedOnModuleState = [], modules = this.props.modules;
        modules.forEach(function (module) {
            var currentModuleStatus = Skilltron.model.skill.SkillModule.getModuleState(module, this.props.user);
            var isAccessible = module.isAccessible;
            if (!isAccessible && this.props.toIncludeLockedModuleFilter) {
                var optionIndex = filtersBasedOnModuleState.findIndex(function (item) {
                    return item.value === 4; //FOR LOCKED MODULES
                });
                if (optionIndex === -1) {
                    filtersBasedOnModuleState.push({
                        label: S.getLocaleText("personalisedSkillsView.lockedModulesLabel"),
                        value: 4,
                        isSelectable: true,
                        count: 1
                    });
                }
                else {
                    filtersBasedOnModuleState[optionIndex].count += 1;
                }
            }
            else if(currentModuleStatus === Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.NOT_STARTED) {
                var optionIndex = filtersBasedOnModuleState.findIndex(function(filterOption) {
                    return filterOption.value ===  Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.NOT_STARTED;
                });
                if(optionIndex === -1) {
                    filtersBasedOnModuleState.push({
                        label: S.getLocaleText("personalisedSkillsView.notStarted"),
                        value: Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.NOT_STARTED,
                        isSelectable: true,
                        count: 1
                    });
                }
                else {
                    filtersBasedOnModuleState[optionIndex].count += 1;
                }
            }
            else if(currentModuleStatus === Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.IN_PROGRESS) {
                var optionIndex = filtersBasedOnModuleState.findIndex(function(filterOption) {
                    return filterOption.value ===  Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.IN_PROGRESS;
                });
                if(optionIndex === -1) {
                    filtersBasedOnModuleState.push({
                        label: S.getLocaleText("personalisedSkillsView.inProgress"),
                        value: Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.IN_PROGRESS,
                        isSelectable: true,
                        count: 1
                    });
                }
                else {
                    filtersBasedOnModuleState[optionIndex].count += 1;
                }
            }
            else if(currentModuleStatus === Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.COMPLETED) {
                var optionIndex = filtersBasedOnModuleState.findIndex(function(filterOption) {
                    return filterOption.value ===  Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.COMPLETED;
                });
                if(optionIndex === -1) {
                    filtersBasedOnModuleState.push({
                        label: S.getLocaleText("personalisedSkillsView.completed"),
                        value: Skilltron.model.skill.SkillModule.moduleStatesFilterTypes.COMPLETED,
                        isSelectable: true,
                        count: 1
                    });
                }
                else {
                    filtersBasedOnModuleState[optionIndex].count += 1;
                }
            }
        },this);

        filtersBasedOnModuleState.forEach(function(filterOption){
            filterOption.label = filterOption.label + " ({0})".format(filterOption.count);
        });

        return filtersBasedOnModuleState;
    }

});
