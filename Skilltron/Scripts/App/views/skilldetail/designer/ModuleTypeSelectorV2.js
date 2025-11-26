Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModuleTypeSelectorV2 = React.createClass({
    mixins: [SkilltronUI.mixin.LXPTrainerViewNavigationMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        metaData: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            metaData: {}
        };
    },

    componentWillMount: function () {
        this.props.user.setSubjectLevelPermissions(this.props.metaData.skillPermissions);
    },

    backToListing: function () {
        this.refs.navBackButton.goBack(null, null, true); // Setting this to true to enable History based back navigation always.
    },

    render: function () {
        var isLiveFeatureEnabled =this.props.user.isLiveFeatureEnabled() && this.props?.haveLiveProvider;
        var selfPacedModuleCls = this.props.user.canAddSelfPacedModules() ? "" : "hide",
            liveModuleCls = this.props.user.canScheduleLiveModules() ? "" : "hide",
            moocModuleCls = /*this.props.user.canAddMoocModules() ? "" :*/ " hide not-clickable list-item-disabled",
            classroomModuleCls = this.props.user.canAddClassroomModules() ? "" : "hide";
            liveModuleCls += isLiveFeatureEnabled ? "" : " disabled";
        return (
            <div className={"row " + this.props.ctrCls}>
                <div className={"bread-crumbs-ctr"}>
                    <div className={"back-button-container"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"trainer-back-btn"} ref="navBackButton" onBack={this.backToListing} />
                    </div>
                    <div className={"bread-crumbs"}>
                        {this.renderBreadCrumb()}
                    </div>
                </div>
                <div className="col-xs-12 col-sm-offset-1 col-sm-10 col-md-offset-2 col-md-8 new-module-type-selector">
                    <div className={"module-type-selection-header"}>
                        {S.getLocaleText("skillDetailedView.creation.writeups.selectModule")}
                    </div>
                    <div className={"module-types-ctr"}>
                        <div className={"module-type {0} col-md-4".format(selfPacedModuleCls)}
                             data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED}
                             onClick={this.onModuleTypeSelection}>
                            <div className={"image-collection"}>
                                <div className="image-ctr">
                                    <span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.addAssessments")}</span>
                                    <img src="Images/illustrations/selfpaced_1.png"/>
                                </div>
                                <div className="image-ctr">
                                    <span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.createFlashcards")}</span>
                                    <img src="Images/illustrations/selfpaced_2.png"/>
                                </div>
                                <div className="image-ctr">
                                    <span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.uploadVideos")}</span>
                                    <img src="Images/illustrations/selfpaced_3.png"/>
                                </div>
                            </div>
                            <div className={"content-ctr"}>
                                <div className={"type-name"}>
                                    {S.getLocaleText("skillDetailedView.moduletypes.selfpaced")}
                                </div>
                                <div className={"type-descrition"}>
                                    {S.getLocaleText("skillDetailedView.creation.writeups.selfPacedDescription")}
                                </div>
                            </div>
                            <SkilltronUI.util.PlatformHelpTrigger helpVideoLink={Skilltron.model.PlatformHelpVideoLinks.SELFPACED_MODULE_CREATION} />
                        </div>
                        <div className={"module-type {0} col-md-4".format(liveModuleCls)}
                             data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.LIVE}
                             onClick={isLiveFeatureEnabled ? this.onModuleTypeSelection : Utils.emptyFn}>
                            <div className={"image-collection"}>
                                <div className="image-ctr"><span
                                    className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.annotateOnWhiteboards")}</span><img
                                    src="Images/illustrations/live_1.png"/></div>
                                <div className="image-ctr"><span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.engagewithLearners")}</span><img
                                    src="Images/illustrations/live_2.png"/></div>
                                <div className="image-ctr"><span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.createActivities")}</span><img
                                    src="Images/illustrations/live_3.png"/></div>
                            </div>
                            <div className={"content-ctr"}>
                                <div className={"type-name"}>
                                    {S.getLocaleText("skillDetailedView.moduletypes.live")}
                                </div>
                                <div className={"type-descrition"}>
                                    {S.getLocaleText("skillDetailedView.creation.writeups.liveDescription")}
                                </div>
                            </div>
                            <SkilltronUI.util.PlatformHelpTrigger helpVideoLink={Skilltron.model.PlatformHelpVideoLinks.LIVE_MODULE_CREATION} />
                        </div>
                        <div className={"module-type {0} col-md-4".format(classroomModuleCls)}
                             data-moduletype={Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM}
                             onClick={this.onModuleTypeSelection}>
                            <div className={"image-collection"}>
                                <div className="image-ctr"><span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.createBatches")}</span><img
                                    src="Images/illustrations/classroom_1.png"/></div>
                                <div className="image-ctr"><span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.addAssessments")}</span><img
                                    src="Images/illustrations/classroom_2.png"/></div>
                                <div className="image-ctr"><span className="image-title">{S.getLocaleText("skillDetailedView.creation.imageTitles.launchSurveys")}</span><img
                                    src="Images/illustrations/classroom_3.png"/></div>
                            </div>
                            <div className={"content-ctr"}>
                                <div className={"type-name"}>
                                    {S.getLocaleText("skillDetailedView.moduletypes.classroom")}
                                </div>
                                <div className={"type-descrition"}>
                                    {S.getLocaleText("skillDetailedView.creation.writeups.classroomDescription")}
                                </div>
                            </div>
                            <SkilltronUI.util.PlatformHelpTrigger helpVideoLink={Skilltron.model.PlatformHelpVideoLinks.CLASSROOM_MODULE_NOMINATION_WORKFLOW} />
                        </div>
                    </div>
                </div>
            </div>
        );
    },

    onModuleTypeSelection: function (e) {
        var moduleType = parseInt(e.currentTarget.getAttribute("data-moduletype"));
        var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
        switch (moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                Skilltron.app.AppHelper.navigateToUrl("/liveModule/create/{0}/{1}/{2}/{3}".format(this.props.metaData.skillId, 0, moduleType, meta));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/{2}/{3}".format(this.props.metaData.skillId, 0, moduleType, meta));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                var newModule = new Skilltron.model.skill.SkillModule({
                    moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
                    authorUserId: this.props.user.userId,
                    authorName: this.props.user.getFullName()
                });
                newModule.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
                Skilltron.app.AppHelper.navigateToUrl("/selfpaced/create/{0}/{1}/{2}/{3}".format(this.props.metaData.skillId, 0, moduleType, meta));
                break;
        }
    },

    renderBreadCrumb: function () {
        var links = [
            {
                label: S.getLocaleText("common.home"),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.props.metaData.programCategoryId)
                        ? "/t/trainerprogramsview/skillsListing" 
                        : "/t/trainerprogramsview/programs",
                active: false
            }, {
                label: "{0}".format(this.props.metaData.programName),
                url: this.isNavigatedFromTrainerSkillsViewV2(this.props.metaData.programCategoryId)
                        ? "/t/trainerprogramsview/skillsListing"
                        : "/t/trainerskillsview/skills/{0}".format(this.props.metaData.programId),
                active: false,
                callback: this.setLxpSkillsListingMetaData.bind(null, "skillFamily", 0, this.props.metaData.programId, this.props.metaData.programCategoryId)
            }, {
                label: "{0}".format(this.props.metaData.skillName),
                url: "/t/trainerskilldetailsview/{0}/modules".format(this.props.metaData.skillId),
                active: false
            }, {
                label: S.getLocaleText("skillDetailedView.creation.moduleTypeSelectorLabel"),
                active: true
            }
        ];
        return <SkilltronUI.util.BreadCrumb links={links}/>
    }
});
