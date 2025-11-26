Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.MobileCorpLandingPageView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewType: React.PropTypes.number,
        programId: React.PropTypes.number.isRequired
    },

    getDefaultProps: function () {
        return {
            viewType: V.MobileWelcomeViewTypes.DEFAULT
        };
    },

    getInitialState: function () {
        return {
            usageInfo: {},
            // viewState: 1 // 1. mobile landing page, 2. skill list 3. buzz view,
            program:null
        };
    },

    componentDidMount: function () {
        if (this.props.viewType == V.MobileWelcomeViewTypes.DEFAULT) {
            var that = this, apiToCall = "api/skill/";
            if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                apiToCall += "getUsageSummaryForSkillMaster";
            } else if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.LEARNER) {
                apiToCall += "getUsageSummaryForLearner";
            }
            apiToCall = "{0}/{1}".format(apiToCall, this.props.programId);

            var getUsageSummary = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var usageSummaryData = JSON.parse(responseText);
                    var summary = new Skilltron.model.analytics.SimpleUsageSummary(usageSummaryData);
                    that.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        usageInfo: summary
                    });
                }
            });
            getUsageSummary.submitRequest();
        } else {
            var isStudent = this.props.user.isK12Segment() && Skilltron.model.User.isLearner(this.props.userContext);
            if(isStudent){
                var me = this;
                var getProgramDetailsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getProgramData/{0}".format(this.props.programId)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                    userName: this.props.user.userName,
                    callback: function (data) {
                        var dataObject = JSON.parse(data);
                        me.setState({
                            program: new Skilltron.model.Program(dataObject),
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        });
                    }
                });
                getProgramDetailsOperation.submitRequest();
            }else{
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }

        }
    },

    showFetchingMessage: function () {
        return (
            <div className="v-span-viewport-below-top-bar mobile-landing-screen position-relative">
                <div className="info-section skills-section">
                    <AppIcon iconCls="icon-skill-loading"/>
                </div>
                <div className="info-section buzz-section">
                    <AppIcon iconCls="icon-buzz-bubbles"/>
                </div>
                <div className="loading-spinner"></div>
            </div>);
    },

    showEmptyData: function () {
        return null;
    },

    showData: function () {
        var toRender = "";

        if (this.props.viewType === V.MobileWelcomeViewTypes.DEFAULT) {
            var skillSummary = "",
                buzzSummary = "",
                skillTapMessage = "",
                buzzTapMessage = "";

            if (this.state.usageInfo.buzzPostsUnreadCount > 0) {
                buzzSummary = S.getLocaleText("mobileCorpLandPageView.noOfUnreadBuzzPostings").format(this.state.usageInfo.buzzPostsUnreadCount);
                buzzTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToView");
            }
            else if (this.state.usageInfo.buzzPostsCount > 0) {
                buzzSummary = S.getLocaleText("mobileCorpLandPageView.noOfBuzzPostings").format(this.state.usageInfo.buzzPostsCount);
                buzzTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToView");
            } else {
                buzzSummary = S.getLocaleText("mobileCorpLandPageView.emptyBuzzFeed");
                buzzTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToStartFeed");
            }

            if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                if (this.state.usageInfo.skillsCount > 0) {
                    skillSummary = S.getLocaleText("mobileCorpLandPageView.skillMasterInSkills").format(this.state.usageInfo.skillsCount);
                    skillTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToView");
                } else {
                    skillSummary = S.getLocaleText("mobileCorpLandPageView.noSkillsYet");
                    skillTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToAdd");
                }
            } else if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.LEARNER) {
                var unCompletedSkills = this.state.usageInfo.skillsCount - this.state.usageInfo.skillsCompletedCount;
                if (unCompletedSkills > 0) {
                    skillSummary = S.getLocaleText("mobileCorpLandPageView.unfinishedModulesFromSomeSkills").format(unCompletedSkills, this.state.usageInfo.skillsCount);
                    skillTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToComplete");
                }
                if (this.state.usageInfo.skillsCount > 0) {
                    skillSummary = S.getLocaleText("mobileCorpLandPageView.enrolledInSomeSkills").format(this.state.usageInfo.skillsCount);
                    skillTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToView");
                } else {
                    skillSummary = S.getLocaleText("notEnrolledInSkillsYet");
                    skillTapMessage = S.getLocaleText("mobileCorpLandPageView.tapToView");
                }
            }

            toRender = (
                <div className="v-span-viewport-below-top-bar mobile-landing-screen">
                    <AppButton buttonCls="hierarchy-back-button hidden-xs" buttonIconCls="icon-back"
                               clickHandler={this.backToPrograms}/>
                    <div onClick={this.showSkillListing} className="info-section skills-section">
                        <AppIcon iconCls="icon-skill-loading"/>
                        <div className="summary-text">{skillSummary}</div>
                        <div className="instruction-text">{skillTapMessage}</div>
                    </div>
                    <div onClick={this.showBuzzListing} className="info-section buzz-section">
                        <AppIcon iconCls="icon-buzz-bubbles"/>
                        <div className="summary-text">{buzzSummary}</div>
                        <div className="instruction-text">{buzzTapMessage}</div>
                    </div>
                </div>);
        } else {
            var isMobileOrTablet = Heuristix.support.isMobilePhone() || Heuristix.support.isTablet(),
                tabs = "", bodyCls = "";
            var hideTabsForSmallScreens=this.props.user.isK12Segment() ? "":"hidden-xs";
            if (isMobileOrTablet) {
                var skillDetailTabs = [];
                skillDetailTabs.push({
                    name: this.props.user.isK12Segment() ? S.getLocaleText("common.courses") : S.getLocaleText("common.skills"),
                    url: '/mobile/' + this.props.programId + '/skills',
                    iconCls: 'icon-skill-loading',
                    ctrCls: "skill",
                    active: (this.props.viewType === V.MobileWelcomeViewTypes.SKILLS)
                });
                skillDetailTabs.push({
                    name: S.getLocaleText("common.buzz"),
                    url: '/mobile/' + this.props.programId + '/buzz',
                    iconCls: 'icon-buzz',
                    ctrCls: "buzz",
                    active: (this.props.viewType === V.MobileWelcomeViewTypes.BUZZ)
                });
                if(this.state.program && this.state.program.deliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU){
                    skillDetailTabs.push({
                        name: "Upcoming Classes",
                        url: '/mobile/' + this.props.programId + '/upcomingclass',
                        iconCls: 'icon-whiteboard',
                        ctrCls: "upcomingliveclass",
                        active: (this.props.viewType === V.MobileWelcomeViewTypes.UPCOMINGLIVECLASSES)
                    });
                }
                tabs = <TabbedComponent ctrCls={"landing-page-tab {0}".format(hideTabsForSmallScreens)} tabs={skillDetailTabs}/>;
                bodyCls = "mobile-tab-item";
            } else {
                bodyCls = "";
            }

            var body = "";
            if (this.props.viewType === V.MobileWelcomeViewTypes.SKILLS) {
                body = <SkilltronUI.view.skills.SkillsView uiStateId={this.props.programId+"-"+"mobile-programpage-skillslisting"} ctrCls={bodyCls}
                                                           programId={this.props.programId}
                                                           user={this.props.user}
                                                           userContext={this.props.userContext}/>
            } else if (this.props.viewType === V.MobileWelcomeViewTypes.BUZZ) {
                body = <SkilltronUI.view.buzz.BuzzView uiStateId={this.props.programId+"-"+"mobile-programpage-buzzview"} ctrCls={bodyCls}
                                                       programId={this.props.programId}
                                                       user={this.props.user}
                                                       userContext={this.props.userContext}/>
            }else if(this.props.viewType === V.MobileWelcomeViewTypes.UPCOMINGLIVECLASSES){
                body = <SkilltronUI.view.courses.UpcomingClassesView user={this.props.user} programId={this.props.programId}/>
            }

            toRender = (
                <div className="mobile-landing-screen v-span-viewport-below-top-bar">
                    <AppButton buttonCls="hierarchy-back-button hidden-xs" buttonIconCls="icon-back"
                               clickHandler={this.backToPrograms}/>
                    {body}
                    {tabs}
                </div>);
        }

        return toRender;
    },

    backToPrograms: function () {
        var url = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.navigateToUrl(url);
    },

    showSkillListing: function () {
        /*var url = this.props.userContext == Skilltron.app.AppHelper.UserContexts.SKILLMASTER ?
         "/mobile/s/skills" : "/mobile/l/skills";
         Skilltron.app.AppHelper.navigateToUrl(url);*/
        Skilltron.app.AppHelper.navigateToUrl("/mobile/{0}/skills".format(this.props.programId));
        /*window.addEventListener("popstate", this.revertToState);
         window.history.pushState(null, null, "#!/mobile/skills");
         this.setState({
         viewState: 2
         });*/
    },

    showBuzzListing: function () {
        Skilltron.app.AppHelper.navigateToUrl("/mobile/{0}/buzz".format(this.props.programId));
        /*window.addEventListener("popstate", this.revertToState);
         window.history.pushState(null, null, "#!/mobile/buzz");
         this.setState({
         viewState: 3
         });*/
    }

    /*revertToState: function () {
     this.backToListing();
     window.removeEventListener("popstate", this.revertToState);
     },

     backToListing: function () {
     this.setState({
     viewState: 1
     });
     }*/

});
