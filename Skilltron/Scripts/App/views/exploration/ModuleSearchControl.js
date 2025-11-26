import {setRefreshProgram} from "../../redux/actions/program/ProgramActions";
import {setRefreshSkill} from "../../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
import {setModuleSearchData} from "../../redux/actions/searchAndFilter/SearchAndFilterActions";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

const ModuleSearchControl = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onSearchComplete: React.PropTypes.func,
        onSearchClear: React.PropTypes.func,
        onSearchFocus: React.PropTypes.func,
        searchText: React.PropTypes.string,
        selectedDefaultFilters: React.PropTypes.array,
        toRenderAsLearnerSearchWidget: React.PropTypes.bool,
        isLearnerLandingPage: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onSearchComplete: Utils.emptyFn,
            onSearchClear: Utils.emptyFn,
            onSearchFocus: Utils.emptyFn,
            searchText: "",
            selectedDefaultFilters: [],
            toRenderAsLearnerSearchWidget: false,
            isLearnerLandingPage: false
        };
    },

    getInitialState: function () {
        return {
            mySkills: [],
            isSearchDone: null, // Can be removed
            isSearchInProgress: false,
            skillIdFilter: this.props.skillIdFilter || 0, // 0 - all skills, -1 - my enrolled skills, else - skillId
            searchText: this.props.searchText || "",
            formKey:0,
            suggestions: [],
            selectedDefaultFilters: this.props.selectedDefaultFilters,
            showDefaultFilter: false,
            defaultFilterFacets: this.checkAndUpdatePreferredDefaultFilters(this.props.selectedDefaultFilters),
            isAppliedFiltersMatchesDefault: this.checkAppliedFiltersMatchesDefault(this.props.selectedDefaultFilters),
            selectedQuote: {
                "quote": S.getLocaleText("moduleSearchControl.learnerSearchQuote"),
                "authorName": ""
            }
        }
    },

    componentDidMount: function () {
        var me = this;
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        if (this.props.isLearnerLandingPage || this.isDefaultSearch()) {
            Skilltron.app.AppHelper.bind("corporateflow:clicklearningpartner", this.showSearchResults, this);
        }
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);
        var searchParams = {
            searchText: this.state.searchText,
            skillId: this.state.skillIdFilter,
            sortType: this.props.user.getDefaultSearchSortType()
        };
        var isSearchPerformed = Skilltron.app.SearchHelper.isCached(searchParams);
        if(isSearchPerformed){
            var isSearchDone = true;
            if (!isLearner) {
                isSearchDone = searchParams.searchText.trim().length > 0;
            }
            this.setState({
                isSearchInProgress: true
            });
            Skilltron.app.SearchHelper.retrieve(searchParams).then(function(){
                me.setState({
                    isSearchDone: isSearchDone,
                    isSearchInProgress: false
                });
            });
        }
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: this.props.user.userName
        }).then(function(skillsData){
            me.setState({
                mySkills: skillsData
            });
        });
        if (isLearner) {
            Skilltron.app.StaticDataHelper.getSearchQuotes()
                .then(function (quotes) {
                    if (quotes && quotes.length > 0) {
                        var selectedQuote = quotes[Math.floor(Math.random()*quotes.length)];
                        me.setState({
                            selectedQuote: selectedQuote
                        })
                    }
                });
        }
    },

    checkAppliedFiltersMatchesDefault: function (selectedFilters) {
        var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
        var matchedFacetsCount = 0;
        if (defaultFilterFacets.length > 0) {
            (selectedFilters || []).forEach(function(facet){
                var isFilterMatches = defaultFilterFacets.find(function(defaultFilterFacet){
                    return facet.fieldName === defaultFilterFacet.fieldName
                });
                if (isFilterMatches) {
                    matchedFacetsCount += 1;
                }
            });
        }
        return matchedFacetsCount > 0;
    },

    componentWillReceiveProps: function (nextProps) {
        if ((this.props.toRenderAsLearnerSearchWidget !== nextProps.toRenderAsLearnerSearchWidget) || (this.props.isLearnerLandingPage !== nextProps.isLearnerLandingPage))
        {
            this.setState({
                selectedDefaultFilters: nextProps.selectedDefaultFilters,
                searchText: nextProps.searchText,
                isAppliedFiltersMatchesDefault: this.checkAppliedFiltersMatchesDefault(nextProps.selectedDefaultFilters),
                defaultFilterFacets: this.checkAndUpdatePreferredDefaultFilters(nextProps.selectedDefaultFilters)
            })
        }
    },

    componentWillUnmount: function () {
        if (this.props.isLearnerLandingPage || this.isDefaultSearch()) {
            Skilltron.app.AppHelper.unbind("corporateflow:clicklearningpartner", this.showSearchResults, this);
        }
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.onNSFWContentReport, this);
    },

    clearCacheOnSkillMasterListScreens() {
        this.props.setRefreshProgram({
            refreshProgram: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    checkAndUpdatePreferredDefaultFilters: function (selectedFilters) {
        var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
        if (defaultFilterFacets.length > 0) {
            (selectedFilters || []).forEach(function(facet){
                var matchedFilter = defaultFilterFacets.find(function(defaultFilterFacet){
                    return facet.fieldName === defaultFilterFacet.fieldName
                });
                if (matchedFilter) {
                    if (matchedFilter.options && matchedFilter.options.length > 0) {
                        var isFilterOptNotExistInDefault = facet.options.find(function(facetOption){
                            return !matchedFilter.options.some(function(defaultFilterOption){
                                return facetOption.value === defaultFilterOption.value;
                            });
                        });
                        if (isFilterOptNotExistInDefault) {
                            matchedFilter.options.unshift(isFilterOptNotExistInDefault);
                            matchedFilter.options = matchedFilter.options.slice(0, 10);
                        }
                    }
                }
            });
        }
        Skilltron.app.StaticDataHelper.setDataInCache("defaultFilterFacets", defaultFilterFacets);
        return defaultFilterFacets;
    },

    onNSFWContentReport: function() {
        Skilltron.app.SearchHelper.clearAllCache();
        if(window.location.hash.includes('/l/search/')) {
            this.showSearchResults(this.state.searchText, [], true);
        }
    },

    showSearchResults:function(keyword, selectedDefaultFilters, reTriggerSearch){
        this.setState({
            searchText: !!reTriggerSearch ? this.state.searchText : keyword,
            selectedDefaultFilters: selectedDefaultFilters || [],
            isAppliedFiltersMatchesDefault: this.checkAppliedFiltersMatchesDefault(selectedDefaultFilters),
            defaultFilterFacets: this.checkAndUpdatePreferredDefaultFilters(selectedDefaultFilters)
        },function(){
            this.triggerSearch(null, reTriggerSearch);
        });
    },

    render: function () {
        var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        var toRenderAsLearnerSearchWidget = isLearner && this.props.toRenderAsLearnerSearchWidget;
        var isLearnerLandingPage = this.props.isLearnerLandingPage;
        var isOnHomePage = this.props.user.isOnHomePage(this.props.userContext);
        var placeholder;
        if (isLearner && toRenderAsLearnerSearchWidget && !isLearnerLandingPage) {
            placeholder = S.getLocaleText("moduleSearchControl.newSearchInputPlaceHolder");
        }
        else if(isLearner){
            var placeHolderKey = "exploreView.{0}".format(this.props.user.isArtifactSearchEnabled() ? "searchArtifactInputPlaceHolder" : "searchInputPlaceHolder");
            placeholder=S.getLocaleText(placeHolderKey);
        }else{
            placeholder=S.getLocaleText("moduleSearchControl.searchInputPlaceHolder");
        }
        var clearSearchButton = "", formKey = 0;
        if (this.state.isSearchDone && !isOnHomePage) {
            formKey = this.state.formKey;
            clearSearchButton = (
                <div className={"clear-search"} onClick={this.clearSearch}>
                    <AppIcon iconCls="icon-close-delete"/>
                </div>);
        }

        var searchBtn = !this.state.isSearchInProgress ?
            <AppButton buttonCls="search-button" buttonIconCls="icon-search" buttonLabel={""}
                       clickHandler={(e) => this.triggerSearch(e)} disabled={!this.isValidSearch()}/> :
            <div className={"spinner-container"}>
                <div className="loading-spinner enabled-status"/>
            </div>;
        var searchFormCls = toRenderAsLearnerSearchWidget ? "learner-search-container" : "";
        if (this.state.showDefaultFilter) {
            searchFormCls += " default-filter-shown";
        }
        var isCerebroSearchEnabled = this.props.user?.isCerebroSearchEnabled();
        return (
            <div className={`recommended-module-container ${this.props.ctrCls} ${toRenderAsLearnerSearchWidget && isCerebroSearchEnabled  ? "clock-icon-cls" : ""}`}>
                <form onSubmit={(e) => this.triggerSearch(e)}
                      className={searchFormCls}
                      key={formKey}>
                    {toRenderAsLearnerSearchWidget && <AppIcon ctrCls="search-illustration-icon" iconCls={"learner-search-illustration"}/>}
                    {toRenderAsLearnerSearchWidget && this.renderLearnerSearchQuote()}
                    <div className={"search-container {0}".format(toRenderAsLearnerSearchWidget ? "learner-search-widget" : "")} onBlur={toRenderAsLearnerSearchWidget && this.hideDefaultFilter} tabIndex={0}>
                        {isLearner && !toRenderAsLearnerSearchWidget ? this.renderSkillsDropdown() : ""}
                        {toRenderAsLearnerSearchWidget && <AppIcon ctrCls="search-icon" iconCls={"learner-search-icon"}/>}
                        {toRenderAsLearnerSearchWidget && this.state.searchText && !this.state.isSearchInProgress && !this.state.showDefaultFilter && this.renderClearSearchForLearner(true)}
                        <input type="text"
                               ref="learnerInputSearch"
                               placeholder={placeholder}
                               title={placeholder}
                               onFocus={toRenderAsLearnerSearchWidget && this.showDefaultFilter}
                               className={"search-input {0}".format(isLearner ? "" : "trainer-search-input")}
                               onChange={this.setSearchText}
                               value={this.state.searchText}/>
                        {!toRenderAsLearnerSearchWidget && clearSearchButton}
                        {!toRenderAsLearnerSearchWidget && searchBtn}
                        {toRenderAsLearnerSearchWidget && this.renderDefaultFilterTriggerOrLoader()}
                        {toRenderAsLearnerSearchWidget && this.renderDefaultFilter()}
                    </div>
                </form>
            </div>
        );
    },

    renderLearnerSearchQuote: function () {
        var selectedQuote = this.state.selectedQuote;
        return (<div className="quote-container">
            <div className="quote">
                <AppIcon ctrCls="quote-icon begin" iconCls={"learner-search-quote-icon"}/>
                <span>{selectedQuote.quote}</span>
                <AppIcon ctrCls="quote-icon end" iconCls={"learner-search-quote-icon"}/>
            </div>
            <span className="quote-author">{selectedQuote.authorName}</span>
        </div> )
    },

    renderClearSearchForLearner: function (toEnableSearchFocus) {
        var me = this;
        return <span className="learner-search-clear" onClick={(function(e) {return me.clearLearnerSearch(e, toEnableSearchFocus);})}>
                    <AppIcon ctrCls="clear-icon" iconCls={"corp-close-icon"} isNewIcon={true} />
                </span>;
    },

    clearLearnerSearch: function (e, toEnableSearchFocus) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            searchText: ""
        }, function () {
            if (toEnableSearchFocus === true) {
                this.refs.learnerInputSearch.focus();
            }
        })
    },

    renderDefaultFilterTriggerOrLoader: function () {
        var toRender = "";
        if (this.state.isSearchInProgress) {
            toRender = <div className="search-in-progress">
                <span>{S.getLocaleText("common.loading")}</span>
                <div className={"spinner-container"}>
                    <div className="loading-spinner enabled-status"/>
                </div>
            </div>;
        }
        else if (!this.state.showDefaultFilter) {
            toRender = <div onClick={this.showDefaultFilter} className={"filter-indicator {0}".format(this.state.isAppliedFiltersMatchesDefault ? "filter-applied" : "")}>
                <AppIcon ctrCls="indicator-icon" iconCls={"filter-indicator-icon"}/>
            </div>;
        }
        return toRender;
    },

    showDefaultFilter: function () {
        var me = this;
        var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
        var isDefaultFiltersAreEmpty = defaultFilterFacets.length === 0;
        var toRenderAsLearnerSearchWidget = this.props.toRenderAsLearnerSearchWidget === true && Skilltron.model.User.isLearner(this.props.userContext);
        var _callBackForSearchFocus = function () {
            if (me.props.isLearnerLandingPage) {
                me.props.onSearchFocus(true);
            }
        };
        if (isDefaultFiltersAreEmpty) {
            this.setState({
                isSearchInProgress: true
            });
            Skilltron.app.SearchHelper.search({
                user: this.props.user,
                skillId: 0,
                searchText: "", // To get facets, Getting empty search
                pageSize: 0,
                skipCount: 0,
                userContext: this.props.userContext,
                toIncludeProficiecyLevelFilter: true
            }).then(function (searchResult) {
                var filterFacets = [];
                if (searchResult && searchResult.facets && searchResult.facets.length > 0) {
                    filterFacets = searchResult.facets;
                }
                me.setState({
                    defaultFilterFacets: me.setDefaultFilters(filterFacets),
                    showDefaultFilter: toRenderAsLearnerSearchWidget,
                    isSearchInProgress: false
                }, function () {
                    this.clearCacheOnSkillMasterListScreens();
                    _callBackForSearchFocus();
                })
            });
        }
        else {
            this.setState({
                showDefaultFilter: toRenderAsLearnerSearchWidget,
                defaultFilterFacets: defaultFilterFacets
            }, function () {
                _callBackForSearchFocus();
            });
        }
    },

    setDefaultFilters: function (filterFacets) {
        this.setDefaultFiltersToCache(filterFacets);
        var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
        return defaultFilterFacets;
    },

    setDefaultFiltersToCache: function (filterFacets) {
        var allowedFilterFacets = this.props.user.getAllowedFilterFacets();
        var defaultFilterFacets = [];
        if (allowedFilterFacets.length > 0) {
            filterFacets.forEach(function(facet){
                var isFilterMatches = allowedFilterFacets.find(function(allowedFilterFacet){
                    return facet.fieldName === allowedFilterFacet.fieldName
                });
                if (isFilterMatches) {
                    facet.type = isFilterMatches.type;
                    if (facet.type === Skilltron.model.FilterFacetTypesEnum.TAG) {
                        defaultFilterFacets.unshift(facet); // Pushing tag type to top of the order
                    }
                    else {
                        defaultFilterFacets.push(facet);
                    }
                    if (facet.options && facet.options.length > 0) {
                        facet.options = facet.options.slice(0, 10);
                    }
                }
            });
        }
        Skilltron.app.StaticDataHelper.setDataInCache("defaultFilterFacets", defaultFilterFacets);
    },

    hideDefaultFilter: function () {
        this.setState({
            showDefaultFilter: false
        }, function () {
            if (this.props.isLearnerLandingPage) {
                this.props.onSearchFocus(false);
            }
        })
    },

    UpdateDefaultFilter: function (e, filterOption, filterFieldName, filterTitleKey) {
        e.preventDefault();
        e.stopPropagation();
        var selectedDefaultFilters = this.state.selectedDefaultFilters;
        var existingFilter = selectedDefaultFilters.find(function(filter){
            return filter.fieldName === filterFieldName
        });
        if (existingFilter && existingFilter.options.length > 0) {
            var existingFilterOption = existingFilter.options.findIndex(function(existingFilterOption){
                return existingFilterOption.label === filterOption.label
            });
            if (existingFilterOption !== -1) {
                existingFilter.options.splice(existingFilterOption, 1)
            }
            else {
                existingFilter.options.push(filterOption);
            }
        }
        else {
            selectedDefaultFilters.push({
                "fieldName": filterFieldName,
                "options": [filterOption],
                "titleKey": filterTitleKey
            });
        }
        selectedDefaultFilters = selectedDefaultFilters.filter(function (filter) {
            return filter.options && filter.options.length > 0
        });
        this.setState({
            selectedDefaultFilters: selectedDefaultFilters,
            isAppliedFiltersMatchesDefault: this.checkAppliedFiltersMatchesDefault(selectedDefaultFilters)
        })
    },

    getFilterFieldName: function (fieldName, titleKey) {
        var filterConfig = Skilltron.app.SearchHelper.getfilterConfig();
        return filterConfig[fieldName].getTitle(titleKey);
    },

    renderDefaultFilter: function () {
        var me = this;
        var defaultFilters = this.state.defaultFilterFacets;
        var defaultFilterContainer = [];
        if (defaultFilters.length > 0) {
            defaultFilters.forEach(function (filter, filterIndex) {

                var filterOptions = [];
                filter.options.forEach(function (option, optionIndex) {
                    var selectedFilter, isSelectedFilterContainsCurrentOption;
                    if (this.state.selectedDefaultFilters.length > 0) {
                        selectedFilter = this.state.selectedDefaultFilters.find(function(selectedFilter){
                            return selectedFilter.fieldName === filter.fieldName
                        });
                    }
                    if (selectedFilter && selectedFilter.options.length > 0) {
                        isSelectedFilterContainsCurrentOption = selectedFilter.options.find(function(filterOption){
                            return filterOption.label === option.label
                        });
                    }
                    var iconCls = !!isSelectedFilterContainsCurrentOption ? "icon-selected" : "icon-deselected";
                    var filterOptionCls = "option-label";
                    filterOptionCls += filter.type === Skilltron.model.FilterFacetTypesEnum.TAG ? " tag-type" : " check-type";
                    filterOptionCls += !!isSelectedFilterContainsCurrentOption ? " selected" : "";
                    filterOptions.push(<span key={"{0}-{1}".format(filterIndex, optionIndex)} onClick={(function(e) {return me.UpdateDefaultFilter(e, option, filter.fieldName, filter.titleKey);})} className={filterOptionCls} title={filter.type === Skilltron.model.FilterFacetTypesEnum.SELECT ? option.label : ""}>
                        {filter.type === Skilltron.model.FilterFacetTypesEnum.SELECT && <AppIcon ctrCls="filter-option-checkbox" iconCls={iconCls}/>}
                        <span className="option-txt">{option.label}</span>
                        </span>)
                }, this);
                defaultFilterContainer.push(<div className="filter" key={filterIndex}>
                    <div className="filter-title">{this.getFilterFieldName(filter.fieldName, filter.titleKey)}</div>
                    <div className="filter-options">
                        {filterOptions}
                    </div>
                </div>)
            }, this);
        }
        return this.state.showDefaultFilter && defaultFilterContainer.length > 0 ? <div className="default-filter-container" onMouseDown={this.stayDefaultFilterView}>
            {defaultFilterContainer}
            <ul className="button-ctr">
                <li className="app-button cta-button reset-btn" onClick={this.resetSelectedDefaultFilters}>{S.getLocaleText("common.reset")}</li>
                <li className="app-button search-btn" onClick={this.triggerSearch}>{S.getLocaleText("common.search")}</li>
            </ul>
            {this.state.searchText && !this.state.isSearchInProgress && this.renderClearSearchForLearner(false)}
        </div> : "";
    },

    stayDefaultFilterView: function (e) {
        e.preventDefault();
        e.stopPropagation();
    },

    resetSelectedDefaultFilters: function (e) {
        e.preventDefault();
        e.stopPropagation();
        var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
        var selectedDefaultFilters = this.state.selectedDefaultFilters;
        if (defaultFilterFacets.length > 0) {
            selectedDefaultFilters = selectedDefaultFilters.filter(function (defaultFilter) {
                return !defaultFilterFacets.find(function(defaultFilterFacet){
                    return defaultFilter.fieldName === defaultFilterFacet.fieldName
                });
            });
        }
        this.setState({
            selectedDefaultFilters: selectedDefaultFilters,
            isAppliedFiltersMatchesDefault: false
        })
    },

    getSkillsDropdownOptions: function () {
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
        return allowedValueItems;
    },

    renderSkillsDropdown: function () {
        return <SelectControl className="skill-filter-dropdown" searchable={false}
                              options={this.getSkillsDropdownOptions()} value={this.state.skillIdFilter} clearable={false}
                              onChange={this.setSkillFilterValue}/>;
    },

    setSkillFilterValue: function (selectedOption) {
        this.setState({
            skillIdFilter: selectedOption.value
        });
    },

    isValidSearch: function () {
        //for trainer search we need to avoid empty text search
        if(Skilltron.model.User.isTeacher(this.props.userContext) && this.state.searchText.trim().length === 0){
            return false;
        }
        return true; //(this.state.skillIdFilter <= 0 || this.state.searchText.length > 0);
    },

    setSearchText: function (e) {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        }, function () {
            if (value.trim().length === 0 && !this.props.toRenderAsLearnerSearchWidget) {
                this.clearSearch();
            }
        });
    },

    triggerSearch: function (e, forceSearch) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }

        if (!this.isValidSearch()) { // Validating since hitting enter key will attempt to search
            return;
        }
        var me = this;
        this.setState({
            isSearchInProgress: true,
            showDefaultFilter: false
        });
        if (me.props.isLearnerLandingPage) {
            me.props.onSearchFocus(false);
        }
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_FILTERS, 0);
        var filteredSkillOption = me.getSkillsDropdownOptions().find(function (skillOption) {
            return skillOption.value === me.state.skillIdFilter;
        });
        var toIncludeProficiecyLevelFilter = false;
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForLearner();
        }
        else {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForTrainer();
        }
        var deferred = [Skilltron.app.SearchHelper.search({
            user: this.props.user,
            skillId: this.state.skillIdFilter,
            searchText: this.state.searchText.trim(),
            pageSize: 50,
            skipCount: 0,
            skillFilterName: filteredSkillOption.label,
            userContext: this.props.userContext,
            currentPath: Skilltron.app.AppHelper.getCurrentHashPath(),
            sortType: this.props.user.getDefaultSearchSortType(),
            filters: this.state.selectedDefaultFilters,
            toIncludeProficiecyLevelFilter: toIncludeProficiecyLevelFilter
        })];
        if(this.props.user.isArtifactSearchEnabled() && !Skilltron.model.User.isTeacher(this.props.userContext) && (this.props.isLearnerLandingPage || forceSearch)){
            deferred.push(Skilltron.app.SearchHelper.search({
                searchText: this.state.searchText.trim(),
                user: this.props.user,
                skillId: parseInt(this.state.skillIdFilter || 0),
                userContext: this.props.userContext,
                searchType: Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS
            }));
        }

        Promise.all(deferred).then(function(searchResults){
            me.props.setModuleSearchData(searchResults[0]);
            Skilltron.app.AppHelper.setModuleSearchResultsInfo(searchResults[0]);
            if (!me.isDefaultSearch()) { // If user navigated here by Explore tab, Checking if defaultFilterFacets in Cache and setting it...
                var defaultFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("defaultFilterFacets") || [];
                var isDefaultFiltersAreEmpty = defaultFilterFacets.length === 0;
                if (isDefaultFiltersAreEmpty) {
                    var filterFacets = [];
                    if (searchResults[0] && searchResults[0].facets && searchResults[0].facets.length > 0) {
                        filterFacets = searchResults[0].facets;
                    }
                    me.setDefaultFiltersToCache(filterFacets);
                }
            }
            me.setState({
                isSearchInProgress: false,
                isSearchDone: true,
                formKey: me.state.formKey + 1
            }, function () {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onSearchComplete(searchResults[0], me.state.selectedDefaultFilters);
            });
        });
    },

    isDefaultSearch: function () {
        var widgetOrdering = this.props.user.getLearnerLandingPageConfiguration().widgetsOrdering;
        var canShowLearnerSearch = widgetOrdering.contains("learnerSearch");
        return !canShowLearnerSearch || !this.props.user.isNLPSearchEnabled();
    },

    clearSearch: function (e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }
        this.setState({
            searchText: "",
            isSearchDone: false
        }, function () {
            this.props.onSearchClear();
            this.clearCacheOnSkillMasterListScreens();
            Skilltron.app.AppHelper.clearTrainerSearchSession();
        });
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshProgram: (data) => dispatch(setRefreshProgram(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setModuleSearchData: (data) => dispatch(setModuleSearchData(data)),
})

SkilltronUI.view.exploration.ModuleSearchControl = connect(null, mapDispatchToProps)(withUniqueId(ModuleSearchControl, "module-search-control-1743687152308"));
