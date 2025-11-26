Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.ModuleFiltersRendererMixin = {

    getInitialState: function () {
        return {
            modules: this.props.modules,
            competencyLevels: [],
            selectedModuleTypes: null,
            selectedModuleDateOptions: null,
            selectedModuleTagIds: null,
            selectedSkillIds: null,
            selectedUDFListItemIds: null,
            selectedModuleCompletionStatusIds: [],
            fullyLoadedModuleIds: []
        }
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getCompetencyLevels().then(function (competencyLevels) {
            me.setState({
                competencyLevels: competencyLevels
            });
        });
    },

    renderFilterForModules: function () {
        if (typeof this.getModulesSourceForFiltering !== "function") {
            throw "Consumer must implement getModulesSourceForFiltering";
        }

        var modules = this.getModulesSourceForFiltering();
        var title = typeof this.getTitleForModuleFiltering === "function" ? this.getTitleForModuleFiltering() : null;

        return (
                <SkilltronUI.view.explore.ResultsFilter key={"module-filters"}
                                                        title={title}
                                                        modules={modules} user={this.props.user}
                                                        competencyLevels={this.state.competencyLevels}
                                                        onModuleTypeSelection={this.filterModulesByModuleType}
                                                        onModuleDateOptionSelection={this.filterModulesByDateOption}
                                                        onModuleTagSelection={this.filterModulesByModuleTag}
                                                        onUDFListItemSelection={this.filterModulesByUDFListItem}
                                                        onSkillSelection={this.filterModulesBySkill}
                                                        toIncludeCompletionFilter={true}
                                                        toIncludeLockedModuleFilter={true}
                                                        onCompletionStatusOptionSelection={this.filterModulesByCompletionStatus}
                                                        isSkillListingView={true}
                                                        />
        );
    },

    // FILTER METHOD HANDLERS

    filterModulesByModuleType: function (selectedModuleTypes) {
        this.setState({
            selectedModuleTypes: [].concat(selectedModuleTypes)
        });
    },

    filterModulesByDateOption: function (selectedModuleDateOptions) {
        this.setState({
            selectedModuleDateOptions: [].concat(selectedModuleDateOptions)
        });
    },

    filterModulesByModuleTag: function (selectedModuleTagIds) {
        this.setState({
            selectedModuleTagIds: [].concat(selectedModuleTagIds)
        });
    },

    filterModulesByUDFListItem: function (selectedUDFListItemIds) {
        this.setState({
            selectedUDFListItemIds: [].concat(selectedUDFListItemIds)
        });
    },

    filterModulesBySkill: function (selectedSkillIds) {
        this.setState({
            selectedSkillIds: [].concat(selectedSkillIds)
        });
    },

    filterModulesByCompletionStatus: function (selectedIds) {
        this.setState({
            selectedModuleCompletionStatusIds: selectedIds
        });
    },

    filterSearchResults: function (resultsToFilter) {
        var toReturn = [].concat(resultsToFilter);
        if (this.props.isJourneyMode && !this.props.isMasterJourney) { // Only take un-enrolled modules for Journey mode
            toReturn = toReturn.filter(function (moduleResult) {
                return moduleResult.isEnrolledAlready === false;
            });
        }
        if (!this.state.selectedModuleTypes && !this.state.selectedSkillIds && !this.state.selectedModuleDateOptions &&
            !this.state.selectedUDFListItemIds && !this.state.selectedModuleTagIds && !this.state.selectedModuleCompletionStatusIds) {
            return toReturn;
        }
        if (this.state.selectedModuleTypes && this.state.selectedModuleTypes.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                var matchingModule = this.state.selectedModuleTypes.find(function (selectedModuleType) {
                    return selectedModuleType.moduleType === moduleItem.moduleType &&
                        selectedModuleType.moocPartnerId === moduleItem.moocPartnerId;
                });
                return typeof matchingModule !== "undefined";
            }, this);
        }
        if (this.state.selectedModuleDateOptions && this.state.selectedModuleDateOptions.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                return moduleItem.isDateMonthCovered(this.state.selectedModuleDateOptions);
            }, this);
        }
        if (this.state.selectedUDFListItemIds && this.state.selectedUDFListItemIds.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                return moduleItem.discoverabilityData.areUDFValuesCovered(this.state.selectedUDFListItemIds);
            }, this);
        }
        if (this.state.selectedModuleTagIds && this.state.selectedModuleTagIds.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                return moduleItem.discoverabilityData.areModuleTagsCovered(this.state.selectedModuleTagIds);
            }, this);
        }
        if (this.state.selectedSkillIds && this.state.selectedSkillIds.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                return this.state.selectedSkillIds.contains(moduleItem.skillId);
            }, this);
        }
        if (this.state.selectedModuleCompletionStatusIds && this.state.selectedModuleCompletionStatusIds.length > 0) {
            toReturn = toReturn.filter(function (moduleItem) {
                var moduleState = Skilltron.model.skill.SkillModule.getModuleState(moduleItem, this.props.user);
                if (!moduleItem.isAccessible) {
                    moduleState = 4;
                }
                return this.state.selectedModuleCompletionStatusIds.includes(moduleState);
            }, this);
        }
        return toReturn;
    }

};
