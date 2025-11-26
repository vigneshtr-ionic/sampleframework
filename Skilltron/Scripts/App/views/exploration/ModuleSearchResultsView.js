Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ModuleSearchResultsView = React.createClass({

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        searchText: React.PropTypes.string,
        skillId:  React.PropTypes.number,

        //promise object
        moduleSearchPromise: React.PropTypes.object,
        isSkillExplorerView: React.PropTypes.bool,
        onSearchPerformedForSkillExplorer: React.PropTypes.func,
        onSearchPerformed: React.PropTypes.func,
        toRenderAsLearnerSearchWidget: React.PropTypes.array,
        selectedDefaultFilters: React.PropTypes.bool,
        canShowTabsAsLabels: React.PropTypes.bool,
        isPersonalizedSkillsView: React.PropTypes.bool,
        hideEnrollBtn: React.PropTypes.bool,
        canMapArtifactsToSkillId: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            searchText: "",
            isSkillExplorerView: false,
            onSearchPerformedForSkillExplorer: Utils.emptyFn,
            onSearchPerformed: Utils.emptyFn,
            toRenderAsLearnerSearchWidget: false,
            selectedDefaultFilters: [],
            canShowTabsAsLabels: false,
            isPersonalizedSkillsView: false,
            hideEnrollBtn: false,
            canMapArtifactsToSkillId: false
        };
    },

    getInitialState: function(){
        return {
            isSearchPerformed: false,
            searchResult: {},
            artifactSearchResult: {},
            skills: [],
            viewState: 1,
            exploreMoreImageLoaded: false
        };
    },
    componentDidMount: function(){
        this.performSearch();
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.updateModuleEnrollmentStatus);
    },

    componentDidUpdate: function (prevProps,prevState) {
        if(prevProps.searchText !== this.props.searchText)
        {
            this.performSearch();
        }
    },

    componentWillUnmount:function() {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.updateModuleEnrollmentStatus);
    },

    updateModuleEnrollmentStatus: function (moduleData) {
        if (!this.props.isSkillExplorerView) {
            var moduleresult = this.state.searchResult;
            var searchResults = moduleresult.searchResults;
            var enrolledModule = searchResults.find(function (result) {
                return result.moduleId === moduleData.moduleId;
            });
            if (enrolledModule) {
                if (enrolledModule.isClassRoomModule()) {
                   enrolledModule.batchInfo = moduleData.batchInfo;
                   enrolledModule.audienceMeta = moduleData.audienceMeta;
                }
                enrolledModule.isEnrolledAlready = true;
            }
            this.setState({
                searchResult: moduleresult
            });
        }
    },

    performSearch: function (refreshResult) {
        var me = this;
        this.props.onSearchPerformed(false, !this.hasAnySearchResult());
        var deferred = [this.props.moduleSearchPromise];
        var selectedArtifactFilterFacets = Skilltron.app.StaticDataHelper.getDataFromCache("selectedArtifactFilterFacets");
        if(this.props.user.isArtifactSearchEnabled()){
            var searchParams = {
                searchText: this.props.searchText,
                user: this.props.user,
                skillId: parseInt(this.props.skillId || 0),
                userContext: this.props.userContext,
                filterEnrolledArtifacts: this.props.isPersonalizedSkillsView,
                searchType: Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS,
                filters: selectedArtifactFilterFacets ? selectedArtifactFilterFacets : {},
                canMapArtifactsToSkillId: this.props.canMapArtifactsToSkillId
            };
            if(this.props.isPersonalizedSkillsView || refreshResult) {
                deferred.push(Skilltron.app.SearchHelper.search(searchParams));
            } else {
                deferred.push(Skilltron.app.SearchHelper.retrieve(searchParams));
            }
        }
        Promise.all(deferred).then(this.updateSearchResult);
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: this.props.user.userName
        }).then(function(skillsData){
            me.setState({
                skills: skillsData
            });
        });
    },


    updateSearchResult: function(searchResults){
        var viewState = this.getUserSearchPreference().viewState || 1;
        if((searchResults[0] || {searchResults: []}).searchResults.length == 0 &&
            (searchResults[1] || {searchResults: []}).searchResults.length > 0 && !this.props.isSkillExplorerView){
            viewState = 2;
        }
        if((searchResults[0] || {searchResults: []}).searchResults.length  > 0 &&
        (searchResults[1] || {searchResults: []}).searchResults.length == 0 || this.props.isSkillExplorerView){
            viewState = 1;
        }
        
        this.persistUserSearchTabPreference(viewState);
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setState({
            isSearchPerformed: true,
            searchResult: searchResults[0],
            artifactSearchResult: searchResults[1] || {},
            viewState: viewState
        }, function () {
            if (this.props.isSkillExplorerView) {
                this.props.onSearchPerformedForSkillExplorer(true);
            }
            else {
                this.props.onSearchPerformed(true, !this.hasAnySearchResult());
            }
        });
    },

    persistUserSearchTabPreference: function(viewState){
        var pref = this.getUserSearchPreference() || {};
        Skilltron.app.AppHelper.storeUserSearchViewPreference(Utils.extend(pref, {
            viewState: viewState
        }));
    },

    getUserSearchPreference: function(){
        return Skilltron.app.AppHelper.retrieveUserSearchViewPreference();
    },

    isArtifactResultAvailable: function () {
        return (this.props.user.isArtifactSearchEnabled() || this.state.artifactSearchResult.totalRecordsCount > 0);
    },

    getSearchTabs: function(){
        if(this.props.canShowTabsAsLabels) {
            var me = this;
            var tabsConfig = [
                {
                    tabId: 1,
                    label: S.getLocaleText("common.modules"),
                    isSelected: this.state.viewState === 1
                },
                {
                    tabId: 2,
                    label: S.getLocaleText("common.artefacts"),
                    isSelected: this.state.viewState === 2
                }
            ];
            var getTabsToRender = (filterType = 0) => tabsConfig
                .filter(type => type.tabId !== filterType)
                .map(function(filterOpt) {
                return (
                    <div
                        key={filterOpt.tabId}
                        className={"type-filter-item {0}".format(filterOpt.isSelected ? "selected" : "")}
                        onClick={!filterOpt.isSelected ? me.changeTab.bind(null,filterOpt.tabId) : Utils.emptyFn}
                    >
                        {filterOpt.label}
                    </div>
                );
            });
            var artifactsSearchResultLength = (this.state.artifactSearchResult.searchResults || []).length;
            var filterType = 0;

            if(this.state.searchResult.searchResults.length === 0 && artifactsSearchResultLength === 0){
                return ''
            } else if (this.state.searchResult.searchResults.length === 0) {
                filterType = 1;
            } else if (artifactsSearchResultLength === 0) {
                filterType = 2;
            }

            return (
                <div className="type-filter-container">
                    {getTabsToRender(filterType)}
                </div>
            );
        }
        var tabs = [
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("exploreView.searchResults.tabs.modulesTab").format(this.state.searchResult.totalRecordsCount || 0),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "",
                iconCls: "",
                name: S.getLocaleText("exploreView.searchResults.tabs.artefactsTab").format(this.state.artifactSearchResult.totalRecordsCount || 0),
                active: (this.state.viewState === 2),
                data: 2
            }
        ];
        return (
            <div className = {"results-tabbed-component"}>
                {<TabbedComponent tabs={tabs}
                                 onTabSelection={this.state.loadingState === 0 ? Utils.emptyFn : this.onTabSelection}
                                 key={"search-results-tabs"}
                                 ctrCls="center-tab-switch new-tabs-container" />}
            </div>
        );
    },

    changeTab: function(value)
    {
        this.setState({
            viewState: value
        });
        this.persistUserSearchTabPreference(value);
    },

    onTabSelection: function(tabIndex, data){
        this.setState({
            viewState: data
        });
        this.persistUserSearchTabPreference(data);
    },
	backToLandingPage: function () {
        this.refs.navBackButton.goBack(null, null, true); // Setting this to true to enable History based back navigation always.
    },
    showFetchingMessage: function () {
        var toRender = "";
        if (this.props.isSkillExplorerView) {
            toRender = (<div className="center-loading-message">
                    <div className="loading-expanding-circles-dark"/>
                    <div className="loading-message">{S.getLocaleText("skillDetailedView.journey.fetchingModules")}</div>
                </div>);
        }
        return toRender;
    },

    hasAnySearchResult: function () {
        return this.state.searchResult?.searchResults?.length > 0 || (this.state.artifactSearchResult.searchResults || []).length > 0;
    },

    onExploreMoreImageLoad: function () {
        this.setState({
            exploreMoreImageLoaded: true
        }, function() { 
            Skilltron.app.AppHelper.hideLoadingMask();
        });
    },

    backToLandingPage: function () {
        /*
            * Setting this to true to enable History based back navigation always.
            * For New Search widget, there may be multiple redirect with due to default search, So not allowing history based Back navigation
         */
        Skilltron.app.StaticDataHelper.setDataInCache("selectedArtifactFilterFacets", []);
        this.refs.navBackButton.goBack(null, null, !this.props.toRenderAsLearnerSearchWidget);
    },

    render: function () {
        var isSearchPerformed = this.state.isSearchPerformed, toRender = "", ctrCls = this.props.ctrCls;
        var backToButton = !this.props.isSkillExplorerView && (
                <SkilltronUI.util.BackNavigationControl key="bk-btn"
                                                        ref="navBackButton"
                                                        onBack={this.backToLandingPage}
                                                        ctrCls={" back-btn module-search-back"} />);
        if (isSearchPerformed) {
            var isLearner = Skilltron.model.User.isLearner(this.props.userContext);
            var moduleSearchResults = this.state.searchResult.searchResults,
                searchText = this.props.searchText;
            if (searchText.length === 0 && !this.hasAnySearchResult()) {
                toRender = [
                    this.renderNoContentToExplore()
                ]
            } else if (moduleSearchResults.length === 0 && !this.isArtifactResultAvailable()) {
                ctrCls += " no-search-results";
                toRender = [
                    searchText.length > 0 ? this.getEmptyMessage(searchText, this.getSkillName()) : this.renderNoContentToExplore()
                ]
            } else {
                var skillId = this.state.searchResult.skillIdFilter;
                // render ModulesExplorer with Search results
                toRender = [
                    !this.props.isSkillExplorerView && this.isArtifactResultAvailable() && this.getSearchTabs(),
                    this.getModulesExplorer(skillId, this.getSkillName(), searchText, isLearner),
                    this.getArtifactsExplorer(skillId, this.getSkillName(), searchText, isLearner)
                ];
            }
        }
        else {
            toRender = this.showFetchingMessage();
        }

        ctrCls += " module-search-results-view recommended-module-container";

        if(this.props.user.isArtifactSearchEnabled()){
            ctrCls += " artifact-enabled "
        }

        if (!this.isArtifactResultAvailable()) {
            ctrCls += " module-search-results";
        }

        return (
            <div className={ctrCls}>
                <div className = {"back-button-shadow search-result-back-btn"}>{backToButton}</div>
                {toRender}
            </div>);
    },

    getSkillName: function () {
        var skillId = this.state.searchResult.skillIdFilter;
        var skill = this.state.skills.find(function(s){ return s.skillId === skillId });
        var skillName = "";
        if(!skill){
            if(skillId == 0){
                skillName = S.getLocaleText("exploreView.searchForm.skillFilterOptions.allSkills");
            } else if(skillId == -1){
                skillName = S.getLocaleText("exploreView.searchForm.skillFilterOptions.myEnrolledSkills");
            }
        } else {
            skillName = skill.name;
        }
        return skillName;
    },

    /**
    * Updates the total records count in the search result based on the view state (Modules or Artefacts).
    * @param {number} totalRecordsCount - The total number of records to update.
    */
    updateSearchCount: function(totalRecordsCount) {
        const { viewState } = this.state;
        
        if (viewState === 1) {
            this.setState(prevState => ({
                searchResult: {
                    ...prevState.searchResult,
                    totalRecordsCount: totalRecordsCount || 0
                }
            }));
        } else if (viewState === 2) {
            this.setState(prevState => ({
                artifactSearchResult: {
                    ...prevState.artifactSearchResult,
                    totalRecordsCount: totalRecordsCount || 0   
                }
            }));
        }
    },

    getModulesExplorer: function(skillId, skillName, searchText, isLearner){
        var toRender = '';
        var hideSearchText = searchText.includes("tag:");
        /*
        * From Course Collection, We are adding this "tag:" with Search keyword.
        * No need to show what we search in this case
        */
        if(searchText.length > 0 && this.state.searchResult.searchResults.length === 0) {
            toRender = this.getEmptyMessage(searchText, skillName);
        }
        else{
            toRender = this.props.user.isNLPSearchEnabled() ?
                <SkilltronUI.view.exploration.nlpsearch.ModulesExplorer viewMode={2}
                                                                        searchSkillIdFilter={skillId}
                                                                        skillFilterName={skillName}
                                                                        searchText={searchText}
                                                                        key={"search-results-{0}-{1}".format(searchText, this.state.searchResult.skillIdFilter)}
                                                                        user={this.props.user}
                                                                        userContext={this.props.userContext}
                                                                        modules={this.state.searchResult.searchResults}
                                                                        facets={this.state.searchResult.facets}
                                                                        defaultFilters={this.props.selectedDefaultFilters}
                                                                        toRenderAsLearnerSearchWidget={this.props.toRenderAsLearnerSearchWidget}
                                                                        totalRecordsCount={this.state.searchResult.totalRecordsCount}
                                                                        isPersonalizedSkillsView={this.props.isPersonalizedSkillsView}
                                                                        isSkillExplorerView={this.props.isSkillExplorerView}
                                                                        hideEnrollBtn={this.props.hideEnrollBtn}
                                                                        hideSearchText={hideSearchText === true}
                                                                        onModuleOpen={this.clearSearchResults} 
                                                                        onSearchComplete={this.updateSearchCount}
                                                                        isLearnerSearchView={isLearner}
                                                                        />
                :
                <SkilltronUI.view.exploration.ModulesExplorer viewMode={2}
                                                              searchSkillIdFilter={skillId}
                                                              skillFilterName={skillName}
                                                              searchText={searchText}
                                                              key={"search-results-{0}-{1}".format(searchText, this.state.searchResult.skillIdFilter)}
                                                              userContext={this.props.userContext}
                                                              user={this.props.user}
                                                              modules={this.state.searchResult.searchResults}
                                                              isSkillExplorerView={this.props.isSkillExplorerView}
                                                              isPersonalizedSkillsView={this.props.isPersonalizedSkillsView}
                                                              hideSearchText={hideSearchText === true}
                                                              onModuleOpen={this.clearSearchResults} 
                                                              onSearchComplete={this.updateSearchCount}
                                                              isLearnerSearchView={isLearner}
                                                              />
            ;
        }

        return (
            <div className={"module-search-results-container {0}".format(this.state.viewState === 1 ? "" : "hidden")} key={"search-results-modules"}>
                {toRender}
            </div>
        )
    },

    getArtifactsExplorer: function(skillId, skillName, searchText, isLearner){
        if(!this.props.user.isArtifactSearchEnabled()){
            return (null);
        }
        var artifactsSearchResultLength = (this.state.artifactSearchResult.searchResults || []).length;
        var toRender = '';
        if(searchText.length > 0 && artifactsSearchResultLength === 0){
            toRender = this.getEmptyMessage(searchText, skillName);
        }
        else{
            toRender = <SkilltronUI.view.exploration.nlpsearch.ModulesExplorer viewMode={2}
                            searchSkillIdFilter={skillId}
                            skillFilterName={skillName}
                            searchText={searchText}
                            key={"artifact-search-results-{0}-{1}".format(searchText, this.state.searchResult.skillIdFilter)}
                            user={this.props.user}
                            userContext={this.props.userContext}
                            modules={this.state.artifactSearchResult.searchResults || []}
                            isPersonalizedSkillsView={this.props.isPersonalizedSkillsView}
                            facets={this.state.artifactSearchResult.facets || []}
                            totalRecordsCount={this.state.artifactSearchResult.totalRecordsCount}
                            searchType={Skilltron.app.SearchHelper.SearchTypes.ARTIFACTS}
                            hideEnrollBtn={this.props.hideEnrollBtn}
                            onSearchComplete={this.updateSearchCount}
                            canMapArtifactsToSkillId={this.props.canMapArtifactsToSkillId}
                            scrollId={this.state.artifactSearchResult.scrollId}
                            isLearnerSearchView={isLearner} />;
        }

        return (
            <div className={"module-search-results-container {0}".format(this.state.viewState === 1 ? "hidden" : "")} key={"search-results-artefacts"}>
                {toRender}
            </div>
        );
    },

    getEmptyMessage: function(searchText, skillName){
        var emptyResultMsg = this.props.isSkillExplorerView ? (<div className="module-heading">
                                                                        {S.getLocaleText("exploreView.searchResults.noMatchesHeadingForSkillSpecific")}
                                                                        <span className="search-text">{' "{0}"'.format(skillName)}</span>
                                                                    </div>)
                                                                    : (<div className="module-heading text-uppercase">
                                                                        {searchText.trim() !== "" ? S.getLocaleText("exploreView.searchResults.noMatchesHeading").format(searchText) : S.getLocaleText("trainerView.searchResultView.noResultsMatchingText")}
                                                                    </div>);
        return (
            <div className="module-search-results-container">
                <div className="modules-container" key={"search-results-empty-view"}>
                    <div className="recommended-modules col-xs-12 empty-results-heading">
                        {emptyResultMsg}
                    </div>
                </div>
            </div>
        );
    },

    renderNoContentToExplore: function() {
        return (
            <div className={`explore-more-learning-content ${this.state.exploreMoreImageLoaded ? "" : "explore-more-hide"}`}>
                <SkilltronUI.util.SlickImage 
                    imageUrl={'Images/skills/personalized-skills/exploreMoreSkills.png'} 
                    onLoad={this.onExploreMoreImageLoad} 
                    onError={this.onExploreMoreImageLoad} 
                />
                 <p>{this.props.isPersonalizedSkillsView ? S.getLocaleText('exploreView.moreLearningContentForPersonalized'):S.getLocaleText('exploreView.moreLearningContent')}</p> 
                <AppButton 
                    clickHandler={() => Skilltron.app.AppHelper.navigateToUrl("/l/search/0/*", false)}
                    buttonCls="discover-btn"
                    buttonLabel={this.props.isPersonalizedSkillsView ?S.getLocaleText("exploreView.exploreMoreContentForPersonalized"):S.getLocaleText("exploreView.exploreMoreContent")}
                />
            </div>
        )
    }

});
