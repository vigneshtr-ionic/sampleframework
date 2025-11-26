import CorpModulesView from "./CorpModulesView";
import CorpArtefactsView from "./CorpArtefactsView";
import { setRefreshModule } from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const trainerSkillDetailView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.LXPTrainerViewNavigationMixin],
    propTypes: {
        skillId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        activeTab: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            activeTab: "modules"
        }
    },

    getInitialState: function () {
        return {
            modulesCount: 0,
            enrolledUsersCount: 0,
            skill: new Skilltron.model.Skill({
                id: 1,
                name: " "
            })
        };
    },

    componentDidMount: function () {
        var me = this;
        var getSkillInfo = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/trainer/getTrainerSkillLevelMeta?skillId={0}"
                .format(this.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                var skillPermissionIds = skillDetails.permissionIds.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    programId: skillDetails.programId,
                    programName: skillDetails.programName,
                    modulesCount: skillDetails.modulesCount || 0,
                    buzzCount: skillDetails.buzzCount || 0,
                    skill: new Skilltron.model.Skill(skillDetails.skill),
                    enrolledUsersCount: skillDetails.enrolledUsersCount || 0,
                    artefactsCount : skillDetails.artefactsCount || 0
                });
            }

        });
        getSkillInfo.submitRequest();
        const isAlreadyOnTrainerDetailScreen = Skilltron.app.AppHelper.getLastPrevHistoryURL()?.includes('trainerskilldetailsview')
        if (isAlreadyOnTrainerDetailScreen){
            this.props.setRefreshModule({
                refreshModule: true
            })
        }
    },

    showData: function () {
        return this.rendertrainerSkillDetailView();
    },

    showEmptyData: function () {
        return this.rendertrainerSkillDetailView();
    },

    showFetchingMessage: function () {
        return this.rendertrainerSkillDetailView();
    },

    rendertrainerSkillDetailView: function () {
        var sideBarContent = this.renderVerticalTabs();
        var mainContent = this.getMainContent();

        return (
            <div className={"full-height v-span-viewport-below-top-bar"}>
                <SkilltronUI.util.ContainerWithSidebar ctrCls="v-span-viewport-below-top-bar corp-trainer-tabbed-view skill-details"
                                                   mainContentCtrCLs={"corp-skill-detail-view {0}".format(this.props.activeTab === "analytics" ? "skill-level-analytics-view" : "")}
                                                   sideBarContent={sideBarContent} 
                                                   mainContent={mainContent}
                                                   user={this.props.user}
                                                   userContext={this.props.userContext}/>
            </div>
        );
    },

    renderVerticalTabs: function () {
        var tabs = this.getTabs();
        var tabsToRender = tabs.map(function (tab, index) {
            var me = this;
            var activeCls = tab.active ? "active" : "";
            return <div key={index} className={"vertical-tab-item {0} {1}".format(activeCls, tab.ctrCls)}
                        onClick={function (e) {
                            me.onTabItemClick(e, tab)
                        }}>
                <AppIcon iconCls={tab.icon} ctrCls={"vertical-tab-icon"} isNewIcon={true}/>
                <div className="vertical-tab-label"
                     title={"{0} {1}".format(tab.label, tab.count ? "(" + tab.count + ")" : "")}>{tab.label} {tab.count ? "({0})".format(tab.count) : ""}</div>
            </div>
        }, this);

        return (
            <div className={"Skill-detail-sidebar"}>
                {this.state.skill ? this.renderSkillCardForSidebar() : ""}
                <div className="vertical-tab-container">
                    <ul className="vertical-tab-list">
                        {tabsToRender}
                    </ul>
                </div>
            </div>
        );
    },

    renderSkillCardForSidebar: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var loadingClass = "";
        var imageUrl = this.state.skill.getPosterImage() || Skilltron.model.Skill.getDefaultSkillPlaceHolderImage();
        if (isLoading) {
            loadingClass = "show-loading-animation";
            imageUrl = "";
        }
        return (
            <div className="corp-trainer-sidebar-card trainer-skill-card">
                <div className={"img-container {0}".format(loadingClass)}>
                    <SkilltronUI.util.SlickImage imageUrl={imageUrl}/>
                </div>
                <div className="corp-content-container skill-content-container">
                    <div className="corp-name-and-course-count-container skill-name-and-course-count-container">
                        <div className={"corp-name skill-name {0}".format(loadingClass)}>{this.state.skill.name}</div>
                    </div>
                    {isLoading ?
                        <div className="description-container show-loading-animation"/> : this.renderDescription()}
                </div>

            </div>
        )
    },

    renderDescription: function () {
        var expandedClass = "", readMoreLabel = S.getLocaleText("skillDetailedView.listing.readMoreLabel");
        if (this.state.descriptionExpanded) {
            expandedClass = "expanded";
            readMoreLabel = S.getLocaleText("skillDetailedView.listing.readLessLabel");
        }
        return this.state.skill.description.trim().length > 0 ? (
            <div className={"description-container {0}".format(expandedClass)}>
                <div className="description-text">{this.getDescriptionText()}</div>
                {this.state.skill.description.trim().length > 50 ?
                    <span className="read-more" onClick={this.toggleDescription}>{readMoreLabel}</span> : ""}
            </div>
        ) : "";
    },

    toggleDescription: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            descriptionExpanded: !this.state.descriptionExpanded
        });
    },

    getDescriptionText: function () {
        return this.state.descriptionExpanded ? this.state.skill.description : this.state.skill.description.slice(0, 50);
    },

    /*    getMockSkill:function(){
            return (new Skilltron.model.Skill({
                    skillId:0,
                    name:"mock_skill_text",
                    imageUrl:"dummy_text"
                }));
        },*/

    getMainContent: function () {
        var toRender = "";
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return null;
        }
        switch (this.props.activeTab) {
            case "users":
                toRender = (
                    <SkilltronUI.view.skilldetail.SkillUserManagementView key={this.props.skillId}
                                                                          user={this.props.user}
                                                                          userContext={this.props.userContext}
                                                                          skillId={this.props.skillId}
                                                                          userCount={this.state.enrolledUsersCount}
                                                                          onCountUpdate={this.onCountUpdate}
                                                                          isEditable={this.props.user.canManageSkillUsers()}
                                                                          breadCrumbRenderer={this.renderBreadCrumb}
                                                                          isSkillEditable={this.state.skill.isAccessible}
                                                                          isNavigatedFromTrainerSkillsViewV2={this.isNavigatedFromTrainerSkillsViewV2(this.state.skill.programCategoryId)}
                    />
                )
                break;
            case "buzz":
                toRender = (
                    <Scrollbars>
                        <div className="buzz-view-container">
                            <SkilltronUI.view.buzz.BuzzView
                                ctrCls="my-buzz-posts-view"
                                user={this.props.user}
                                userContext={this.props.userContext}
                                programId={this.state.skill.programId}
                                isCommonEntityFilterRequired={false}
                                contextId={this.state.skill.skillId}
                                shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT}
                                isNewUI={true}
                                breadCrumbRenderer={this.renderBreadCrumb}
                                isSkillEditable={this.state.skill.isAccessible}
                            />
                        </div>
                    </Scrollbars>
                );
                break;
            case "modules":
                toRender = <CorpModulesView
                    skillId={this.props.skillId}
                    userContext={this.props.userContext}
                    skillName={this.state.skill.name}
                    programId={this.state.skill.programId}
                    programName={this.state.skill.programName}
                    programCategoryId={this.state.skill.programCategoryId}
                    user={this.props.user}
                    breadCrumbRenderer={this.renderBreadCrumb}
                    isSkillEditable={this.state.skill.isAccessible}
                />

                break;
            case "artefacts":
                toRender = <CorpArtefactsView
                    skillId={this.props.skillId}
                    userContext={this.props.userContext}
                    skillName={this.state.skill.name}
                    programId={this.state.skill.programId}
                    programName={this.state.skill.programName}
                    programCategoryId={this.state.skill.programCategoryId}
                    user={this.props.user}
                    breadCrumbRenderer={this.renderBreadCrumb}
                    isSkillEditable={this.state.skill.isAccessible}
                />
                break;
            case "analytics":
                toRender = <SkilltronUI.view.skills.SkillLevelAnalyticsDashboard
                    ctrCls="items-under-skill skill-tab-container"
                    skill={this.state.skill}
                    skillId={this.props.skillId}
                    skillName={this.state.skill.name}
                    userContext={this.props.userContext}
                    user={this.props.user}
                    breadCrumbRenderer={this.renderBreadCrumb}
                    isSkillEditable={this.state.skill.isAccessible}
                />;
                break;
            case "gradebook":
                toRender = <SkilltronUI.view.gradebook.GradebookListing
                    ctrCls="items-under-skill skill-tab-container"
                    courseId={this.props.skillId}
                    programId={this.state.skill.programId}
                    userContext={this.props.userContext}
                    user={this.props.user}
                    breadCrumbRenderer={this.renderBreadCrumb}
                    isSkillEditable={this.state.skill.isAccessible}
                />;
                break;
        }
        return (
            <div className={"skill-details-ctr"}>
                {/* {this.renderBreadCrumb()} */}
                {toRender}
            </div>
        )
    },

    onCountUpdate: function (count) {
        this.setState({
            enrolledUsersCount: count
        });
    },

    onTabItemClick: function (e, tab) {
        e.preventDefault();
        if (tab.key === "buzz") {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, tab.url);
        }
        if(tab.key === "analytics") {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_ANALYTICS_VIEW_MODE, 1); // To show analytics dashboard
        }
        Skilltron.app.AppHelper.replaceUrl(tab.url);
    },

    renderBreadCrumb: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var links = [
            {
                label: S.getLocaleText("common.home"),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.state.skill.programCategoryId)
                        ? "/t/trainerprogramsview/skillsListing" 
                        : "/t/trainerprogramsview/programs",
                active: false
            }, {
                label: "{0}".format(this.state.skill.programName),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.state.skill.programCategoryId) 
                        ? "/t/trainerprogramsview/skillsListing"
                        : "/t/trainerskillsview/skills/{0}".format(this.state.skill.programId),
                active: false,
                callback: this.setLxpSkillsListingMetaData.bind(null, "skillFamily", 0, this.state.skill.programId, this.state.skill.programCategoryId)
            }, {
                label: "{0}".format(this.state.skill.name),
                active: false
            }, {
                label: this.getLabelForBreadCrumb(),
                active: true
            }
        ];
        var helpVideoLink = "";
        if (this.props.activeTab === "users") {
            helpVideoLink = Skilltron.model.PlatformHelpVideoLinks.ADD_USERS_TO_SKILL;
        }
        return <SkilltronUI.util.BreadCrumb links={links} isLoading={isLoading} helpVideoLink={helpVideoLink}/>;
    },

    getLabelForBreadCrumb: function () {
        var tabs = this.getTabs();
        var link = tabs.find(function (element) {
            return element.key === this.props.activeTab;
        }, this);
        return link.label;
    },

        getTabs: function () {
        var tabs = [
            {
                label: S.getLocaleText("common.userManagement"),
                url: "/t/trainerskilldetailsview/{0}/users".format(this.props.skillId),
                icon: "corp-user-management-icon-18",
                active: this.props.activeTab === "users",
                key: "users",
                count: this.state.enrolledUsersCount,
                ctrCls: "users"
            },
            {
                label: S.getLocaleText("common.modules"),
                url: "/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId),
                active: this.props.activeTab === "modules",
                icon: "corp-modules-icon-18",
                key: "modules",
                count: this.state.modulesCount,
                ctrCls: "modules"
            }
        ];
        
        if (this.props?.user?.isArtifactSearchV2Enabled() && this.props.user.isArtifactSearchEnabled()) {
            tabs.push({
                label: S.getLocaleText("common.artefacts"),
                url: "/t/trainerskilldetailsview/{0}/artefacts".format(this.props.skillId),
                active: this.props.activeTab === "artefacts",
                icon: "corp-icon-artefact-1",
                key: "artefacts",
                count: this.state.artefactsCount,
                ctrCls: "artefacts"
            });
        }

        if (this.props.user.canViewSkillAnalytics()) {
            tabs.push({
                label: S.getLocaleText("common.analytics"),
                icon: "corp-analytics-icon-18",
                url: "/t/trainerskilldetailsview/{0}/analytics".format(this.props.skillId),
                active: this.props.activeTab === "analytics",
                key: "analytics",
                ctrCls: "analytics"
            });
        }

        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                label: S.getLocaleText("common.buzz"),
                url: "/t/trainerskilldetailsview/{0}/buzz".format(this.props.skillId),
                active: this.props.activeTab === "buzz",
                key: "buzz",
                icon: "corp-buzz-icon-18",
                count: this.state.buzzCount,
                ctrCls: "buzz"
            });
        }

        var gradeSettings = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION);

        if (gradeSettings !== null && gradeSettings !== "") {
            tabs.push({
                label: S.getLocaleText("gradebookView.gradebook"),
                icon: "corp-analytics-icon-18",
                url: "/gradeBook/{0}".format(this.props.skillId),
                active: this.props.activeTab === "gradebook",
                key: "gradebook"
            });
        }
        return tabs;
    }
});

const mapDispatchToProps = (dispatch, componentProps) => ({
        setRefreshModule: (data) => dispatch(setRefreshModule(data)),
})
SkilltronUI.view.skilldetail.TrainerSkillDetailView= connect(null, mapDispatchToProps)(trainerSkillDetailView);