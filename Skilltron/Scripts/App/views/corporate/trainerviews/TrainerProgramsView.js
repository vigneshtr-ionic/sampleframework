import MicroExperiencesView from "../microExperience/MicroExperiencesView";
import TrainerSkillsViewV2 from './TrainerSkillsViewV2'
import TrainerReportView from "./TrainerReportView";
import ContentGenerationView from "../../contentGeneration/components/ContentGenerationView";
import BetaTag from "../../../components/BetaTag";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.TrainerProgramsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        activeTab: React.PropTypes.string,
        itemId: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            activeTab: Skilltron.app.AppHelper.TrainerTabs.PROGRAMS,
            itemId: 0
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.state.isNeedFullScreen &&
            (nextProps.activeTab === Skilltron.app.AppHelper.TrainerTabs.PROGRAMS ||
                nextProps.activeTab === Skilltron.app.AppHelper.TrainerTabs.BUZZ ||
                nextProps.activeTab === Skilltron.app.AppHelper.TrainerTabs.SKILL_BUILDER ||
                nextProps.activeTab === Skilltron.app.AppHelper.TrainerTabs.MICRO_EXPERIENCES)) {
            this.setState({
                isNeedFullScreen: false
            })
        }

        this.handleCollapseSidebarForActiveView(nextProps.activeTab);
    },

    getInitialState: function () {
        return {
            isNeedFullScreen: false,
            currentJourneyId: 0,
            isCurrentJourneyReadOnly: false, // Check and set journey to ReadOnly, When opening Journey in Detail
            skillMasterSearchVersion: 0
        };
    },

    componentDidMount: function () {
        this.handleCollapseSidebarForActiveView(this.props.activeTab);
    },

    render: function () {
        var sideBarContent = this.renderVerticalTabs();
        var mainContent = this.getMainContent();
        var isTrainerSkillsViewV2Mounted = this.props.user.isTrainerSkillsViewV2Enabled() && this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.SKILLS;
        var mainContentCtrCLs = `${this.state.isNeedFullScreen ? "journey-view-full-screen" : ""} ${isTrainerSkillsViewV2Mounted ? "no-padding" : ""}`;

        return (
            <SkilltronUI.util.ContainerWithSidebar
                ref="containerWithSidebar"
                ctrCls="v-span-viewport-below-top-bar corp-trainer-tabbed-view programs"
                sideBarContent={sideBarContent}
                toHideSidebarContent={this.state.isNeedFullScreen}
                mainContentCtrCLs={mainContentCtrCLs}
                mainContent={mainContent}
                user={this.props.user}
                userContext={this.props.userContext} />
        );

    },
    canShowJourneyTab: function () {
        return this.props.user.canCreateStandardJourneys() || this.props.user.isAdaptiveJourneyEnabled() || this.props.user.canViewOthersStandardJourneys();
    },

    getSidebarTabs: function () {
        var tabs = [
            {
                label: S.getLocaleText("common.programs"),
                url: "/t/trainerprogramsview/programs",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.PROGRAMS,
                icon: "corp-programs-icon-18",
                key: Skilltron.app.AppHelper.TrainerTabs.PROGRAMS,
                ctrCls: "programs",
                isBeta: false
            }
        ];

        if (this.props.user.isTrainerSkillsViewV2Enabled()) {
            tabs.push({
                label: S.getLocaleText(this.props.user.isLxpClient() ? "trainerView.trainerSkillsView.skillLabel" : "common.skills"),
                url: "/t/trainerprogramsview/skillsListing",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.SKILLS,
                icon: "corp-skills-icon-18",
                key: Skilltron.app.AppHelper.TrainerTabs.SKILLS,
                count: 0,
                ctrCls: "skills",
                isBeta: false
            });
        }

        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                label: S.getLocaleText("common.buzz"),
                url: "/t/trainerprogramsview/buzz",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.BUZZ,
                icon: "corp-buzz-icon-18",
                key: Skilltron.app.AppHelper.TrainerTabs.BUZZ,
                ctrCls: "buzz",
                isBeta: false
            });
        }

        if (this.props.user.toDisplayJourneyTab() && this.canShowJourneyTab() && Skilltron.model.User.isTeacher(this.props.userContext)) {
            tabs.push({
                label: S.getLocaleText("common.journeys"),
                url: "/t/trainerprogramsview/journeys",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.JOURNEYS,
                icon: "corp-journey-icon-18",
                key: Skilltron.app.AppHelper.TrainerTabs.JOURNEYS,
                ctrCls: "journeys",
                isBeta: false
            });

        }

        if (!this.props.user.isLxpEssentialsClient() && this.props.user.isSkillBuilderEnabled()) {
            tabs.push({
                label: S.getLocaleText("common.skillBuilder"),
                url: "/t/trainerprogramsview/skillbuilder",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.SKILL_BUILDER,
                icon: "icon-skill-builder",
                key: Skilltron.app.AppHelper.TrainerTabs.SKILL_BUILDER,
                ctrCls: "skill-builder",
                isBeta: false
            });
        }

        var ojtConfig = this.props.user.getOjtConfig()
        if (ojtConfig.isEnabled) {
            tabs.push({
                label: S.getLocaleText("microExperiences.title"),
                url: "/t/trainerprogramsview/microExperiences",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.MICRO_EXPERIENCES,
                icon: "icon-micro-experience",
                key: Skilltron.app.AppHelper.TrainerTabs.MICRO_EXPERIENCES,
                ctrCls: "micro-experiences",
                iconCls: "micro-experience-icon",
                isBeta: false
            });
        }
        var contentCollectionConfig = this.props.user.getContentCollectionConfig()
        if (contentCollectionConfig.isEnabled) {
            tabs.push({
                label: S.getLocaleText("common.contentCollection"),
                url: "/t/trainerprogramsview/contentCollection",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.CONTENT_COLLECTION,
                icon: "corp-content-collection-icon-18",
                key: Skilltron.app.AppHelper.TrainerTabs.CONTENT_COLLECTION,
                ctrCls: "content-collection",
                isBeta: false
            });
        }
        const productPermissions = Skilltron.model.User.ProductPermissions;
        if (this.props.user.getPlatformModuleConfiguration().isContentAuthoringEnabled() && this.props.user.productPermissions.contains(productPermissions.CREATE_AI_CONTENT)) {
            tabs.push({
                label: S.getLocaleText("common.contentAuthoring"),
                url: "/t/trainerprogramsview/contentAuthoring",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.CONTENT_AUTHORING,
                icon: "content-authoring-icon-24",
                key: Skilltron.app.AppHelper.TrainerTabs.CONTENT_AUTHORING,
                ctrCls: "contentAuthoring",
                isBeta: true
            });
        }
        if (this.props.user.isTrainerLevelReportEnabled()) {
            tabs.push({
                label: S.getLocaleText("common.reports"),
                url: "/t/trainerprogramsview/report",
                active: this.props.activeTab === Skilltron.app.AppHelper.TrainerTabs.REPORT,
                icon: "report-icon",
                key: Skilltron.app.AppHelper.TrainerTabs.REPORT,
                isBeta: true
            });
        }
        return tabs;
    },

    renderVerticalTabs: function () {
        var tabs = this.getSidebarTabs();

        var tabsToRender = tabs.map(function (tab, index) {
            return this.renderTabItem(index, tab);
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
        var links = [
            {
                label: S.getLocaleText("common.home"),
                url: "/t/trainerprogramsview/programs",
                active: false
            }
        ];
        if (this.props.activeTab !== "programs") {
            var currentTab = this.getActiveTab();
            if (currentTab) {
                links.push({
                    label: currentTab.label,
                    active: currentTab.key === this.props.activeTab
                });
            }

        }
        var helpVideoLink = "";
        if (this.props.activeTab === "journeys") {
            helpVideoLink = Skilltron.model.PlatformHelpVideoLinks.TRAINER_JOURNEYS;
        }
        return links.length === 1 ? null : <SkilltronUI.util.BreadCrumb links={links} helpVideoLink={helpVideoLink} />;
    },


    getActiveTab: function () {
        var tabs = this.getSidebarTabs()
        var link = tabs.find(function (element) {
            return element.key === this.props.activeTab;
        }, this);
        return link;
    },

    getMainContent: function () {
        switch (this.props.activeTab) {
            case Skilltron.app.AppHelper.TrainerTabs.PROGRAMS:
                return (
                    <SkilltronUI.view.programs.ProgramsView
                        user={this.props.user}
                        userContext={this.props.userContext}
                        breadCrumbRenderer={this.renderBreadCrumb}
                    />
                );
            case Skilltron.app.AppHelper.TrainerTabs.SKILLS:
                return (
                    <TrainerSkillsViewV2
                        user={this.props.user}
                        userContext={this.props.userContext}
                        toggleFullScreenView={this.toggleFullScreenView}
                    />
                );
            case Skilltron.app.AppHelper.TrainerTabs.BUZZ:
                return (
                    <Scrollbars>
                        <div className="buzz-view-container">
                            <SkilltronUI.view.buzz.BuzzView
                                ctrCls="my-buzz-posts-view"
                                user={this.props.user}
                                userContext={this.props.userContext}
                                programId={0}
                                isNewUI={true}
                                breadCrumbRenderer={this.renderBreadCrumb}
                            />
                        </div>
                    </Scrollbars>
                );
            case Skilltron.app.AppHelper.TrainerTabs.JOURNEYS:
                return <SkilltronUI.view.SkillMasterJourneyView user={this.props.user}
                    key={"journey"}
                    viewState={this.state.isNeedFullScreen ? 2 : 1}
                    ctrCls={this.state.isNeedFullScreen ? "full-screen" : ""}
                    currentJourneyId={this.state.isNeedFullScreen ? this.state.currentJourneyId : 0}
                    openViewState={this.state.isNeedFullScreen ? this.state.openViewState : 1}
                    isCurrentJourneyReadOnly={this.state.isNeedFullScreen ? this.state.isCurrentJourneyReadOnly : false}
                    onJourneyOpen={this.openJourneyInFullScreen}
                    onJourneyClose={this.closeFullScreenView}
                    userContext={this.props.userContext}
                    breadCrumbRenderer={this.renderBreadCrumb} />;

            case Skilltron.app.AppHelper.TrainerTabs.SKILL_BUILDER:
                return <div className="corp-trainer-skill-builder">
                    <SkilltronUI.view.admin.ExternalPageView
                        user={this.props.user} ref={"skillBuilderAdmin"}
                        onMessageReceive={this.reactToSkillBuilderMsgs}
                        pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/skill-builder")} />
                </div>;
            case Skilltron.app.AppHelper.TrainerTabs.MICRO_EXPERIENCES:
                return <MicroExperiencesView
                    user={this.props.user}
                    userContext={this.props.userContext}
                    breadCrumbRenderer={this.renderBreadCrumb} />
            case Skilltron.app.AppHelper.TrainerTabs.CONTENT_COLLECTION:
                return <SkilltronUI.view.corporate.contentCollection.ContentCollectionTrainerView
                    user={this.props.user}
                    userContext={this.props.userContext}
                    collectionId={this.props.itemId}
                    toggleFullScreenView={this.toggleFullScreenView}
                />
            case Skilltron.app.AppHelper.TrainerTabs.CONTENT_AUTHORING:
                return <ContentGenerationView
                    user={this.props.user}
                    breadCrumbRenderer={this.renderBreadCrumb}
                />
            case Skilltron.app.AppHelper.TrainerTabs.REPORT:
                return <TrainerReportView
                    user={this.props.user}
                />

        }
    },

    reactToSkillBuilderMsgs: function (data) {
        data = data || {};
        switch (data.type) {
            case "admin-data-request":
                this.refs.skillBuilderAdmin.sendMessage({
                    type: "skill-builder-response",
                    msg: {
                        type: "skill-builder-response",
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        availableLanguages: this.props.user.getAllowedContentLanguages(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        skillOrientedLearningServiceAPIUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("")
                    }
                });
                break;
        }
    },

    openJourneyInFullScreen: function (currentJourneyId, openViewState, isCurrentJourneyReadOnly) {
        this.setState({
            isNeedFullScreen: true,
            currentJourneyId: currentJourneyId,
            openViewState: openViewState,
            isCurrentJourneyReadOnly: isCurrentJourneyReadOnly
        });
    },

    closeFullScreenView: function () {
        this.setState({
            isNeedFullScreen: false,
            currentJourneyId: 0
        });
    },

    renderTabItem: function (index, tab) {
        var me = this;
        var label = tab.label;
        var activeCls = tab.active ? "active" : "";
        return (
            <div key={tab.key} className={"vertical-tab-item-wrapper"} onMouseEnter={(e) => {
                var elementPos = e.currentTarget?.getBoundingClientRect();
                e.currentTarget?.style?.setProperty('--tooltip-display', elementPos?.right <= 86 ? 'block' : 'none');
                e.currentTarget?.style?.setProperty('--tooltip-top-pos', `${(elementPos?.top || 0) + 4}px`);
                e.currentTarget?.style?.setProperty('--tooltip-left-pos', `${(elementPos?.right || 0) + 14}px`);
            }}>
                <SkilltronUI.util.Tooltip message={tab.label}>
                    <div key={index} className={"vertical-tab-item {0} {1}".format(activeCls, tab.ctrCls)}
                        onClick={function (e) {
                            me.onTabItemClick(e, tab)
                        }}
                        data-dz-unique-id={"vertical-tab-item-1733752926259-tab"}>
                        <AppIcon iconCls={tab.icon} ctrCls={`vertical-tab-icon ${tab.iconCls || ""} ${activeCls}`} isNewIcon={true} />
                        <div className="vertical-tab-label" title={label}>{label}</div>
                        {tab.isBeta && <BetaTag tagCls="sidebar-beta-tag"/>}
                    </div>
                </SkilltronUI.util.Tooltip>
            </div>
        )
    },
    onTabItemClick: function (e, tab) {
        e.preventDefault();
        if (tab.key === Skilltron.app.AppHelper.TrainerTabs.BUZZ) {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, tab.url);
        }

        this.handleCollapseSidebarForActiveView(tab.key);

        Skilltron.app.AppHelper.navigateToUrl(tab.url);
    },

    toggleFullScreenView: function (isNeedFullScreen) {
        this.setState({
            isNeedFullScreen: isNeedFullScreen,
        });
    },

    handleCollapseSidebarForActiveView: function (currentTab) {
        if (currentTab === Skilltron.app.AppHelper.TrainerTabs.SKILLS) {
            this.refs?.containerWithSidebar?.state.isOpen && this.refs.containerWithSidebar.collapseSidebar();
        }
    },

});
