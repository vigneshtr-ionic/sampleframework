const { default: CompetencyBarScaleItem } = require("../skills/CompetencyBarScaleItem");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.PersonalizedSkillDetailsPageView = React.createClass({

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        skillId: React.PropTypes.number.isRequired,
        skillDetailViewState: React.PropTypes.number,
        tabViewState: React.PropTypes.number,
        isSkillSelectView: React.PropTypes.bool,
        isSkillSelected: React.PropTypes.bool,
        getIsSkillSelected: React.PropTypes.func,
        hideNavBar:  React.PropTypes.bool,
        canChangeTabUrl:  React.PropTypes.bool,
        currentProficiencyLevel: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            skillDetailViewState: 2,
            tabViewState: 1, // 1 - INFO Tab, 2 - MyLearning ,3 - Explore
            isSkillSelectView: false,
            isSkillSelected: false,
            getIsSkillSelected: Utils.emptyFn,
            hideNavBar: false,
            canChangeTabUrl: true,
            currentProficiencyLevel:0
        };
    },

    getInitialState: function () {
        return {
            skillDetail: Skilltron.model.Skill.getLoadingStateMockDataForPersonalizedSkill(),
            viewState: this.props.tabViewState,
            skillDetailViewState: this.props.skillDetailViewState,
            skillScores: Skilltron.model.Skill.getLoadingStateMockDataForSkillScores(),
            skillProgress: [],
            proficiencyLevelsForGrowth : []
        };
    },

    componentDidMount: function () {
        this.getSkillDetail();
        this.getProficiencyLevels();
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.getSkillDetail, this);
        Skilltron.app.AppHelper.bind("corporateflow:unenrollFromModule", this.getSkillDetail, this);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.getSkillDetail, this);
        Skilltron.app.AppHelper.unbind("corporateflow:unenrollFromModule", this.getSkillDetail, this);
    },

    getSkillDetail: async function () {
        var me = this;
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        });

        var skillDetailsPromise = new Promise(function(resolve, reject) {
            var getSkillDetailsById = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/skillDetails/{0}".format(me.props.skillId)),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var skillDetails = JSON.parse(data);
                    resolve(skillDetails);
                }
            });
            getSkillDetailsById.submitRequest();
        });
        var skillScoresPromise = new Promise(function(resolve, reject) {
            var getSkillScores = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skillScores/{0}?includeLearningMetrics=true".format(me.props.skillId)),
                headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var skillScores = JSON.parse(data);
                    resolve(skillScores);
                }
            });
            getSkillScores.submitRequest();
        });

        var skillProgressPromise = new Promise(function(resolve, reject) {
            var getSkillProgress = new Heuristix.AjaxCaller({
                serviceUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-progress/{0}".format(me.props.skillId)),
                headers : [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback : function (data) {
                    var skillProgress = JSON.parse(data);
                    resolve(skillProgress)
                }
            });
            me.props.user.isLxpGrowthClient() && !!parseInt(me.props.currentProficiencyLevel) && getSkillProgress.submitRequest({
                errorHandler: function (errorCode
                    , languageCode
                    , message) {
                    reject({
                        errorCode: errorCode,
                        languageCode: languageCode,
                        message: message
                    });
                }
            });
        });

        var deferred = [skillDetailsPromise,skillScoresPromise];
        if(me.props.user.isLxpGrowthClient() && !!parseInt(me.props.currentProficiencyLevel)){
            deferred.push(skillProgressPromise);
        }

        Promise.allSettled(deferred) 
         .then(function(resolvedResults) {
            var skillDetail = (resolvedResults[0] || []),
            skillScores = (resolvedResults[1] || []),
            skillProgress = (resolvedResults[2] || []);
            me.setState({
                skillDetail: skillDetail?.value,
                skillScores: skillScores?.value,
                skillProgress : skillProgress?.value,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            });
        }).catch(function (error) {
            console.log(error);
        })
        ;
    },

    getProficiencyLevels : function () {
        var me = this;
        var getProficiencyLevels = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/skills/competency-levels"),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.setState({
                    proficiencyLevelsForGrowth : JSON.parse(data)?.map((proficiency) => {
                        return {
                            level : proficiency?.levelName ,
                            levelId : proficiency.level,
                            description: proficiency?.levelDescription
                        }
                    })
                })
            }
        });
        getProficiencyLevels.submitRequest();
    },

    getProgramCategoryCls: function (programCategoryId) {
        var programCategory = Object.entries(this.props.user.getConfiguredProgramCategoriesForLXP()).find(function(programCategoryItem) {
            return programCategoryItem[1] === programCategoryId;
        });
        return programCategory ? programCategory[0] : "others";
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

    backToSkill: function () {
        if(this.props.isSkillSelectView) {
            this.props.getIsSkillSelected(this.props.isSkillSelected);
        }
        else {
            this.refs.navBackButton.goBack(null, null, true); // Setting this to true, To nav back to Previous history
        }
    },

    renderLoadedUI: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;

        var skillDetail = isLoading ? Skilltron.model.Skill.getLoadingStateMockDataForPersonalizedSkill() : this.state.skillDetail,
            cls = isLoading ? " loading-view" : "";
        if (this.state.skillDetailViewState === 2) {
            cls += " explore-view";
        }
        return (
            <div className={"personalized-skill-details-view"}>
                {
                    (!this.props.hideNavBar) &&
                    <div className={"full-screen-header v-span-viewport-below-top-bar bread-crumb"}>
                        <SkilltronUI.util.BackNavigationControl ref={"navBackButton"} ctrCls={"init-poisitioned-backbtn"} onBack={this.backToSkill} />
                    </div>
                }
                <div className={"skill-details-conatiner {0}".format(cls)}>
                    {!this.props.isSkillSelectView ?  this.renderLeftSideView() : this.renderLeftSideViewForSelectSkill()}
                    {this.renderSkillDetilsView()}
                </div>
            </div>
        )
    },

    renderImage: function(ctrCls,imageUrl) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var skillImage = !isLoading 
                            ?   <SkilltronUI.util.SlickImage 
                                    imageUrl={imageUrl} 
                                    ctrCls={ctrCls}
                                />
                            :   <div 
                                    className={"{0} show-loading-placeholder {1}".format(ctrCls,!isLoading ? "themeNeutralBg1" : "")} 
                                />;
        return skillImage;
    },

    renderLeftSideViewForSelectSkill: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            skillEntity = isLoading ?  Skilltron.model.Skill.getLoadingStateMockDataForPersonalizedSkill() :  new Skilltron.model.Skill(this.state.skillDetail);
        var skillImage = !isLoading 
                            ?   <SkilltronUI.util.SlickImage 
                                    imageUrl={skillEntity.getPosterImage()} 
                                    ctrCls="skill-image"
                                    tooltipText={skillEntity.name}
                                />
                            :   <div className={"skill-image no-image show-loading-placeholder {0}".format(!isLoading ? "themeNeutralBg1" : "")} />;
        var me = this;
        return (
            <Scrollbars className="skill-detail-left-pane">
                <div className={"skill-details-section-1"}>
                    {skillImage}
                    <div className="basic-info">
                        <div className="name show-loading-placeholder">{skillEntity.name}</div>
                        <div className="family show-loading-placeholder">{"{0} : {1}".format(S.getLocaleText("personalisedSkillsView.familyLabel"),skillEntity.programName)}</div>
                        {   skillEntity.programCategoryName && 
                            <div className={"category show-loading-placeholder clr-{0}".format(this.getProgramCategoryCls(skillEntity?.programCategoryId))}>{skillEntity.programCategoryName}</div>
                        }
                        <AppButton
                            buttonCls={"select-skill"}
                            buttonLabel={!this.props.isSkillSelected 
                                            ? S.getLocaleText("personalisedSkillsView.selectSkill") 
                                            : S.getLocaleText("personalisedSkillsView.unselectSkill")}
                            clickHandler={
                            function (e) {
                                e.stopPropagation();
                                e.preventDefault();
                                me.props.getIsSkillSelected(!me.props.isSkillSelected)
                                }
                            }
                        />
                    </div>
                </div>
            </Scrollbars>
        );
    },

    renderLeftSideView: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            skillEntity = isLoading 
                                ?  Skilltron.model.Skill.getLoadingStateMockDataForPersonalizedSkill() 
                                :  new Skilltron.model.Skill(this.state.skillDetail),
            skillScores = isLoading 
                                ? Skilltron.model.Skill.getLoadingStateMockDataForSkillScores() 
                                : this.state.skillScores;

        var renderProgramName = "",renderProgramCategoryName = "", renderSkillScore = "";
        var currentCompetencyLevel = this.props.user.isLxpGrowthClient() 
                                        ? this.state.skillProgress?.currentProficiencyLevel || 0 
                                        : this.state.skillScores && this.state.skillScores.proficiency ? (this.state.skillScores.proficiency.current || 0) : 0;
        var progressPercentage = this.state.skillProgress?.progressPercentage || 0;
        var learningHours = this.props.user.isLxpGrowthClient() ? { target: this.state?.skillProgress?.targetLearningMinutes  || 0, current: this.state?.skillProgress?.completedLearningMinutes || 0 } : skillScores.learningHours
        if(skillEntity.programName) {
            renderProgramName = (
                <div className="family show-loading-placeholder">
                    {"{0} : {1}".format(S.getLocaleText("personalisedSkillsView.familyLabel"),skillEntity.programName)}
                </div>
            );
        }

        if(skillEntity.programCategoryName) {
            renderProgramCategoryName = (
                <div className={"category show-loading-placeholder clr-{0}".format(this.getProgramCategoryCls(skillEntity?.programCategoryId))}>
                    {skillEntity.programCategoryName}
                </div>
            );
        }

        if(this.props.user.isSkillAssessmentsEnabled() && skillScores.skillScore !== null) {
            renderSkillScore = (
                <div className={"skill-score-container show-loading-placeholder"}>
                    <div className="chart-container">
                        {this.renderCircleTypeProgress(Math.floor(skillScores.skillScore/10) + 2)}
                    </div>
                    <div className={"skill-score"}>{"{0}".format(Math.round(skillScores.skillScore))}</div>
                    <div className={"skill-score-label"}>{S.getLocaleText("categorizedSkillsView.skillScoreText")}</div>
                </div>
            );
        }

        var renderEnrollmentType = "";

        if(this.state.skillDetail && this.state.skillDetail.enrollmentType) {
            renderEnrollmentType = (
                <div className="enrollment-type show-loading-placeholder">
                    {this.getEnrollmentType(this.state.skillDetail.enrollmentType)}
                </div>
            )
        }

        return (
            <Scrollbars className="skill-detail-left-pane">
                <div className={"skill-details-section-1"}>
                    {this.renderImage('skill-image',isLoading ? "" : skillEntity.getPosterImage())}
                    { renderEnrollmentType }
                    <div className="basic-info">
                        <div className="name show-loading-placeholder">{skillEntity.name}</div>
                        {renderProgramName}
                        {renderProgramCategoryName}
                        {this.props.user.isLxpProClient() && this.renderCareerAdvancementConfetti()}
                        {this.props.user.isLxpGrowthClient() ? "" : renderSkillScore}
                    </div>
                </div>
                <div className={"skill-details-section-2"}>
                    {this.render360FeedbackScore(skillScores.degree360AssessmentScore)}
                    {this.renderLearningAgilityScore(skillScores.learningAgilityScore)}
                    {this.renderModuleAndArtifactsCount(skillScores.modules,skillScores.artifacts)}
                    {this.renderTargetLearningHours(learningHours)}
                </div>
            </Scrollbars>
        );
    },

    render360FeedbackScore: function (score) {
        if(!this.props.user.isLxpProClient())
        {
            return null;
        }
        return (
            <div className="score-card feedback-score">
                {this.renderImage("skill-details-image","Images/skills/personalized-skills/feedback-score.svg")}
                <div className="skill-score-wrapper">
                    <div className='score  show-loading-placeholder'>
                        {Math.round(score)}
                    </div>
                    <div className="score-type-text  show-loading-placeholder">
                        {S.getLocaleText("personalisedSkillsView.assessmentScoreLabel")}
                    </div>
                </div>
            </div>
        );
    },

    renderCareerAdvancementConfetti: function() {
        const skill = this.state.skillDetail;
        var careerSkillEnrolledOn = skill?.careerSkillEnrolledOn && moment(skill?.careerSkillEnrolledOn).format('MM/DD/YYYY');
        var todaysDay = moment().utc().format('MM/DD/YYYY');
        
        if(this.state.skillScores.skillScore !== null || skill.enrollmentType !== Skilltron.model.Skill.EnrollmentTypes.CAREER_BASED_SKILL || !skill.careerSkillEnrolledOn || careerSkillEnrolledOn !== todaysDay) {
            return "";
        }

        return (
            <div className="career-confetti-wrapper">
                <SkilltronUI.util.SlickImage ctrCls="" imageUrl={"Images/skills/personalized-skills/career-progression.gif"}/>
                <span>{S.getLocaleText("personalisedSkillsView.careerAdvancement.newCareerSkill")}</span>
            </div>
        );
    },


    renderLearningAgilityScore: function (score) {
        if(!this.props.user.isLxpProClient())
        {
            return null;
        }
        return (
            <div className="score-card">
                {this.renderImage("skill-details-image","Images/skills/personalized-skills/learning-agility.svg")}
                <div className="skill-score-wrapper">
                    <div className='score show-loading-placeholder'>
                        {"{0}".format(Math.round(score))}
                    </div>
                    <div className="score-type-text show-loading-placeholder">
                        {S.getLocaleText("personalisedSkillsView.learningAgilityscoreLabel")}
                    </div>
                </div>
            </div>
        );
    },

    renderModuleAndArtifactsCount: function (modules,artifacts) {
        if(!modules && !artifacts) {
            return "";
        }

        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var totalModulesCount = modules.totalCount || 0, totalArtifactsCount = artifacts.totalCount || 0,
            completedModulesCount = modules.completedCount || 0,completedArtifactsCount = artifacts.completedCount || 0;

        return (
            <div className="score-card">
                {this.renderImage("skill-details-image","Images/skills/personalized-skills/modules.svg")}
                <div className="skill-score-wrapper">
                    <div className='score show-loading-placeholder'>
                        {"{0}/ {1}".format(completedModulesCount + completedArtifactsCount,totalModulesCount + totalArtifactsCount)}
                    {
                        !isLoading &&
                        <div className={"info-ctr"}>
                            <AppIcon isNewIcon={false} iconCls={"icon-info"} ctrCls={"info-icon"}/>
                            <div className={"modules-artifacts-count-ctr"}>
                                {   modules && 
                                    <div className="modules-count-tooltip-text">
                                        <span>{"{0}/{1}".format(completedModulesCount || 0 ,totalModulesCount || 0)}</span>
                                        {S.getLocaleText("common.modules")}
                                    </div>
                                }
                                {   artifacts &&
                                    <div className="modules-count-tooltip-text">
                                        <span>{"{0}/{1}".format(completedArtifactsCount || 0 ,totalArtifactsCount || 0)}</span>
                                        {S.getLocaleText("common.artefacts")}
                                </div> 
                                }
                            </div>
                        </div>
                    }
                    </div>
                    <div className="score-type-text show-loading-placeholder">
                        {S.getLocaleText("personalisedSkillsView.completedAndEnrolledLearningLabel")}
                    </div>
                </div>
            </div>
        );
    },

    getPreciseLearningHours: function (learningHours) { //input   1,  1.2  , 1.5  , 1.7  ,  2
        var mins = (learningHours * 100) % 100,         // take decimal place  0 ,  20,  50 ,  70 ,  0
            hours = learningHours;
        if(this.props.user.isLxpProClient()){
            if(mins === 0 || mins === 50){                                 
                hours = learningHours;                      // return if 0 or 50, no round off needed
            }
            else if(mins>0 && mins<50) {                   //for rounding off to .5 if morethan equal to 1 to 49 
                hours = Math.floor(learningHours) + 0.5;
            }
            else {
                hours = Math.round(learningHours);          // roundoff to whole number if 51 to 99
            }
        }
        else{
            hours = Math.round(learningHours / 60 * 10) / 10
        }
        return hours;
    },

    renderTargetLearningHours: function (learningHours) {
        if(!learningHours || !learningHours.target || !this.props.user.isLxpClient() 
            || (this.props.user.isLxpGrowthClient() && this.state.skillProgress.currentProficiencyLevel === 5) 
            || (!this.props.user.isLxpGrowthClient() && this.state.skillDetail.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL)
        ) {
            return "";
        }   

        var currentLearningHours = learningHours.current ? this.getPreciseLearningHours(learningHours.current) : 0,
            targetLearningHours = learningHours.target ? this.getPreciseLearningHours(learningHours.target) : 0;

        return (
            <div className="score-card">
                {this.renderImage("skill-details-image","Images/skills/personalized-skills/target-learning-hours.svg")}
                <div className="skill-score-wrapper">
                    <div className='score show-loading-placeholder'>
                        {"{0}/ {1} hrs".format(currentLearningHours,targetLearningHours)}
                    </div>
                    <div className="score-type-text  show-loading-placeholder">
                        {S.getLocaleText("personalisedSkillsView.learningTargetHoursLabel")}
                    </div>
                </div>
            </div>
        );
    },

    renderCircleTypeProgress: function (scoreLevel) {
        var renderScoreProgress = [];
        for(var i=1; i<=12; i++) {
            renderScoreProgress.push(
                <div 
                    key={i}
                    className={"score-level half-circle scorebg{0}".format(i)} 
                    style={{opacity: i<= scoreLevel ? 1 : 0.2}}>
                    <svg viewBox="0 0 17 11" xmlns="http://www.w3.org/2000/svg">
                        <path d="M0.859739 10.5424C0.878483 7.04123 1.31764 3.55019 2.16853 0.14943L16.099 3.80014C15.5665 5.98195 15.2853 8.21851 15.2615 10.4626L0.859739 "/>
                    </svg>
                </div>
            )
        }
        return renderScoreProgress;
    },

    renderSkillDetilsView: function () {
        var skillDetail = this.state.skillDetail;
        var skillProgress = this.state.skillProgress;
        skillDetail.proficiencyLevel = this.props.user.isLxpGrowthClient() ? this.state.proficiencyLevelsForGrowth : this.state.skillDetail.proficiency;
        skillDetail.currentProficiencyLevel = this.state.skillScores && this.state.skillScores.proficiency ? (this.state.skillScores.proficiency.current || 0) : 0;
        skillDetail.targetProficiencyLevel = this.props.user.isLxpGrowthClient() ? 5 : this.state.skillScores && this.state.skillScores.proficiency ? (this.state.skillScores.proficiency.target || 0) : 0;
        skillDetail.careerTargetProficiencyLevel = this.state.skillScores && this.state.skillScores.proficiency ? (this.state.skillScores.proficiency.careerTarget || 0) : 0;
        
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var canShowMyLearningTab = isLoading ? true : ( this.state.skillScores && this.state.skillScores.modules && this.state.skillScores.modules.totalCount > 0) ||  (this.state.skillScores && this.state.skillScores.artifacts && this.state.skillScores.artifacts.totalCount > 0 );
        return (
            <SkilltronUI.view.corporate.ListingViewPersonalizedSkillDetails
                ctrCls="v-span-viewport-below-top-bar gr-full-width skill-explore-view"
                user={this.props.user}
                skillDetail={skillDetail}
                skillProgress={skillProgress}
                userContext={this.props.userContext}
                searchText={""}
                skillId={this.props.skillId}
                onSearchPerformed={this.onSearchPerformed}
                tabViewState={this.props.tabViewState}
                canShowInfoView={true}
                isLoading={isLoading}
                key={this.props.skillId}
                isSkillSelectView={this.props.isSkillSelectView}
                canChangeTabUrl={this.props.canChangeTabUrl}
                canShowMyLearningTab={true}
            />
        );
    },

    getEnrollmentType: function (enrollmentType) {
        var enrollmentTypeName = "";
        switch(enrollmentType) {
            case Skilltron.model.Skill.EnrollmentTypes.ROLE_BASED_SKILL:
                enrollmentTypeName = S.getLocaleText("personalisedSkillsView.roleBasedSkillLabel");
                break;
            case Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL:
            case Skilltron.model.Skill.EnrollmentTypes.USER_ADDED_SKILL:
                enrollmentTypeName = S.getLocaleText("personalisedSkillsView.interestBasedSkillLabel");
                break;
            case Skilltron.model.Skill.EnrollmentTypes.CAREER_BASED_SKILL:
                enrollmentTypeName = S.getLocaleText("personalisedSkillsView.careerBasedSkillLabel");
                break;
        }
        return enrollmentTypeName;
    },

    loadingStates: {
        FETCHING: 0,
        FETCHED_AND_AVAILABLE: 1
    },

});
