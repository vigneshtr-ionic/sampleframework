Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");
const { getUdfFilterIds, getModulesWithUDFFilterData } = require('../../../helpers/MySkillsHelper');
const { SearchVersions } = require('../../../model/enum/SearchVersions');
SkilltronUI.view.corporate.ListingViewSkillDetails = React.createClass({
    mixins: [SkilltronUI.mixin.ModuleFiltersRendererMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        skillDetail: React.PropTypes.object,
        loadingState: React.PropTypes.number,
        skillDetailViewState: React.PropTypes.number,
        skillId: React.PropTypes.number.isRequired,
        onSectionScroll: React.PropTypes.func,
        isExploreView: React.PropTypes.bool,
        userContext: React.PropTypes.number,
        tabViewState: React.PropTypes.number,
        programId: React.PropTypes.number,
        onFilterReadyToRenderWithViewState: React.PropTypes.func,
        leftPaneFilter: React.PropTypes.array,
        fromMySkillsView: React.PropTypes.bool,
        
    },

    getDefaultProps: function () {
        return {
            tabViewState: 1,
            programId: 0,
            onFilterReadyToRenderWithViewState: Utils.emptyFn,
            leftPaneFilter: [],
            fromMySkillsView: false
        };
    },

    getInitialState: function () {
        var initialModuleDetail = this.getMockModulesData();
        return {
            viewState: this.props.tabViewState,
            loadingState: this.loadingStates.FETCHING,
            topOffset: 0,
            moduleDetails: initialModuleDetail,
            emptyModuleListing: false,
            programId: this.props.programId,
            isSearchPerformedForSkillExplorer: false,
            selectedSortType: "",
            selectedSortValue: "",
            inputSearchtext: "",
        }
    },

    componentDidMount: function () {
        if (this.props.tabViewState !== this.tabViewState.BUZZVIEW) {
            this.getModulelisting();
        } else {
            this.props.onFilterReadyToRenderWithViewState(null, this.state.viewState, 3);
            this.setLoaded();
        }
        window.addEventListener("on-search", this.triggerNewSearch);
        window.addEventListener("open-module",this.openSuggestionItem);
        window.addEventListener("open-card-details", this.openItemClicked);
    },

    triggerNewSearch : function(e){
        var value = e.detail.term;
        this.setState({
            inputSearchtext: value
        });     
    },

    setLoaded: function () {
        this.setState({
            loadingState: this.loadingStates.FETCHED_AND_AVAILABLE
        }, function () {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        });
    },

    /*componentWillReceiveProps : function() {
        this.getModulelisting();
    },*/

    getModulelisting: function () {
        this.setState({
            loadingState: this.loadingStates.FETCHING,
            emptyModuleListing: false
        });
        var me = this;
        if (this.state.viewState === 2) {
            me.props.onFilterReadyToRenderWithViewState(null, me.state.viewState, 1);
        } else {
            var modelClass = Skilltron.model.User.isLearner(this.props.userContext) ? Skilltron.model.skill.LearnerSkillModule : Skilltron.model.skill.SkillModule;
            var apiUrl = Skilltron.model.User.isLearner(this.props.userContext) && this.props.isExploreView ?
                "api/module/getSkillDetailsSummaryForExplore/{0}" : "api/module/getSkillDetailsSummaryForLearner/{0}?sortOrder={1}";
            var getSkillInfo = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl.format(me.props.skillId, me.state.selectedSortValue)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var moduleList = JSON.parse(data), modules = [], concludedLiveModules = [], liveModuleIndices = [];
                    var programId = (moduleList.length > 0) ? moduleList[0].programId : 0;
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
                    me.setState({
                        moduleDetails: modules,
                        programId: programId,
                        loadingState: me.loadingStates.FETCHED_AND_AVAILABLE,
                    }, function () {
                        if (moduleList.length === 0 && !me.props.isExploreView) {
                            me.setState({
                                emptyModuleListing: true
                            });
                        }
                        if (concludedLiveModules.length > 0 && me.props.user.isLiveFeatureEnabled()) {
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
                        if (modules.length > 0 && !(Skilltron.model.User.isLearner(this.props.userContext) && me.props.isExploreView)) {
                            const udfFilterFieldIds = getUdfFilterIds(modules);
                            if(udfFilterFieldIds?.length>0){
                                 me.setState({
                                    loadingState: me.loadingStates.FETCHING
                                })
                                getModulesWithUDFFilterData(udfFilterFieldIds,modules, me.props.user.organizationalMetaDataFields, me.updateModuleDataWithUDF);
                            }
                            else{
                                me.props.onFilterReadyToRenderWithViewState(me.renderFilterForModules(), me.state.viewState, 1);

                            }                                                  
                        }
                    });

                }
            });
            getSkillInfo.submitRequest();
        }
    },

    updateModuleDataWithUDF(modules){
        this.setState({
            moduleDetails: modules,
            loadingState: this.loadingStates.FETCHED_AND_AVAILABLE,
        }, ()=>{
            this.props.onFilterReadyToRenderWithViewState(this.renderFilterForModules(), this.state.viewState, 1);
        })
    },

    isSkillMaster: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    },

    // Mixin method being implemented in consumer
    getModulesSourceForFiltering: function () {
        return this.state.moduleDetails;
    },
    getTitleForModuleFiltering: function () {
        return S.getLocaleText("ListingViewSkillDetails.filterByText");
    },

    render: function () {
        var showTab = (this.props.skillDetailViewState === this.redirectedFrom.SKILLLISTING || this.props.skillDetailViewState === this.redirectedFrom.BUZZVIEW)
        var tabs = [{
            name: S.getLocaleText("ListingViewSkillDetails.tabs.infoTabText"),
            data: 1,
            ctrCls: "learner-info-tab",
            active: this.state.viewState === 1
        }];
        if (this.props.user.toDisplayExploreTab()) {
            tabs.push({
                name: S.getLocaleText("ListingViewSkillDetails.tabs.exploreTabText"),
                data: 2,
                ctrCls: "learner-explore-tab",
                active: this.state.viewState === 2
            });
        }

        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                name: S.getLocaleText("common.buzz"),
                data: 3,
                ctrCls: "learner-buzz-tab",
                active: this.state.viewState === 3
            });
        }
        var leftPaneFilter = "";
        const searchLearnerPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        if ((this.state.viewState === this.tabViewState.INFOVIEW && this.props.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) && (this.props.skillDetail && this.props.skillDetail.modulesCount > 0)) {
            leftPaneFilter = this.props.leftPaneFilter;
        } else if ((this.props.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) || (this.state.viewState === this.tabViewState.EXPLOREVIEW && !this.state.isSearchPerformedForSkillExplorer && !searchLearnerPreference == SearchVersions.CEREBRO )) {
            leftPaneFilter = Skilltron.model.Skill.getFilterMockData();
        } else {
            // do nothing
        }
        var toRenderLeftPaneFilter = "";
        var fromSkillExplore = this.props.skillDetailViewState === this.redirectedFrom.SKILLEXPLORE;
        if (leftPaneFilter && !fromSkillExplore && (this.state.viewState != 2 && searchLearnerPreference != SearchVersions.CEREBRO ) ) {
            toRenderLeftPaneFilter = (<div className="left-pane-filter">
                {leftPaneFilter}
            </div>);
        }

        var toRender;
        switch (this.state.viewState) {
            case this.tabViewState.INFOVIEW:
                toRender = this.renderSkillInfoView(showTab);
                break;
            case this.tabViewState.EXPLOREVIEW:
                toRender = searchLearnerPreference == SearchVersions.CEREBRO ? this.renderExploreSearchV2() : this.renderSkillExplorerView();
                break;
            case this.tabViewState.BUZZVIEW:
                toRender = <div className={"corporate-learner-landing-page"}>
                    <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView user={this.props.user}
                                                                            isFullScreen={true}
                                                                            shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT}
                                                                            contextId={this.props.skillId}
                                                                            toShowOnlyContentFolders={Skilltron.model.User.isLearner(this.props.userContext) && this.props.user.canShowContentFolderTile()}
                                                                            isCommonEntityFilterRequired={false}
                                                                            programId={this.state.programId}
                                                                            userContext={this.props.userContext}/>
                </div>;
                break;
        }

        var tabView = showTab ?
            <TabbedComponent tabs={tabs} ctrCls={"new-tabs-container hidden-xs"} iconCls={"icon-mmodule-count"}
                             onTabSelection={this.changeViewState}/> : null;

        return (
            <div className={"skill-detail-right-pane"}>
                <div className="skill-detail-tabs-ctr">
                    {tabView}
                    <div className='search-bar-v2' >
                    {this.state.viewState == this.tabViewState.EXPLOREVIEW && searchLearnerPreference == SearchVersions.CEREBRO && this.renderSearchForm()}
                    </div>
                    {toRenderLeftPaneFilter}
                    {toRender}
                </div>
            </div>);
    },

    openSuggestionItem : function (e){
        if(isNaN(e.detail.id)){
            this.getArtefactDetails(e.detail.id)
        }
        else{
            this.getModuleDetails(e.detail.id)
        }
    },

    renderExploreSearchV2:function(){
        return (
            <div className="skill-explore-view-ctr content-folder-widget ">
                <SkilltronUI.view.searchV2.SearchWidgetV2
                    ctrCls={'new-content-folder'}
                    inputSearchtext={this.state.inputSearchtext}
                    skillId={this.props.skillId}
                    isSkillPage={true}
                    user={this.props.user}
                    showReportOption={this.props.user.isNSFWContentManagementEnabled()}
                />
            </div>
        )
    
},

