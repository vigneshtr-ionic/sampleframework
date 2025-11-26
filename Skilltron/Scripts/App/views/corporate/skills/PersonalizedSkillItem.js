Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");
import React from "react";
import LxpSkillsWebPostMessageType from "../../../model/skill/LxpSkillsWebPostMessageType";
import LxpSkillsWebExternalPageView from "./LxpSkillsWebExternalPageView";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

const PersonalizedSkillItem = React.createClass({
    displayName: "PersonalizedSkillItem",

    propTypes: {
        ctrCls: React.PropTypes.string,
        skill: React.PropTypes.object.isRequired,
        user: React.PropTypes.object.isRequired,
        isLoading: React.PropTypes.bool,
        showStartLearningView: React.PropTypes.func,
        toShowSkillDetails: React.PropTypes.bool,
        updateSkill: React.PropTypes.func,
        canShowPinning: React.PropTypes.bool,
        onSKillSelect: React.PropTypes.func,
        isFullScreenView: React.PropTypes.bool,
        setTabCategoryInSession: React.PropTypes.func,
        isReadOnly: React.PropTypes.bool,
        isRoleScoreTile: React.PropTypes.bool,
        roleDetails: React.PropTypes.object,
        isManagerAssigned: React.PropTypes.bool,
        isCompletionMetricsTile: React.PropTypes.bool,
        completionMetricsDetails: React.PropTypes.object,
        handleCareerAdvancement: React.PropTypes.func,
        openInterestBasedAssessment: React.PropTypes.func
    },

    getDefaultProps: function() {
        return {
            ctrCls: "",
            isLoading: true,
            showStartLearningView: Utils.emptyFn,
            updateSkill: Utils.emptyFn,
            toShowSkillDetails: true,
            canShowPinning: false,
            onSKillSelect: Utils.emptyFn,
            isFullScreenView: false,
            setTabCategoryInSession: Utils.emptyFn,
            isReadOnly: false,
            getAllProgramCategories: Utils.emptyFn,
            handleJourneyUpdates:Utils.emptyFn,
            systemGeneratedJourneys:[],
            setSystemGeneratedJourneys : Utils.emptyFn,
            isRoleScoreTile: false,
            roleDetails: {},
            isManagerAssigned: false,
            isCompletionMetricsTile: false,
            completionMetricsDetails: {},
            handleCareerAdvancement: Utils.emptyFn,
            openInterestBasedAssessment: Utils.emptyFn,
            showManagerFeedback : false
        };
    },

    getInitialState: function() {
        return {
            skill: this.props.skill,
            isAssessmentPopupOpen: false,
            openRoleScoreAnalytics: false,
            roleScoreAssessmentRef: null
        };
    },

    tabType: {
        INFO: 1,
        MYSKILLS: 2,
        EXPLORE:3
    },

    navigateToSkill: function (tabID) {
        var isLoading = this.props.isLoading;
        if(this.props.skill.skillId !== 0 && !isLoading) {
            if (this.props.toShowSkillDetails) {
                Skilltron.app.AppHelper.fire("appflow:skillchosen", new Skilltron.model.Skill({
                    skillId: this.props.skill.skillId,
                    name: this.props.skill.name,
                    imageUrl: this.props.skill.imageUrl
                }));
                Skilltron.app.AppHelper.navigateToUrl("/personalizedSkill/{0}/1/{1}/{2}".format(this.props.skill.skillId,tabID,this.props.skill?.competencyLevel), true);

            }
            else {
                this.props.onSKillSelect(this.props.skill.skillId,tabID);
            }
        }
    },

    render: function () {
        var isLoading = this.props.isLoading, skill=this.props.skill, me = this;
        var renderAssessment = "";
            renderAssessment = (
                <div className="Personalized-Skills-Listing-View-ctr">
                    <SkilltronUI.view.corporate.skills.SkillAssessment
                        {...this.props}
                        onCheckingExternalPageLoad={this.props.setTabCategoryInSession}
                        onAssessmentCompleted={this.roleScoreSkillAssessmentWait}
                        onGettingAssessmentScore={this.getRoleScoreAnalyticsAssessmentScore}
                        setAssessmentPopupOpenStatus={this.setAssessmentPopupOpenStatus}
                        ref={"skillAssessmentRef"}
                    />
                </div>
            );

        var skillId = skill.skillId, name = skill.name,
            imageUrl  = skill.imageUrl,enrollmentType = skill.enrollmentType,
            programCategoryName = skill.programCategoryName,programCategoryId = skill.programCategoryId,
            score = skill.currentSkillScore,
            toShowLxpProAssessmentLink = this.props.user.isLxpProClient() && this.props.user.isSkillAssessmentsEnabled() && skill.toAllowSelfAssessment && score === null,
            currentCompetencyLevel = skill.competencyLevel,
            completionPercentage = skill.completionPercentage;
        var toShowGrowthAssessmentLink = this.props.user.isLxpGrowthClient() && this.props.user.isSkillAssessmentsEnabled() && this.state.skill.disprzSkillId > 0 && currentCompetencyLevel === 0 && skill.toAllowSelfAssessment;
        var svgImageCls = (Skilltron.app.SimpleFileHelper.isSVGImage(skill?.getPosterImage())) ? " svg-image" : "";
        var programCatgyClr = isLoading || !programCategoryName
                                ? ""
                                : "clr-{0}".format(me.getProgramCategoryCls(programCategoryId));

        var startLearningBtn = "";
        if(this.props.showStartLearningView !== Utils.emptyFn) {
            startLearningBtn = (
                <AppButton
                    clickHandler={function(e) {
                            e.stopPropagation();
                            me.navigateToSkill(me.tabType.MYSKILLS)
                        }
                    }
                    buttonLabel={S.getLocaleText("personalisedSkillsView.startLearningBtn")}
                    buttonCls={"start-learning-btn show-loading-placeholder"}
                    key={"start-learning-btn"}
                />
            );
        }
        var isSkillPinned = this.props.skill.isSkillPinned;
        var renderTakeSkillAssessment = !isLoading
            && (toShowLxpProAssessmentLink || toShowGrowthAssessmentLink)
            && this.renderAssessmentStatusDetails(toShowGrowthAssessmentLink)
        ;

        if(this.props.isRoleScoreTile) {
            const isRoleScoreAnalyticsEnabled = this.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled;

            return (
                <div className={"personalised-skill-item role-tile-container {0} {1}".format(
                    this.props.ctrCls, isRoleScoreAnalyticsEnabled ? 'show-analytics' : '')}
                    >
                    {this.renderRoleScoreTile()}
                    {renderAssessment}
                </div>
            )
        } else if (this.props.isCompletionMetricsTile) {
            return (
                <div className={"personalised-skill-item completion-metrics-tile-container {0}".format(
                    this.props.ctrCls)}
                    >
                    {this.renderCompletionMetricsTile()}
                </div>
            )
        }
        return (
            <div className={"personalised-skill-item {0}".format(this.props.ctrCls)}
                key={skillId}
                id={`personalized-skill-item-${skillId}`}
                onClick={me.navigateToSkill.bind(null,this.tabType.INFO)} >
                <div className={"skill-image show-loading-placeholder"}>
                    {this.renderImage("skill-image " + svgImageCls, skill.getPosterImage())}
                </div>
                {!isLoading && me.props.canShowPinning ?  <div className={"skill-pin-item {0}".format(isSkillPinned ? "": "hide-pin")} onClick={this.toggleSkillPin}>
                    <AppIcon ctrCls={"skill-pin {0}".format(isSkillPinned ? "is-pinned": "")} iconCls={"icon-pin"} isNewIcon={true}/>
                    <span className="pin-text">{isSkillPinned ? S.getLocaleText("personalisedSkillsView.unPin") : S.getLocaleText("personalisedSkillsView.pin")}</span>
                </div> : ""}
                <div className={"skill-type-name show-loading-placeholder"}>
                    {me.getEnrollmentType(enrollmentType)}
                </div>
                <div className="content-wrapper">
                    <div
                        className={"skill-name show-loading-placeholder"}
                        title={name} >
                        {name}
                    </div>
                    <div className={"skill-category-name show-loading-placeholder {1}".format(programCatgyClr)}>
                        {programCategoryName}
                    </div>
                    {this.props.user.isLxpProClient() && this.renderCareerAdvancementConfetti()}
                    {this.props.user.isLxpGrowthClient() ? this.renderCompetencyBarScale(currentCompetencyLevel,completionPercentage) : this.renderSkillScore() }
                    {renderTakeSkillAssessment}
                    {startLearningBtn}
                </div>
                {renderAssessment}
            </div>
        );
    },

    renderAssessmentStatusDetails: function (toShowGrowthAssessmentLink) {
        var me = this;
        var isLxpGrowthSelfAssessment = this.state.skill.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.ROLE_BASED_SKILL
            && this.state.skill.assessmentType === SkilltronUI.view.corporate.skills.SkillAssessment.AssessmentTypes.GROWTH_SIMPLE_SKILL_ASSESSMENT;
        var isInterestBased = this.state.skill.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL
            || this.state.skill.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.USER_ADDED_SKILL;

        var assessmentStatus = this.state.skill.assessmentStatus;
        var isAssessmentPopupOpen = this.state.isAssessmentPopupOpen;
        var computingText = this.props.user.isLxpProClient()
            ? S.getLocaleText("personalisedSkillsView.computingSkillScore")
            : S.getLocaleText("personalisedSkillsView.computingCompetencyLevel");

        if (assessmentStatus === 2) {
            return (
                <div className="know-skill-score">
                    <span className="manager-assessment-waiting-status">
                        <AppIcon iconCls={'corp-info-icon'} ctrCls={'info-icon'} isNewIcon={true} />
                        {S.getLocaleText('personalisedSkillsView.awaitingManagerAssessment')}
                    </span>
                </div>
            )
        }  else if (isLxpGrowthSelfAssessment && this.props.user.isLxpGrowthManagerAssessmentEnabled() && !this.props.isManagerAssigned) {
                return (
                    <div className="know-skill-score">
                        <SkilltronUI.util.Tooltip
                            message={S.getLocaleText("personalisedSkillsView.managerNotMappedInfo")}
                            position={Skilltron.model.PositionTypes.TOP}
                            ctrCls={'manager-not-mapped-tooltip'}
                        >
                            <span className="manager-not-mapped">
                                <AppIcon iconCls={'corp-info-icon'} ctrCls={'info-icon'} isNewIcon={true} />
                                {S.getLocaleText('personalisedSkillsView.takeSkillAssessment')}
                            </span>
                        </SkilltronUI.util.Tooltip>
                    </div>
                )
        } else {
            return (
                <div className={"know-skill-score {0}".format(assessmentStatus && !isAssessmentPopupOpen  ? "" : "show-link")} onClick={function(e){
                    e.stopPropagation();

                    // Lxp Growth Conditions
                    if(toShowGrowthAssessmentLink && isInterestBased && me.state.skill.assessmentType === SkilltronUI.view.corporate.skills.SkillAssessment.AssessmentTypes.GROWTH_SIMPLE_SKILL_ASSESSMENT) {
                        var data = {
                            assessmentData: {
                                title: me.state.skill.name,
                                skillId: me.state.skill.skillId,
                            }
                        }
                        return me.props.openInterestBasedAssessment(e, data);
                    } else if(toShowGrowthAssessmentLink && isInterestBased && me.state.skill.assessmentType !== SkilltronUI.view.corporate.skills.SkillAssessment.AssessmentTypes.GROWTH_SIMPLE_SKILL_ASSESSMENT) {
                        return !isAssessmentPopupOpen && !assessmentStatus && me.refs.skillAssessmentRef.openAssessment();
                    } else if(toShowGrowthAssessmentLink && !isInterestBased) {
                        return Skilltron.app.AppHelper.navigateToUrl("/l/skill/{0}".format(LxpSkillsWebExternalPageView.MFERouteTypes.SKILL_ASSESSMENT_LISTING), false);
                    }

                    // Lxp Pro Conditions
                    !isAssessmentPopupOpen && !assessmentStatus && me.refs.skillAssessmentRef.openAssessment();
                }}>
                    <div id={'skill-card-action-button'}>
                        {
                        assessmentStatus
                            ? computingText
                            : S.getLocaleText(isAssessmentPopupOpen ? "personalisedSkillsView.assessmentInProgress" : "personalisedSkillsView.takeSkillAssessment")
                        }
                        {(assessmentStatus || isAssessmentPopupOpen) ? <div className="loader"><span/></div> : ""}
                    </div>
                </div>
            )
        }
    },

    getProgramCategoryCls: function (programCategoryId) {
        var programCategory = Object.entries(this.props.user.getConfiguredProgramCategoriesForLXP()).find(function(programCategoryItem) {
            return programCategoryItem[1] === programCategoryId;
        });
        return programCategory ? programCategory[0] : "others";
    },

    getCareerBtnText: function (status) {
        const statusTypes = SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes;
        switch(status) {
            case statusTypes.APPROVED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.startUpskilling');
            case statusTypes.REJECTED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.selectCareerPath');
            case statusTypes.COMPLETED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.viewCareerProgress');
            default:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.selectCareerPath');

        }
    },

    getCareerProgressionStatusText: function (status) {
        const statusTypes = SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes;
        switch(status) {
            case statusTypes.REQUESTED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.requestUnderProcess');
            case statusTypes.APPROVED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.requestApproved');
            case statusTypes.REJECTED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.requestNotApproved');
            case statusTypes.COMPLETED:
                return S.getLocaleText('personalisedSkillsView.careerAdvancement.requestApproved');

        }
    },

    navigateToRoleScoreAnalytics: function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            openRoleScoreAnalytics: true
        })
    },

    closeRoleScoreAnalytics: function () {
        this.setState({
            openRoleScoreAnalytics: false
        })
    },

    openSelfAssessment: function (skill, roleScoreAssessmentRef) {
        var me = this;
        me.setState({
            skill,
            roleScoreAssessmentRef,
        }, () => {
            me.refs.skillAssessmentRef.updateSkill(
                skill,
                me.refs.skillAssessmentRef.openAssessment
            );
        })
    },

    setAssessmentPopupOpenStatus: function (status) {
        this.setState({
            isAssessmentPopupOpen: status
        })
    },

    roleScoreSkillAssessmentWait: function () {
        if(this.props.isRoleScoreTile) {
            this.state.roleScoreAssessmentRef.sendMessage({
                type: LxpSkillsWebPostMessageType.WAITING_FOR_SELF_SKILL_ASSESSMENT_RESPONSE,
                message: {
                    skillId: this.state.skill?.skillId,
                }
            })
            return this.props.user.isLxpProClient() && this.refs.skillAssessmentRef.getSkillScore();

        }
    },

    getRoleScoreAnalyticsAssessmentScore: function ({ skillId, skillScore }) {
        if(this.props.isRoleScoreTile) {
            this.state.roleScoreAssessmentRef.sendMessage({
                type: LxpSkillsWebPostMessageType.SELF_SKILL_ASSESSMENT_RESPONSE,
                message: { skillId, currentScore: skillScore }
            })
        }
    },

    renderRoleScoreAnalyticsView: function () {
        const {user, userContext} = this.props;
        if (this.state.openRoleScoreAnalytics) {
            return (
                <LxpSkillsWebExternalPageView
                    user={user}
                    userContext={userContext}
                    routeToLoad={LxpSkillsWebExternalPageView.MFERouteTypes.ROLE_SCORE_ANALYTICS}
                    initialPostMessageType={LxpSkillsWebPostMessageType.ROLE_SCORE_ANALYTICS_RESPONSE}
                    postMessage={{lxpSkillCategories: this.props.user.getConfiguredProgramCategoriesForLXP()}}
                    onCloseIframe={this.closeRoleScoreAnalytics}
                    openSelfAssessment={this.openSelfAssessment}
                    openSkillDetailsPopup={this.props.onSKillSelect}
                />
            )
        }
    },

    handleOnClickViewFeedback : function (e,showPopUp = false) {
      e.stopPropagation();
       this.setState({
        showManagerFeedback : showPopUp
       })
    },

    renderManagerFeedbackPopUp : function () {
        if(!this.state.showManagerFeedback){
            return ""
        }
        return <div className="full-app-overlay">
         <div className="manager-feedback-wrapper">
            <div className="manager-feedback">
                <div className="header">{S.getLocaleText('personalisedSkillsView.careerAdvancement.managerFeedback')}</div>
                <div className="body-wrapper">
                    <div className="body">{this.props?.roleDetails?.managerComments}</div>
                    <div className="controls">
                    <AppButton buttonLabel={"Close"}
                               buttonCls={"close-control"} clickHandler={(e) => this.handleOnClickViewFeedback(e,false)}/>
                    </div>
                </div>
            </div>
            <span className="close-icon" onClick={(e) => this.handleOnClickViewFeedback(e,false)}>&times;</span>
         </div>
        </div>
    },

    renderRoleScoreTile: function () {
            const isRoleScoreAnalyticsEnabled = this.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled;
            const status = this.props?.roleDetails?.careerProgressionStatus;
            const isMappingAvailable = status > 0 ? this.props?.roleDetails?.isMappingAvailable : true;
            const isCareerProgressionAvailable = this.props?.roleDetails?.isCareerProgressionAvailable;
            const isCareerProgressionEnabled = this.props.user.getCareerProgressionConfiguration()?.isEnabled;
            const statusTypes = SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes;
            const canShowCareerProgression = status !== statusTypes.REQUESTED && isCareerProgressionEnabled && isCareerProgressionAvailable;
            const canShowManagerApprovalReqMsg = (status !== 0) && isCareerProgressionEnabled;
            const canCareerProgressionBtnRender = status === statusTypes.COMPLETED ? (isMappingAvailable && canShowCareerProgression) : canShowCareerProgression;
            const careerProgressionCompleteWithMapping = status === statusTypes.COMPLETED && isMappingAvailable;

            const viewFeedbackLink = status !== statusTypes.REQUESTED && (<div className="view-feedback-link" onClick={(e) => this.handleOnClickViewFeedback(e,true)} >
            <div className="text">{S.getLocaleText('personalisedSkillsView.careerAdvancement.viewManagerFeedback')}</div>
            <AppIcon iconCls={'right-arrow'} isNewIcon={true} />
        </div>);
            const managerApprovalRequiredRenderer = canShowManagerApprovalReqMsg && (
                <div className={`cp-manager-approval ${canCareerProgressionBtnRender ? "no-margin" : ""}`}>
                {!careerProgressionCompleteWithMapping ?
                <div>
                  {this.getCareerProgressionStatusText(status)}
                  {viewFeedbackLink}
                </div> :
                 viewFeedbackLink
                }
            </div>
        );

        const roleScoreVideoLink = Skilltron.model.PlatformHelpVideoLinks.SKILL_SCORE_COMPUTATION;

        const careerProgressionBtnRenderer = canCareerProgressionBtnRender && (
            <AppButton
                buttonCls={`secondary-button career-advancement-btn ${status === statusTypes.REJECTED ? 'small-margin': ''}`}
                buttonIconCls=""
                buttonLabel={this.getCareerBtnText(status)}
                clickHandler={this.props.handleCareerAdvancement}
            />
        );

        var showCalculationInfo = (e) => {
            e.stopPropagation();
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay
                        ctrCls="live-class-alert-overlay contact-us-section survey-preview-overlay">
                        <AppButton buttonCls="close-alert-button floating-action-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert();
                                   }}/>
                        <video src={roleScoreVideoLink} width="100%" height="100%" controls/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            })
        }

        return (
            <div className={" role-tile-container-wrapper {0} small-margin-top".format(
                status === statusTypes.APPROVED && isCareerProgressionEnabled ? "confetti-animation" : ""
                )}
            >
                <SkilltronUI.util.Tooltip
                    message={this.props.roleDetails?.role}
                    position={"bottom"}
                    ctrCls={"role-tile-heading-tooltip"}
                >
                <div className={`role-tile-heading ${status === statusTypes.REJECTED ? 'small-margin': ''}`}>{this.props.roleDetails?.role}</div>
                </SkilltronUI.util.Tooltip>
                <div className="role-tile-details" onClick={this.navigateToRoleScoreAnalytics}>
                    <div className="role-score-container">
                        <img src="Images/skills/personalized-skills/roleScore.svg" alt="role score" />
                        <div className="role-score">{Math.round(this.props.roleDetails?.roleScore) || 0}</div>
                        <div className="role-score-max">
                            {Skilltron.app.AppHelper.isRtl() ? `\\` :`/`}
                            {"100"}
                        </div>
                    </div>
                    <div className="role-score-heading">
                        <span>{S.getLocaleText('personalisedSkillsView.roleScore')}</span>
                        <SkilltronUI.util.Tooltip
                            message={S.getLocaleText('personalisedSkillsView.roleScoreInfoText')}
                            position={"bottom"}
                            ctrCls={"info-tooltip"}
                        >
                            <AppButton
                                clickHandler={showCalculationInfo}
                                buttonData={roleScoreVideoLink}
                                buttonIconCls="icon-info"
                            />
                        </SkilltronUI.util.Tooltip>

                    </div>
                </div>
                {isRoleScoreAnalyticsEnabled && this.renderRoleScoreAnalyticsView()}
                {managerApprovalRequiredRenderer}
                {careerProgressionBtnRenderer}
                {this.renderManagerFeedbackPopUp()}
            </div>
        )
    },

    navigateToSkillAssessmentsPage: function (e) {
        e.preventDefault();
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/l/skill/{0}".format(LxpSkillsWebExternalPageView.MFERouteTypes.SKILL_ASSESSMENT_LISTING), false);
    },

    renderCompletionMetricsTile: function() {
        var {completedAssessmentsCount = 0, pendingAssessmentsCount = 0} = this.props.completionMetricsDetails;
        var totalValue = pendingAssessmentsCount + completedAssessmentsCount;
        var completedValue = completedAssessmentsCount;
        var percentageDetails = `${completedValue} / ${totalValue}`;
        var assessmentCompleted = S.getLocaleText("personalisedSkillsView.assessmentsCompleted");

        return(
            <div className="completion-metrics-tile-wrapper">
                <div>
                    <div className="completion-metrics-tile-heading">
                        {S.getLocaleText(
                            "personalisedSkillsView.unlockPersonalizedLearning"
                        )}
                    </div>
                    <div className="completion-metrics-tile-sub-heading">
                        {S.getLocaleText(
                            "personalisedSkillsView.unlockPersonalizedLearningInfo"
                        )}
                    </div>
                </div>
                <div>
                    <div className="completion-metrics-tile-pending-details completion-text-status">
                        <div>
                            <p>{assessmentCompleted}</p>
                        </div>
                        <div>
                         {percentageDetails}
                        </div>
                    </div>
                    <SkilltronUI.view.corporate.skills.CompletionMetricsProgressBar
                        completionMetricsDetails={
                            this.props.completionMetricsDetails
                        }
                    />
                    <div
                        className="complete-assessment-btn"
                        onClick={this.navigateToSkillAssessmentsPage}
                    >
                        <span>
                            {S.getLocaleText(
                                "personalisedSkillsView.completeSkillAsssessment"
                            )}
                        </span>
                        <AppIcon
                            iconCls={"right-arrow-pointed"}
                            isNewIcon={true}
                        />
                    </div>
                </div>
            </div>
        )
    },

    renderCareerAdvancementConfetti: function() {
        const skill = this.state.skill;
        var careerSkillEnrolledOn = skill?.careerSkillEnrolledOn && moment(skill?.careerSkillEnrolledOn).format('MM/DD/YYYY');
        var todaysDay = moment().utc().format('MM/DD/YYYY');

        if(skill.currentSkillScore !== null || skill.enrollmentType !== Skilltron.model.Skill.EnrollmentTypes.CAREER_BASED_SKILL || !skill.careerSkillEnrolledOn || careerSkillEnrolledOn !== todaysDay) {
            return "";
        }

        return (
            <div className="career-confetti-wrapper">
                <SkilltronUI.util.SlickImage ctrCls="confetti-image" imageUrl={"Images/skills/personalized-skills/career-progression.gif"}/>
                <span>{S.getLocaleText("personalisedSkillsView.careerAdvancement.newCareerSkill")}</span>
            </div>
        );
    },

    toggleSkillPin: function (e) {
        e.stopPropagation();
        this.props.skill.toggleSkillPinnedStatus();
        var skill = {
            isSkillPinned: this.props.skill.isSkillPinned
        }
        var me = this;
        var updateSkillPin = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/{0}/user/{1}/is-pinned".format(this.props.skill.skillId,this.props.user.userId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            parameterString: JSON.stringify(skill),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            excludeCredentials: true,
            callback: function (responseText) {
                var data = JSON.parse(responseText);
                if(data && data.length > 0) {
                    me.props.onSkillPin(data);
                }
                me.setState({
                    key: new Date().valueOf()
                });
            }
        });
        updateSkillPin.submitRequest();
    },

    renderImage: function(ctrCls,imageUrl) {
        var isLoading = this.props.isLoading, skill = this.props.skill;
        var themeNeutralbg = "themeNeutralBg{0}".format((skill.skillId + 1) % 8);
        var skillImage = !isLoading
                            ?   <SkilltronUI.util.SlickImage
                                    imageUrl={imageUrl}
                                    ctrCls={ctrCls}
                                />
                            :   <div
                                    className={"{0} show-loading-placeholder {1}".format(ctrCls,themeNeutralbg)}
                                />;
        return skillImage;
    },

    renderSkillScore: function () {
        if(!this.props.user.isSkillAssessmentsEnabled()) {
          return null;
        }
        var currentSkillScore = this.props.skill.currentSkillScore,
            previousSkillScore = this.props.skill.previousSkillScore;
        return (
            <div className={"skill-score-wrapper show-loading-placeholder"}>
                {
                    currentSkillScore !== null &&
                    <div className={"skill-score-text"}>
                        {"{0}: ".format(S.getLocaleText("categorizedSkillsView.skillScoreText"))}
                        <span>{Math.round(currentSkillScore)}</span>
                    </div>
                }
                {
                    currentSkillScore !== null && previousSkillScore !== null && previousSkillScore !== currentSkillScore &&
                    <div
                        className={"skill-growth-indicator {0}".format(previousSkillScore > currentSkillScore ? "low" : "high")}
                    />
                }
            </div>
        )
    },

    renderCompetencyBarScale : function (currentCompetencyLevel,progressPercentage) {
        var isLoading = this.props.isLoading;
        var proficiencyLevel = currentCompetencyLevel > 4 ? 4 : currentCompetencyLevel;
        var completionPercentage = currentCompetencyLevel > 4 ? 100 : progressPercentage;
        if(currentCompetencyLevel > 0 && !isLoading && this.props.user.isSkillAssessmentsEnabled()) {
        return (
            <SkilltronUI.view.corporate.skills.CompetencyBarScaleItem
              ctrCls={this.props.isReadOnly ? 'competency-bar-scale-enrolled-item' :'competency-bar-scale-listing-item'}
              currentCompetencyLevel={proficiencyLevel}
              completionPercentage={completionPercentage}
              />
        );
        }
        else return null;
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

    getUniqueId: function () {
        return `personalized-skill-item-1743667152693-${this.props.skill.skillId}`
    }

});
SkilltronUI.view.corporate.skills.PersonalizedSkillItem = withUniqueId(PersonalizedSkillItem)