Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.TrainerSkillsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.LXPTrainerViewNavigationMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        activeTab: React.PropTypes.string,
        programId: React.PropTypes.number.isRequired
    },

    getDefaultProps: function () {
        return {
            activeTab: "skills"
        }
    },

    getInitialState: function () {
        return {
            programData: new Skilltron.model.Program({
                programId: 1,
                name: " ",
                imageUrl: " ",
                isAccessible: false
            }),
            buzzCount: null,
            descriptionExpanded: false
        }
    },

    componentDidMount: function () {
        var me = this;
        //Api for getting program Info
        var getProgramData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/trainer/getTrainerProgramLevelMeta?programId={0}"
                .format(me.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var data = JSON.parse(response);
                var programData = new Skilltron.model.Program(data.programMeta);
                me.setState({
                    programData: programData,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    buzzCount: data.buzzCount
                }, function() {
                    me.checkAndNavigateToLxpSkillsListing(me.props.activeTab);
                });
            }
        });
        getProgramData.submitRequest();

    },

    showFetchingMessage: function () {
        return this.renderTrainerSkillsView();
    },

    showData: function () {
        return this.renderTrainerSkillsView();
    },

    showEmptyData: function () {
        return "";
    },

    renderTrainerSkillsView: function () {
        var sideBarContent = this.renderSidebarContent();
        var mainContent = this.getMainContent();

        return (
            <div className={"full-height v-span-viewport-below-top-bar"}>
                <SkilltronUI.util.ContainerWithSidebar ctrCls="v-span-viewport-below-top-bar corp-trainer-tabbed-view skills"
                                                   sideBarContent={sideBarContent}
                                                   mainContent={mainContent}
                                                   user={this.props.user}
                                                   userContext={this.props.userContext}/>
            </div>
        );
    },
    getTabsForSidebar: function () {
        var tabs = [
            {
                label: this.isNavigatedFromTrainerSkillsViewV2(this.state.programData.programCategoryId) ? "{0}".format(S.getLocaleText("common.pureSkill.plural"))  : "{0}".format(S.getLocaleText("common.skills")),
                url: "/t/trainerskillsview/skills/{0}".format(this.props.programId),
                active: this.props.activeTab === "skills",
                icon: "corp-skills-icon-18",
                key: "skills",
                count: this.state.programData ? this.state.programData.skillCount : 0,
                ctrCls: "skills"
            }
        ];

        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                label: "{0}".format(S.getLocaleText("common.buzz")),
                url: "/t/trainerskillsview/buzz/{0}".format(this.props.programId),
                active: this.props.activeTab === "buzz",
                icon: "corp-buzz-icon-18",
                key: "buzz",
                count: this.state.buzzCount === null ? 0 : this.state.buzzCount,
                ctrCls: "buzz"
            });
        }
        return tabs;
    },
    renderVerticalTabs: function () {
        var tabs = this.getTabsForSidebar();

        var tabsToRender = tabs.map(function (tab, index) {
            var me = this;
            var label = tab.count && tab.count > 0 ? "{0} ({1})".format(tab.label, tab.count) : tab.label;
            var activeCls = tab.active ? "active" : "";
            return (
                <div key={index} className={"vertical-tab-item {0} {1}".format(activeCls, tab.ctrCls)}
                     onClick={function (e) {
                         me.onTabItemClick(e, tab)
                     }}>
                    <AppIcon iconCls={tab.icon} ctrCls={"vertical-tab-icon"} isNewIcon={true}/>
                    <div className="vertical-tab-label" title={label}>{label}</div>
                </div>
            );
        }, this);

        return (
            <div className="vertical-tab-container">
                <ul className="vertical-tab-list">
                    {tabsToRender}
                </ul>
            </div>
        );
    },

    renderBreadCrumb: function () {
        var currentTab = this.getActiveTab();
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var links = [
            {
                label: S.getLocaleText("common.home"),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.state.programData.programCategoryId)
                    ? "/t/trainerprogramsview/skillsListing"
                    : "/t/trainerprogramsview/programs",
                active: false
            },
            {
                label: "{0}".format(this.state.programData.name)
            },
            {
                label: currentTab.label,
                url: currentTab.url,
                active: true
            }
        ];

        return <SkilltronUI.util.BreadCrumb links={links} isLoading={isLoading}/>;
    },

    getActiveTab: function () {
        var tabs = this.getTabsForSidebar();
        var currentTab = tabs.find(function (tab) {
            return tab.key === this.props.activeTab
        }, this);
        return currentTab;
    },

    renderSidebarContent: function () {
        return (
            <div className="skills-sidebar-content corp-carded-sidebar-content">
                {this.state.programData ? this.renderProgramCardForSidebar() : ""}
                {this.renderVerticalTabs()}
            </div>
        )
    },

    renderProgramCardForSidebar: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var loadingClass = "";
        var programImage = this.state.programData.getPosterImage() || Skilltron.model.Program.getDefaultProgramPlaceHolderImage();
        if (isLoading) {
            loadingClass = "show-loading-animation";
            programImage = "";
        }
        return (
            <div className="corp-trainer-sidebar-card trainer-program-card">
                <div className={"img-container {0}".format(loadingClass)}>
                    <SkilltronUI.util.SlickImage imageUrl={programImage}/>
                </div>
                <div className="corp-content-container program-content-container">
                    <div className="corp-name-and-course-count-container program-name-and-course-count-container">
                        <div
                            className={"corp-name program-name {0}".format(loadingClass)}>{this.state.programData.name}</div>
                    </div>
                    {this.state.programData.programCategoryName.trim().length > 0 ?
                        <div className="corp-tag-container program-category-container">
                            <SkilltronUI.util.AppTag title={this.state.programData.programCategoryName}/>
                        </div> : ""}
                    {isLoading ?
                        <div className="description-container show-loading-animation"/> : this.renderDescription()}
                </div>

            </div>
        )
    },

    toggleDescription: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            descriptionExpanded: !this.state.descriptionExpanded
        });
    },
    renderDescription: function () {
        var expandedClass = "", readMoreLabel = S.getLocaleText("trainerView.trainerSkillsView.readmoreLabel");
        if (this.state.descriptionExpanded) {
            expandedClass = "expanded";
            readMoreLabel = S.getLocaleText("trainerView.trainerSkillsView.readlessLabel");
        }
        return this.state.programData.description.trim().length > 0 ? (
            <div className={"description-container {0}".format(expandedClass)}>
                <div className="description-text">{this.getDescriptionText()}</div>
                {this.state.programData.description.trim().length > 50 ?
                    <span className="read-more" onClick={this.toggleDescription}>{readMoreLabel}</span> : ""}
            </div>
        ) : "";
    },
    getDescriptionText: function () {
        return this.state.descriptionExpanded ? this.state.programData.description : this.state.programData.description.slice(0, 50);
    },
    getMainContent: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return null;
        }
        switch (this.props.activeTab) {
            case "skills":
                return (
                    <SkilltronUI.view.skills.SkillsView user={this.props.user} userContext={this.props.userContext}
                                                        programId={this.props.programId}
                                                        programCategoryId={this.state.programData.programCategoryId}
                                                        programName={this.state.programData.name}
                                                        breadCrumbRenderer={this.renderBreadCrumb}
                                                        isProgramEditable={this.state.programData.isAccessible}
                    />
                );
            case "buzz":
                return (
                    <Scrollbars>
                        <div className="buzz-view-container">
                            <SkilltronUI.view.buzz.BuzzView ctrCls="my-buzz-posts-view" user={this.props.user}
                                                            userContext={this.props.userContext}
                                                            programId={this.props.programId}
                                                            shareType={Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE}
                                                            isCommonEntityFilterRequired={false}
                                                            isNewUI={true}
                                                            breadCrumbRenderer={this.renderBreadCrumb}
                            />
                        </div>
                    </Scrollbars>
                );
        }
    },

    onTabItemClick: function (e, tab) {
        e.preventDefault();
        if (tab.key === "buzz") {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, tab.url);
        }

        this.checkAndNavigateToLxpSkillsListing(tab.key);

        Skilltron.app.AppHelper.replaceUrl(tab.url);
    },

    checkAndNavigateToLxpSkillsListing: function(tab)
    {
        if(!(this.isNavigatedFromTrainerSkillsViewV2(this.state.programData.programCategoryId) && tab === "skills")) {
            return;
        }

        this.setLxpSkillsListingMetaData("skill", 0, this.state.programData.programId, this.state.programData.programCategoryId);
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerprogramsview/skillsListing");
    }

});
