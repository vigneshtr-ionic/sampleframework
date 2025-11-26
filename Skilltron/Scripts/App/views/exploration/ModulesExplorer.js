Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ModulesExplorer = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        modules: React.PropTypes.array,
        onEnrollment: React.PropTypes.func,
        onModuleOpen: React.PropTypes.func,
        viewMode: React.PropTypes.number,
        searchSkillIdFilter: React.PropTypes.number,
        skillFilterName: React.PropTypes.string,
        loadingState: React.PropTypes.number,
        searchText: React.PropTypes.string,
        isJourneyMode: React.PropTypes.bool,
        isMasterJourney: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        addedModuleIdCollection: React.PropTypes.array,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse:React.PropTypes.bool,
        isSkillExplorerView:React.PropTypes.bool,
        isPersonalizedSkillsView: React.PropTypes.bool,
        hideSearchText: React.PropTypes.bool,
        updateSelectedFilter: React.PropTypes.func,
        isTrainerSearchView: React.PropTypes.bool,
        selectedFilters: React.PropTypes.object,
        onSearchComplete: React.PropTypes.func,
        isLearnerSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            modules: [],
            onEnrollment: Utils.emptyFn,
            onModuleOpen: Utils.emptyFn,
            viewMode: 1, // 1 - Module Recommendations, 2 - Module Search Results,
            searchSkillIdFilter: 0,
            skillFilterName: "",
            loadingState: 1,
            searchText: "",
            isJourneyMode: false,
            isMasterJourney: false,
            toBeAddedButtonLabel: "",
            alreadyAddedButtonLabel: "",
            addedModuleIdCollection: [],
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            isSkillExplorerView: false,
            isPersonalizedSkillsView: false,
            hideSearchText: false,
            updateSelectedFilter: Utils.emptyFn,
            isTrainerSearchView: false,
            selectedFilters: {},
            onSearchComplete: Utils.emptyFn,
            isLearnerSearchView: false
        };
    },

    getInitialState: function () {
        const { isTrainerSearchView, selectedFilters } = this.props;
        const { selectedModuleTypes = null, selectedModuleDateOptions = null, selectedModuleTagIds = null, selectedSkillIds = null, selectedReleventFilters = [], selectedUDFListItemIds = null } = selectedFilters;
        return {
            modules: this.props.modules,
            competencyLevels: [],
            shownResultsCount: Math.min(50, this.props.modules.length),
            selectedModuleTypes: isTrainerSearchView ? selectedModuleTypes : null,
            selectedModuleDateOptions: isTrainerSearchView ? selectedModuleDateOptions : null,
            selectedModuleTagIds: isTrainerSearchView ? selectedModuleTagIds : null,
            selectedSkillIds: isTrainerSearchView ? selectedSkillIds : null,
            selectedUDFListItemIds: isTrainerSearchView ? selectedUDFListItemIds : null,
            fullyLoadedModuleIds: [],
            selectedReleventFilters: isTrainerSearchView ? selectedReleventFilters : []
        }
    },

    componentDidMount: function () {
        this.updateFilters();
        this.getModulesDescription();
        Skilltron.app.StaticDataHelper.getCompetencyLevels().then(competencyLevels => {
            this.setState({
                competencyLevels: competencyLevels
            });
        })
    },
    
    updateFilters () {
        const { selectedModuleTypes, selectedModuleDateOptions, selectedModuleTagIds, selectedSkillIds, selectedReleventFilters, selectedUDFListItemIds } = this.state;
        const { isTrainerSearchView, updateSelectedFilter } = this.props;
        isTrainerSearchView && updateSelectedFilter({
            selectedModuleTypes,
            selectedModuleDateOptions,
            selectedModuleTagIds,
            selectedSkillIds,
            selectedReleventFilters,
            selectedUDFListItemIds
        })
    },

    getModulesDescription: function () {
        if (this.props.viewMode === 2) {
            var modules = this.state.modules;
            var filteredResults = this.filterSearchResults(modules);
            var modulesTobeLoaded = filteredResults.slice(0, this.state.shownResultsCount);
            var partiallyLoadedModules = modulesTobeLoaded.filter(function (module) {
                return !this.state.fullyLoadedModuleIds.contains(module.moduleId);

            }, this);
            var moduleIds = partiallyLoadedModules.map(function (module) {
                return module.moduleId;
            });
            if (moduleIds.length > 0) {
                var me = this;
                var getSearchResultsDescriptionOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesDescription"),
                    parameterString: JSON.stringify(moduleIds),
                    callback: function (responseText) {
                        var searchResults = JSON.parse(responseText),
                            fullyLoadedModuleIds = [].concat(me.state.fullyLoadedModuleIds);
                        modules.forEach(function (module) {
                            var moduleDescription = searchResults.find(function (result) {
                                return result.moduleId === module.moduleId;
                            });
                            if (moduleDescription) {
                                fullyLoadedModuleIds.push(moduleDescription.moduleId);
                                module.description = moduleDescription.description;
                            }
                        });
                        me.setState({
                            fullyLoadedModuleIds: fullyLoadedModuleIds,
                            modules: modules
                        });
                    }
                });
                getSearchResultsDescriptionOperation.submitRequest();
            }
        }
    },

    render: function () {
        var toRender = "";
        switch (this.props.viewMode) {
            case 1:
                toRender = this.renderRecommendations();
                break;
            case 2:
                toRender = this.renderSearchResults();
                break;
        }

        return toRender;
    },

    renderSearchResults: function () {
        var filteredResults = this.filterSearchResults(this.state.modules);
        var moduleIds = filteredResults.map(function (m) {
            return m.moduleId;
        });
        /*var modulesInMySkills = [], modulesInNewSkills = [];
        filteredResults.forEach(function (module) {
            if (module.isEnrolledInSkill === true) {
                modulesInMySkills.push(module);
            } else {
                modulesInNewSkills.push(module);
            }
        });

        var modulesResultsHeading = "", newSkillsHeading = "";
        if (this.props.searchSkillIdFilter === 0 || this.props.searchSkillIdFilter === -1) { // All Skills or Enrolled Skills
            modulesResultsHeading = S.getLocaleText("exploreView.searchResults.headings.mySkillResults")
                .format(modulesInMySkills.length);
            newSkillsHeading = S.getLocaleText("exploreView.searchResults.headings.newSkillResults")
                .format(modulesInNewSkills.length);
        } else {
            modulesResultsHeading = "{0} ({1})".format(S.getLocaleText("common.modules"), modulesInMySkills.length);
        }*/

        var matchingResultsHeading = "", moduleTerm =
            filteredResults.length === 1 ? S.getLocaleText("common.module") : S.getLocaleText("common.modules");
        if (this.props.searchText) {
            matchingResultsHeading = (
                <div className="module-heading">
                    {this.state.shownResultsCount === filteredResults.length ?
                        S.getLocaleText("exploreView.searchResults.matchesHeading").format(filteredResults.length, moduleTerm) :
                        S.getLocaleText("exploreView.searchResults.pagedMatchesHeading")
                            .format(this.state.shownResultsCount, filteredResults.length, moduleTerm)
                    }
                    {!this.props.hideSearchText && <span className="search-text">{' "{0}"'.format(this.props.searchText)}</span>}
                </div>);
        } else {
            matchingResultsHeading = (
                <div className="module-heading">
                    {S.getLocaleText("exploreView.searchResults.availableModulesHeading")}
                    <span className="search-text"> {this.props.skillFilterName}</span>
                </div>);
        }

        return (
            <div className="modules-container search-results">
                <div className="recommended-modules col-xs-12">
                    {!this.props.isJourneyMode ? matchingResultsHeading : ""}
                    <div className="search-filter-facets-container col-xs-3">
                        <Scrollbars>
                            <SkilltronUI.view.explore.ResultsFilter key={"search-results-filter"}
                                                                    modules={this.props.modules} user={this.props.user}
                                                                    competencyLevels={this.state.competencyLevels}
                                                                    onModuleTypeSelection={this.filterModulesByModuleType}
                                                                    onModuleDateOptionSelection={this.filterModulesByDateOption}
                                                                    onModuleTagSelection={this.filterModulesByModuleTag}
                                                                    onUDFListItemSelection={this.filterModulesByUDFListItem}
                                                                    toIncludeRelavanceFilter={this.props.includeFiltersInResponse}
                                                                    onReleventFilterSelection={this.filterReleventItem}
                                                                    onSkillSelection={this.filterModulesBySkill}
                                                                    selectedFilters={this.props.selectedFilters}
                                                                    isTrainerSearchView={this.props.isTrainerSearchView}/>
                        </Scrollbars>
                    </div>
                    <div className="col-xs-9 module-search-results-container">
                            {
                                filteredResults.length === 0 ? "" :
                                    <SkilltronUI.view.explore.ExploreModuleListing
                                        ctrCls={"col-xs-12 all-module-results"}
                                        showSkillInfo={true}
                                        isInResultsMode={true}
                                        onEnrollment={this.handleEnrollment}
                                        onModuleOpen={this.props.onModuleOpen}
                                        modules={filteredResults}
                                        listHeading={""}
                                        isJourneyMode={this.props.isJourneyMode}
                                        toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                        alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                        addedModuleIdCollection={this.props.addedModuleIdCollection}
                                        // rowsToShow={2}
                                        onLoadMoreResults={this.updateResultsHeading}
                                        recordsToShow={50}
                                        key={moduleIds.join("-")}
                                        userContext={this.props.userContext}
                                        toAllowActivitySelection={this.props.toAllowActivitySelection}
                                        includeFiltersInResponse={this.props.includeFiltersInResponse}
                                        user={this.props.user}
                                        isLearnerSearchView={this.props.isLearnerSearchView}/>
                            }
                            {
                                /*modulesInNewSkills.length === 0 ? "" :
                                    <SkilltronUI.view.explore.ExploreModuleListing ctrCls={"col-xs-12"}
                                                                                   showSkillInfo={true}
                                                                                   isInResultsMode={true}
                                                                                   onEnrollment={this.props.onEnrollment}
                                                                                   onModuleOpen={this.props.onModuleOpen}
                                                                                   modules={modulesInNewSkills}
                                                                                   listHeading={newSkillsHeading}
                                                                                   isJourneyMode={this.props.isJourneyMode}
                                                                                   toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                                                                   alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                                                                   addedModuleIdCollection={this.props.addedModuleIdCollection}
                                                                                   rowsToShow={2}
                                                                                   user={this.props.user}/>*/
                            }
                    </div>
                </div>
            </div>);
    },

    renderRecommendations: function () {
        var skillGroupsToRender = "",
            filteredResults = this.filterSearchResults(this.props.modules);
        if (filteredResults.length > 0) {
            var skillGroups = filteredResults.groupBy(function (item) {
                return item.skillName;
            });
            skillGroupsToRender = (
                //{/*<div className="recommended-modules col-xs-12">*/}
                skillGroups.map(function (skillGroup) {
                    var skillName = JSON.parse(skillGroup.key);
                    return (
                        <SkilltronUI.view.explore.ExploreModuleListing
                            modules={skillGroup.values} key={skillName}
                            skillName={skillName}
                            onEnrollment={this.handleEnrollment}
                            onModuleOpen={this.props.onModuleOpen}
                            isJourneyMode={this.props.isJourneyMode}
                            toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                            alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                            addedModuleIdCollection={this.props.addedModuleIdCollection}
                            listHeading={S.getLocaleText("exploreView.recommendations.availableModulesHeading")}
                            user={this.props.user}
                            userContext={this.props.userContext}/>);
                }, this));
            //{/*</div>);*/}
        }

        var modulesCls = "col-xs-12", resultsFilter = "";
        if (this.props.isJourneyMode === true) {
            resultsFilter = (
                <SkilltronUI.view.explore.ResultsFilter ctrCls={"col-xs-3"}
                                                        key={"recommended-modules-filter-" + this.props.modules.length}
                                                        modules={this.props.modules} user={this.props.user}
                                                        onModuleTypeSelection={this.filterModulesByModuleType}
                                                        onModuleDateOptionSelection={this.filterModulesByDateOption}
                                                        onModuleTagSelection={this.filterModulesByModuleTag}
                                                        onSkillSelection={this.filterModulesBySkill}/>);
            modulesCls = "col-xs-9";
        }
        var toRender = (
            <div className="modules-container recommendations">
                <div className="recommended-modules col-xs-12">
                    {resultsFilter}
                    <div className={modulesCls}>
                        {this.props.isJourneyMode === true && this.props.loadingState !== this.loadingStates.FETCHING ? "" :
                            <SkilltronUI.view.explore.ExploreModuleListing
                                ctrCls="recommended-modules-under-all-skills"
                                showSkillInfo={true}
                                onEnrollment={this.handleEnrollment}
                                onModuleOpen={this.props.onModuleOpen}
                                modules={filteredResults}
                                isJourneyMode={this.props.isJourneyMode}
                                toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                addedModuleIdCollection={this.props.addedModuleIdCollection}
                                loadingState={this.props.loadingState}
                                listHeading={S.getLocaleText("exploreView.recommendations.recommendedModules")}
                                user={this.props.user}
                                userContext={this.props.userContext}/>
                        }
                        {/*<SkilltronUI.view.explore.ExploreModuleListing
                                showSkillInfo={true}
                                modules={this.state.moduleData.peerModules}
                                listHeading={S.getLocaleText("exploreView.recommendations.peerModules")}
                                user={this.props.user}/>
                            <SkilltronUI.view.explore.ExploreModuleListing
                                showSkillInfo={true}
                                modules={this.state.moduleData.otherTrendingModules}
                                listHeading={S.getLocaleText("exploreView.recommendations.otherTrendingModules")}
                                user={this.props.user}/>*/}
                        {this.props.loadingState === this.loadingStates.FETCHING ? null : skillGroupsToRender}
                    </div>
                </div>
            </div>
        );
        return toRender;
    },

    handleEnrollment: function (moduleData) {
        if (this.props.isPersonalizedSkillsView) {
            Skilltron.app.AppHelper.fire("corporateflow:enrolledToModule", moduleData);
        }
        this.props.onEnrollment(moduleData);
    },

    updateResultsHeading: function (latestRowNumber, loadedResultsCount) {
        this.setState({
            shownResultsCount: loadedResultsCount
        }, function () {
            this.getModulesDescription();
        });
    },

    // FILTER METHOD HANDLERS

    filterModulesByModuleType: function (selectedModuleTypes) {
        this.setState({
            selectedModuleTypes: [].concat(selectedModuleTypes)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            }, function () {
                this.getModulesDescription();
            });
        });
    },

    filterModulesByDateOption: function (selectedModuleDateOptions) {
        this.setState({
            selectedModuleDateOptions: [].concat(selectedModuleDateOptions)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            }, function () {
                this.getModulesDescription();
            });
        });
    },

    filterModulesByModuleTag: function (selectedModuleTagIds) {
        this.setState({
            selectedModuleTagIds: [].concat(selectedModuleTagIds)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            }, function () {
                this.getModulesDescription();
            });
        });
    },

    filterModulesByUDFListItem: function (selectedUDFListItemIds) {
        this.setState({
            selectedUDFListItemIds: [].concat(selectedUDFListItemIds)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            }, function () {
                this.getModulesDescription();
            });
        });
    },

    filterReleventItem: function (selectedReleventFilter) {
        this.setState({
            selectedReleventFilters: [].concat(selectedReleventFilter)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            });
        });
    },

    filterModulesBySkill: function (selectedSkillIds) {
        this.setState({
            selectedSkillIds: [].concat(selectedSkillIds)
        }, function () {
            this.updateFilters();
            this.setState({
                shownResultsCount: this.getLatestAvailableResultsCount()
            }, function () {
                this.getModulesDescription();
            });
        });
    },

    getLatestAvailableResultsCount: function () {
        var filteredResults = this.filterSearchResults(this.props.modules);
        this.props.onSearchComplete(filteredResults.length);
        return Math.min(50, filteredResults.length);
    },

    isCreatedByCurrentUser: function (moduleItem) {
        return this.props.user.userId === moduleItem.authorUserId
    },

    filterSearchResults: function (resultsToFilter) {
        var toReturn = [].concat(resultsToFilter);
        if (this.state.selectedReleventFilters.length > 0 && this.state.selectedReleventFilters.length !== 2) {
            toReturn = toReturn.filter(function (moduleItem) {
                return this.state.selectedReleventFilters.find(function (releventFilter) {
                    return releventFilter.value === -1 ? !this.isCreatedByCurrentUser(moduleItem) : this.isCreatedByCurrentUser(moduleItem)
                }, this);
            }, this);
            return toReturn;
        }
        if (this.props.isJourneyMode && !this.props.isMasterJourney) { // Only take un-enrolled modules for Journey mode
            toReturn = toReturn.filter(function (moduleResult) {
                return moduleResult.isEnrolledAlready === false;
            });
        }
        if (!this.state.selectedModuleTypes && !this.state.selectedSkillIds && !this.state.selectedModuleDateOptions &&
            !this.state.selectedUDFListItemIds && !this.state.selectedModuleTagIds) {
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
        return toReturn;
    },

    loadingStates: {
        FETCHING: 0,
        FETCHED_AND_AVAILABLE: 1
    }

});
