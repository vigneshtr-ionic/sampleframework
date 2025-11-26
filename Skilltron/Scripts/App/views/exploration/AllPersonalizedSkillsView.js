const { default: withUniqueId } = require("../../components/hoc/uniqueIdForComponents/withUniqueId");
const { SearchVersions } = require("../../model/enum/SearchVersions");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

const AllPersonalizedSkillsView = React.createClass({
    
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        loadAsOverlay: React.PropTypes.bool,
        onBack: React.PropTypes.func
    },
    
    getDefaultProps: function () {
        return {
            loadAsOverlay: false,
        }
    },

    getInitialState: function () {
        return {
            viewState: 1,
            enrolledSkills:[],
            groupedSkills:[],
            selectedSkillIds: [],
            selectedProgramIds: [],
            toOpenSelectedSKillsView: false,
            showAlredyEnrolledSkills: false,
            saveSelectedSkillIds: [],
            viewState: 1,                  //for tabs
            inputSearchtext: "",
            searchText: "",
            sortOrder: this.sortOrder.ASC,
            searchResults: [],
            emptySkillImageLoaded: false,
            isEnrolledSkillsLoaded: false,
            isArtifactsCountLoading: true
        }
    },

    componentDidMount: function () {
        this.getSkills();
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.checkAndSetSkillEnrollment);
    },

    componentWillUnmount: function() {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.checkAndSetSkillEnrollment);
    },

    getSkillProgress : async function () {
        var me = this;
        var getSkillProgress =  new Heuristix.AjaxCaller({
            serviceUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-progress/bulk"), 
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(me.state.enrolledSkills?.map((skill)=>  skill.skillId)), 
            callback: function (data){
                var skillProgressData = JSON.parse(data);
                var orderedSkills = me.state.enrolledSkills;
                skillProgressData?.forEach((skillData) => {
                    var index = me.state.enrolledSkills.findIndex((skill) => skillData.skillId === skill.skillId);
                    orderedSkills[index]["completionPercentage"] = skillData?.progressPercentage
                    orderedSkills[index]["completedLearningMinutes"] = skillData?.completedLearningMinutes
                    orderedSkills[index]["targetLearningMinutes"] = skillData?.targetLearningMinutes
                })
                me.setState({
                    enrolledSkills: orderedSkills
                })
            } 
        })
        getSkillProgress.submitRequest();
    },

    getEnrolledSkills: function() {
        var me = this;
        var getEnrolledSkills = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/user/{0}/program-category?excludeNonDisprzSkills={1}".format(this.props.user.userId, !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var skills = JSON.parse(responseText);
                skills = skills.sort(function(skill1,skill2){
                    var firstValue = skill1.name.toLowerCase();
                    var nextValue = skill2.name.toLowerCase();
                    if (firstValue < nextValue) {
                        return -1;
                    }
                    if (firstValue > nextValue) {
                        return 1;
                    }
                    // names must be equal
                    return 0;
                });

                var enrolledSkills = skills.map(function (skill) {
                    skill.enrollmentType = skill.isSelfEnrolled
                        ? Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL
                        : Skilltron.model.Skill.EnrollmentTypes.ROLE_BASED_SKILL;
                    return new Skilltron.model.Skill(skill);
                });

                me.setState({
                    isEnrolledSkillsLoaded: true,
                    enrolledSkills: enrolledSkills
                },function () {
                    if(me.props.user.isLxpGrowthClient()){
                        me.getSkillProgress();
                    }
                });
            }
        });
        getEnrolledSkills.submitRequest();
    },

    getSkills: function() {
        var logSender = "Add Skill Screen (Personalized)";
        var logInfo = {
            module: "Personalized Skill Widget",
            logSender: logSender,
            logText: logSender + " Loaded"
        }
        this.logInitialTime(this.props.user, logInfo);
        var me = this;
        const userSearchPref = this.props.user.isCerebroSearchEnabled();
        var allowedProgramCategories= Object.values(me.props.user.getConfiguredProgramCategoriesForLXP());
        var queryParams = allowedProgramCategories.map(function(programCategoryId) {
            return "programCategoryIds={0}".format(programCategoryId);
        }).join('&');
        queryParams = `${queryParams}&excludeNonDisprzSkills={0}`.format(!!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills)
        var serviceUrl = userSearchPref
            ? Skilltron.app.AppHelper.getModularMonolithApiUrl("api/skills/explore?{0}".format(queryParams))
            : Skilltron.app.AppHelper.getServerUrl("api/skills/explore?{0}".format(queryParams));

        var getMySkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (responseText) {
                var response = JSON.parse(responseText);

                var nonEnrolledSkills = response.map(function (skillData) {
                    return new Skilltron.model.ExplorableSkill(skillData);
                });

                nonEnrolledSkills = nonEnrolledSkills.sort(function(skill1,skill2){
                    var firstValue = skill1.name.toLowerCase();
                    var nextValue = skill2.name.toLowerCase();
                    if (firstValue < nextValue) {
                        return -1;
                    }
                    if (firstValue > nextValue) {
                        return 1;
                    }
                    // names must be equal
                    return 0;
                });

                var groupedSkills = nonEnrolledSkills.groupBy(function(skill){
                    return skill.programCategoryId;
                });

                var groupedSkills = groupedSkills.sort(function(skill1,skill2) {
                    var firstValue = skill1.values[0].programCategoryName.toLowerCase();
                    var nextValue = skill2.values[0].programCategoryName.toLowerCase();
                    if (firstValue < nextValue) {
                        return -1;
                    }
                    if (firstValue > nextValue) {
                        return 1;
                    }
                    // names must be equal
                    return 0;
                });

                var viewState = ((((groupedSkills || [])[0] || {} ).values || [] )[0] || {}).programCategoryId || 0;

                var newState = {
                    allSkills: nonEnrolledSkills,
                    viewState: viewState,
                    groupedSkills: groupedSkills,
                    isArtifactsCountLoading: !userSearchPref,
                    loadingState : nonEnrolledSkills.length > 0 
                                    ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                                    : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                };
                me.setState(newState, function() {
                    if(nonEnrolledSkills.length > 0) {
                        this.changeToAddSkillRoute();
                        Skilltron.app.AppHelper.hideLoadingMask();
                        !userSearchPref && me.getArtifactsCount();  
                    }
                    me.logLoadedTime({}, {serviceUrl})
                });
            }
        });
        getMySkillsOperation.submitRequest();
    },

    getArtifactsCount: function() {
        var me = this;
        var getArtifactsCount = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/artifacts/count"),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var skillIdToArtifactCountMapping = JSON.parse(responseText);
                var allSkills = me.state.allSkills;
                allSkills.forEach(function(skill, index) {
                    var skillIdToArtifactCount = skillIdToArtifactCountMapping.find(function(a) {
                        return a.skillId === skill.skillId;
                    });

                    if(skillIdToArtifactCount) {
                        allSkills[index].artifactsCount = skillIdToArtifactCount.artifactsCount;
                    }
                });

                me.setState({
                    allSkills: allSkills,
                    isArtifactsCountLoading: false
                });
            }
        });
        getArtifactsCount.submitRequest();
    },

    showFetchingMessage: function () {
        if(this.props.loadAsOverlay) {
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("personalisedSkillsView.fetchingMessage")});
            return null;
        }
        
        return (
            <SkilltronUI.util.EmptyDataView 
                ctrCls={this.props.ctrCls}
                iconCls="icon-skill-loading"
                displayMsg={S.getLocaleText("personalisedSkillsView.fetchingMessage")}
            />
        );
    },

    showEmptyData: function () {
        var me = this;
        return (
            this.props.loadAsOverlay 
            ? (
                <div className={"all-personalised-skills-app-overlay {0}".format(this.state.emptySkillImageLoaded ? "" : "hide-visibility")}  onClick={function() {me.props.onBack(false)}}>
                    <div className="all-personalised-skills-empty-view" onClick={function(e) {e.stopPropagation();}}>
                        <div className="header">
                            <div>{S.getLocaleText("personalisedSkillsView.addNewSkills")}</div>
                            <AppButton buttonIconCls="corp-close-icon"
                                    buttonCls="close-btn"
                                    buttonIconCtrCls="corp-close-icon"
                                    isNewIcon={true}
                                    clickHandler={function() {me.props.onBack(false)}}/>
                        </div>
                        <div className="content">
                            <img
                                onLoad={this.onEmptySkillImageLoaded}
                                src={"Images/skills/personalized-skills/empty-data.svg"}
                                className={"no-skill-image"}
                            />
                            <div className="no-skills-msg">{S.getLocaleText("personalisedSkillsView.noSkillsAvailableText")}</div>
                            <AppButton
                                buttonCls="secondary-button" 
                                buttonLabel={S.getLocaleText("personalisedSkillsView.viewEnrolledSkills")} 
                                clickHandler={this.goToPersonalisedSkillsViewAll}
                            />
                        </div>
                    </div>
                </div>
            ) 
            : (
                <SkilltronUI.util.EmptyDataView 
                    ctrCls={this.props.ctrCls}
                    iconCls="icon-skill-loading"
                />
            )
        );
    },

    showData: function () {
        var me = this;
        var onBack = this.props.loadAsOverlay 
                        ? function() { me.props.onBack(false); }
                        : false;
        return (
            <div className={"all-personalised-skills-view {0} v-span-viewport-below-top-bar full-height".format(this.props.loadAsOverlay ? "overlay" : "")}>
                <div className={"full-screen-header bread-crumb"}>
                    <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"} onBack={onBack}/>
                    <div className="source current element">
                        {S.getLocaleText("personalisedSkillsView.addNewSkills")} 
                    </div>
                </div>
                {this.renderAllSkillsView()}
                {this.renderSelectSkillViewOverlay()}
                {this.openSelectedSKills()}
                {this.renderAlreadyEnrolledSkills()}
            </div>
        );
    },

    goToPersonalisedSkillsViewAll: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/personalizedSkillsView");
        this.props.onBack(false);
    },

    changeToAddSkillRoute: function () {
        Skilltron.app.AppHelper.replaceUrl("/l/allPersonalizedSkillsListingView", true);
    },

    onEmptySkillImageLoaded: function () {
        this.setState({
            emptySkillImageLoaded: true
        }, function() { 
            Skilltron.app.AppHelper.hideLoadingMask(); 
        });
    },

    renderSelectSkillViewOverlay: function() {
        if(this.state.showSelectSkillOverlay){
            var isSkillSelcted = this.state.selectedSkillIds.findIndex(function(skillId){
                return skillId === this.state.toPreviewSkillId;
            },this);
            var currentProficiencyLevel = this.state.allSkills.find((skill) => skill.skillId === this.state.toPreviewSkillId)?.competencyLevel
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"personalized-skill-details-overlay"}>
                    <AppButton buttonIconCls="corp-close-icon"
                                buttonCls="close-btn"
                                buttonIconCtrCls="corp-close-icon"
                                isNewIcon={true}
                                clickHandler={this.hideSkillSelectView}/>
                    <SkilltronUI.view.corporate.PersonalizedSkillDetailsPageView
                        user={this.props.user}
                        userContext={this.props.userContext}
                        skillId={this.state.toPreviewSkillId}
                        currentProficiencyLevel={currentProficiencyLevel}
                        skillDetailViewState={2}
                        tabViewState={this.skillDetailTabState.INFO} 
                        hideNavBar={true}
                        isSkillSelectView={true}
                        isSkillSelected={isSkillSelcted !== -1}
                        getIsSkillSelected={this.onSkillSelectionFromDetailPage}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    hideSkillSelectView: function() {
        this.setState({
            showSelectSkillOverlay: false,
            toPreviewSkillId: 0
        });
    },

    onSkillSelectionFromDetailPage: function (isSelected) {
        var selectedSkillIds = this.state.selectedSkillIds;
        var isSkillSelected = selectedSkillIds.findIndex(function(skillId){
            return skillId === this.state.toPreviewSkillId;
        },this);
        
        if(isSelected) {
            if(isSkillSelected === -1){
                selectedSkillIds.push(this.state.toPreviewSkillId);
            }
        }
        else {
            if(isSkillSelected !== -1) {
                selectedSkillIds=selectedSkillIds.filter(function(skillId){
                    return skillId !== this.state.toPreviewSkillId;
                },this);
            }
        }
        this.setState({
            selectedSkillIds: selectedSkillIds
        });
    },

    renderAlreadyEnrolledSkills: function () {
        if(this.state.showAlredyEnrolledSkills) {
            var renderAlreadyEnrolledSkillsList = "",loadingView = "", emptDatayView = "";
            
            if(!this.state.isEnrolledSkillsLoaded) {
                loadingView =  (
                    <div className="center-message text-center enrolled-skills-loading-container">
                        <div className="loading-spinner"/>
                        { S.getLocaleText("personalisedSkillsView.loadingSkills") }
                    </div> 
                )
            }
            else if(!this.state.enrolledSkills.length) {
                emptDatayView =  (
                    <div className="center-message text-center enrolled-skills-loading-container">
                        { S.getLocaleText("personalisedSkillsView.noSkillsAvailableForFilter") }
                    </div> 
                );
            }
            else {
                var enrolledSkills = this.state.enrolledSkills;
                var renderAlreadyEnrolledSkills = enrolledSkills.map(function(skill){
                    return (
                        <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                            key={skill.skillId} 
                            skill={skill}
                            user={this.props.user}
                            isLoading={false}
                            toShowSkillDetails={false}
                            canShowPinning={false}
                            isReadOnly={true}
                        />
                    );
                }, this);

                renderAlreadyEnrolledSkillsList = (
                    <Scrollbars className="already-enrolled-skills-list-scrollbar">
                        <div className="already-enrolled-skills-list">
                            {renderAlreadyEnrolledSkills}
                        </div>
                    </Scrollbars>
                );
            }

            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay already-enrolled-skills-overlay"}>
                    <div className="already-enrolled-skills-view">
                        <div className={"header-ctr"}>
                            <div className="header-text">
                                {S.getLocaleText("personalisedSkillsView.enrolledSkills")}
                            </div>
                            <AppButton 
                                buttonIconCls="corp-close-icon"
                                buttonCls="close-btn"
                                buttonIconCtrCls="corp-close-icon"
                                isNewIcon={true}
                                clickHandler={this.toggleAlreadyEnrolledSkillsView}
                            />
                        </div>
                        {renderAlreadyEnrolledSkillsList}
                        {loadingView}
                        {emptDatayView}
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    toggleAlreadyEnrolledSkillsView: function() {
        var me = this;
        this.setState({
            showAlredyEnrolledSkills: !this.state.showAlredyEnrolledSkills,
        }, function() {
            if(!me.state.isEnrolledSkillsLoaded) {
                me.getEnrolledSkills();
            }
        });
    },

    getTabs: function () {
        //getting tabs to render
        var programCategoryIds = [], programCategoryNames = [], skillsCount = [], noOfTabsWithSkills = 0;
        Object.values(this.state.groupedSkills).forEach(function(skills){
            programCategoryIds.push(parseInt(skills.key));
            programCategoryNames.push(skills.values[0].programCategoryName);

            //get skills count that match the search text
            var currentCategoryResult = this.state.searchResults.find(function(searchResult){
                return searchResult.categoryId === parseInt(skills.key);
            });
            if(currentCategoryResult && currentCategoryResult.skillsCount > 0) {
                noOfTabsWithSkills++;
            }
            skillsCount.push(currentCategoryResult ? currentCategoryResult.skillsCount : 0);
        }, this);

        var tabs = programCategoryIds.map(function(categoryId,index){
            return {
                name: programCategoryNames[index],
                data: categoryId,
                ctrCls: "",
                active: this.state.viewState === categoryId,
                count: noOfTabsWithSkills > 1 && skillsCount[index] > 0
                        ? skillsCount[index]
                        : null
            }
        },this);

        return tabs;
    },

    renderAllSkillsView: function() {
        var skills = this.getSkillsToShow(true);
        var renderSkillsListing= skills.map(function(skill) {
            return this.renderSkillTile(skill);
        },this);
        var emptySkillsMessage = "";
        if(skills.length === 0) {
            emptySkillsMessage = (
                <div className="empty-skills-view">
                    <AppIcon iconCls="icon-empty-search" ctrCls="search-icon" isNewIcon={true}/>
                    <div className="empty-msg-head">{S.getLocaleText("personalisedSkillsView.noSearchResult")}</div>
                    <div className="empty-msg">{S.getLocaleText("personalisedSkillsView.noMatchingMsg")}</div>
                </div>
            );
        }
        var selectedSkillsCount = this.state.selectedSkillIds.length;
        var enrolledSkillsCount = this.state.enrolledSkills.length;
        return (
            <div className="all-personalized-skill-container">
                <TabbedComponent 
                    tabs={this.getTabs()} 
                    ctrCls={"new-tabs-container hidden-xs"} 
                    iconCls={"icon-mmodule-count"}
                    onTabSelection={this.changeViewState}
                />
                <div className="grouped-skill-container">
                    <Scrollbars className="skill-filters">
                        <SkilltronUI.view.explore.ResultsFilter
                                key={this.state.viewState} 
                                skillFacets={this.getGroupedSkillsByProgramCategoryId()}
                                ctrCls={""} 
                                user={this.props.user}
                                onProgramOnlySelection={this.filterSkills}
                        />
                    </Scrollbars>
                    <Scrollbars className="skills-listing-scrollbar">
                        <div className="skills-listing-container">
                            {renderSkillsListing}
                        </div>
                        {emptySkillsMessage}
                    </Scrollbars>
                </div>
                <div className="enroll-cta-view">
                    {!this.props.user.isLxpEssentialsClient() && <AppButton 
                        buttonLabel={S.getLocaleText("personalisedSkillsView.viewEnrolledSkills")} 
                        buttonCls="enrolled-skills-cta secondary-button" 
                        clickHandler={this.toggleAlreadyEnrolledSkillsView}
                    />}
                    <div className="selected-skills-cta">
                        <AppButton 
                            buttonLabel={"{0} ({1})".format(S.getLocaleText("personalisedSkillsView.proceedWithSelectedSkills"),this.state.selectedSkillIds.length)} 
                            disabled={selectedSkillsCount === 0} 
                            clickHandler={this.toggleSelectedSkillsView}
                        />
                    </div>
                </div>
                {this.renderSearchForm()}
                {this.renderSortOptions()}
            </div>
        );
    },

    renderSortOptions: function () {
        var tooltipTitle = this.state.sortOrder === this.sortOrder.ASC 
                    ? S.getLocaleText("personalisedSkillsView.skillNameDesc")
                    : S.getLocaleText("personalisedSkillsView.skillNameAsc"),
            sortValue = this.state.sortOrder === this.sortOrder.ASC 
                    ? this.sortOrder.DESC
                    : this.sortOrder.ASC;
        return (
            <div className={"options-button-container corp-template-options-container Select skill-sort-wrapper"}
                onClick={this.triggerSort.bind(null,sortValue)}>
                <div className={"Select-control"} >
                    <AppIcon  isNewIcon={true} iconCls={"icon-sort"} ctrCls={"sort-cls"}/>
                    <div className="sort-tooltip">
                        {tooltipTitle}
                    </div>
                </div>
            </div>
        )
    },

    changeViewState: function (tabIndex, viewState) {
        this.setState({
            viewState: viewState,
            selectedProgramIds: []
        });
    },

    computeSearchResults: function () {
        var searchResults = [];
        if(this.state.inputSearchtext.length > 0) {
            Object.values(this.state.groupedSkills).forEach(function(skillsUnderCategory){
                var filteredSkillsForSearchText = (skillsUnderCategory.values || []).filter(function (skill) {
                    return skill.name.toLowerCase().includes(this.state.inputSearchtext.toLowerCase());
                }, this);
                searchResults.push({
                    "categoryId": parseInt(skillsUnderCategory.key),
                    "skillsCount": (filteredSkillsForSearchText || []).length
                });
            },this);
        }
        return searchResults;
    },

    getGroupedSkillsByProgramCategoryId: function() {
        var skills = this.getSkillsToShow(false);
        var groupedSkills = skills.groupBy(function(skill){
            return skill.programId;
        });

        var programDetailsOfSkills = groupedSkills.map(function(groupSkill){
            return {
                programId: groupSkill.values[0].programId,
                programName: groupSkill.values[0].programName,
                programCount: groupSkill.values.length
            }
        });
        return programDetailsOfSkills;
    },

    renderSearchForm: function () {
        var renderClearIcon = "";
        if(this.state.inputSearchtext) {
            renderClearIcon = (
                <div 
                    className={"clear-search"} 
                    onClick={this.clearSearch}>
                    <AppIcon  
                        isNewIcon={true} 
                        iconCls="corp-close-icon"
                    />
                </div>
            );
        }
        return (
            <div className="skill-search-container">
                <form 
                    onSubmit={this.triggerSearch}
                    className={"search-form"}>
                    <div className={"search-container"}>
                        <AppIcon ctrCls="search-icon" iconCls={"learner-search-icon"}/>
                        <input 
                            type="text"
                            placeholder={S.getLocaleText("personalisedSkillsView.searchPlaceholderText")}
                            className={"search-input"}
                            onChange={this.setSearchText}
                            value={this.state.inputSearchtext}
                        />
                        { renderClearIcon }
                    </div>
                </form>
            </div>
        );
    },

    setSearchText: function (e) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        if(!isLoading)
        {
            var value = e.currentTarget.value;
            this.setState({
                inputSearchtext: value
            });
        }
    },

    triggerSearch: function (e) {
        e.preventDefault();
        e.stopPropagation();
        var isValidSearch= this.state.inputSearchtext!==this.state.searchText || (this.state.inputSearchtext && this.state.inputSearchtext.length>0);
        if (isValidSearch) {
            var searchResults = this.computeSearchResults();
            var categoryWithSkill = null, 
            selectedProgramCategory = searchResults.find(function(category){
                return category.categoryId === this.state.viewState;
            }, this);

            if(!selectedProgramCategory || selectedProgramCategory.skillsCount === 0)
            {
                categoryWithSkill = searchResults.find(function(category) {
                    return category.skillsCount > 0;
                });
            }
            this.setState({
                viewState: categoryWithSkill ? categoryWithSkill.categoryId : this.state.viewState,
                searchResults: searchResults,
                searchText: this.state.inputSearchtext,
                isSearchPerformed: this.state.inputSearchtext ? false : true
            });
        }
    },

    triggerSort: function (selectedSortValue) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        if(!isLoading){
            this.setState({
                sortOrder: selectedSortValue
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
            searchResults: []
        })
    },

    getSkillsToShow: function (applyFilter) {
        var me = this;
        //get skills for selected tab
        var index = Object.values(this.state.groupedSkills).findIndex(function(skillKey){ 
            return parseInt(skillKey.key) === parseInt(this.state.viewState);
        },this);

        var skillsToShow = Object.values(this.state.groupedSkills)[index] ? Object.values(this.state.groupedSkills)[index].values : [];

        //handle skill family filter
        if(applyFilter) {
            if(this.state.selectedProgramIds && this.state.selectedProgramIds.length > 0) {
                skillsToShow = skillsToShow.filter(function(skill){
                    var programId = skill.programId;
                    return this.state.selectedProgramIds.contains(programId);
                }, this);
            }
        }

        //handle search
        if (this.state.searchText.length > 0) {
            skillsToShow = skillsToShow.filter(function (skill) {
                return skill.name.toLowerCase().includes(this.state.searchText.toLowerCase());
            }, this);
        }

        //handle sort
        skillsToShow = skillsToShow.sort(function(skillItem1,skillItem2){
            var firstValue = '';
            var nextValue = '';

            if (me.state.sortOrder === me.sortOrder.ASC) {
                firstValue = skillItem1.name.toLowerCase();
                nextValue = skillItem2.name.toLowerCase();
            } else {
                firstValue = skillItem2.name.toLowerCase();
                nextValue = skillItem1.name.toLowerCase();
            }
            if (firstValue < nextValue) {
                return -1;
            }
            if (firstValue > nextValue) {
                return 1;
            }
            // names must be equal
            return 0;
        });

        return skillsToShow;
    },

    filterSkills: function (selectedProgramIds) {
        this.setState({
            selectedProgramIds: [].concat(selectedProgramIds)
        });
    },

    onErrorImage : function (e, imageUrl, disprzSkillId){
        var skills = structuredClone(this.state.allSkills);
        var skillToReplace = skills.findIndex(skill => skill.disprzSkillId == disprzSkillId);
        if(skills && skillToReplace != -1){
            e.target.src = Skilltron.model.Skill.defaultToPosterImageStyle(imageUrl)
        }
    },

    renderImage: function(ctrCls, imageUrl, id) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var skillImage = !isLoading  
                            ?   <SkilltronUI.util.SlickImage 
                                    imageUrl={imageUrl} 
                                    ctrCls={ctrCls}
                                    onError={(e) => this.onErrorImage(e, imageUrl, id)}
                                />
                            :   <div 
                                    className={"{0} show-loading-placeholder {1}".format(ctrCls,!isLoading ? "themeNeutralBg1" : "")} 
                                />;
        return skillImage;
    },

    renderSkillTile: function(skill) {
        var me = this;
        var isSkillSelected = this.state.selectedSkillIds.find(function(skillId){
            return skillId ===  skill.skillId;
        });
        var selectedTileBGColour = "";
        if(isSkillSelected) {
            selectedTileBGColour = (
                <div className="bg-colour"/>
            )
        }
        return (
            <div 
                className={"skill-tile {0} {1}".format(isSkillSelected ? "selected" : "", this.props.user.isLxpEssentialsClient() ? 'disabled' : '')} 
                key={skill.skillId} 
                onClick={this.openSkillSelectView.bind(null,skill.skillId)}
            >
                {this.renderImage("skill-image", 
                    this.props.user.isLxpEssentialsClient() ? skill.getPosterImageWithStyle(this.props.user.visualStyle) : skill.getPosterImage(), 
                    skill.disprzSkillId)}
                <div className="skill-name" title={skill.name}>
                    {skill.name}
                </div>
                <div className="item-count-ctr">
                    <div className="modules-count">
                        <AppIcon isNewIcon={true} iconCls={'icon-personalised-skill-module'} ctrCls='module-icon'/>
                        <div className="module-count-text">
                            {this.state.isArtifactsCountLoading && this.threeDotsloader()}
                            {"{0} {1}".format(!this.state.isArtifactsCountLoading ? skill.modulesCount : '',S.getLocaleText("common.modules"))}
                        </div>
                    </div>
                    <div className="artifacts-count">
                        <AppIcon isNewIcon={true} iconCls={'icon-personalised-skill-artifacts'} ctrCls='artifacts-icon'/>
                        <div className="artifacts-count-text">
                            {this.state.isArtifactsCountLoading && this.threeDotsloader()}
                            {"{0} {1}".format(!this.state.isArtifactsCountLoading ? skill.artifactsCount : '',S.getLocaleText("common.artefacts"))}
                        </div>
                    </div>
                </div>
                <div className="learner-count">
                    {"{0} {1}".format(skill.learnersCount,S.getLocaleText("personalisedSkillsView.learnersEnrolled"))}
                </div>
                <div className={"selected-text {0}".format(isSkillSelected ? "unselect" : "select")}
                     onClick={function(e) {
                            e.stopPropagation();
                            me.toggleSkillSelection(skill.skillId)
                        }
                    }
                >
                    {isSkillSelected ? S.getLocaleText("personalisedSkillsView.unselectText") : S.getLocaleText("personalisedSkillsView.selectText")}
                </div>
                {selectedTileBGColour}
            </div>
        );
    },

    threeDotsloader: function () {
        return (
            <div className='three-dots-loader-container'>
                <div className='circle1'></div>
                <div className='circle2'></div>
                <div className='circle3'></div>
            </div>
        );
    },

    toggleSkillSelection: function (skillId) {
        var selectedSkillIds =this.state.selectedSkillIds;
        var selectedSkillIndex = selectedSkillIds.findIndex(function(currentSkillId){
            return currentSkillId === skillId;
        });

        if(selectedSkillIndex === -1)
        {
            selectedSkillIds.push(skillId);
        }
        else {
            selectedSkillIds = selectedSkillIds.filter(function(currentSkillId){
                return currentSkillId !== skillId;
            });
        }
        this.setState({
            selectedSkillIds: selectedSkillIds
        });
    },

    openSkillSelectView: function (skillId) {
        if(!this.state.toOpenSelectedSKillsView && !this.props.user.isLxpEssentialsClient()) {
            this.setState({
                showSelectSkillOverlay: true,
                toPreviewSkillId: skillId
            });
        }
    },

    openSelectedSKills: function () {
        if(this.state.toOpenSelectedSKillsView) {
            var selectedSkills = this.state.allSkills.filter(function(skill){
                return this.state.saveSelectedSkillIds.contains(skill.skillId);
            }, this);

            var renderSelectedSkills = selectedSkills.map(function(skill){
                return this.renderSkillTile(skill);
            }, this);

            var selectedSkillsCount = this.state.selectedSkillIds.length;
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay selected-skills-overlay"}>
                    <div className="selected-skills-view">
                        <div className={"header-ctr"}>
                            <div className="header-text">
                                {S.getLocaleText("personalisedSkillsView.proceedWithNSkillsText").format(selectedSkillsCount)}
                            </div>
                            <AppButton buttonIconCls="corp-close-icon"
                                        buttonCls="close-btn"
                                        buttonIconCtrCls="corp-close-icon"
                                        isNewIcon={true}
                                        clickHandler={this.toggleSelectedSkillsView}/>
                        </div>
                        <Scrollbars className="selected-skills-list-scrollbar">
                            <div className="selected-skills-list">
                                {renderSelectedSkills}
                            </div>
                        </Scrollbars>
                        <div className="button-btn">
                            <AppButton 
                                buttonCls="skill-save-btn" 
                                buttonLabel={S.getLocaleText("personalisedSkillsView.confirmBtnLabel")} 
                                disabled={selectedSkillsCount === 0} 
                                clickHandler={this.enrollSkills}
                            />
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    toggleSelectedSkillsView: function() {
        var selectedSkillsCount = this.state.selectedSkillIds.length;
        if(selectedSkillsCount > 0 || this.state.toOpenSelectedSKillsView === true) {
            this.setState({
                toOpenSelectedSKillsView: !this.state.toOpenSelectedSKillsView,
                saveSelectedSkillIds: !this.state.toOpenSelectedSKillsView ? this.state.selectedSkillIds : []
            });
        }
    },

    enrollSkills: function () {
        var skillIds = this.state.selectedSkillIds;
        if (skillIds.length === 0) {
            this.triggerNavigationToExploreFlow();
            return;
        }

        Skilltron.app.AppHelper.showLoadingMask({
            text: this.state.enrolledSkills.length > 0 ?
                S.getLocaleText("mySkillsView.messages.enrollingUserToSkills") :
                S.getLocaleText("mySkillsView.messages.enrollingUserToSkillsFirstTime")
        });

        var skillsToSave = [];
        skillIds.forEach(function (skillId) {
            skillsToSave.push({
                skillId: skillId
            });
        });

        var dataToSave = {
            skills: skillsToSave,
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
            isSelfEnrolled: true,
            isSkillDrivenEnrolment:true,
            metaData: JSON.stringify({enrollmentSource : Skilltron.model.Skill.EnrollmentSource.ADD_SKILL})
        };
        var me = this;
        var mapSkillsToUserRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.triggerNavigationToExploreFlow();
            }
        });
        mapSkillsToUserRequest.submitRequest();

        Skilltron.app.AppHelper.fire("corporateflow:enrolledToSkill");
    },

    triggerNavigationToExploreFlow: function () {
          this.props.loadAsOverlay 
            ? this.props.onBack(true)
            : this.props.user.isNewLearnerLandingPageEnabled() ? 
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/personalizedSkillsView/wheel")
            :
            Skilltron.app.AppHelper.navigateToUrl(this.props.user.getStartPageForUser(this.props.userContext));
        
    },

    checkAndSetSkillEnrollment: function (module) {
        var skill = this.state.allSkills.find(function(skill){
            return skill.skillId === module.skillId;
        });

        if(!skill) {
            return;
        }

        //remove from selected skills
        var selectedSkillIds  = this.state.selectedSkillIds.filter(function(id){
            return id !== skill.skillId;
        });

        var saveSelectedSkillIds = this.state.saveSelectedSkillIds.filter(function(id){
            return id !== skill.skillId;
        });

        //add to enrolled skills
        var enrolledSkills = this.state.enrolledSkills;
        skill.setEnrolled(true);
        skill.isSelfEnrolled = true;
        enrolledSkills = this.insertSkillInSortedSkillArray(enrolledSkills,skill);

        //remove from skill form programCategory group
        var groupedSkills = this.state.groupedSkills;
        groupedSkills = groupedSkills.map(function(skillGroup){
            var skillsInGroup = skillGroup.values;
            skillsInGroup = skillsInGroup.filter(function(skill){
                return skill.skillId !== module.skillId;
            });
            skillGroup.values = skillsInGroup;
            return skillGroup;
        });

        this.setState({
            selectedSkillIds: selectedSkillIds,
            saveSelectedSkillIds: saveSelectedSkillIds,
            enrolledSkills: enrolledSkills,
            groupedSkills: groupedSkills
        });
    },

    insertSkillInSortedSkillArray: function(existingArray, newElement) {
        existingArray.push(newElement);
        var arrLen = existingArray.length - 1;
        var currEle = existingArray[arrLen];
        while (arrLen > 0 && currEle.name.toLowerCase() < existingArray[arrLen-1].name.toLowerCase()) {
            existingArray[arrLen] = existingArray[arrLen-1];
            arrLen -= 1;
        }
        existingArray[arrLen] = currEle;
        return existingArray;
    },

    sortOrder: {
        ASC: "asc",
        DESC: "desc"
    },

    skillDetailTabState: {
        INFO: 1,
        MYLEARNING: 2,
        EXPLORE: 3
    }

});

SkilltronUI.view.skills.AllPersonalizedSkillsView = withUniqueId(AllPersonalizedSkillsView, "all-personalized-skill-view")