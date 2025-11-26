Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyModuleListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        addedModuleIdCollection:  React.PropTypes.array,
        toAllowActivitySelection:  React.PropTypes.bool,
        moduleSearchText: React.PropTypes.string,
        includeFiltersInResponse: React.PropTypes.bool,
        isActivitySearch: React.PropTypes.bool,
        toAllowModuleSelection:React.PropTypes.bool,
        onModuleSelection: React.PropTypes.func,
        currentModuleId:React.PropTypes.number,
        isTrainerSearchView:React.PropTypes.bool,
        updateSelectedFilter: React.PropTypes.func,
        defaultFilters: React.PropTypes.array,
        selectedFilters: React.PropTypes.object,
        moduleIdsToExclude: React.PropTypes.array,
        onSelectAllCurrentPageModules: React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            addedModuleIdCollection: [],
            toAllowActivitySelection: false,
            moduleSearchText: "",
            includeFiltersInResponse: false,
            isActivitySearch: false,
            toAllowModuleSelection: false,
            onModuleSelection: Utils.emptyFn,
            isTrainerSearchView: false,
            updateSelectedFilter: Utils.emptyFn,
            defaultFilters: [],
            selectedFilters: {},
            moduleIdsToExclude: [],
            onSelectAllCurrentPageModules: Utils.emptyFn,
        };
    },

    getInitialState: function () {
        return {
            moduleSearchText : this.props.moduleSearchText,
            selectedPrograms:[],
            selectedSkills:[],
            filters: this.props.isTrainerSearchView ? (this.props.selectedFilters?.filters || {}) : {}
        }
    },

    componentWillUnmount () {
        this.setState({
            filters: {}
        })
    },

    componentDidMount: function () {
        this.getModules();
    },

    renderSelectorForProgram: function () {
        var params = {limit: -1,order: "asc",createdBy: "all"};
      return  <SkilltronUI.util.AutoSuggestSelector   serviceUrl ={"api/program/getProgramsForTrainer"}
                                                      keyToRender = {"name"}
                                                      uniqueKeyIdentifier= {"programId"}
                                                      queryParams={params}
                                                      responseKey={"programs"}
                                                      requestType={"GET"}
                                                      searchPlaceHolderMsg={S.getLocaleText("skillDetailedView.journey.searchForProgram")}
                                                      onSearch={this.updateSelectedPrograms}
                                                      isSearchButtonRequired={false}
                                                      key={0}
        />
    },

    renderSelectorForSkill: function () {
        var params = {programId:0,programIds:"",limit: -1,order: "asc",createdBy: "all"};
        if(this.state.selectedPrograms.length > 0)
        {
            var programId = this.state.selectedPrograms.map(function (item) {
               return  item.programId
            });
            params.programIds =  programId.join(',');
        }

        return  <SkilltronUI.util.AutoSuggestSelector   serviceUrl ={"api/skill/getSkillsForTrainer"}
                                                        keyToRender = {"name"}
                                                        uniqueKeyIdentifier= {"skillId"}
                                                        searchPlaceHolderMsg={S.getLocaleText("skillDetailedView.journey.searchForSkills")}
                                                        onSearch={this.updateSelectedSkills}
                                                        queryParams={params}
                                                        responseKey={"skills"}
                                                        requestType={"GET"}
                                                        isSearchButtonRequired={false}
                                                        key={1}
        />
    },

    updateSelectedPrograms: function (value) {
        this.setState({
            selectedPrograms:  value
        })
    },

    updateSelectedSkills: function (value) {
        this.setState({
            selectedSkills:  value
        })
    },

    moduleTextUpdate: function (e) {
        var searchText = e.target.value;
        this.setState({
            moduleSearchText: searchText
        })
    },

    clearSearch: function () {
        this.setState({
            moduleSearchText: ""
        })
    },

    getModulesExplorer: function(){
        let filtersForTrainer = this.getFiltersForTrainer();
        filtersForTrainer = filtersForTrainer.concat(this.props.defaultFilters);
        var  toRender = this.props.user.isNLPSearchEnabled() && !this.props.isActivitySearch ?
                <SkilltronUI.view.exploration.nlpsearch.ModulesExplorer viewMode={2}
                                                                        searchText={this.state.moduleSearchText}
                                                                        key={"search-results-{0}"}
                                                                        user={this.props.user}
                                                                        userContext={this.props.userContext}
                                                                        searchType={Skilltron.app.SearchHelper.SearchTypes.JOURNEY}
                                                                        isTrainerSearchView={this.props.isTrainerSearchView}
                                                                        modules={this.state.modules}
                                                                        totalRecordsCount={this.state.totalRecordsCount}
                                                                        facets={this.state.facets}
                                                                        isJourneyMode={true}
                                                                        addedModuleIdCollection={this.props.addedModuleIdCollection}
                                                                        defaultFilters={filtersForTrainer}
                                                                        toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                                        includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                                        onModuleListLoadMore={this.getModules}
                                                                        onModuleOpen={Utils.emptyFn}
                                                                        toAllowModuleSelection={this.props.toAllowModuleSelection}
                                                                        onModuleSelection={this.props.onModuleSelection}
                                                                        selectedFilters={this.props.selectedFilters}
                                                                        updateSelectedFilter={this.props.updateSelectedFilter}
                                                                        onSelectAllCurrentPageModules={this.props.onSelectAllCurrentPageModules}
                                                                        moduleIdsToExclude={this.props.moduleIdsToExclude}/>
                :
                <SkilltronUI.view.exploration.ModulesExplorer viewMode={2}
                                                              searchText={this.state.moduleSearchText}
                                                              key={"search-results-{0}-{1}"}
                                                              userContext={this.props.userContext}
                                                              user={this.props.user}
                                                              modules={this.state.modules}
                                                              isJourneyMode={true}
                                                              addedModuleIdCollection={this.props.addedModuleIdCollection}
                                                              toAllowActivitySelection={this.props.toAllowActivitySelection}
                                                              includeFiltersInResponse={this.props.includeFiltersInResponse}
                                                              onModuleOpen={this.selectDeselectModules}
                                                              updateSelectedFilter={this.props.updateSelectedFilter}
                                                              selectedFilters={this.props.selectedFilters}
                                                              isTrainerSearchView={this.props.isTrainerSearchView} />

        return (
            <div className={"module-search-results-container {0}".format(this.props.toAllowActivitySelection ? "activity-selection-result-coontainer" : "")}>
                {toRender}
            </div>
        )
    },

    getModules: function () {
        var me = this;
        let filtersForTrainer = this.getFiltersForTrainer();
        var toIncludeProficiecyLevelFilter = false;
        if (this.props.isTrainerSearchView) {
            toIncludeProficiecyLevelFilter = this.props.user.toIncludeProficiecyLevelFilterForTrainer();
        }
        const filters = this.props.isTrainerSearchView ? Object.keys(this.state.filters).reduce((acc, filter) => {
            if (this.state.filters[filter].options.length > 0){
                acc.push(this.state.filters[filter]);
            }
            return acc;
        }, []) : [];
        filtersForTrainer = filtersForTrainer.concat(this.props.defaultFilters);
        const moduleIdsToExclude = this.props.moduleIdsToExclude.length > 0
                                        ? this.props.moduleIdsToExclude
                                        : ((this.props.toAllowModuleSelection && this.props.currentModuleId>0)
                                            ? [this.props.currentModuleId]
                                            : this.props.addedModuleIdCollection);

        Skilltron.app.SearchHelper.search({
            user: this.props.user,
            skillId: 0,
            searchText: this.state.moduleSearchText,
            userContext: this.props.userContext,
            searchType: this.props.isActivitySearch ? 4 : 3,
            pageSize: 50,
            defaultFilters: filtersForTrainer,
            filters,
            isActivitySearch: this.props.isActivitySearch,
            moduleIdsToExclude : moduleIdsToExclude,
            toIncludeProficiecyLevelFilter: toIncludeProficiecyLevelFilter
        }, false).then(function(data){
            var modules = data.searchResults;
            var totalrecordsCount = data.totalRecordsCount;
            if(!me.props.user.isNLPSearchEnabled() || me.props.isActivitySearch) {
                modules = modules.filter(function (item) {
                    return !me.props.addedModuleIdCollection.contains(item.moduleId);
                });
                totalrecordsCount = totalrecordsCount - me.props.addedModuleIdCollection.length
            }

            me.setState({
                modules:  modules,
                allModules:modules,
                facets: data.facets,
                totalRecordsCount: totalrecordsCount,
                loadingState: modules.length >0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            })
        }).catch(function (err) {
            console.error(err)
        })
    },

    getFiltersForTrainer: function () {
      var programsFilter = null;
      var skillsFilter = null;
      var filtersForTrainer = [];
      if(this.state.selectedPrograms.length > 0)
      {
          programsFilter = {fieldName : "PROGRAM_ID"}
          programsFilter.options = this.state.selectedPrograms.map(function (item) {
              return {label:item.programName,value:item.programId}
          })
          filtersForTrainer.push(programsFilter);
      }

        if(this.state.selectedSkills.length > 0)
        {
            skillsFilter = {fieldName : "SKILL_ID"}
            skillsFilter.options = this.state.selectedSkills.map(function (item) {
                return {label:item.skillName,value:item.skillId}
            });
            filtersForTrainer.push(skillsFilter);
        }
        return filtersForTrainer;
    },

    searchForModules: function () {
        if(this.props.user.isNLPSearchEnabled() && !this.props.isActivitySearch) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            }, function () {
                this.getModules();
            })
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            }, function () {
                this.filterModules();
            })
        }
    },

    filterModules: function () {
        var selectedProgramIds = this.state.selectedPrograms.map(function (item) {
            return item.programId;
        });
        var selectedSkillIds = this.state.selectedSkills.map(function (item) {
            return item.skillId;
        });

        var filteredModules = this.state.allModules.filter(function (item) {
            return (selectedProgramIds.length === 0 || selectedProgramIds.includes(item.programId))
                && (selectedSkillIds.length === 0 || selectedSkillIds.includes(item.skillId))
                && (!this.state.moduleSearchText || item.name.toLowerCase().includes(this.state.moduleSearchText.toLowerCase()));
        },this);
        this.setState({
            modules:filteredModules,
            loadingState: filteredModules.length > 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        })
    },

    getHeaderToRender: function () {
        var toRenderHeader = "";
        if (!this.props.includeFiltersInResponse) {
            var clearSearchButton = "";
            if (this.state.moduleSearchText.trim().length>0 && this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
                clearSearchButton = (
                    <div className={"clear-search-btn"} onClick={this.clearSearch}>
                        <AppIcon iconCls="icon-close-delete"/>
                    </div>);
            }
            var searchButton = <AppButton buttonCls={"search-icon search-icon-alone"}
                                          buttonLabel={S.getLocaleText("skillDetailedView.journey.searchButtonLabel")} clickHandler={this.searchForModules}/>;
            if(this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
                searchButton =  <div className={"spinner-container"}>
                    <div className="loading-spinner enabled-status"/>
                </div>
            }
            toRenderHeader = (<div className={"module-filter-ctr"}>
                {this.renderSelectorForProgram()}
                {this.renderSelectorForSkill()}
                <input type="text" name="dataInput" className={"module-text-input"} placeholder={S.getLocaleText("skillDetailedView.journey.searchForModules")} autoComplete={"off"}
                       onChange={this.moduleTextUpdate}
                       value={this.state.moduleSearchText} />
                {clearSearchButton}
                {searchButton}
            </div>);
        }
        return toRenderHeader;
    },

    renderActivitySelectionInfoText: function () {
        var activitySelectionInfoText = "";
        if (this.props.toAllowActivitySelection) {
            activitySelectionInfoText = <div className={"activity-selection-info"}>{S.getLocaleText("skillDetailedView.journey.activitySelectionInfo")}</div>
        }
        return activitySelectionInfoText;
    },

    showData: function () {
        return <div className={"module-listing-ctr"}>
                    {this.getHeaderToRender()}
                    {this.renderActivitySelectionInfoText()}
                    <div className={"modules-listing"}>
                        {this.getModulesExplorer()}
                    </div>
                </div>
    },

    showFetchingMessage: function () {
        return <div className={"module-listing-ctr"}>
                    {this.getHeaderToRender()}
                    <div className="center-loading-message">
                        <div className="loading-expanding-circles-dark"/>
                        <div className="loading-message">{S.getLocaleText("skillDetailedView.journey.fetchingModules")}</div>
                    </div>
                </div>
    },

    showEmptyData: function () {
        return <div className={"module-listing-ctr"}>
                    {this.getHeaderToRender()}
                    <div className={"modules-listing empty-ctr"}>
                        {S.getLocaleText("exploreView.recommendations.noMatchingResultsText")}
                    </div>
                </div>
    },

});
