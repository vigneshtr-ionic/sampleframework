Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const { getUdfFilterIds, getModulesWithUDFFilterData} = require('../../../helpers/MySkillsHelper');
const { SearchVersions } = require('../../../model/enum/SearchVersions');
SkilltronUI.view.corporate.ListingViewPersonalizedSkillDetails = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleFiltersRendererMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        searchText: React.PropTypes.string,
        skillId:  React.PropTypes.number,
        skillDetail: React.PropTypes.object,
        onSearchPerformed: React.PropTypes.func,
        tabViewState: React.PropTypes.number,
        canShowInfoView: React.PropTypes.bool,
        isLoading: React.PropTypes.number,
        isSkillSelectView: React.PropTypes.bool,
        canChangeTabUrl: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            searchText: "",
            tabViewState: 1,
            canShowInfoView: false,
            skillDetail: {},
            skillProgress: {},
            isLoading: true,
            isSkillSelectView: false,
            canChangeTabUrl: true,
            canShowMyLearningTab: false
        };
    },

    getInitialState: function() {
        return {
            isExploreViewLoaded: this.props.tabViewState !== this.tabViewState.EXPLOREVIEW,
            isSearchPerformed: false,
            moduleDetails: this.getMockModulesData(),
            viewState: this.props.tabViewState,
            filtersBasedOnModuleState: [],
            emptyModuleListing: false,
            searchText: "",
            noSearchData: true,
            inputSearchtext: "",
            sortOrder: this.sortOrder.SKILL_NAME_ASC,
            showSortBtnOptions: false,
            selectedProficiencyLevel: -1,
            loadingState: this.props.isLoading,
            moduleFetchingState: this.props.canShowMyLearningTab ? this.loadingStates.FETCHING : this.loadingStates.FETCHED_AND_AVAILABLE,
            moduleActivities: [],
            currentlyShowingActivityModuleId: 0,
            artifactSearchResult: [],
            artifactsFilters: [],
            myLearningTabState: 1,
            proficiencyLevelForGrowthAssessment:[],
            tooltipStyles:{},
            exploreViewUpdateKey: new Date().valueOf()
        };
    },

    componentDidMount: function(){
        if(this.props.canShowMyLearningTab && !this.props.isLoading) {
            this.getModulesAndArtifacts(true,true);
        }
        Skilltron.app.AppHelper.bind("corporateflow:unenrollFromModule", this.updateModuleOnUnenrollment);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.getModulesAndArtifacts.bind(null,true,false));
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.onNSFWContentReport);
        window.addEventListener("on-search", this.triggerNewSearch);
        document.addEventListener("click", this.closeActivityPopup);
        window.addEventListener("open-module",this.openSuggestionItem);
        window.addEventListener("open-card-details", this.openItemClicked);
    },

    componentWillReceiveProps:function(nextProps) {
        var me = this;
        if(this.state.loadingState === true && nextProps.isLoading !== this.props.isLoading)
        {
            var firstProficiencyLevelId = nextProps.skillDetail.proficiencyLevel && nextProps.skillDetail.proficiencyLevel.length > 0 ? nextProps.skillDetail.proficiencyLevel[0].levelId : 0; 
            var selectedProficiencyLevel = this.state.selectedProficiencyLevel;
            this.setState({
                selectedProficiencyLevel: nextProps.user.isLxpGrowthClient() ? 
                                            nextProps.skillProgress?.currentProficiencyLevel !== 5 ?
                                            nextProps.skillProgress.currentProficiencyLevel + 1 : nextProps.skillProgress.currentProficiencyLevel 
                                            : firstProficiencyLevelId <= nextProps.skillDetail.currentProficiencyLevel ? nextProps.skillDetail.currentProficiencyLevel : firstProficiencyLevelId,
                loadingState: nextProps.isLoading,
                moduleFetchingState: !nextProps.canShowMyLearningTab && !nextProps.isLoading ? this.loadingStates.FETCHED_AND_AVAILABLE : this.loadingStates.FETCHING,
            }, function() {
                if(nextProps.canShowMyLearningTab && !nextProps.isLoading) {
                    me.getModulesAndArtifacts(true,true);
                }
                if(me.state.selectedProficiencyLevel !== selectedProficiencyLevel) {
                    me.setState({});
                }
            });
        }
    },

    getTooltipStyles : function(progressPercentage) {
            var containerAllignment, arrowAllignment;
            if(progressPercentage < 40){
                containerAllignment = 100;
                arrowAllignment = 0.4 * progressPercentage;
            }
            else{
                arrowAllignment = 0.6 * progressPercentage;
                containerAllignment = 100 - 0.25*(progressPercentage - 40);
            }
            var tooltipStyles = {
                "containerAllignment" : `${containerAllignment}%` , 
                "arrowAllignment" : `${arrowAllignment}%`      
            }
            return tooltipStyles;
    },


    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:unenrollFromModule", this.updateModuleOnUnenrollment);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.getModulesAndArtifacts.bind(null,true,false));
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.onNSFWContentReport);
        document.removeEventListener("click", this.closeActivityPopup);
        window.removeEventListener("on-search", this.triggerNewSearch);
        window.removeEventListener("open-module",this.openSuggestionItem);
        window.removeEventListener("open-card-details", this.openItemClicked);
    },

    updateModuleOnUnenrollment:function(unEnrolledModule){
        var moduleDetails=this.state.moduleDetails;
        var newModuleList=moduleDetails.filter(function(module){
            return module.moduleId!==unEnrolledModule.moduleId;
        });
        var me = this;
        var tabToSwitch = this.props.canShowInfoView ? this.tabViewState.INFO : this.tabViewState.EXPLOREVIEW;
        this.setState({
            moduleDetails: newModuleList,
            emptyModuleListing: newModuleList.length === 0 ? true : false,
            viewState: newModuleList.length === 0 && me.state.artifactSearchResult.length === 0 
                        ? tabToSwitch
                        : me.state.viewState
        });
    },
        
    getMockModulesData: function () {
        var mockModulesData = [new Skilltron.model.skill.SkillModule({moduleId: 1}),
            new Skilltron.model.skill.SkillModule({moduleId: 2}),
            new Skilltron.model.skill.SkillModule({moduleId: 3})];
        mockModulesData.forEach(function(module) {
            module.isMockData = true;
        });
        return mockModulesData;
    },

    isDataFetched: function () {
        return !this.state.loadingState;
    },

    render: function () {
        return this.personalizedSkillsModuleListing();
    },

    personalizedSkillsModuleListing: function () {
        const searchLearnerPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        var tabs = [], 
            tabCtr = this.state.loadingState || (!this.props.canShowInfoView && this.state.moduleFetchingState  === this.loadingStates.FETCHING) 
                    ? "tab-loading" 
                    : "";
        if(this.props.canShowInfoView)
        {
            tabs.push({
                name: S.getLocaleText("ListingViewSkillDetails.tabs.infoTabText"),
                data: 1,
                ctrCls: tabCtr,
                active: this.state.viewState === this.tabViewState.INFO
            })
        }

        var isMockModuleDetails = this.state.moduleDetails.length > 0 ? !!this.state.moduleDetails[0].isMockData : true;
        if(this.state.moduleFetchingState  === this.loadingStates.FETCHING || (this.state.moduleDetails.length > 0 && !isMockModuleDetails) || this.state.artifactSearchResult.length > 0)
        {
            tabs.push(
                {
                name: S.getLocaleText("personalisedSkillsView.myLearningTabText"),
                data: 2,
                ctrCls: tabCtr,
                active: this.state.viewState === this.tabViewState.SKILLMODULESVIEW
            });
        }
        if (this.props.user.toDisplayExploreTab()) {
            tabs.push({
                name: S.getLocaleText("ListingViewSkillDetails.tabs.exploreTabText"),
                data: 3,
                ctrCls: tabCtr,
                active: this.state.viewState === this.tabViewState.EXPLOREVIEW
            });
        }

        var toRender;
        switch (this.state.viewState) {
            case this.tabViewState.INFO:
                toRender = this.skillInfo();
                break;
            case this.tabViewState.SKILLMODULESVIEW:
                toRender = this.renderSkillModulesView();
                break;
            case this.tabViewState.EXPLOREVIEW:
                toRender = searchLearnerPreference == 2 ? this.renderExploreSearchV2() : this.renderSkillExplorerView() 
                break;
        }

        var tabView =   (<TabbedComponent 
                            tabs={tabs} 
                            ctrCls={"new-tabs-container hidden-xs"} 
                            iconCls={"icon-module-count"}
                            onTabSelection={this.changeViewState}
                        />);
        var toRenderLeftPaneFilter = "";
        
        if(this.state.viewState === this.tabViewState.SKILLMODULESVIEW &&  ( this.state.moduleFetchingState  === this.loadingStates.FETCHING || ((this.state.moduleDetails && this.state.moduleDetails.length > 0) || this.state.artifactSearchResult.length > 0))) {
            var artifacts = this.state.artifactSearchResult;
            var sources = [], publishedOnDates = [],types=[], completionStatus= [
                {
                    count: 0,
                    label: S.getLocaleText("personalisedSkillsView.inProgress"),
                    value: 2
                },
                {
                    count: 0,
                    label: S.getLocaleText("personalisedSkillsView.completed"),
                    value: 3
                }
            ];
            artifacts.forEach(function(artifact){
                var isSourceLabelUpdated = false;
                sources.forEach(function(source){
                    if(source.value === artifact.source){
                        source.count += 1;
                        isSourceLabelUpdated = true;
                    }
                });
                if(!isSourceLabelUpdated) {
                    sources.push({
                        count: 1,
                        label: artifact.source,
                        value: artifact.source
                    });
                }

                var isPublishedOnUpdated = false;
                publishedOnDates.forEach(function(item){
                    if(item.value === new Date(moment(artifact.publishedOn).format('MMM YYYY')).valueOf()){
                        item.count += 1;
                        isPublishedOnUpdated = true;
                    }
                });
                if(!isPublishedOnUpdated) {
                    publishedOnDates.push({
                        count: 1,
                        label: moment(artifact.publishedOn).format('MMM YYYY'),
                        value: new Date(moment(artifact.publishedOn).format('MMM YYYY')).valueOf()
                    });
                }

                var isTypeLabelUpdated = false;
                types.forEach(function(type){
                    if(type.value === artifact.artifactType){
                        type.count += 1;
                        isTypeLabelUpdated = true;
                    }
                });
                if(!isTypeLabelUpdated) {
                    types.push({
                        count: 1,
                        label: artifact.artifactType,
                        value: artifact.artifactType
                    });
                }

                completionStatus.forEach(function(item){
                    if(item.value === 3) {
                        if(artifact.isEnrolledAlready && artifact.isComplete) {
                            item.count += 1;
                        }
                    }
                    else if(item.value === 2) {
                        if(artifact.isEnrolledAlready && !artifact.isComplete) {
                            item.count += 1;
                        }
                    }
                });
            });

            var facets = [];
            facets.push({
                fieldName: "source",
                label: S.getLocaleText("exploreView.resultsFilter.sources"),
                options: sources,
                titleKey: null
            });
            facets.push({
                fieldName: "type",
                label: S.getLocaleText("exploreView.resultsFilter.artefactTypesHeading"),
                options: types,
                titleKey: null
            });
            facets.push({
                fieldName: "published_date",
                label: S.getLocaleText("exploreView.resultsFilter.publishedOnHeading"),
                options: publishedOnDates,
                titleKey: null
            });
            completionStatus = completionStatus.filter(function(item){
                return item.count > 0;
            });
            facets.push({
                fieldName: "completionStatus",
                label: S.getLocaleText("exploreView.resultsFilter.completionFilterHeading"),
                options: completionStatus,
                titleKey: null
            });

            var isLoading = this.state.moduleFetchingState  !== this.loadingStates.FETCHED_AND_AVAILABLE || !this.isDataFetched();
            toRenderLeftPaneFilter = (  <div className="left-pane-filter">
                                            {
                                                !isLoading
                                                    ? 
                                                    (<Scrollbars>
                                                        {this.state.myLearningTabState === 1 && this.renderFilterForModules()}
                                                        {
                                                            this.state.myLearningTabState === 2 && 
                                                            <SkilltronUI.view.exploration.nlpsearch.FilterFacets 
                                                                key={"search-results-filter"}
                                                                facets={facets}
                                                                user={this.props.user}
                                                                onFilterSelection={this.onFilterSelection}
                                                                selectedFilters={this.state.artifactsFilters}
                                                                sortFacetOptions={false}/>
                                                        }
                                                    </Scrollbars>) 
                                                    :  Skilltron.model.Skill.getFilterMockData()
                                            }
                                        </div>);
        }

        return (
            <div className={"personalized-skill-detail-view"}>
                <div className="skill-detail-tabs-ctr">
                    {tabView}
                </div>
                <div className="skill-detail-container">
                    {toRenderLeftPaneFilter}
                    {toRender}
                </div>
            </div>
        );
    },

    onFilterSelection: function(facetTitleKey, fieldName, selectedOptions){
        var artifactsFilters = this.state.artifactsFilters;
        artifactsFilters[fieldName] = {
            fieldName: fieldName,
            options: selectedOptions,
            titleKey: facetTitleKey
        };
        this.setState({
            artifactsFilters: artifactsFilters
        });
    },

    changeViewState: function (tabIndex, viewState) {
        this.searchText = ""
        this.setState({
            viewState: viewState,
            searchText: "",
            inputSearchtext: "",
            isSearchPerformed: true,
            isExploreViewLoaded: viewState !== this.tabViewState.EXPLOREVIEW
        }, function () {
            if(this.props.canShowInfoView && !this.props.isSkillSelectView && this.props.canChangeTabUrl) {
                Skilltron.app.AppHelper.replaceUrl("/personalizedSkill/{0}/{1}/{2}/{3}".format(this.props.skillId, 1, viewState, this.props.skillProgress?.currentProficiencyLevel), true);
            }
            if(this.state.viewState === this.tabViewState.INFO) {
                this.setState({});
            }
        });
    },

    renderSkillModulesView: function () {
    var isLoading = this.state.moduleFetchingState  !== this.loadingStates.FETCHED_AND_AVAILABLE || !this.isDataFetched();
    if(isLoading && (!this.state.moduleDetails || this.state.moduleDetails.length === 0) && ( !this.state.artifactSearchResult.length))
    {
        return <div  className="skill-module-view">{S.getLocaleText("skillDetailedView.listing.noModulesAvailable")}</div>;
    }

    var me = this;
    var filtersBasedOnType = [
        {
            value: 1,
            label: S.getLocaleText("common.modules"),
            isSelected: this.state.myLearningTabState === 1
        },
        {
            value: 2,
            label: S.getLocaleText("common.artefacts"),
            isSelected: this.state.myLearningTabState === 2
        }
    ];
    var renderTypeFilters = filtersBasedOnType.map(function(filterOpt) {
        return (
            <div
                key={filterOpt.value}
                className={"type-filter-item {0} {1}".format(filterOpt.isSelected ? "selected" : "", !isLoading ? "" : "show-loading-placeholder")}
                onClick={!filterOpt.isSelected ? me.changeTab.bind(null,filterOpt.value) : Utils.emptyFn}
            >
                {filterOpt.label}
            </div>
        );
    }, this);

    var skillModulesView = (
        <div className="skill-module-view">
            <div className="type-filter-container">
                {renderTypeFilters}
            </div>
            <Scrollbars className="modules-container">
                {this.state.myLearningTabState === 1 && this.rendermoduleListing()}
                {this.state.myLearningTabState === 2 && this.renderArtficats()}
            </Scrollbars>
            {this.renderSearchForm()}
            {this.renderSortOptions()}
        </div>
    );
    return skillModulesView;
    },

    changeTab: function(value)
    {
        var isLoading = this.state.moduleFetchingState !== this.loadingStates.FETCHED_AND_AVAILABLE || !this.isDataFetched();
        var me = this;
        if(isLoading) {
            return;
        }
        this.setState({
            myLearningTabState: value,
            sortOrder: me.sortOrder.SKILL_NAME_ASC
        });
    },

    openModule: function (module) {
        if(module.isArtifact()) {
            Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH, true);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    getModuleDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleResponse = JSON.parse(response);
                if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                        okButtonClickHandler: Utils.emptyFn
                    });
                } else {
                    var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                    me.showContentDetails(moduleData);
                }

            }
        });
        getSharedModule.submitRequest();
    },

    getArtefactDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var responseData = JSON.parse(data);
                var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
                moduleData.shareLink = null;
                me.showContentDetails(moduleData);
            }
        });
        getSharedModule.submitRequest();
    },

    showContentDetails: function(moduleData) {
        var me = this;
        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                onModuleOpen={me.openModule.bind(null,moduleData)}
                                                                                isJourneyMode={false}
                                                                                user={me.props.user}
                                                                                isLearnerSearchView = {isLearner}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openSuggestionItem : function (e){
        if(isNaN(e.detail.id)){
            this.getArtefactDetails(e.detail.id)
        }
        else{
            this.getModuleDetails(e.detail.id)
        }
    },

    openItemClicked:function(e){
        if(e.detail.type == 1) this.getModuleDetails(e.detail.id)
        else if (e.detail.type == 2 ) this.getArtefactDetails(e.detail.id)
    },

    renderExploreSearchV2:function(){
        return (
            <div className="skill-explore-view-ctr">
                <SkilltronUI.view.searchV2.SearchWidgetV2
                    ctrCls={'new-my-skills'}
                    inputSearchtext={this.state.inputSearchtext}
                    skillId={this.props.skillId}
                    isSkillPage={true}
                    showReportOption={this.props.user.isNSFWContentManagementEnabled()}
                />
                {this.renderSearchForm()}
            </div>
        )
    
},

    renderSearchForm: function () {
        const searchLearnerPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        if(this.state.viewState==this.tabViewState.EXPLOREVIEW && searchLearnerPreference == 2){
            return (
                    <SkilltronUI.view.searchV2.SearchBarV2 
                        searched={this.state.inputSearchtext?.trim().length > 0 && this.state.inputSearchtext!=="*"}
                        value={this.state.inputSearchtext}
                        userContext={this.props.userContext}
                        isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled() ? true:null}
                    />
            );
        }
        return (
            <div className="skill-search-container">
                <form onSubmit={this.triggerSearch}
                    className={"search-form"}>
                    <div className={"search-container"}>
                        <AppIcon ctrCls="search-icon" iconCls={"learner-search-icon"}/>
                        <input type="text"
                            placeholder={S.getLocaleText('widgets.searchWidget.searchableText').format('...')}
                            className={"search-input"}
                            onChange={this.setSearchText}
                            value={this.state.inputSearchtext}
                        />
                        {
                            this.state.inputSearchtext &&
                            <div className={"clear-search"} onClick={this.clearSearch}>
                                <AppIcon  isNewIcon={true} iconCls="corp-close-icon"/>
                            </div>
                        }
                    </div>
                </form>
            </div>
        );
        
        
    },

    setSearchText: function (e) {
        if(this.isDataFetched())
        {
            var value = e.currentTarget.value;
            this.setState({
                inputSearchtext: value
            });
        }
    },

    triggerNewSearch : function(e){
        var value = e.detail.term;
        this.setState({
            inputSearchtext: value
        });
        this.triggerSearch(e)        
    },

    triggerSearch: function (e) {
        e.preventDefault();
        e.stopPropagation();
        var isValidSearch= this.state.inputSearchtext!==this.state.searchText || (this.state.inputSearchtext && this.state.inputSearchtext.length>0);
        if (isValidSearch) {
            this.setState({
                searchText: this.state.inputSearchtext,
                isSearchPerformed: this.state.inputSearchtext ? false : true,
                isExploreViewLoaded: this.state.viewState !== this.tabViewState.EXPLOREVIEW
            });
        }
    },

    clearSearch: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            searchText: "",
            inputSearchtext: "",
            isSearchPerformed: true,
            isExploreViewLoaded: this.state.viewState !== this.tabViewState.EXPLOREVIEW
        });
    },

    renderSortOptions: function () {
        var expandedOptions = this.getSortOptionsToRender();
        return (
            <div
                className={"options-button-container corp-template-options-container Select skill-sort-wrapper {0}".format(this.state.showSortBtnOptions ? 'is-open' : '')}
                onClick={this.toggleSortBtnOptions} onBlur={this.closeSortBtnOptions} tabIndex={0}>
                <div className={"Select-control"}>
                    <AppIcon  isNewIcon={true} iconCls={"icon-sort"} ctrCls={"sort-cls"}/>
                </div>
                {this.state.showSortBtnOptions ? expandedOptions : ""}
            </div>
        )
    },

    getSortOptionsToRender: function () {
        var optionsList = [];
        this.getSortOptions().forEach(function(option) {
            if(option.value !== this.state.sortOrder) {
                optionsList.push(
                    <li key={option.value} 
                        className={"option-item list-group-item "}
                        onClick={this.triggerSort.bind(null,option.value)} >
                        <div className="item-title">
                            <span className="option-label" >
                                {option.label}
                            </span>
                        </div>
                    </li>
                );
            }
        },this);

        return (
            <ul className={"options-list list-group template-options"}>
                {optionsList}
            </ul>
        )
    },

    getSortOptions: function () {
        var options = [{
            value: this.state.sortOrder === this.sortOrder.SKILL_NAME_DESC ? this.sortOrder.SKILL_NAME_ASC : this.sortOrder.SKILL_NAME_DESC,
            label: this.state.sortOrder === this.sortOrder.SKILL_NAME_DESC ? S.getLocaleText("personalisedSkillsView.skillNameAsc") : S.getLocaleText("personalisedSkillsView.skillNameDesc")
        }];

        if(!this.props.isSkillSelectView) {
            options.push(
            {
                value: this.state.sortOrder === this.sortOrder.ENROLLMENT_DATE_ASC ? this.sortOrder.ENROLLMENT_DATE_DESC : this.sortOrder.ENROLLMENT_DATE_ASC,
                label: this.state.sortOrder === this.sortOrder.ENROLLMENT_DATE_ASC ? S.getLocaleText("personalisedSkillsView.enrollmentDateDesc") : S.getLocaleText("personalisedSkillsView.enrollmentDate")
            });
            if(this.state.myLearningTabState === 1) {
                options.push(
                {
                    value: this.state.sortOrder === this.sortOrder.DUE_DATE_ASC ? this.sortOrder.DUE_DATE_DESC : this.sortOrder.DUE_DATE_ASC,
                    label: this.state.sortOrder === this.sortOrder.DUE_DATE_ASC ? S.getLocaleText("personalisedSkillsView.dueDateDesc") : S.getLocaleText("personalisedSkillsView.dueDate")
                });
            }
        }

        return options;
    },
    
    triggerSort: function (selectedSortValue) {
        this.setState({
            sortOrder: selectedSortValue
        });
    },

    toggleSortBtnOptions: function () {
        this.setState({
            showSortBtnOptions: !this.state.showSortBtnOptions
        });
    },

    closeSortBtnOptions: function (e) {
        e.stopPropagation();
        this.setState({
            showSortBtnOptions: false
        });
    },

    rendermoduleListing: function () {
        var isLoading = this.state.moduleFetchingState  !== this.loadingStates.FETCHED_AND_AVAILABLE || !this.isDataFetched();
        var modules = !isLoading ? this.state.moduleDetails : this.getMockModulesData()
        if (this.state.searchText.length > 0) {
            modules = modules.filter(function (module) {
                return module.name.toLowerCase().includes(this.state.searchText.toLowerCase());
            }, this);
        }

        var me = this;
        modules = modules.sort(function(moduleItem1,moduleItem2){
            var firstValue = '';
            var nextValue = '';

            switch(me.state.sortOrder) {
                case me.sortOrder.SKILL_NAME_ASC: 
                    firstValue = moduleItem1.name.toLowerCase();
                    nextValue = moduleItem2.name.toLowerCase();
                    break;
                case me.sortOrder.SKILL_NAME_DESC: 
                    firstValue = moduleItem2.name.toLowerCase();
                    nextValue = moduleItem1.name.toLowerCase();
                    break;
                case me.sortOrder.ENROLLMENT_DATE_ASC: 
                    firstValue = new Date(moduleItem1.publishDate);
                    nextValue = new Date(moduleItem2.publishDate);
                    break;
                case me.sortOrder.ENROLLMENT_DATE_DESC: 
                    firstValue = new Date(moduleItem2.publishDate);
                    nextValue = new Date(moduleItem1.publishDate);
                    break;
                case me.sortOrder.DUE_DATE_ASC: 
                    firstValue = new Date(moduleItem1.moduleDueDate);
                    nextValue = new Date(moduleItem2.moduleDueDate);
                    break;
                case me.sortOrder.DUE_DATE_DESC: 
                    firstValue = new Date(moduleItem2.moduleDueDate);
                    nextValue = new Date(moduleItem1.moduleDueDate);
                    break;
            }

            if (firstValue < nextValue) {
                return -1;
            }
            if (firstValue > nextValue) {
                return 1;
            }
            // names must be equal
            return 0;
        }, this);

        var modulesToRenderAfterSearchResults = this.filterSearchResults(modules);

        var moduleLists = modulesToRenderAfterSearchResults.map(function(moduleInfo){
            var isExternalProvider = moduleInfo.isExternalProvider();
            var showUnEnrollButton = moduleInfo.isUserSelfEnrolledToModule() && !moduleInfo.isComplete;
            if (moduleInfo.isClassRoomModule() && (moduleInfo.batchInfo && moduleInfo.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED)) {
                showUnEnrollButton = false;
            }
            var moduleItemCls = (this.state.emptyModuleListing) ? "explore-skill-detail" : "user-skill-detail";
            if (moduleInfo.isLiveModule()) {
                moduleInfo.isEnrolledInSkill = true; // Since enrolled in skill only can be listed here, marking it as true
            }

            return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                                ctrCls={moduleItemCls}
                                                                showUnEnrolledButton={!this.props.isSkillSelectView && (this.state.viewState === this.tabViewState.SKILLMODULESVIEW && showUnEnrollButton)}
                                                                showModuleImage={true}
                                                                userContext={this.props.userContext}
                                                                moduleData={moduleInfo}
                                                                renderLoadingItem={isLoading}
                                                                onUnEnrolling={Utils.emptyFn}
                                                                isDueDateNeeded={!this.props.isSkillSelectView && !this.state.emptyModuleListing}
                                                                isStatusInfoNeeded={!this.props.isSkillSelectView && !this.state.emptyModuleListing}
                                                                canAccessModule={!this.props.isSkillSelectView && !this.state.emptyModuleListing && !moduleInfo.isInWaitlist}
                                                                isProgressBarNeeded={!this.props.isSkillSelectView && !this.state.emptyModuleListing}
                                                                isTypeDurationNeeded={true}
                                                                isExternalProvider={isExternalProvider}
                                                                isActivityAsPopup={this.props.isSkillSelectView}
                                                                showModuleActivity={moduleInfo.moduleId === this.state.currentlyShowingActivityModuleId}
                                                                getActivities={this.getActivities}
                                                                storeActivities={this.storeActivities}
                                                                showLockModuleMsg={this.props.isSkillSelectView}
                                                                key={moduleInfo.moduleId}
                                                                canShowVersionTag={true}/>;
        }, this);

        var toRender = (
            <div className={"skill-info-tile " + (isLoading ? "loading-view" : "")}>
                {
                    modulesToRenderAfterSearchResults && modulesToRenderAfterSearchResults.length > 0
                        ? moduleLists 
                        : <div className="empty-modules-mesg text-center center-message">
                            {S.getLocaleText("personalisedSkillsView.noModulesAvailableForFilter")}
                          </div>
                }
            </div>
        );
        return toRender;
    },

    renderInfoText: function (ctrCls = "", leftInlineStyle, proficiencyDescriptionHeight) {
        return <div className={`info-ctr ${ctrCls}`}
            ref={(e) => {
                if (e) {
                    e.style?.setProperty('--leftInlineStyle', `${leftInlineStyle}px`);
                    e.style?.setProperty('--proficiencyDescriptionHeight', `${proficiencyDescriptionHeight + 70}px`);
                }
            }}
        >
            <AppIcon isNewIcon={false} iconCls={"icon-info"} ctrCls={"info-icon"} />
            <div className={"info-text"}> {S.getLocaleText("personalisedSkillsView.proficiencyDescriptionText")}</div>
        </div>
    },

    renderArtficats: function () {
        var artifacts = this.state.artifactSearchResult;
        artifacts = artifacts.filter(function(artifact) {
            var isFiltered = Object.values(this.state.artifactsFilters).every(function(filter) {
                if(filter.options.length === 0) {
                    return true;
                }
                return filter.options.find(function(option) {
                    var fieldName = artifact[filter.fieldName];
                    if(filter.fieldName === "type") {
                        fieldName = artifact.artifactType;
                    }
                    else if(filter.fieldName === "published_date" ) {
                        fieldName = artifact.publishedOn;
                    }
                    if(filter.fieldName === 'published_date') {
                        return new Date(moment(fieldName).format('MMM YYYY')).valueOf() === option.value;
                    }
                    else if(filter.fieldName === 'completionStatus') {
                        if(option.value === 3) {
                            return artifact.isEnrolledAlready && artifact.isComplete;
                        } else if(option.value === 2) {
                            return artifact.isEnrolledAlready && !artifact.isComplete;
                        }
                    }
                    return fieldName === option.value;
                });
            })
            return isFiltered;
        }, this);

        if (this.state.searchText.length > 0) {
            artifacts = artifacts.filter(function (artifact) {
                return artifact.name.toLowerCase().includes(this.state.searchText.toLowerCase());
            }, this);
        }

        var me = this;
        artifacts = artifacts.sort(function(artifactItem1,artifactItem2){
            var firstValue = '';
            var nextValue = '';

            switch(me.state.sortOrder) {
                case me.sortOrder.SKILL_NAME_ASC: 
                    firstValue = artifactItem1.name.toLowerCase();
                    nextValue = artifactItem2.name.toLowerCase();
                    break;
                case me.sortOrder.SKILL_NAME_DESC: 
                    firstValue = artifactItem2.name.toLowerCase();
                    nextValue = artifactItem1.name.toLowerCase();
                    break;
                case me.sortOrder.ENROLLMENT_DATE_ASC: 
                    firstValue = new Date(artifactItem1.enrolledOn);
                    nextValue = new Date(artifactItem2.enrolledOn);
                    break;
                case me.sortOrder.ENROLLMENT_DATE_DESC: 
                    firstValue = new Date(artifactItem2.enrolledOn);
                    nextValue = new Date(artifactItem1.enrolledOn);
                    break;
            }

            if (firstValue < nextValue) {
                return -1;
            }
            if (firstValue > nextValue) {
                return 1;
            }
            // names must be equal
            return 0;
        }, this);

        return (
            <div className="enrolled-artifacts">
                {
                    artifacts.length > 0 
                        ?   (
                            <SkilltronUI.view.explore.nlpsearch.ExploreModuleListing 
                                ctrCls={"all-module-results"}
                                showSkillInfo={true}    
                                isInResultsMode={true}
                                modules={artifacts}
                                listHeading={""}
                                recordsShownCount={artifacts.length}
                                userContext={this.props.userContext}
                                isJourneyMode={false}
                                user={this.props.user}
                                openArtifactViewDirectly={true}
                            /> )
                        : ( 
                            <div className="empty-modules-mesg text-center center-message">
                                {S.getLocaleText("personalisedSkillsView.noArtifactsAvailableForFilter")}
                            </div>
                        )
                }
            </div>
        );
    },

    getModulesSourceForFiltering: function () {
        return this.state.moduleDetails;
    },
    getTitleForModuleFiltering: function () {
        return S.getLocaleText("ListingViewSkillDetails.filterByText");
    },

    onNSFWContentReport: function () {
        this.setState({
            exploreViewUpdateKey: new Date().valueOf()
        });
    },

    renderSkillExplorerView: function () {
        var isLoaded = this.isDataFetched();
        var searchParams = {
            searchText: this.state.searchText,
            user: this.props.user,
            skillId: parseInt(this.props.skillId || 0),
            toExcludeEnrolledModules: true,
            userContext: this.props.userContext
        };
        
        var moduleSearchPromise = !this.state.isExploreViewLoaded
                            ? Skilltron.app.SearchHelper.search(searchParams)
                            : Skilltron.app.SearchHelper.retrieve(searchParams);

        return (
            <div className="skill-explore-view-ctr">
                <SkilltronUI.view.exploration.ModuleSearchResultsView ctrCls={"v-span-viewport-below-top-bar gr-full-width skill-explore-view {0}".format(isLoaded ? "" : "display-hidden")}
                                                                         searchText={this.state.searchText || ""}
                                                                         moduleSearchPromise={moduleSearchPromise}
                                                                         user={this.props.user}
                                                                         userContext={this.props.userContext}
                                                                         skillId={parseInt(this.props.skillId || 0)}
                                                                         onSearchPerformed={this.onSearchPerformed}
                                                                         isPersonalizedSkillsView={true}
                                                                         hideEnrollBtn={this.props.isSkillSelectView}
                                                                         canShowTabsAsLabels={true}
                                                                         canMapArtifactsToSkillId={true}
                                                                         key={"search-{0}-{1}-{2}".format(this.props.skillId || 0,this.state.searchText, this.state.exploreViewUpdateKey)}/>
                {
                    (!this.state.isExploreViewLoaded || !isLoaded ) &&
                    <div className="center-message modules-container search-results">
                        <div className={"development-journey-container text-center"}>
                            <div className="text-center center-message">
                                <div className="loading-spinner"/>
                                { S.getLocaleText("skillDetailedView.journey.plan.fetchingContent") }
                            </div>
                        </div>
                    </div> 
                }
                {isLoaded 
                    && (this.state.searchText.length > 0 || !this.state.noSearchData) 
                    && this.renderSearchForm()}
            </div>
        )
    },

    onSearchPerformed: function (currentLoadingState, isNoSearchResult) {
        if(this.state.isExploreViewLoaded !== currentLoadingState) {
            this.setState({
                isExploreViewLoaded: currentLoadingState,
                noSearchData: isNoSearchResult
            });
        }
    },

    skillInfo: function() {
        var isDescriptionAvailable = this.props.skillDetail.description && this.props.skillDetail.description.length > 0,
         isProficiencyAvailable = this.props.skillDetail.proficiencyLevel && this.props.skillDetail.proficiencyLevel.length > 0,
         canShowProficiencyInfo = this.props.user.isLxpGrowthClient() ? !!this.props.skillProgress?.currentProficiencyLevel : isProficiencyAvailable && (!!this.props.skillDetail.targetProficiencyLevel || !!this.props.skillDetail.careerTargetProficiencyLevel) ;
        if(!this.state.loadingState && !isDescriptionAvailable && !isProficiencyAvailable)
        {
            return (
                <div className="skill-info-container">
                    <div className="about-skill">{S.getLocaleText("personalisedSkillsView.noDescriptionText")}</div>
                </div>
            );
        }

        if(canShowProficiencyInfo)
        {
            var proficiencyDescriptions = this.props.skillDetail.proficiencyLevel,
                currentSkillProficiencyLevel = this.props.user.isLxpGrowthClient() ? this.props.skillProgress?.currentProficiencyLevel : this.props.skillDetail.currentProficiencyLevel,
                targetProficiencyLevel = this.props.user.isLxpGrowthClient() ? 5 :this.props.skillDetail.targetProficiencyLevel,
                careerTargetProficiencyLevel = this.props.skillDetail.careerTargetProficiencyLevel,
                enrollmentType = this.props.skillDetail.enrollmentType;
            var proficiencyDescriptionHeight = (ReactDOM.findDOMNode(this.refs.skillProficiencyDescRef) && ReactDOM.findDOMNode(this.refs.skillProficiencyDescRef).getBoundingClientRect().height || 0);
            var proficiencyLayout = proficiencyDescriptions.map(function (desc, index) {
                var isCurrentProfLevel = desc.levelId === currentSkillProficiencyLevel,
                    isTargetProfLevel = desc.levelId === targetProficiencyLevel,
                    isCareerTargetProfLevel = desc.levelId === careerTargetProficiencyLevel,
                    canShowDescription = desc.levelId === this.state.selectedProficiencyLevel,
                    isGrowthTargetLevel = desc.levelId === this.props.skillProgress.currentProficiencyLevel + 1  
                    isCrossedLevel =
                        this.props.skillProgress?.initialProficiencyLevel ==
                        this.props.skillProgress?.currentProficiencyLevel
                            ? desc.levelId ==
                              this.props.skillProgress?.initialProficiencyLevel
                            : desc.levelId >=
                                  this.props.skillProgress
                                      ?.initialProficiencyLevel &&
                              (desc.levelId <
                                  this.props.skillProgress
                                      ?.currentProficiencyLevel || (desc.levelId == this.props.skillProgress?.currentProficiencyLevel && (this.props.skillProgress?.progressPercentage > 0 && this.props.skillProgress?.progressPercentage < 100))),
                        (me = this); 
                var leftInlineStyle= 0, rightPadding = 0;
                if(index === proficiencyDescriptions.length - 1 ){
                    rightPadding = 70;
                }
                leftInlineStyle = (380 * (index/(proficiencyDescriptions.length-1))) - rightPadding;
                return (
                    <div 
                        key={index + 1}
                        ref="level-number-ref"
                        className={"level-number {0} {1} {2}".format( canShowDescription  ? "selected" : "", isCrossedLevel ? "crossed" : "",isGrowthTargetLevel ? "outlined" : "" )} 
                        onClick={function(){
                            me.setState({
                                selectedProficiencyLevel: desc.levelId
                            }, function() {
                                me.setState({});
                            });
                        }}
                    >
                        {S.getLocaleText("common.level").format(desc.levelId)}
                        {   isCurrentProfLevel && 
                            <div className={"level-indicator current {0} {1}".format(currentSkillProficiencyLevel===targetProficiencyLevel  ? "margin-bottom" : "",index === 0 ? "left" : "")}>
                                <AppIcon ctrCls="" iconCls={"icon-skill-location"} isNewIcon={true}/>
                                {S.getLocaleText("personalisedSkillsView.currentLevelLabel")}   
                            </div>}
                        {   isTargetProfLevel && 
                            <div className={"level-indicator target {0}".format(index === 0 ? "left" : "")}>
                                <AppIcon ctrCls="" iconCls={"icon-flag"} isNewIcon={true}/>
                                {S.getLocaleText("personalisedSkillsView.targetLevelLabel")}
                            </div>}
                        {   isCareerTargetProfLevel && 
                            <div className={"level-indicator career {0} {1} {2}".format(index === 0 ? "left" : "", isCurrentProfLevel || isTargetProfLevel ? "margin-bottom" : "", isCurrentProfLevel && isTargetProfLevel ? "margin-bottom-50" : "" )}>
                                <AppIcon ctrCls="" iconCls={"icon-flag"} isNewIcon={true}/>
                                {S.getLocaleText("personalisedSkillsView.careerLevelLabel")}
                            </div>}
                        {canShowDescription && 
                            <div ref={"skillProficiencyDescRef"} style={Skilltron.app.AppHelper.isRtl() ? {"right": "-{0}px".format(leftInlineStyle)} : {"left": "-{0}px".format(leftInlineStyle)}} className="level-desc">
                                <div className="desc">{desc.description}</div>
                                <div style={Skilltron.app.AppHelper.isRtl() ? {"right": "{0}px".format(index?leftInlineStyle+45:42)} : {"left": "{0}px".format(index?leftInlineStyle+45:42)}} className="arrow-up"/>
                            </div>}
                        {
                            canShowDescription && !this.props.user.isLxpGrowthClient() && this.renderInfoText("",leftInlineStyle,proficiencyDescriptionHeight)
                        }
                        {
                            isTargetProfLevel && !canShowDescription 
                                ? <div className="ripple" />
                                : ""
                        }
                    </div>
                )
            },this);

            var proficiencyLevelBarWidthCls = 'full-width';
            if(isProficiencyAvailable)
            {
                if(proficiencyDescriptions.length == 2 )
                {
                    proficiencyLevelBarWidthCls = 'half-width'
                }
                else if(proficiencyDescriptions.length == 3) {
                    proficiencyLevelBarWidthCls = 'three-fourth-width'
                }
            }
        }
        var proficiencyDescriptionsWithProgress = proficiencyDescriptions?.map((proficiency,index) => {
            var proficiencyWithProgress = proficiency;
            proficiencyWithProgress["progressPercentage"] = 0;
            if(proficiency?.levelId === this.props.skillProgress?.currentProficiencyLevel){
               proficiencyWithProgress["progressPercentage"] = this.props.skillProgress?.progressPercentage ;
            }
            if(this.props.skillProgress?.initialProficiencyLevel < this.props.skillProgress?.currentProficiencyLevel && proficiency?.levelId < this.props?.skillProgress?.currentProficiencyLevel && proficiency?.levelId >= this.props?.skillProgress?.initialProficiencyLevel){
               proficiencyWithProgress["progressPercentage"] = 100;
            }
            return proficiencyWithProgress;
        })

        var proficiencyLevelInfoForGrowth = proficiencyDescriptionsWithProgress?.slice(0, proficiencyDescriptions?.length - 1)?.map((proficiency) => {
            var barLength = 110 * (proficiencyDescriptions?.length);
            return <div className={'level-progress-container'} style={{width: `calc(110px + (calc(100% - ${barLength}px)/4))`}} >
                  <div className="level-progress-tooltip-container">
                    <div style={{ width: `${proficiency?.progressPercentage}%` , display : "flex" , height : "100%" }}>
                    <SkilltronUI.util.Tooltip
                        message={`${proficiency?.progressPercentage}%`}
                        position={"top"}
                        ctrCls={"level-progress-tooltip"}
                        containerStyles={this.getTooltipStyles(proficiency?.progressPercentage)}
                        >
                        <div className={'level-progress'} />
                    </SkilltronUI.util.Tooltip>
                    </div>
                  </div>
            </div>
        })
     

        return (
            <div className="skill-info-container">
                {
                    isDescriptionAvailable &&
                    <div className="about-skill">
                        <div className="heading show-loading-placeholder">
                            {S.getLocaleText("personalisedSkillsView.aboutTheSkill")}
                        </div>
                        <div className={"description {0}".format(!this.isDataFetched() ? "show-loading-placeholder" : "")}>
                            {this.props.skillDetail.description}
                        </div>
                    </div>
                }
                {
                    canShowProficiencyInfo &&
                    <div className="Skill-proficiency-container">
                        <div className="heading show-loading-placeholder">
                            {this.props.user.isLxpGrowthClient() ? S.getLocaleText("personalisedSkillsView.skillProgressLabel") : S.getLocaleText("personalisedSkillsView.skillProficiencyLabel")}
                        </div>
                        <div style={{height: proficiencyDescriptionHeight + 180}} 
                             className={"level-description {0} {1} {2}".format(!this.isDataFetched() ? "show-loading-placeholder" : "",currentSkillProficiencyLevel===targetProficiencyLevel? "padding-top":"",currentSkillProficiencyLevel===targetProficiencyLevel && currentSkillProficiencyLevel=== careerTargetProficiencyLevel? "padding-top-70":"" )}>
                            <div className={"level-bar {0}".format(proficiencyLevelBarWidthCls)}> 
                             {this.props.user.isLxpGrowthClient() ? proficiencyLevelInfoForGrowth : ''}
                            </div>
                            <div className={"level-container {0}".format(proficiencyLevelBarWidthCls)}>
                                {proficiencyLayout}
                            </div>
                            {this.props.user.isLxpGrowthClient() && this.renderInfoText('progress-info-ctr')}
                        </div>
                    </div>
                }
            </div>
        );
    },

    getActivities: function (moduleId) {
        var moduleActivities = this.state.moduleActivities.find(function(moduleActivity){
            return moduleActivity.moduleId === moduleId;
        });

        this.setState({
            currentlyShowingActivityModuleId: moduleId
        });

        if(moduleActivities) {
            return {
                activities: moduleActivities.activities,
                prePrequisites: moduleActivities.prePrequisites
            }
        }

        return ;
    },


    storeActivities: function (moduleActivity) {
        var moduleActivities = this.state.moduleActivities;
        moduleActivities.push(moduleActivity);
        this.setState({
            moduleActivities: moduleActivities
        });
    },

    closeActivityPopup: function () {
        if(this.state.currentlyShowingActivityModuleId!==0) {
            this.setState({
                currentlyShowingActivityModuleId: 0
            });
        }
    },

    getModulesAndArtifacts: function (fetchModules,fetchArtifacts) {
        var me = this, modulesPromise, artifactsPromise;

        if(fetchModules) {
            modulesPromise = new Promise(function(resolve, reject) {
                var getModulesOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSkillDetailsSummaryForLearner/{0}".format(me.props.skillId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        var moduleList = JSON.parse(data);
                        resolve(moduleList);
                    }
                });
                getModulesOperation.submitRequest();
            });    
        }

        if(fetchArtifacts === true) {
            artifactsPromise = new Promise(function(resolve, reject) {
                var getEnrolledArtifactsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                        "api/artifacts/enrolled?skillId={0}".format(me.props.skillId)
                    ),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    loggingEnabled: me.props.user.isLoggingEnabled(),
                    logSender: "Enrolled Artifacts",
                    userName: me.props.user.userName,
                    dbPointer: me.props.user.dbPointer,
                    callback: function (responseText) {
                        var response = JSON.parse(responseText);
                        var artifacts = response.results.map(Skilltron.model.ArtifactModule.getArtifactModuleData);
                        resolve(artifacts);
                    }
                });
                getEnrolledArtifactsOperation.submitRequest();
            });
        }

        var deferred = [];
        if(fetchModules === true) {
            deferred.push(modulesPromise);
        }
        if(fetchArtifacts === true) {
            deferred.push(artifactsPromise);
        }
        Promise.all(deferred).then(function(resolvedResults) {
            var modules = fetchModules ? [] : me.state.moduleDetails, artifacts = fetchArtifacts ? [] : me.state.artifactSearchResult, resultIndex = 0;
            if(fetchModules === true) {
                var moduleList = (resolvedResults[resultIndex] || []);
                resultIndex++;

                var concludedLiveModules = [], liveModuleIndices = [];
                var modelClass = Skilltron.model.User.isLearner(me.props.userContext) 
                                ? Skilltron.model.skill.LearnerSkillModule 
                                : Skilltron.model.skill.SkillModule;
    
                moduleList.forEach(function (module, i) {
                    if (!module.skillId) {
                        module.skillId = me.props.skillId; // To Ensure skillId is set on the objects below
                    }
                    module = new modelClass(module);
                    if (Skilltron.model.User.isLearner(me.props.userContext)) {
                        module.setAllLearnerModules(modules); // Populate the REFERENCE to allLearnerModules here itself
                    }
                    modules.push(module);
                    if (module.isLiveModule()) {
                        if (!module.isDraft()) {
                            concludedLiveModules.push(module);
                            liveModuleIndices.push(i);
                        }
                    }
    
                });
                if (Skilltron.model.User.isLearner(me.props.userContext)) {
                    // Re-order modules based on their pre-req dependencies for learner.
                    modules = modelClass.reorderModules(modules);
                }
            }
            if(fetchArtifacts === true) {
                artifacts = (resolvedResults[resultIndex] || []);
            }

            me.setState({
                moduleDetails: modules,
                emptyModuleListing: modules.length === 0,
                artifactSearchResult: artifacts,
                moduleFetchingState: me.loadingStates.FETCHED_AND_AVAILABLE
            },function () {
                if (moduleList.length === 0 && fetchModules === true && me.state.artifactSearchResult.length === 0) {
                        var viewState = me.state.viewState ===  me.tabViewState.SKILLMODULESVIEW 
                                ? me.tabViewState.EXPLOREVIEW 
                                : me.state.viewState;
                    me.setState({
                        emptyModuleListing: true,
                            viewState: viewState,
                            isExploreViewLoaded: viewState !== this.tabViewState.EXPLOREVIEW
                    });
                }
                if(modules?.length > 0 && fetchModules === true){
                    const udfFilterFieldIds = getUdfFilterIds(modules);
                    if(udfFilterFieldIds?.length>0){
                         me.setState({
                            moduleFetchingState: me.loadingStates.FETCHING
                        })
                        getModulesWithUDFFilterData(udfFilterFieldIds,modules, me.props.user.organizationalMetaDataFields, me.updateModuleDataWithUDF);
                    }
                }
                if (concludedLiveModules.length > 0 && me.props.user.isLiveFeatureEnabled() && fetchModules === true) {
                    var updateConcludedModulesOnState = function (updatedLiveModules) {
                        var mainList = me.state.moduleDetails;
                        updatedLiveModules.forEach(function (m, i) {
                            var indexInMainList = liveModuleIndices[i];
                            mainList[indexInMainList] = m;
                        });
                        me.setState({
                            moduleDetails: mainList
                        });
                    };

                    Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails(me.isSkillMaster(),
                        concludedLiveModules, updateConcludedModulesOnState);
                }
            });
        });
        
    },

    isSkillMaster: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    },

    updateModuleDataWithUDF(modules){
        this.setState({
            moduleDetails: modules,
            moduleFetchingState: this.loadingStates.FETCHED_AND_AVAILABLE,
        })
    },

    getPreRequisiteModules: function () {
        var me = this;
        this.setState({
            loadingPreRequisites: true
        }, function () {
            var getPreRequisitesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPreRequisiteModuleDetails?moduleId={0}".format(this.props.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var preRequisiteResponse = JSON.parse(data), prePrequisites = [];
                    preRequisiteResponse.forEach(function (module) {
                        prePrequisites.push(new Skilltron.model.skill.LearnerSkillModule(module));
                    });
                    prePrequisites.forEach(function (preRead) {
                        preRead.setAllLearnerModules(prePrequisites);
                    });
                    me.setState({
                        preRequisites: prePrequisites,
                        loadingPreRequisites: false,
                        loadingActivities: false
                    });
                }
            });
            getPreRequisitesOperation.submitRequest();
        });
    },

    getActivitiesUnderModule: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivitiesUnderModuleForLearner/{0}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var activitiesResponse = JSON.parse(data) || [],
                activities = [];
                
                activitiesResponse.forEach(function (activity) {
                    activities.push(new Skilltron.model.LearnerActivity(activity));
                });
                me.setState({
                    activities: activities,
                    loadingActivities: me.props.moduleData.isClassRoomModule()
                }, function () {
                    if (me.props.moduleData.isClassRoomModule() && me.props.moduleData.preRequisiteCount > 0) {
                        me.getPreRequisiteModules();
                    }
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },

    tabViewState: {
        INFO: 1,
        SKILLMODULESVIEW: 2,
        EXPLOREVIEW: 3,
    },

    loadingStates: {
        FETCHING: 0,
        FETCHED_AND_AVAILABLE: 1
    },

    sortOrder: {
        SKILL_NAME_ASC: "skillnameasc",
        SKILL_NAME_DESC: "skillnamedesc",
        ENROLLMENT_DATE_ASC: "enrollmentdateasc",
        ENROLLMENT_DATE_DESC: "enrollmentdatedesc",
        DUE_DATE_ASC: "duedateasc",
        DUE_DATE_DESC: "duedatedesc"
    }

});