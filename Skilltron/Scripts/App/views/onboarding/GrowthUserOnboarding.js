Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.onboarding");

SkilltronUI.view.onboarding.GrowthUserOnboarding = React.createClass({

    propTypes: {
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            user: {}
        };
    },
    uploadSkillData : function (skillData) {
        var me = this;
        var skillsToEnrollAsInterestBased = skillData.filter(s => !this.props.user.isLxpEssentialsClient() || s.enrollAsInterestBased).map(s => ({ skillId: s.skillId, targetProficiencyLevel: this.props.user.isLxpEssentialsClient() ? s.targetProficiencyLevel : null }));
        var skillsToEnrollAsRoleBased = skillData.filter(s => this.props.user.isLxpEssentialsClient() && !s.enrollAsInterestBased).map(s => ({ skillId: s.skillId, targetProficiencyLevel: this.props.user.isLxpEssentialsClient() ? s.targetProficiencyLevel : null }));
        
        var promises = [];

        if(skillsToEnrollAsInterestBased.length > 0) {
            var uploadInterestBasedSkillDataPromise = new Promise(function(resolve, reject) {
                var uploadSkillData = new Heuristix.AjaxCaller({
                    serviceUrl : Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
                    callType:Heuristix.AjaxCaller.MethodTypes.POST,
                    parameterString: JSON.stringify({
                        skills: skillsToEnrollAsInterestBased,
                        userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
                        isSelfEnrolled: true,
                        metaData: JSON.stringify({enrollmentSource : Skilltron.model.Skill.EnrollmentSource.LXP_USER_ONBOARDING})
                    }),
                    callback: resolve
                });
                uploadSkillData.submitRequest();
            });  

            promises.push(uploadInterestBasedSkillDataPromise);
        }

        if(this.props.user.isLxpEssentialsClient() && skillsToEnrollAsRoleBased.length > 0) {
            var uploadRoleBasedSkillDataPromise = new Promise(function(resolve, reject) {
                var uploadSkillData = new Heuristix.AjaxCaller({
                    serviceUrl : Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
                    callType:Heuristix.AjaxCaller.MethodTypes.POST,
                    parameterString: JSON.stringify({
                        skills: skillsToEnrollAsRoleBased,
                        userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
                        isSelfEnrolled: false,
                        metaData: JSON.stringify({enrollmentSource : Skilltron.model.Skill.EnrollmentSource.LXP_USER_ONBOARDING})
                    }),
                    callback: resolve
                });
                uploadSkillData.submitRequest();
            });  

            promises.push(uploadRoleBasedSkillDataPromise);
        }

        Promise.all(promises).then(function() {
            me.handleLandingPageRedirection();
        });
    },

    uploadAvatar : function (avatarDataUrl) {
        var uploadAvatarAndSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/profile-image"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                userImage: avatarDataUrl,
              })
        });
        uploadAvatarAndSkill.submitRequest();
        this.props.onUserImageUpdate(avatarDataUrl);

    },

    unLoadExternalPage : function (onboardingData) {
        this.props.onClose(false);
        this.props.user.setIsUserOnboarded(true);
        if(onboardingData?.pageIndex === 4) {
            if(onboardingData?.avatarDataUrl) {
                this.uploadAvatar(onboardingData?.avatarDataUrl);
            }
            if(onboardingData?.skillData?.length > 0){
                this.uploadSkillData(onboardingData?.skillData);
            }
        }
    },

    handleLandingPageRedirection :  function () {
        const landingPageConfig = this.props.user.getLearnerLandingPageConfiguration();
        const widgetsOrderingConfig = landingPageConfig?.widgetsOrdering || [];
        var banners = this.props.user.getApplicableBannersForCurrentUser();
        var personalizedSkillsViewIndex = widgetsOrderingConfig.indexOf("personalizedSkillsView");
        if(personalizedSkillsViewIndex - Math.min(1, banners.length) >= 1) {
            Heuristix.appEvents.fire("corporateflow:learnerWidgetInView","personalizedSkillsView");
        }

    },

    render: function () {  
    return  <Scrollbars>
                <SkilltronUI.view.admin.ExternalPageView 
                    ctrCls={this.props.ctrCls}
                    user={this.props.user} ref={"onboardingPage"}
                    pageUrl={Skilltron.app.AppHelper.getLxpSelfServiceWebUrl()}                                                                     
                    onMessageReceive={this.reactToAdminMsg} />
            </Scrollbars>
       
    },

    reactToAdminMsg: function(data){
        data = data || {};
        switch(data.type){
            case "growth-onboarding-data-request":
                this.refs.onboardingPage.sendMessage({
                    type: "growth-onboarding-data-response",
                    msg: {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),                        
                        skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        user: JSON.stringify({
                            userId: this.props.user.userId,
                            userName: this.props.user.userName,
                            firstName: this.props.user.firstName,
                            lastName : this.props.user.lastName,
                            dbPointer: this.props.user.dbPointer,
                            designation: this.props.user.metaInformation?.designation,
                            department: this.props.user.metaInformation?.department,
                        }),
                        terminologyInfoString : JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        lxpSkillServiceAPIUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(),
                        routeToLoad: 'ONBOARDING_SKILL_SELECTION',
                        themeColor: LogoLoader.getLogoConfig().themeColor,
                        lxpOnboardingConfiguration : JSON.stringify(this.props.user.getLxpOnboardingConfigurations())
                    }
                });
            break;

            case "close-iframe":
                this.unLoadExternalPage(data.onboardingData);
                break;
        }
    }

});