openItemClicked:function(e){
    if(e.detail.type == 1) this.getModuleDetails(e.detail.id)
    else if (e.detail.type == 2 ) this.getArtefactDetails(e.detail.id)
},

renderSearchForm: function () {
        return (
                <SkilltronUI.view.searchV2.SearchBarV2 
                    searched={this.state.inputSearchtext?.trim().length > 0 && this.state.inputSearchtext!=="*"}
                    value={this.state.inputSearchtext}
                    userContext={this.props.userContext}
                    user={this.props.user}
                    isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled() ? true:null}
                />
        );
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
        console.log("url",Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),)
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

    openModule: function (module) {
        if(module.isArtifact()) {
            Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH, true);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

   
    changeViewState: function (tabIndex, viewState) {
        var skillDetailViewState = viewState === this.tabViewState.BUZZVIEW ? 3 : 1;
        this.setState({
            viewState: viewState
        }, function () {
            /*
                * Handled state level change for not to re-render left panels
                * If user refresh or Bookmark a tab, In order to fetch same tab and states setting true to replaceUrl
             */
            if (viewState !== this.tabViewState.BUZZVIEW) {
                Skilltron.app.AppHelper.replaceUrl("/skill/{0}/{1}/{2}".format(this.props.skillId, 1, viewState), true);
            } else {
                Skilltron.app.AppHelper.replaceUrl("/skill/{0}/{1}/{2}/buzz/".format(this.props.skillId, this.state.programId, 3), true);
            }
            this.props.onFilterReadyToRenderWithViewState(null, viewState, skillDetailViewState);
        });
    },

    selectSortType: function (data) {
        this.setState({
            selectedSortType: data ? data : null,
            selectedSortValue: data ? data.value : null
        }, function () {
            this.getModulelisting();
        });
    },

    renderSkillInfoView: function (showTab) {
        var dueDateOption = {
            value: "dueDate",
            label: S.getLocaleText("todoList.sortOptions.dueDate")
        };
        var enrolledDateOption = {
            value: "enrollmentDate",
            label: S.getLocaleText("todoList.sortOptions.enrollmentDate")
        };
        if (this.state.selectedSortType) {
            if (this.state.selectedSortType.value === "enrollmentDate") {
                enrolledDateOption = {
                    value: "enrollmentDateDesc",
                    label: S.getLocaleText("todoList.sortOptions.enrollmentDateDesc")
                };
            }
            if (this.state.selectedSortType.value === "dueDate") {
                dueDateOption = {
                    value: "dueDateDesc",
                    label: S.getLocaleText("todoList.sortOptions.dueDateDesc")
                };
            }
        }
        var sortOptions = [
            dueDateOption,
            enrolledDateOption,
            {
                value: "recentlyAccessed",
                label: S.getLocaleText("todoList.sortOptions.recentlyAccessed")
            }
        ];
        return (
            <div className="skill-info-view" style={{marginTop: showTab ? 15 : 0}}>
                {this.state.moduleDetails.length > 0  &&
                    <div className="learner-sort-ctr" key="pending-courses-sort">
                        <AppIcon ctrCls="sort-icon" iconCls="sort-down-icon-18" isNewIcon={true}/>
                        <SelectControl className={"learner-sort-dropdown "}
                                       value={this.state.selectedSortType}
                                       options={sortOptions}
                                       onChange={this.selectSortType}
                                       clearable={false}
                                       searchable={false}
                                       aria-expanded={false}
                                       placeholder={S.getLocaleText("common.sortByPlaceHolder")}
                        />
                    </div>}
                <Scrollbars style={{zIndex: 1}}>
                    <div className="skill-info-container full-height">
                        {this.renderAboutSkillData()}
                        {this.renderExplorationMessage()}
                        {this.rendermoduleListing()}
                    </div>
                </Scrollbars>
            </div>
        );
    },

    renderExplorationMessage: function () {
        var toRender = "";
        if (this.state.viewState === 1 && !this.props.isExploreView) {
            var exploreMessage = "";
            if (this.state.emptyModuleListing) {
                if (this.props.user.toDisplayExploreTab()) {
                    exploreMessage = <div className={"explore-list-message"}>
                        {S.getLocaleText("exploreView.emptyListMessage")}
                        <span className={"explore-nav"}
                              onClick={this.moveToExplore}>{S.getLocaleText("common.here")}.</span>
                    </div>;
                } else {
                    exploreMessage = <div className={"explore-list-message"}>
                        {S.getLocaleText("ListingViewSkillDetails.noEnrolledModulesMessage")}
                    </div>;
                }
            }

            toRender = (<div className={"listing-heading hidden-xs"}>
                <div className={"sections-heading"}>
                    {S.getLocaleText("ListingViewSkillDetails.enrolledModulesLabel")}
                </div>
                {exploreMessage}
            </div>);
        }
        return toRender;
    },

    moveToExplore: function () {
        this.setState({
            viewState: 2
        }, function () {
            this.props.onFilterReadyToRenderWithViewState(null, this.state.viewState, 1);
        });
    },

    renderAboutSkillData: function () {
        var description = this.props.loadingState === 0
                ? "Contrary to popular belief, Lorem Ipsum is not simply random text. It has roots in a piece of classical Latin literature from 45 BC, making it over 2000 years old. Richard McClintock, a Latin professor at Hampden-Sydney College in Virginia, looked up one of the more obscure Latin words, consectetur, from a Lorem Ipsum passage, and going through the cites of the word in classical literature, discovered the undoubtable source. Lorem Ipsum comes from sections 1.10.32 and 1.10.33 of (The Extremes of Good and Evil) by Cicero, written in 45 BC. This book is a treatise on the theory of ethics, very popular during the Renaissance. The first line of Lorem Ipsum The standard chunk of Lorem Ipsum used since the 1500s is reproduced below for those interested. Sections 1.10.32 and 1.10.33 from by Cicero are also reproduced in their exact original form, accompanied by English versions from the 1914 translation by H. Rackham."
                : (this.props.skillDetail) ? this.props.skillDetail.skill.description : "",
            aboutView = (
                <div className="skill-info-tile section-1">
                    <div id="section-1" className="aboutSkill">
                        {(this.state.viewState === 1) ? <div className="skill-info-tile-title">
                            <div
                                className="show-loading-placeholder">{S.getLocaleText("ListingViewSkillDetails.aboutTheSkill")}</div>
                        </div> : ""}
                    </div>
                    <div className="skill-description-text">
                        <span
                            className="show-loading-placeholder-without-animation"
                            dangerouslySetInnerHTML={
                                {
                                    __html: (this.state.viewState === 1 ? description.sanitizeForXSS() :
                                        S.getLocaleText("ListingViewSkillDetails.pickModulesToLearn"))
                                }
                            }/>
                    </div>
                    <hr/>
                </div>
            );

        if (this.props.loadingState === 2) {
            return (this.props.skillDetail.skill.description.length === 0 ? null : aboutView);
        } else {
            return aboutView;
        }
    },

    redirectToModule: function (moduleId) {
        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleId));
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isExploreView={this.props.isExploreView}
                                                                                onEnrolled={this.updateModuleState}
                                                                                hideEnrollBtn={this.props.fromMySkillsView}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    updateModuleState: function (module) {
        var modules = this.state.moduleDetails;
        var moduleToUpdate = modules.find(function (moduleRecord) {
            return moduleRecord.moduleId === module.moduleId;
        });
        if (moduleToUpdate.isClassRoomModule()) {
            moduleToUpdate.batchInfo.batchId = module.batchInfo.batchId;
        }
        this.setState({
            moduleDetails: modules
        });
    },

    renderRecommendedModuleListing: function () {
        var uiView = (
            <div className="recommended-modules-ctr">
                <div className="text-center recommended-modules-text">
                    {S.getLocaleText("ListingViewSkillDetails.notEnrolledToModulesMessage")}
                </div>
                <SkilltronUI.view.explore.ExploreModuleListing ctrCls={"col-xs-12 "}
                                                               showSkillInfo={false}
                                                               modules={this.state.moduleDetails}
                                                               isJourneyMode={false}
                                                               listHeading={S.getLocaleText("ListingViewSkillDetails.recommendedModulesForYou")}
                                                               user={this.props.user}
                                                               userContext={this.props.userContext}/>
            </div>
        );
        return uiView;
    },

    rendermoduleListing: function () {
        var modulesToRender = this.filterSearchResults(this.state.moduleDetails);
        var moduleTypes = this.getModuleTypeOptions(modulesToRender);
        var moduleLists = moduleTypes.map(function (type, index) {
            var moduleTypeElems = modulesToRender.filter(function (module) {
                if (module.moocPartnerId !== 0) {
                    return module.moocPartnerId === type.moocPartnerId && module.moocCourseProviderName === type.typeName;
                } else {
                    return module.moocPartnerId === type.moocPartnerId && module.moduleType === type.moduleType;
                }
            });

            if (moduleTypeElems.length === 0) {
                return null;
            }

            var moduleListElements = moduleTypeElems.map(function (moduleInfo) {
                var moduleItemClick = (this.state.emptyModuleListing || this.props.isExploreView) ? this.renderModuleDetails : Utils.emptyFn;
                var isExternalProvider = moduleInfo.isExternalProvider();
                if (moduleInfo.isInWaitlist || (moduleInfo.batchInfo && moduleInfo.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT)) {
                    moduleItemClick = this.renderModuleDetails;
                }
                var showUnEnrollButton = !this.props.isExploreView && moduleInfo.isUserSelfEnrolledToModule() && !moduleInfo.isComplete;
                if (moduleInfo.isClassRoomModule() && (moduleInfo.batchInfo && moduleInfo.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED)) {
                    showUnEnrollButton = false;
                }
                var moduleItemCls = (this.props.isExploreView || this.state.emptyModuleListing) ? "explore-skill-detail" : "user-skill-detail";
                if (moduleInfo.isLiveModule()) {
                    moduleInfo.isEnrolledInSkill = true; // Since enrolled in skill only can be listed here, marking it as true
                }
                return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                                  ctrCls={moduleItemCls}
                                                                  showUnEnrolledButton={this.state.viewState === this.tabViewState.INFOVIEW && showUnEnrollButton}
                                                                  showModuleImage={true}
                                                                  userContext={this.props.userContext}
                                                                  moduleData={moduleInfo}
                                                                  renderLoadingItem={this.state.loadingState === this.loadingStates.FETCHING}
                                                                  onModuleItemClick={moduleItemClick}
                                                                  onUnEnrolling={this.unEnrollingFromModule}
                                                                  isDueDateNeeded={!this.props.isExploreView || !this.state.emptyModuleListing}
                                                                  isStatusInfoNeeded={!this.props.isExploreView || !this.state.emptyModuleListing}
                                                                  canAccessModule={(!this.props.isExploreView && !this.state.emptyModuleListing) && !moduleInfo.isInWaitlist}
                                                                  isProgressBarNeeded={!this.props.isExploreView || !this.state.emptyModuleListing}
                                                                  isTypeDurationNeeded={true}
                                                                  isExternalProvider={isExternalProvider}
                                                                  key={moduleInfo.moduleId}
                                                                  canShowVersionTag = {true}/>;
            }, this);
            var moduleListingView = (
                <div id={"section-" + (2 + index)} key={type.typeName + type.moduleType}
                     className={"skill-info-tile " + (this.state.loadingState === this.loadingStates.FETCHING ? "loading-view" : "")}>
                    <div className="aboutSkill">
                        <div className="skill-info-tile-title sub-title">
                            <div className="show-loading-placeholder">{type.pluralTypeName}</div>
                        </div>
                    </div>
                    <div className={"section-" + (2 + index)}>
                        {moduleListElements}
                    </div>
                </div>
            );
            if (this.state.loadingState === this.loadingStates.FETCHING) {
                return moduleListingView;
            } else {
                return (this.state.moduleDetails.length === 0 ? null : moduleListingView);
            }
        }, this);

        var toRender;
        if (this.state.loadingState === this.loadingStates.FETCHING) {
            toRender = moduleLists[0];
        } else {
            toRender = moduleLists;
        }
        return toRender;
    },

    getModuleTypeOptions: function (modulesSource) {
        var moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        moduleTypes.forEach(function (m) {
            m.moocPartnerId = 0;
        });

        modulesSource = modulesSource || this.state.moduleDetails;
        modulesSource.forEach(function (module) {
            if (module.moocPartnerId) {
                var existingModuleType = moduleTypes.find(function (type) {
                    return type.moduleType === module.moduleType && type.moocPartnerId === module.moocPartnerId;
                });
                if (!existingModuleType) {
                    moduleTypes.push({
                        moduleType: module.moduleType,
                        typeName: module.moocCourseProviderName,
                        pluralTypeName: "{0} {1}".format(module.moocCourseProviderName, S.getLocaleText("common.modules")),
                        moocPartnerId: module.moocPartnerId
                    });
                }
            }
        });
        return moduleTypes;
    },
    unEnrollingFromModule: function (moduleId) {
        var modules = this.state.moduleDetails;
        var unEnrolledIndex = modules.findIndex(function (module) {
            return module.moduleId == moduleId;
        }, this);
        modules.splice(unEnrolledIndex, 1);
        this.setState({
            moduleDetails: modules
        }, function () {
            Skilltron.app.AppHelper.fire("corporateflow:unenrollFromModule", this);
        });
    },
    setSectionPresent: function (section) {
        this.props.onSectionScroll(section);
    },

    getMockModulesData: function () {
        return [new Skilltron.model.skill.SkillModule({moduleId: 1}),
            new Skilltron.model.skill.SkillModule({moduleId: 2}),
            new Skilltron.model.skill.SkillModule({moduleId: 3})];
    },

    searchPerformedForSkillExplorer: function (isSearchPerformedForSkillExplorer) {
        this.setState({
            isSearchPerformedForSkillExplorer: isSearchPerformedForSkillExplorer
        }, function () {
            this.props.onFilterReadyToRenderWithViewState(null, this.state.viewState, 1);
        });
    },

    renderSkillExplorerView: function () {
        var searchParams = {
            searchText: "",
            user: this.props.user,
            skillId: parseInt(this.props.skillId || 0),
            toExcludeEnrolledModules: true,
            userContext: this.props.userContext
        };
        return <SkilltronUI.view.exploration.ModuleSearchResultsView
            ctrCls="v-span-viewport-below-top-bar gr-full-width skill-explore-view"
            searchText={""}
            isSkillExplorerView={true}
            moduleSearchPromise={Skilltron.app.SearchHelper.retrieve(searchParams)}
            user={this.props.user}
            userContext={this.props.userContext}
            skillId={parseInt(this.props.skillId || 0)}
            onSearchPerformedForSkillExplorer={this.searchPerformedForSkillExplorer}
            key={"search-{0}-{1}".format("", searchParams.skillId || 0)}/>;
    },

    tabViewState: {
        INFOVIEW: 1,
        EXPLOREVIEW: 2,
        BUZZVIEW: 3
    },

    redirectedFrom: {
        SKILLLISTING: 1,
        SKILLEXPLORE: 2,
        BUZZVIEW: 3
    },

    loadingStates: {
        FETCHING: 0,
        FETCHED_AND_AVAILABLE: 1
    }


});
