Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.SkillDetailsPageView = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        skillId: React.PropTypes.number.isRequired,
        skillDetailViewState: React.PropTypes.number,
        onBackToExplore: React.PropTypes.func,
        onSkillSelection: React.PropTypes.func,
        shouldDisplaySelectButton: React.PropTypes.bool,
        programId: React.PropTypes.number,
        tabViewState: React.PropTypes.number,
        fromMySkillsView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            skillDetailViewState: 2,
            onBackToExplore: Utils.emptyFn,
            onSkillSelection: Utils.emptyFn,
            shouldDisplaySelectButton: false,
            programId: 0,
            tabViewState: 1, // 0 - default; 1 - INFO Tab, 2 - Explore, 3 - buzz
            fromMySkillsView: false
        };
    },

    getInitialState: function () {
        return {
            moduleDetails: {},
            skillDetail: {},
            sectionInView: 1,
            moduleFilterToRender: Skilltron.model.Skill.getFilterMockData(),
            viewState: this.props.tabViewState,
            skillDetailViewState: this.props.skillDetailViewState
        };
    },

    componentDidMount: function () {
        this.getSkillDetail();
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.getSkillDetail, this);
        Skilltron.app.AppHelper.bind("corporateflow:unenrollFromModule", this.getSkillDetail, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.getSkillDetail, this);
        Skilltron.app.AppHelper.unbind("corporateflow:unenrollFromModule", this.getSkillDetail, this);
    },

    /*componentWillReceiveProps: function () {
        this.getSkillDetail();
    },*/

    getSkillDetail: function () {
        var me = this;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });
        var getSkillDetailsById = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillDetailsById/{0}/{1}".format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillDetail = JSON.parse(data);
                me.setState({
                    skillDetail: skillDetail,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getSkillDetailsById.submitRequest();
    },

    showEmptyData: function () {
        return this.renderLoadedUI();
    },

    showData: function () {
        return this.renderLoadedUI();
    },

    showFetchingMessage: function () {
        return this.renderLoadedUI();
    },

    backToHomePage: function () {
        Skilltron.app.AppHelper.navigateToUrl(this.props.user.getProgramLandingPageUrl(0, true), true);
    },

    backToSkill: function () {
        if (this.state.skillDetailViewState === 2) {
            this.props.onBackToExplore();
        }
        else {
            this.refs.navBackButton.goBack(null, null, true); // Setting this to true, To nav back to Previous history
        }
    },

    renderLoadedUI: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            skillEntity = new Skilltron.model.Skill(this.state.skillDetail.skill),
            imageElement = !isLoading ?
                <SkilltronUI.util.SlickImage imageUrl={skillEntity.getPosterImage()} ctrCls="skill-image"
                                             tooltipText={skillEntity.name}/>
                : <div className="skill-image-loading"/>;

        // for skillDetailViewState == 1 click handler is remaining

        var skillDetail = isLoading ? Skilltron.model.Skill.getLoadingStateMockData() : this.state.skillDetail,
            cls = isLoading ? " loading-view" : "";
        if (this.state.skillDetailViewState === 2) {
            cls += " explore-view";
        }

        var tabViewStateToSet = this.state.viewState;
        if (this.state.viewState === 0) {
            if (this.state.skillDetail.modulesCount === 0 && this.state.skillDetail.enrollableModulesCount > 0 && this.props.user.toDisplayExploreTab()) {
                tabViewStateToSet = 2; // Explore tab
            } else {
                tabViewStateToSet = 1;
            }
        }
        return (
            <div className={"skill-detailed-container v-span-viewport-below-top-bar"}>
                <div className={"full-screen-header bread-crumb"}>
                    <SkilltronUI.util.BackNavigationControl ref={"navBackButton"} ctrCls={"init-poisitioned-backbtn"} onBack={this.backToSkill} />
                    <div className="source current element">{skillDetail.skill.name} </div>
                </div>
                <div className={"skill-details-page-view full-width {0}".format(cls)}>
                    <div className="skill-detail-LR-panes-ctr full-width">
                        <div className={"skill-detail-left-pane hidden-xs"}>
                            {imageElement}
                            {this.renderLeftPaneSideNav()}
                        </div>
                        <SkilltronUI.view.corporate.ListingViewSkillDetails user={this.props.user}
                                                                            key={tabViewStateToSet}
                                                                            isExploreView={this.state.skillDetailViewState === 2}
                                                                            onSectionScroll={this.setSectionPresent}
                                                                            loadingState={this.state.loadingState}
                                                                            programId={this.props.programId}
                                                                            tabViewState={tabViewStateToSet}
                                                                            skillDetailViewState={this.state.skillDetailViewState}
                                                                            userContext={this.props.userContext}
                                                                            skillId={this.props.skillId}
                                                                            skillDetail={this.state.skillDetail}
                                                                            leftPaneFilter={this.state.moduleFilterToRender}
                                                                            onFilterReadyToRenderWithViewState={this.renderModuleFilter}
                                                                            fromMySkillsView={this.props.fromMySkillsView}
                        />
                    </div>
                </div>
            </div>
        )
    },

    renderSkillSummarySection: function (skillDetail) {
        var fromSkillExplore = this.state.skillDetailViewState === this.redirectedFrom.SKILLEXPLORE, key = 1;
        var programName = skillDetail.skill.programName;
        var toRenderOnSummary = [
            (
                <div className="skill-program-info show-loading-placeholder" key={key++}>
                    <div className="program-name" title={programName}>
                        <span className="pre-text">
                            {S.getLocaleText("SkillDetailsPageView.fromProgram")}
                        </span>
                        {programName}
                    </div>
                </div>
            )
        ];
        var toRenderEnrollInfo = [], toRenderSkillCompletionInfo = "";
        if (!fromSkillExplore) {
            toRenderEnrollInfo = toRenderEnrollInfo.concat(
                <div key={key++} className={"module-count-ctr show-loading-placeholder " + (fromSkillExplore ? "hide" : "")}>
                    <div className="module-enroll-info">
                        <span>{skillDetail.modulesCount}</span>{skillDetail.modulesCount === 1 ? S.getLocaleText("SkillDetailsPageView.moduleEnrolled") : S.getLocaleText("SkillDetailsPageView.modulesEnrolled")}
                    </div>
                </div>
            );
            if (Math.round(skillDetail.completionPercentage) > 0) {
                toRenderSkillCompletionInfo = (
                    <div className="skill-completion-info">
                        <SkilltronUI.util.ProgressDisplayElement value={this.props.loadingState === 0 ? 0 : (this.state.skillDetailViewState === 2 ? 0 : Math.round(skillDetail.completionPercentage))}
                                                                 setCompletionAccents={true}
                                                                 trailAccent={"accent"}
                                                                 identifier="progressDisplay-for-completion"
                                                                 ctrCls={fromSkillExplore ? "hide" : " hidden-xs "}
                                                                 setPercentageValue={false}
                                                                 height={25}
                                                                 width={25}
                                                                 loadingState={this.props.loadingState}
                                                                 progressElementType="Circle"/>
                        <div key={key++} className={"completion-text show-loading-placeholder"}>
                            {"{0}% Completed".format(Math.round(skillDetail.completionPercentage))}
                        </div>
                    </div>
                );
            }
        }
        toRenderEnrollInfo = toRenderEnrollInfo.concat(
            !fromSkillExplore && <div className="vertical-seperator hidden-xs" />,
            <div key={key} className="module-count-ctr show-loading-placeholder">
                <div className="people-enroll-info">
                    <span>{skillDetail.enrolledLearnerCount}</span>{skillDetail.enrolledLearnerCount === 1 ?
                        S.getLocaleText("SkillDetailsPageView.learnerEnrolled").format(skillDetail.enrolledLearnerCount) :
                        S.getLocaleText("SkillDetailsPageView.learnersEnrolled").format(skillDetail.enrolledLearnerCount)}
                </div>
            </div>
        );
        return (
            <div className="skill-summary">
                {toRenderOnSummary}
                <div className="skill-enroll-info">
                    {toRenderEnrollInfo}
                </div>
                {toRenderSkillCompletionInfo}
            </div>);
    },

    setSectionPresent: function (sectionId) {
        this.setState({
            sectionInView: sectionId
        })
    },

    scrollToSection: function (sectionId) {
        if (this.state.sectionInView !== sectionId && this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
            $(".skill-info-view").animate({
                scrollTop: $(".section-{0}".format(sectionId)).offset().top
            }, 250);
            this.setSectionPresent(sectionId);
        }
    },
    showConfirmationToUnEnroll: function (e) {
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText("skillsView.listing.unEnrollConfirmation")}
                    onSubmit={this.unEnrollUserFromSkill}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    unEnrollUserFromSkill: function () {
        var skillDetail, me = this;
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillsView.listing.unEnrolling")});
        var unMapUserFromSkillRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/unmapParticipantFromSkill/{0}/{1}/{2}"
                .format(this.props.skillId, this.props.user.userId, this.state.skillDetail.userSkillRoleName)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.backToHomePage();
            }
        });
        unMapUserFromSkillRequest.submitRequest();
    },
    renderLeftPaneSideNav: function () {
        /*return (
            <div className="left-pane-sidenav">
                <div className={"left-pane-sidenav-element " + (this.state.sectionInView === 1 ? "active" : "")} onClick={this.scrollToSection.bind(this , 1)}>
                    <div className="show-loading-placeholder">About the Skill</div><div>></div>
                </div>
                <div className={"left-pane-sidenav-element " + (this.state.sectionInView === 2 ? "active" : "")} onClick={this.scrollToSection.bind(this , 2)}>
                    <div className="show-loading-placeholder">Courses</div><div>></div>
                </div>
                <div className={"left-pane-sidenav-element " + (this.state.sectionInView === 3 ? "active" : "")} onClick={this.scrollToSection.bind(this , 3)}>
                    <div className="show-loading-placeholder">Related Skills</div><div>></div>
                </div>
            </div>
        );
        var skillDetailLength = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ? this.state.skillDetail.skill.description.length : S.generateRandomNumber(2);

        return (
            <div className="left-pane-sidenav">
                <div
                    className={"left-pane-sidenav-element {0} {1}".format((this.state.sectionInView === 1 ? "active" : ""), (skillDetailLength === 0 ? "hide" : ""))}
                    onClick={this.scrollToSection.bind(this, 1)}>
                    <div className="show-loading-placeholder">About the {S.getLocaleText("common.skill")}</div>
                    <div>></div>
                </div>
                <div className={"left-pane-sidenav-element " + (this.state.sectionInView === 2 ? "active" : "")}
                     onClick={this.scrollToSection.bind(this, 2)}>
                    <div className="show-loading-placeholder"> {S.getLocaleText("common.modules")}</div>
                    <div>></div>
                </div>
                {selectSkillButton}
            </div>
        )
        */
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var skillDetail = isLoading ? Skilltron.model.Skill.getLoadingStateMockData() : this.state.skillDetail;
        var gradebookBtn = null, selectSkillButton = null, unEnrollButton = null;
        if (this.state.skillDetailViewState === 1) {
            var gradeSettings = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION);
            if (gradeSettings) {
                gradebookBtn = <AppButton buttonLabel={S.getLocaleText("SkillDetailsPageView.viewGradebookButton")} buttonCls="action show-loading-placeholder"
                                          clickHandler={this.showGradebook}/>;
            }
            if (this.props.user.isSelfServiceEnabled() && this.state.skillDetail.isSelfEnrolled && Skilltron.model.User.isLearner(this.props.userContext)) {
                unEnrollButton = <AppButton buttonCls="show-loading-placeholder" buttonLabel={S.getLocaleText("skillsView.listing.unEnrollButton")}
                                            clickHandler={this.showConfirmationToUnEnroll}/>;
            }
        } else if (this.state.skillDetailViewState === 2) {
            if (this.props.shouldDisplaySelectButton) {
                selectSkillButton = <AppButton buttonCls="show-loading-placeholder" buttonLabel="Select this Skill"
                                               clickHandler={this.onSelectThisSkill}/>;
            }
        }

        return (
            <div className="left-pane-sidenav">
                <div className="skill-info-ctr">
                    <div className="skill-description-ctr">
                        {this.renderSkillSummarySection(skillDetail)}
                    </div>
                </div>
                {unEnrollButton}
                {gradebookBtn}
                {selectSkillButton}
            </div>
        )
    },

    renderModuleFilter: function (moduleFilterComponent, viewState, skillDetailViewState) {
        var moduleFilters = moduleFilterComponent ? moduleFilterComponent : Skilltron.model.Skill.getFilterMockData();
        var updatedSkillDetailViewState = skillDetailViewState ? skillDetailViewState : this.props.skillDetailViewState;
        this.setState({
            moduleFilterToRender: moduleFilters,
            viewState: viewState,
            skillDetailViewState: updatedSkillDetailViewState
        });
    },

    showGradebook: function () {
        Skilltron.app.AppHelper.navigateToUrl("/gradeBook/{0}".format(this.props.skillId));
    },

    onSelectThisSkill: function () {
        this.props.onSkillSelection();
    },

    redirectedFrom: {
        SKILLLISTING: 1,
        SKILLEXPLORE: 2
    }

});
