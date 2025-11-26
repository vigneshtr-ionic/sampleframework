Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration.nlpsearch");

SkilltronUI.view.exploration.nlpsearch.ModulesExplorer = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        facets: React.PropTypes.array.isRequired,
        modules: React.PropTypes.array,
        totalRecordsCount: React.PropTypes.number,
        searchSkillIdFilter: React.PropTypes.number,
        skillFilterName: React.PropTypes.string,
        onModuleOpen: React.PropTypes.func,
        onModuleListLoadMore: React.PropTypes.func,
        onModuleSelection: React.PropTypes.func,
        searchText: React.PropTypes.string,
        isJourneyMode: React.PropTypes.bool,
        toBeAddedButtonLabel: React.PropTypes.string,
        alreadyAddedButtonLabel: React.PropTypes.string,
        addedModuleIdCollection: React.PropTypes.array,
        userContext: React.PropTypes.number,
        searchType: React.PropTypes.number,
        scrollId: React.PropTypes.string,
        defaultFilters: React.PropTypes.array,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse: React.PropTypes.bool,
        isSkillExplorerView: React.PropTypes.bool,
        toRenderAsLearnerSearchWidget: React.PropTypes.bool,
        isPersonalizedSkillsView: React.PropTypes.bool,
        moduleIdsToExclude: React.PropTypes.array,
        onEnrollment: React.PropTypes.func,
        hideEnrollBtn: React.PropTypes.bool,
        toAllowModuleSelection: React.PropTypes.bool,
        hideSearchText: React.PropTypes.bool,
        isTrainerSearchView: React.PropTypes.bool,
        onSearchComplete: React.PropTypes.func,
        canMapArtifactsToSkillId: React.PropTypes.bool,
        updateSelectedFilter: React.PropTypes.func,
        selectedFilters: React.PropTypes.object,
        onSelectAllCurrentPageModules: React.PropTypes.func,
        isLearnerSearchView: React.PropTypes.bool
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            modules: [],
            totalRecordsCount: 0,
            searchSkillIdFilter: 0,
            skillFilterName: "",
            onModuleOpen: Utils.emptyFn,
            onModuleListLoadMore: Utils.emptyFn,
            onModuleSelection: Utils.emptyFn,
            searchText: "",
            isJourneyMode: false,
            toBeAddedButtonLabel: "",
            alreadyAddedButtonLabel: "",
            addedModuleIdCollection: [],
            searchType: Skilltron.app.SearchHelper.SearchTypes.MODULES,
            scrollId: "",
            defaultFilters: [],
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            isSkillExplorerView: false,
            toRenderAsLearnerSearchWidget: false,
            isPersonalizedSkillsView: false,
            moduleIdsToExclude: null,
            onEnrollment: Utils.emptyFn,
            hideEnrollBtn: false,
            toAllowModuleSelection: false,
            hideSearchText: false,
            isTrainerSearchView: false,
            onSearchComplete: Utils.emptyFn,
            canMapArtifactsToSkillId: false,
            updateSelectedFilter: Utils.emptyFn,
            selectedFilters: {},
            onSelectAllCurrentPageModules: Utils.emptyFn,
            isLearnerSearchView: false
        };
    },

    getInitialState: function () {
        var defaultSortType = this.props.isSkillExplorerView ? Skilltron.model.SortTypes.POPULARITY : Skilltron.model.SortTypes.RELEVANCE;
        var defaultFilters = this.props.defaultFilters || [];
        var filters = {};
        var isArtifactSearch = this.props.searchType === Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS;
        var selectedArtifactFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("selectedArtifactFilterFacets");
        var _mapFilters = function (selectedFilters) {
            selectedFilters.map(function (filter) {
                filters[filter.fieldName] = {
                    fieldName: filter.fieldName,
                    options: filter.options,
                    titleKey: filter.titleKey
                };
            });
        };
        if (isArtifactSearch && selectedArtifactFilterFacets) {
            _mapFilters(selectedArtifactFilterFacets);
        } else if (this.props.toRenderAsLearnerSearchWidget) {
            _mapFilters(defaultFilters);
        } else {
            // do nothing
        }
        return {
            modules: this.props.modules,
            totalRecordsCount: this.props.totalRecordsCount,
            filters: (this.props.isTrainerSearchView && this.props.selectedFilters?.filters) ? this.props.selectedFilters?.filters : filters,
            isLoadingMoreData: false,
            moduleDescriptions: [],
            scrollId: this.props.scrollId,
            sortType: this.props.user.getDefaultSearchSortType() || defaultSortType,
            facets: this.props.facets
        };
    },
    componentDidMount: function () {
        this.updateFilters();
        if (this.props.searchType !== Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS) {
            this.getModulesDescription();
        }
        Skilltron.app.AppHelper.bind("corporateflow:onSelectAllCurrentPageModules", this.onSelectAllCurrentPageModules);
    },

    componentWillUnmount(){
        Skilltron.app.AppHelper.unbind("corporateflow:onSelectAllCurrentPageModules",this.onSelectAllCurrentPageModules);
    },

    updateFilters () {
        const { isTrainerSearchView, updateSelectedFilter } = this.props;
        isTrainerSearchView && updateSelectedFilter({
            filters: this.state.filters
        })
    },

    getModulesDescription: function () {
        var me = this;
        var modules = this.state.modules;
        var moduleIdsWithDescription = (this.state.moduleDescriptions || []).map(function (m) {
            return m.moduleId;
        });
        var modulesTobeLoaded = modules;
        var moduleIds = modulesTobeLoaded.filter(function (module) {
            return !moduleIdsWithDescription.contains(module.moduleId);
        }).map(function (m) {
            return m.moduleId;
        });
        var updateDescriptions = function (moduleDescriptions) {
            modules.forEach(function (module) {
                var moduleDescription = moduleDescriptions.find(function (result) {
                    return result.moduleId === module.moduleId;
                });
                if (moduleDescription) {
                    module.description = moduleDescription.description;
                }
            });
            me.setState({
                modules: modules,
                moduleDescriptions: moduleDescriptions
            });
        }
        if (moduleIds.length > 0) {
            var getSearchResultsDescriptionOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesDescription"),
                parameterString: JSON.stringify(moduleIds),
                callback: function (responseText) {
                    var searchResults = JSON.parse(responseText);
                    var moduleDescriptions = (me.state.moduleDescriptions || []).concat(searchResults || [])
                    updateDescriptions(moduleDescriptions);
                }
            });
            getSearchResultsDescriptionOperation.submitRequest();
        } else {
            updateDescriptions(this.state.moduleDescriptions);
        }
    },
    onFilterSelection: function (facetTitleKey, fieldName, selectedOptions) {
        var filters = this.state.filters;
        filters[fieldName] = {
            fieldName: fieldName,
            options: selectedOptions,
            titleKey: facetTitleKey
        };
        this.setState({
            filters: filters
        }, function () {
            this.updateFilters();
            var filterProps = {
                fieldName: fieldName,
                selectedOptions: selectedOptions,
                facetTitleKey: facetTitleKey
            };
            if (this.props.toRenderAsLearnerSearchWidget) {
                var selectedDefaultFilters = this.props.defaultFilters;
                Skilltron.app.AppHelper.showLoadingMask();
                Skilltron.app.AppHelper.fire('corporateflow:clicklearningpartner', this.props.searchText.trim(), Skilltron.app.SearchHelper.getSelectedFilters(selectedDefaultFilters, filterProps))
            } else {
                if (Skilltron.model.User.isLearner(this.props.userContext)) {
                    var selectedArtifactFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("selectedArtifactFilterFacets") || [];
                    Skilltron.app.StaticDataHelper.setDataInCache("selectedArtifactFilterFacets", Skilltron.app.SearchHelper.getSelectedFilters(selectedArtifactFilterFacets, filterProps));
                }
                this.filterSearch();
            }
        });
    },

    filterSearch: function () {
        this.performSearch();
    },

    loadMoreResults: function () {
        this.performSearch(true);
    },

    getSelectedFilters: function () {
        var filters = this.state.filters;
        filters = Object.keys(filters)
            .map(function (k) {
                return filters[k];
            })
            .reduce(function (result, curr) {
                if (!!curr.options && curr.options.length > 0) {
                    result[curr.fieldName] = (result[curr.fieldName] || []).concat(curr.options);
                }
                return result;
            }, {});
        return Object.keys(filters).map(function (k) {
            return {
                fieldName: k,
                options: filters[k]
            };
        });
    },

    performSearch: function (isLoadMore) {
        var me = this;
        if (isLoadMore) {
            this.setState({
                isLoadingMoreData: true
            });
        } else {
            Skilltron.app.AppHelper.showLoadingMask();
        }
        var defaultFilters = this.props.isJourneyMode ? (this.props.defaultFilters || []) : [];
        var toIncludeProficiecyLevelFilter = false;
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForLearner();
        } else if (this.props.isTrainerSearchView) {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForTrainer();
        } else if (this.props.searchType === Skilltron.app.SearchHelper.SearchTypes.JOURNEY) {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForJourney();
        } else {
            // do nothing
        }
        Skilltron.app.SearchHelper.search({
            user: this.props.user,
            skillId: this.props.searchSkillIdFilter,
            searchText: this.props.searchText.trim(),
            pageSize: 50,
            skipCount: isLoadMore ? this.state.modules.length : 0,
            skillFilterName: this.props.skillFilterName,
            userContext: this.props.userContext,
            searchType: this.props.searchType,
            scrollId: isLoadMore ? this.state.scrollId : "",
            sortType: this.state.sortType,
            filters: this.getSelectedFilters(),
            defaultFilters: defaultFilters,
            toExcludeEnrolledModules: this.props.isSkillExplorerView || this.props.isPersonalizedSkillsView,
            filterEnrolledArtifacts: this.props.isPersonalizedSkillsView,
            moduleIdsToExclude: this.props.moduleIdsToExclude,
            toIncludeProficiecyLevelFilter: toIncludeProficiecyLevelFilter,
            canMapArtifactsToSkillId: this.props.canMapArtifactsToSkillId
        }, true).then(function (data) {
            var modules = data.searchResults;
            me.setState({
                modules: isLoadMore ? me.state.modules.concat(modules) : modules,
                totalRecordsCount: data.totalRecordsCount,
                scrollId: data.scrollId,
                facets: data.facets,
            }, function () {
                me.getModulesDescription();
                me.props.onSearchComplete(data.totalRecordsCount);
                if (isLoadMore) {
                    me.setState({
                        isLoadingMoreData: false
                    });
                } else {
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            })
        });
    },

    render: function () {
        var resultHeading = "",
            moduleTerm = this.state.totalRecordsCount.length === 1 ? S.getLocaleText("common.module") : S.getLocaleText("common.modules"),
            isArtifactSearch = this.props.searchType === Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS;

        if (this.props.searchText) {
            resultHeading = (
                <div className="module-heading">
                    {this.state.modules.length === this.state.totalRecordsCount ?
                        S.getLocaleText("exploreView.searchResults.matchesHeading").format(this.state.totalRecordsCount, moduleTerm) :
                        S.getLocaleText("exploreView.searchResults.pagedMatchesHeading")
                            .format(this.state.modules.length, this.state.totalRecordsCount, moduleTerm)
                    }
                    {!this.props.hideSearchText &&
                        <span className="search-text">{' "{0}"'.format(this.props.searchText)}</span>}
                </div>);
        } else {
            resultHeading = (
                <div className="module-heading">
                    {S.getLocaleText("exploreView.searchResults.availableModulesHeading")}
                    <span className="search-text"> {this.props.skillFilterName}</span>
                </div>);
        }

        if (isArtifactSearch) {
            if (this.props.skillFilterName) {
                resultHeading = (
                    <div className="module-heading">
                        {S.getLocaleText("exploreView.searchResults.artifactsUnderSkill")}
                        <span className="search-text"> {this.props.skillFilterName}</span>
                    </div>);
            } else {
                resultHeading = (
                    <div className="module-heading">
                        {this.props.searchText ?
                            <span>
                            {S.getLocaleText("exploreView.searchResults.availableArtefactsHeading").format(this.state.totalRecordsCount)}
                                <span className="search-text">"{this.props.searchText}"</span>
                        </span> :
                            S.getLocaleText("exploreView.searchResults.allArtefactsHeading").format(this.state.totalRecordsCount)
                        }
                        {/* {!!this.props.skillFilterName ? " under {0}".format(this.props.skillFilterName) : ""} */}
                    </div>)
            }
        } else {
            //include sorting options in header for modules search
            resultHeading = (
                <div className="module-heading-with-sort">
                    {resultHeading}
                    <div className="sort-dropdown" style={{top: this.props.isSkillExplorerView ? -78 : -68}}>
                        <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true}/>
                        <SelectControl clearable={false}
                                       searchable={false}
                                       className="module-sort-dropdown"
                                       onChange={this.sortResults}
                                       value={this.state.sortType}
                                       options={this.getSortOptions()}/>
                    </div>
                </div>
            )
        }

        return (
            <div className="modules-container search-results">
                <div className="recommended-modules col-xs-12">
                    {!this.props.isJourneyMode ? resultHeading : ""}
                    <div className="search-filter-facets-container col-xs-3">
                        <Scrollbars>
                            <SkilltronUI.view.exploration.nlpsearch.FilterFacets
                                key={"search-results-filter"}
                                facets={this.state.facets}
                                user={this.props.user}
                                onFilterSelection={this.onFilterSelection}
                                selectedFilters={this.state.filters}
                                sortFacetOptions={!isArtifactSearch}/>
                        </Scrollbars>
                    </div>
                    <div
                        className={"col-xs-9 nlp-search-modules-ctr col-xs-12 {0}".format(isArtifactSearch ? "artifact-search-ctr" : "")}>
                        <Scrollbars onScroll={this.onModulesScroll}>
                            <SkilltronUI.view.explore.nlpsearch.ExploreModuleListing
                                ctrCls={"all-module-results"}
                                showSkillInfo={true}
                                isInResultsMode={true}
                                onEnrollment={this.updateEnrollmentState}
                                onModuleOpen={this.props.onModuleOpen}
                                modules={this.state.modules}
                                listHeading={""}
                                toBeAddedButtonLabel={this.props.toBeAddedButtonLabel}
                                alreadyAddedButtonLabel={this.props.alreadyAddedButtonLabel}
                                addedModuleIdCollection={this.props.addedModuleIdCollection}
                                recordsShownCount={this.state.modules.length}
                                userContext={this.props.userContext}
                                isJourneyMode={this.props.isJourneyMode}
                                user={this.props.user}
                                onModuleListLoadMore={this.props.onModuleListLoadMore}
                                toAllowActivitySelection={this.props.toAllowActivitySelection}
                                includeFiltersInResponse={this.props.includeFiltersInResponse}
                                hideEnrollBtn={this.props.hideEnrollBtn}
                                toAllowModuleSelection={this.props.toAllowModuleSelection}
                                onModuleSelection={this.props.onModuleSelection}
                                canMapArtifactsToSkillId={this.props.canMapArtifactsToSkillId}
                                selectedFilters={this.getSelectedFilters()}
                                isPersonalizedSkillsView={this.props.isPersonalizedSkillsView}
                                isLearnerSearchView = {this.props.isLearnerSearchView}
                            />
                            <div className="load-more-container">
                                {this.showLoadMoreIndicator()}
                            </div>
                        </Scrollbars>
                    </div>
                </div>
            </div>
        );
    },

    onModulesScroll: function (event) {
        var wrapperEl = event.target;
        var allItemsShown = this.state.totalRecordsCount <= this.state.modules.length;
        if ((wrapperEl.scrollTop + wrapperEl.offsetHeight + 50) >= wrapperEl.scrollHeight && !allItemsShown && !this.state.isLoadingMoreData) {
            this.loadMoreResults();
        }
    },

    showLoadMoreIndicator: function () {
        if (this.state.isLoadingMoreData) {
            return <SkilltronUI.util.LoadingMore/>
        }
    },

    getSortOptions: function () {
        var sortOptions = [{
            label: S.getLocaleText("exploreView.sortTypes.popularity"),
            value: Skilltron.model.SortTypes.POPULARITY
        }, {
            label: S.getLocaleText("exploreView.sortTypes.recency"),
            value: Skilltron.model.SortTypes.RECENCY
        }];
        if (!this.props.isSkillExplorerView) {
            var relevanceSortOption = [{
                label: S.getLocaleText("exploreView.sortTypes.relevance"),
                value: Skilltron.model.SortTypes.RELEVANCE
            }];
            sortOptions = relevanceSortOption.concat(sortOptions);
        }
        return sortOptions;
    },

    updateEnrollmentState: function (moduleData) {
        if (this.props.isSkillExplorerView || this.props.isPersonalizedSkillsView) {
            this.performSearch(); // After enrolled, Need to remove that module from Explore modules..
            if (this.props.isSkillExplorerView) {
                Skilltron.app.AppHelper.fire("corporateflow:enrolledToModule", moduleData);
            }
        }
    },

    sortResults: function (selectedSortType) {
        this.setState({
            sortType: selectedSortType.value
        }, function () {
            this.performSearch();
        })
    },

    onSelectAllCurrentPageModules(){
        this.props.onSelectAllCurrentPageModules(this.state.modules);
    },
});
