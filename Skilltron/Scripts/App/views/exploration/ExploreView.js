Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ExploreView = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        isJourneyMode: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        addedModuleIdCollection: React.PropTypes.array,
        filteredResultsForJourney: React.PropTypes.func,
        isMasterView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isJourneyMode: false,
            isApprovalMode: false,
            toBeAddedButtonLabel: "",
            alreadyAddedButtonLabel: "",
            addedModuleIdCollection: [],
            isMasterView: false
        };
    },

    getInitialState: function () {
        return {
            mySkills: [],
            skillIdFilter: 0, // 0 - all skills, -1 - my enrolled skills, else - skillId
            searchText: "",
            searchResults: null,
            loadingState: this.loadingStates.FETCHING,
            moduleData: Skilltron.model.skill.SkillModule.getLoadingStateMockData(),
            isSearchInProgress: false/*,
            selectedModuleTypes: null,
            selectedMoocPartnerIds: null,
            selectedSkillIds: null*/
        }
    },

    componentDidMount: function () {
        var me = this;
        var serviceUrl = (this.props.isMasterView) ? Skilltron.app.AppHelper.getServerUrl("api/module/getSkillMasterModules") : Skilltron.app.AppHelper.getServerUrl("api/module/getModulesForExploration/-1/0");
        var getRecommendationOperation = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            parameterString: JSON.stringify({
                skillId: this.state.skillIdFilter,
                isJourneyMode: this.props.isJourneyMode,
                stringParameter: this.state.searchText.trim()
            }),
            loggingEnabled: this.props.user.isLoggingEnabled(),
            logSender: "ExploreView",
            userName: this.props.user.userName,
            dbPointer: this.props.user.dbPointer,
            callback: function (responseText) {
                var modulesToExplore = JSON.parse(responseText);
                modulesToExplore.recommendedModules = modulesToExplore.recommendedModules.map(function (module) {
                    return new Skilltron.model.skill.SkillModule(module);
                });
                if (me.props.isJourneyMode && me.props.filteredResultsForJourney) {
                    modulesToExplore.recommendedModules = me.props.filteredResultsForJourney(modulesToExplore.recommendedModules);
                }
                modulesToExplore.recommendedModules.shuffle();
                me.setState({
                    moduleData: modulesToExplore,
                    loadingState: me.loadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getRecommendationOperation.submitRequest();

        var methodName = (this.props.isMasterView) ? "getSkillsForSkillMaster" : "getSkillsForLearner";
        var getSkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/{0}/0".format(methodName)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var SkillsData = JSON.parse(responseText);
                var mySkills = SkillsData.map(function (skillData) {
                    return new Skilltron.model.Skill(skillData);
                });

                me.setState({
                    mySkills: mySkills
                });
            }
        });
        getSkillsOperation.submitRequest();
    },

    render: function () {
        var clearSearchButton = "", formKey = 0;
        if (this.state.searchResults !== null) {
            formKey = this.state.searchResults.length;
            clearSearchButton = (
                <div className={"clear-search"} onClick={this.clearSearch}>
                    <AppIcon iconCls="icon-close-delete"/>
                </div>);
        }

        var searchBtn = !this.state.isSearchInProgress ?
            <AppButton buttonCls="search-button" buttonLabel={"exploreView.searchButtonLabel"}
                       clickHandler={this.triggerSearch} disabled={!this.isValidSearch()}/> :
            <div className={"spinner-container"}>
                <div className="loading-spinner enabled-status"/>
            </div>;

        var ctrCls = "recommended-module-container position-relative " + this.props.ctrCls;
        if (this.state.loadingState === this.loadingStates.FETCHING) {
            ctrCls += " loading-view";
        }
        var prioritySkillNames = [];
        if (this.state.mySkills.length > 0 && (this.props.isJourneyMode && !this.props.isApprovalMode)) {
            this.state.mySkills.forEach(function (skill) {
                if (!prioritySkillNames.contains(skill.name) && skill.competencyLevel === 1) {
                    prioritySkillNames.push(skill.name);
                }
            });
        }

        var placeHolderKey = "exploreView.{0}".format(this.props.user.isArtifactSearchEnabled() ? "searchArtifactInputPlaceHolder" : "searchInputPlaceHolder");
        var placeHolderText = (this.props.isJourneyMode) ? S.getLocaleText("exploreView.searchResults.journeySearchMsg") : S.getLocaleText(placeHolderKey);
        return (
            <div className={ctrCls}>
                <div className={"banner-container"}>
                    <div className={"form-container"}>
                        <form className="search-form" onSubmit={this.triggerSearch} key={formKey}>
                            <div className="search-container">
                                {this.renderSkillsDropdown()}
                                <input type="text"
                                       placeholder={placeHolderText}
                                       title={placeHolderText}
                                       className="search-input"
                                       onChange={this.setSearchText}
                                       value={this.state.searchText}/>
                                {clearSearchButton}
                                {searchBtn}
                            </div>
                        </form>
                    </div>
                </div>
                {(((this.props.isJourneyMode && !this.props.isApprovalMode) && prioritySkillNames.length > 0) && !this.props.isMasterView) &&
                <div
                    className="search-sub-header">
                    {" Your manager has marked the following {0} as priority,".format(S.getLocaleText("common.skills"))}
                    <span className={"skill-names"}> {"({1})".format(prioritySkillNames.join(", "))}</span>
                    {"You can only pick {0} that are a part of these {1}".format(S.getLocaleText("common.modules"), S.getLocaleText("common.skills"))}
                </div>}
                {this.checkAndRenderModulesExplorer()}
            </div>
        );
    },

    checkAndRenderModulesExplorer: function () {
        var isSearchPerformed = this.state.searchResults !== null, toRender = "";
        if (isSearchPerformed) {
            if (this.state.searchResults.length === 0) {
                toRender = (
                    <div className="modules-container">
                        <div className="recommended-modules col-xs-12">
                            <div className="module-heading text-uppercase">
                                {S.getLocaleText("exploreView.searchResults.noMatchesHeading").format(this.state.searchText)}
                            </div>
                        </div>
                    </div>);
            } else {
                // render ModulesExplorer with Search results
                toRender = (
                    <SkilltronUI.view.exploration.ModulesExplorer viewMode={2}
                                                                  searchSkillIdFilter={this.state.skillIdFilter}
                                                                  searchText={this.state.searchText}
                                                                  key={"search-results-{0}-{1}-{2}".format(this.state.searchText, this.state.skillIdFilter, this.state.searchResults.length)}
                                                                  user={this.props.user}
                                                                  userContext={this.props.userContext}
                                                                  modules={this.state.searchResults}
                                                                  onEnrollment={this.onEnrollment}
                                                                  isMasterJourney={this.props.isMasterView}
                                                                  isJourneyMode={this.props.isJourneyMode}
                                                                  toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                                                  alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                                                  addedModuleIdCollection={this.props.addedModuleIdCollection}/>);
            }
        } else if (this.state.moduleData) {
            if (this.state.moduleData.recommendedModules.length === 0) {
                if (this.props.isJourneyMode) {
                    var emptyMessage = S.getLocaleText("exploreView.searchForm.emptyMessage");
                    toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                                               iconCls="icon-module2"
                                                               displayMsg={emptyMessage}
                                                               displayAddBtn={false}/>;
                }
            } else {
                // render ModulesExplorer with recommended modules
                toRender = (
                    <SkilltronUI.view.exploration.ModulesExplorer viewMode={1}
                                                                  key={"module-recommendations"}
                                                                  user={this.props.user}
                                                                  userContext={this.props.userContext}
                                                                  loadingState={this.state.loadingState}
                                                                  modules={this.state.moduleData.recommendedModules}
                                                                  onEnrollment={this.onEnrollment}
                                                                  isJourneyMode={this.props.isJourneyMode}
                                                                  isMasterJourney={this.props.isMasterView}
                                                                  toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                                                  alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                                                  addedModuleIdCollection={this.props.addedModuleIdCollection}/>);
            }
        }

        return toRender;
    },

    renderSkillsDropdown: function () {
        var allowedValueItems = [
            {
                value: 0,
                label: S.getLocaleText("exploreView.searchForm.skillFilterOptions.allSkills")
            },
            {
                value: -1,
                label: S.getLocaleText("exploreView.searchForm.skillFilterOptions.myEnrolledSkills")
            }
        ];
        this.state.mySkills.forEach(function (skill) {
            allowedValueItems.push({
                value: skill.skillId,
                label: skill.name
            });
        });

        return <SelectControl className="skill-filter-dropdown" searchable={true}
                              options={allowedValueItems} value={this.state.skillIdFilter} clearable={false}
                              onChange={this.setSkillFilterValue}/>;
    },

    setSkillFilterValue: function (selectedOption) {
        this.setState({
            skillIdFilter: selectedOption.value
        });
    },

    isValidSearch: function () {
        return (this.state.searchText.length > 0);
    },

    /*renderSearchResults: function () {
        var resultsCount = this.state.searchResults.length;
        if (resultsCount === 0) {
            return (
                <div className="modules-container">
                    <div className="recommended-modules col-xs-12">
                        <div className="module-heading text-uppercase">
                            {S.getLocaleText("exploreView.searchResults.noMatchesHeading").format(this.state.searchText)}
                        </div>
                    </div>
                </div>);
        }

        var filteredResults = this.filterSearchResults(this.state.searchResults),
            modulesInMySkills = [], modulesInNewSkills = [];
        filteredResults.forEach(function (module) {
            if (module.isEnrolledInSkill === true) {
                modulesInMySkills.push(module);
            } else {
                modulesInNewSkills.push(module);
            }
        });

        var modulesResultsHeading = "", newSkillsHeading = "";
        if (this.state.skillIdFilter === 0 || this.state.skillIdFilter === -1) { // All Skills or Enrolled Skills
            modulesResultsHeading = "Modules under My Skills ({1})".format(modulesInMySkills.length);
            newSkillsHeading = "Modules under New Skills ({1})".format(modulesInNewSkills.length);
        } else {
            /!*modulesResultsHeading = (filteredResults.length > 0 || filteredResults.length < this.state.searchResults) ?
                "{0} ({1})".format(S.getLocaleText("common.modules"), filteredResults.length) : S.getLocaleText("common.modules");*!/
            modulesResultsHeading = "{0} ({1})".format(S.getLocaleText("common.modules"), modulesInMySkills.length);
        }

        return (
            <div className="modules-container search-results" key={"search-" + this.state.searchText}>
                <div className="recommended-modules col-xs-12">
                    <div className="module-heading text-uppercase">
                        {S.getLocaleText("exploreView.searchResults.matchesHeading").format(resultsCount, this.state.searchText)}
                    </div>
                    <SkilltronUI.view.explore.ResultsFilter ctrCls={"col-xs-3"} key={"search-results-filter"}
                                                            modules={this.state.searchResults}
                                                            onModuleTypeSelection={this.filterModulesByModuleType}
                                                            onMoocPartnerSelection={this.filterModulesByMoocPartner}
                                                            onSkillSelection={this.filterModulesBySkill}/>
                    {
                        modulesInMySkills.length === 0 ? "" :
                        <SkilltronUI.view.explore.ExploreModuleListing ctrCls={"col-xs-9"}
                                                                       showSkillInfo={true}
                                                                       isInResultsMode={true}
                                                                       onEnrollment={this.onEnrollment}
                                                                       modules={modulesInMySkills}
                                                                       listHeading={modulesResultsHeading}
                                                                       isJourneyMode={this.props.isJourneyMode}
                                                                       toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                                                       alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                                                       addedModuleIdCollection = {this.props.addedModuleIdCollection}
                                                                       rowsToShow={2}
                                                                       user={this.props.user}/>
                    }
                    {
                        modulesInNewSkills.length === 0 ? "" :
                        <SkilltronUI.view.explore.ExploreModuleListing ctrCls={"col-xs-9"}
                                                                       showSkillInfo={true}
                                                                       isInResultsMode={true}
                                                                       onEnrollment={this.onEnrollment}
                                                                       modules={modulesInNewSkills}
                                                                       listHeading={newSkillsHeading}
                                                                       isJourneyMode={this.props.isJourneyMode}
                                                                       toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                                                       alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                                                       addedModuleIdCollection = {this.props.addedModuleIdCollection}
                                                                       rowsToShow={2}
                                                                       user={this.props.user}/>
                    }
                </div>
            </div>);
    },

    filterModulesByModuleType: function (selectedModuleTypes) {
        this.setState({
            selectedModuleTypes: [].concat(selectedModuleTypes)
        });
    },

    filterModulesByMoocPartner: function (selectedMoocPartnerIds) {
        this.setState({
            selectedMoocPartnerIds: [].concat(selectedMoocPartnerIds)
        });
    },

    filterModulesBySkill: function (selectedSkillIds) {
        this.setState({
            selectedSkillIds: [].concat(selectedSkillIds)
        });
    },

    filterSearchResults: function (resultsToFilter) {
        /!*var toReturn = resultsToFilter.filter(function (moduleResult) { // Only take un-enrolled modules
            return moduleResult.enrolledAlready === false;
        });*!/
        var toReturn = [].concat(resultsToFilter);
        if (!this.state.selectedModuleTypes && !this.state.selectedMoocPartnerIds && !this.state.selectedSkillIds) {
            return toReturn;
        }
        if (this.state.selectedModuleTypes || this.state.selectedMoocPartnerIds) {
            toReturn = toReturn.filter(function (moduleItem) {
                var isMOOC = moduleItem.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.MOOC,
                    toInclude = true;
                if (!isMOOC) {
                    toInclude = this.state.selectedModuleTypes ?
                        this.state.selectedModuleTypes.contains(moduleItem.moduleType) : true;
                } else {
                    toInclude = this.state.selectedMoocPartnerIds ?
                        this.state.selectedMoocPartnerIds.contains(moduleItem.moocPartnerId) : true;
                }
                return toInclude;
            }, this);
        }
        if (this.state.selectedSkillIds) {
            toReturn = toReturn.filter(function (moduleItem) {
                return this.state.selectedSkillIds.contains(moduleItem.skillId);
            }, this);
        }
        return toReturn;
    },

    renderRecommendations: function () {
        var toRender = "";
        if (this.state.moduleData) {
            var skillGroupsToRender = "";
            if (this.state.moduleData.unenrolledModules.length > 0) {
                var skillGroups = this.state.moduleData.unenrolledModules.groupBy(function (item) {
                    return item.skillName;
                });
                skillGroupsToRender = (
                    //{/!*<div className="recommended-modules col-xs-12">*!/}
                        skillGroups.map(function (skillGroup) {
                            var skillName = JSON.parse(skillGroup.key);
                            return (
                                <SkilltronUI.view.explore.ExploreModuleListing
                                    modules={skillGroup.values} key={skillGroup.key}
                                    skillName={skillName}
                                    onEnrollment={this.onEnrollment}
                                    isJourneyMode={this.props.isJourneyMode}
                                    toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                    alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                    addedModuleIdCollection = {this.props.addedModuleIdCollection}
                                    listHeading={S.getLocaleText("exploreView.recommendations.availableModulesHeading")}
                                    user={this.props.user}/>);
                        }, this));
                //{/!*</div>);*!/}
            }

            toRender = (
                <div className="modules-container recommendations">
                    <div className="recommended-modules col-xs-12">
                        <SkilltronUI.view.explore.ResultsFilter ctrCls={"col-xs-3"} key={"recommended-modules-filter"}
                                                                modules={this.state.moduleData.unenrolledModules}
                                                                onModuleTypeSelection={this.filterModulesByModuleType}
                                                                onMoocPartnerSelection={this.filterModulesByMoocPartner}
                                                                onSkillSelection={this.filterModulesBySkill}/>
                        <div className={"col-xs-9"}>
                            <SkilltronUI.view.explore.ExploreModuleListing
                                showSkillInfo={true}
                                onEnrollment={this.onEnrollment}
                                modules={this.state.moduleData.recommendedModules}
                                isJourneyMode={this.props.isJourneyMode}
                                toBeAddedButtonLabel = {this.props.toBeAddedButtonLabel}
                                alreadyAddedButtonLabel = {this.props.alreadyAddedButtonLabel}
                                addedModuleIdCollection = {this.props.addedModuleIdCollection}
                                listHeading={S.getLocaleText("exploreView.recommendations.recommendedModules")}
                                user={this.props.user}/>
                            {/!*<SkilltronUI.view.explore.ExploreModuleListing
                                showSkillInfo={true}
                                modules={this.state.moduleData.peerModules}
                                listHeading={S.getLocaleText("exploreView.recommendations.peerModules")}
                                user={this.props.user}/>
                            <SkilltronUI.view.explore.ExploreModuleListing
                                showSkillInfo={true}
                                modules={this.state.moduleData.otherTrendingModules}
                                listHeading={S.getLocaleText("exploreView.recommendations.otherTrendingModules")}
                                user={this.props.user}/>*!/}
                            {skillGroupsToRender}
                        </div>
                    </div>
                </div>
            );
        }
        return toRender;
    },*/

    setSearchText: function (e) {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        }, function () {
            if (value.trim().length === 0) {
                this.clearSearch();
            }
        });
    },

    triggerSearch: function (e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }

        if (!this.isValidSearch()) { // Validating since hitting enter key will attempt to search
            return;
        }
        var me = this;
        this.setState({isSearchInProgress: true});
        var searchApiUrl = "api/module/safesearch";
        if (this.props.isMasterView) {
            searchApiUrl = "api/module/getSkillMasterModules"
        }
        var getSearchResultsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(searchApiUrl),
            parameterString: JSON.stringify({
                skillId: this.state.skillIdFilter,
                stringParameter: this.state.searchText.trim()
            }),
            callback: function (responseText) {
                var searchResults = JSON.parse(responseText);
                if (!me.props.isMasterView) {
                    searchResults = searchResults.filter(function (moduleResult) { // Only take un-enrolled modules
                        return moduleResult.isEnrolledAlready === false;
                    });
                }
                else {
                    var modulesToExplore = JSON.parse(responseText);
                    searchResults = modulesToExplore.recommendedModules.map(function (module) {
                        return new Skilltron.model.skill.SkillModule(module);
                    });
                    if (me.props.isJourneyMode && me.props.filteredResultsForJourney) {
                        searchResults = me.props.filteredResultsForJourney(searchResults);
                    }
                }

                searchResults = searchResults.map(function (module) {
                    return new Skilltron.model.skill.LearnerSkillModule(module);
                });

                if (me.props.isJourneyMode && me.props.filteredResultsForJourney) {
                    searchResults = me.props.filteredResultsForJourney(searchResults);
                }
                me.setState({
                    searchResults: searchResults,
                    selectedModuleTypes: null,
                    selectedMoocPartnerIds: null,
                    selectedSkillIds: null,
                    isSearchInProgress: false
                });
            }
        });
        getSearchResultsOperation.submitRequest();
    },

    clearSearch: function (e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }
        this.setState({
            searchText: "",
            selectedModuleTypes: null,
            selectedMoocPartnerIds: null,
            selectedSkillIds: null,
            searchResults: null
        });
    },

    onEnrollment: function () {
        this.setState({});
    },

    loadingStates: {
        FETCHING: 0,
        FETCHED_AND_AVAILABLE: 1
    }

});
