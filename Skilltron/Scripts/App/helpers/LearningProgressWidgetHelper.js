import LearningProgressWidgetIds from "../model/enum/LearningProgressWidgetIds";

class LearningProgressWidgetHelper {
    static getSkillAnalyticsConfig = (widgetData, evaluationInfo, user, navigateToSkillAssessmentAnalyticsListing, isLoading, isLxpGrowthClient) => {
        const isLxpEssentialsClient = user.isLxpEssentialsClient();
        const skillAnalyticsConfig = [];
        const {pushedSkillCount = 0, pulledSkillCount = 0, contentFolderCount = 0} = widgetData;
        const {feedback360CompletedCount = 0, proficiencyTestCompletedCount = 0, selfAssessmentCompletedCount = 0}  = evaluationInfo;
        const totalSkillsCompletedCount = Number(feedback360CompletedCount) + Number(proficiencyTestCompletedCount) + Number(selfAssessmentCompletedCount);
        const skillsText = {
            singular: S.getLocaleText("common.pureSkill.singular"),
            plural: S.getLocaleText("common.pureSkill.plural")
        };

        if (isLoading || (contentFolderCount > 0 && user.canShowContentFolderTile())) {
            skillAnalyticsConfig.push({
                statId: "pureContentFolders",
                text: contentFolderCount === 1 ? S.getLocaleText("common.skill") : S.getLocaleText("common.skills"),
                count: contentFolderCount,
                icon: "corp-skills-icon-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: contentFolderCount > 0 ? () => this.navigateToUrl("/l/landingPage/fullscreen/categorizedSkillsView") : null,
                ctrCls: "pure-content-folders",
                uniqueId: "pure-content-folders-1743651708034"
            })
        }

        if (isLoading || pushedSkillCount > 0) {
            skillAnalyticsConfig.push({
                statId: "roleBasedSkills",
                text: S.getLocaleText(`corpLandPageView.learnerProgressWidget.${isLxpEssentialsClient ? 'companyAssignedSkills' : 'roleBasedSkills'}`).format(pushedSkillCount === 1 ? skillsText.singular : skillsText.plural),
                count: pushedSkillCount,
                icon: "corp-skills-icon-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: pushedSkillCount > 0 && user.toDisplayExploreTab() ? () => this.navigateToMySkills(user, true) : null,
                ctrCls: "role-based-skills",
                uniqueId: "role-based-skills-1743651708035"
            })
        }

        if (isLoading || pulledSkillCount > 0) {
            skillAnalyticsConfig.push({
                statId: "interestBasedSkills",
                text: S.getLocaleText(`corpLandPageView.learnerProgressWidget.${isLxpEssentialsClient ? 'selfAssignedSkills' : 'interestBasedSkills'}`).format(pulledSkillCount === 1 ? skillsText.singular : skillsText.plural),
                count: pulledSkillCount,
                icon: "corp-skills-icon-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: user.toDisplayExploreTab() ? () => this.navigateToMySkills(user, false) : null,
                ctrCls: "interest-based-skills",
                uniqueId: "interest-based-skills-1743651708036"
            })
        }

        if ((isLoading || totalSkillsCompletedCount > 0 || isLxpEssentialsClient) && !isLxpGrowthClient) {
            skillAnalyticsConfig.push({
                statId: LearningProgressWidgetIds["360_FEEDBACK_REPORT"],
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.progressIndicatorView.360degreeAssessmentLbl"),
                count: totalSkillsCompletedCount,
                icon: "validation-approval",
                isNewIcon: true,
                isTextIconNew: false,
                textIcon: null,
                textIconCtrCls: "",
                onClick: navigateToSkillAssessmentAnalyticsListing,
                ctrCls: "feedback-360-report",
                uniqueId: "feedback-360-reports-1743651708037"
            })
        }

        return skillAnalyticsConfig;
    }

    static getModuleAnalyticsConfig = (widgetData, isLoading) => {
        const {enrolledModulesCount = 0, completedModulesCount = 0, missedModulesCount = 0} = widgetData;
        const moduleAnalyticsConfig = [];
        const modulesText = {
            singular: S.getLocaleText("common.module"),
            plural: S.getLocaleText("common.modules")
        };

        moduleAnalyticsConfig.push({
            statId: LearningProgressWidgetIds.ENROLLED_MODULES,
            text: S.getLocaleText("corpLandPageView.learnerProgressWidget.modulesEnrolled").format(enrolledModulesCount === 1 ? modulesText.singular : modulesText.plural),
            count: enrolledModulesCount,
            icon: "icon-module-enrolled",
            isNewIcon: false,
            textIcon: null,
            onClick: enrolledModulesCount > 0 ? this.navigateToEnrolledCoursesList : null,
            isTextIconNew: false,
            textIconCtrCls: "",
            ctrCls: "modules-enrolled",
            uniqueId: "modules-enrolled-1743651708038"
        })

        if (isLoading || completedModulesCount > 0) {
            moduleAnalyticsConfig.push({
                statId: LearningProgressWidgetIds.COMPLETED_MODULES,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.modulesCompleted").format(completedModulesCount === 1 ? modulesText.singular : modulesText.plural),
                count: completedModulesCount,
                icon: "icon-modules-completed",
                isNewIcon: false,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: this.navigateToCompletedCoursesList,
                ctrCls: "modules-completed",
                uniqueId: "modules-completed-1743651708039"
            })
        }

        if (isLoading || missedModulesCount > 0) {
            moduleAnalyticsConfig.push({
                statId: LearningProgressWidgetIds.MISSED_MODULES,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.modulesMissed").format(missedModulesCount === 1 ? modulesText.singular : modulesText.plural),
                count: missedModulesCount,
                icon: "icon-missed-modules",
                isNewIcon: false,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: this.navigateToMissedCoursesList,
                ctrCls: "modules-missed",
                uniqueId: "modules-missed-1743651708040"
            })
        }
        return moduleAnalyticsConfig;
    }

    static getAdditionalLearnerStatisticsConfig = (widgetConfig, widgetData, user) => {
        const {timeSpentInMinutes, certificateEarnedCount,buzzPostCount = 0 } = widgetData;
        let isDashboardView = user.isLearnerDashboardEnabled() || false;
        let learnerStatisticsConfig = [];
        if (widgetConfig.isTimeSpendTileEnabled) {
            const learningHoursData = this.getRoundedHoursDisplay(timeSpentInMinutes);
            learnerStatisticsConfig.push({
                statId: LearningProgressWidgetIds.LEARNING_HOURS,
                text: learningHoursData.displayText,
                count: learningHoursData.displayTime,
                icon: "icon-timer-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                ctrCls: "learning-hrs",
                infoButtonText: S.getLocaleText("corpLandPageView.learnerProgressWidget.ContentConsumedTileToolTip"),
                timeNotation: learningHoursData.timeNotation,
                uniqueId: "learning-hours-1743651708041"
            })
        }
        if (widgetConfig.isCertificateEarnedTileEnabled) {
            learnerStatisticsConfig.push({
                statId: LearningProgressWidgetIds.CERTIFICATES_EARNED,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.progressIndicatorView.certificatesEarnedLbl"),
                count: certificateEarnedCount,
                hideCountDisplay: false,
                icon: "icon-certificate",
                isNewIcon: false,
                textIcon: null,
                textIconCtrCls: "",
                onClick: () => this.navigateToCertificatesWidget(user.isNewLearnerLandingPageEnabled(), isDashboardView),
                ctrCls: "learner-certificates-earned",
                uniqueId: "learner-certificates-earned-1743651708042"
            })
        }
        if (widgetConfig.isBuzzAnalyticsEnabled) {
            learnerStatisticsConfig.push({
                statId: LearningProgressWidgetIds.BUZZ_POSTED,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.buzzPosts").format(buzzPostCount === 1 ? "post" : "posts"),
                count: buzzPostCount,
                hideCountDisplay: false,
                icon: "corp-buzz-icon-36",
                isNewIcon: true,
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: buzzPostCount > 0 ? () => this.navigateToUrl("/l/landingPage/fullscreen/buzzView", isDashboardView, "buzzView") : null,
                ctrCls: "buzz-posts",
                uniqueId: "buzz-posts-1743651708043"
            })
        }
        
        return learnerStatisticsConfig;
    }

    static getAdditionalStatisticsConfig = (widgetConfig, widgetData, roleScore, user, userContext, kpiMetrics, showKpiMetricMicroApp, isLoading) => {
        const {userRank, enrolledModulesCount,enrolledArtifactsCount = 0,enrolledModulesCount_lifetime =0 ,teamCount = 0} = widgetData;
        let additionalStatisticsConfig = [];
        let isDashboardView = user.isLearnerDashboardEnabled() || false;
        if ((isLoading || roleScore > 0) && !user.isLxpProClient() && !user.isLxpGrowthClient()) {
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.ROLE_SCORE,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.progressIndicatorView.roleScoreLbl"),
                count: roleScore,
                icon: "corp-modules-icon-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                ctrCls: "role-score",
                infoUrl: Skilltron.model.PlatformHelpVideoLinks.SKILL_SCORE_COMPUTATION,
                uniqueId: "role-score-1743651708044"
            });
        }
        if (widgetConfig.isLeaderboardRankTileEnabled) {
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.LEADERBOARD_RANK,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.leaderboardRank"),
                count: userRank,
                icon: "leaderboard-icon-36",
                isNewIcon: true,
                textIcon: null,
                isTextIconNew: false,
                textIconCtrCls: "",
                ctrCls: "leaderboard-rank",
                uniqueId: "leaderboard-rank-1743651708045"
            });
        }
        if (widgetConfig.isLearnerAnalyticsEnabled && (enrolledModulesCount_lifetime > 0 || enrolledArtifactsCount > 0 )) {
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.LEARNER_ANALYTICS,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.learningAnalytics"),
                count: 0,
                hideCountDisplay: true,
                textIcon: "corp-icon-analytics-36",
                isTextIconNew: true,
                textIconCtrCls: "social-Learning",
                onClick: () => this.showLearnerAnalytics(user, userContext, enrolledModulesCount_lifetime, enrolledArtifactsCount),
                ctrCls: "learner-analytics",
                uniqueId: "learner-analytics-1743651708046"
            })
        }
        if (widgetConfig.isTeamsAnalyticsEnabled) {
            let teamUrlToNavigate = isDashboardView ? "/l/landingPage/fullscreen/learningTeamsView" : "/myLearningTeams";
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.TEAM_STATS,
                text: teamCount === 1 ? S.getLocaleText("corpLandPageView.learnerProgressWidget.teams.singular") : S.getLocaleText("corpLandPageView.learnerProgressWidget.teams.plural"),
                count: teamCount,
                hideCountDisplay: false,
                isNewIcon: true,
                icon: "icon-users-36",
                isTextIconNew: false,
                textIconCtrCls: "",
                onClick: () => this.navigateToUrl(teamUrlToNavigate, isDashboardView, "learningTeamsView"),
                ctrCls: "confirmed-teams",
                uniqueId: "confirmed-teams-1743651708047"
            });
        }
        if (widgetConfig.isLearningWalletTileEnabled && !!user?.walletBalance) {
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.WALLET_BALANCE,
                text: S.getLocaleText("corpLandPageView.learnerProgressWidget.walletBalance"),
                count: user.walletBalance,
                hideCountDisplay: false,
                icon: "icon-wallet-36",
                isNewIcon: true,
                textIcon: null,
                textIconCtrCls: "",
                onClick: () => this.navigateToUrl("/l/learningWalletDashboard"),
                ctrCls: "learner-wallet-balance",
                uniqueId: "learner-wallet-balance-1743651708048"
            })
        }

        if (user.isKPIMetricsEnabled() && !!kpiMetrics?.kpiScore) {
            const {metricName, kpiScore, conditionMetaData} = kpiMetrics;
            const score = this.getScoreWithValidDecimal(kpiScore);
            additionalStatisticsConfig.push({
                statId: LearningProgressWidgetIds.KPI_METRICS,
                text: metricName,
                count: score,
                conditionMetaData,
                textTitle: metricName,
                countTitle: score,
                hideCountDisplay: false,
                icon: "icon-kpi-metrics",
                isNewIcon: true,
                textIcon: null,
                textIconCtrCls: "",
                onClick: showKpiMetricMicroApp,
                ctrCls: "kpi-metrics",
                uniqueId: "kpi-metrics-1743651708049"
            })
        }

        return additionalStatisticsConfig;
    }

    static truncateDecimal = (score, place) => {
        const stringScore = score + '';
        const dotIndex = stringScore.indexOf('.');
        return dotIndex >= 0 ? parseFloat(stringScore.substring(0, (dotIndex + (place + 1)))) : score;
    }

    static getScoreWithValidDecimal = (kpiScore) => {
        if (!isNaN(kpiScore)) {
            const isKpiScoreInValid = kpiScore === null || kpiScore === undefined;
            if (!isKpiScoreInValid) {
              let score = kpiScore;
              let truncatedScore;
              if (score >= 100 || score <= -100) {
                truncatedScore = this.truncateDecimal(score, 0);
              } else if (score < 10 && score > -10) {
                truncatedScore = this.truncateDecimal(score, 2);
              } else {
                truncatedScore = this.truncateDecimal(score, 1);
              }
              return parseFloat(truncatedScore);
            }
          }
          return kpiScore;
    }

    static navigateToEnrolledCoursesList = () => {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_ENROLLED_COURSES_LIST_DISPLAY, "true");
        Skilltron.app.AppHelper.fire("corporateflow:displayLearnerCoursesList", Skilltron.model.ModuleCategoryStates.ENROLLED_MODULES);
    }

    static navigateToCompletedCoursesList = () => {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_COMPLETED_COURSES_LIST_DISPLAY, "true");
        Skilltron.app.AppHelper.fire("corporateflow:displayLearnerCoursesList", Skilltron.model.ModuleCategoryStates.COMPLETED_MODULES);
    }

    static navigateToMissedCoursesList = () => {
        Skilltron.app.AppHelper.fire("corporateflow:displayLearnerCoursesList", Skilltron.model.ModuleCategoryStates.MISSED_MODULES);
    }

    static navigateToMySkills = (user, toRoleBasedSkills) => {
        let url = `/l/landingPage/fullscreen/${user.getSkillsWidgetComponentId()}`;
        this.navigateToUrl(`${url}/${toRoleBasedSkills ? 1 : 2}`);
    }

    static navigateToUrl = (url, isDashboardView = false, widget = "") => {
        if(isDashboardView && widget !== "") {
            Skilltron.app.AppHelper.fire("corporateFlow:updateCurrentWidget", widget);
        }
        Skilltron.app.AppHelper.navigateToUrl(url);
    }

    static navigateToCertificatesWidget = (isNewLearnerLandingPageEnabled, isDashboardView = false) => {
        const widgetToScroll = document.getElementById("learnerCertificatesView");
        const scrollView = {
            behavior: "smooth"
        }
        if(isDashboardView) {
            this.navigateToUrl("/l/landingPage/fullscreen/learnerCertificatesView", isDashboardView, "learnerCertificatesView")
        }
        if(isNewLearnerLandingPageEnabled && !isDashboardView) {
            scrollView.block = "center"
        }
        if (widgetToScroll && !isDashboardView) {
            widgetToScroll.scrollIntoView(scrollView);
        }
    }

    static showLearnerAnalytics = (user, userContext, enrolledModulesCount,enrolledArtifactsCount = 0) => {
        return (
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-completion-list-overlay"}>
                        <SkilltronUI.view.corporate.LearnerAnalyticsView user={user}
                                                                         enrolledModulesCount={enrolledModulesCount}
                                                                         enrolledArtifactsCount={enrolledArtifactsCount}
                                                                         userContext={userContext}/>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            })
        );
    }
    
    static formatTime = (timeInMinutes) => {
        const hours = timeInMinutes / 60;
        let displayTime;      
        if (Number.isInteger(hours)) {
          displayTime = hours.toFixed(0);
        } else {
          displayTime = hours.toFixed(1);
          if (displayTime % 1 === 0) {
            displayTime = Math.trunc(displayTime); // Remove decimal part if it's .0
        } 
        }      
        return displayTime;
      };
   
    static getRoundedHoursDisplay = (timeSpentInMinutes) => {
        
        const result = timeSpentInMinutes<60 ?{
            displayTime: timeSpentInMinutes,
            timeNotation: timeSpentInMinutes === 1 ?  S.getLocaleText("common.min") : S.getLocaleText("common.mins")

        }:{
            displayTime: this.formatTime(timeSpentInMinutes),
            timeNotation :this.formatTime(timeSpentInMinutes) === 1 ? S.getLocaleText("common.hr") : S.getLocaleText("common.hrs")
        };
        result["displayText"] =S.getLocaleText("corpLandPageView.learnerProgressWidget.ContentConsumed")
        return result;
    }

    static isSkillBasedAssessmentEnabled = (user) => {
        const widgetConfig = user.getLearningProgressWidgetConfiguration();
        const isSkillAssessmentCompletionEnabled = widgetConfig?.isSkillAssessmentCompletionEnabled !== false;
        const peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(user.getPeopleEvaluationConfig());
        return isSkillAssessmentCompletionEnabled && peopleEvalConfig.isSkillBasedAssessmentEnabled();
    }

    static isLearningWalletEnabled = (user) => {
        const learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(user.getLearningWalletConfig());
        return learnerWalletConfig.isLearningWalletEnabled();
    }

    static getLearningProgressWidgetConfiguration = (user) => {
        const widgetConfig = user.getLearningProgressWidgetConfiguration();
        const isSkillAnalyticsEnabled = widgetConfig?.isSkillAnalyticsEnabled !== false;
        const isModuleAnalyticsEnabled = widgetConfig?.isModuleAnalyticsEnabled !== false;
        const isLearnerAnalyticsEnabled = widgetConfig?.isLearnerAnalyticsEnabled !== false;
        const isCertificateEarnedTileEnabled = widgetConfig?.isCertificateEarnedEnabled !== false;
        const isTimeSpendTileEnabled = isModuleAnalyticsEnabled;
        const isTeamsAnalyticsEnabled = user.isLearningTeamsEnabled();
        const isBuzzAnalyticsEnabled = user.isBuzzEnabled();
        const isLeaderboardRankTileEnabled = user.isWidgetIncludedOnLearnerLandingPage("leaderboard") && widgetConfig?.isCurrentUserRankEnabled !== false;
        const isSkillBasedAssessmentEnabled = this.isSkillBasedAssessmentEnabled(user);
        const isLearningWalletTileEnabled = this.isLearningWalletEnabled(user)
        const isLxpGrowthClient = user.isLxpGrowthClient();
        const isLxpEssentialsClient = user.isLxpEssentialsClient();
        return {
            isSkillAnalyticsEnabled,
            isModuleAnalyticsEnabled,
            isLearnerAnalyticsEnabled,
            isCertificateEarnedTileEnabled,
            isTimeSpendTileEnabled,
            isTeamsAnalyticsEnabled,
            isBuzzAnalyticsEnabled,
            isLeaderboardRankTileEnabled,
            isSkillBasedAssessmentEnabled,
            isLearningWalletTileEnabled,
            isLxpGrowthClient,
            isLxpEssentialsClient
        }
    }

    static getWidgetDataApis = (user, config,timeFilterParams= {},hasFilterUpdated= false, canIgnoreCache = false) => {
        const apis = [];
        if (config?.isModuleAnalyticsEnabled) {
            apis.push(LearningProgressWidgetHelper.getModuleAnalyticsData(timeFilterParams, false, canIgnoreCache)); //this is for grouped modules tiles
        }
        apis.push(LearningProgressWidgetHelper.GetLearnerDashboardMetricsCountData(timeFilterParams, canIgnoreCache)); //this is for grouped modules tiles

        if(hasFilterUpdated){//no need to call other apis since its not timedependent
            return apis;
        }

        if (config?.isModuleAnalyticsEnabled) {
            apis.push(LearningProgressWidgetHelper.getModuleAnalyticsData({},true, canIgnoreCache));//this is for learner analytics tile
        }
        if (config?.isSkillAnalyticsEnabled) {
            apis.push(LearningProgressWidgetHelper.getSkillAnalyticsData(user));
        }

        return apis;
    }

    static withTimePeriodParams = (baseUrl,timeFilterParams = {}) => {
        const {fromTimePeriod, toTimePeriod} = timeFilterParams;
        if (!fromTimePeriod || !toTimePeriod) {
            return baseUrl;
        }
        const delimiter = baseUrl.includes('?') ? '&' : '?';
        
        const queryParams = new URLSearchParams();
        queryParams.append('fromTimePeriod', fromTimePeriod);
        queryParams.append('toTimePeriod', toTimePeriod);
    
        return `${baseUrl}${delimiter}${queryParams.toString()}`;
    }
    static getModuleAnalyticsData = (timeFilterParams,isForLearnerAnalyticsTile= false, canIgnoreCache = false) => {
    
        const baseUrl = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl(`api/analytics/getModuleAnalyticsCountForLearner?ignoreCache=${canIgnoreCache}`);
        const serviceUrl = LearningProgressWidgetHelper.withTimePeriodParams(baseUrl,timeFilterParams);
          
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }, ...canIgnoreCache ? [{
                    name: "Disprz-Cache-Control",
                    value: "ignore-cache"
                }]: []],
                callback: data => {
                    let moduleAnalyticsData = JSON.parse(data);
                    if(isForLearnerAnalyticsTile){
                        moduleAnalyticsData = { enrolledModulesCount_lifetime: moduleAnalyticsData.enrolledModulesCount}
                    }
                    resolve(moduleAnalyticsData);
                }
            }).submitRequest({errorHandler: function(reason){
                reject(reason)
            }});
        });
    }

    static GetLearnerDashboardMetricsCountData = (timeFilterParams, canIgnoreCache = false) => {    
        const baseUrl = Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl(`api/analytics/getLearnerDashboardMetricsCount?ignoreCache=${canIgnoreCache}`);
        const serviceUrl = LearningProgressWidgetHelper.withTimePeriodParams(baseUrl,timeFilterParams);
          
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }, ...canIgnoreCache ? [{
                    name: "Disprz-Cache-Control",
                    value: "ignore-cache"
                }]: []],
                callback: data => {
                    let { 
                        userRank,
                        teamCount,
                        buzzPostCount,
                        artifactEnrolledCount : enrolledArtifactsCount, 
                        certificatesEarnedCount: certificateEarnedCount} = JSON.parse(data);
                    resolve({enrolledArtifactsCount, certificateEarnedCount, userRank, teamCount, buzzPostCount});
                }
            }).submitRequest({errorHandler: function(reason){
                reject(reason)
            }});
        });
    }

    static getSkillAnalyticsData = (user) => {
        const excludeNonDisprzSkills = user.isPersonalisedSkillEnabled() && !!user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills;
        return new Promise((resolve, reject) => {
            Skilltron.app.StaticDataHelper.getSkillsForLearner({
                userName: user.userName,
                loggingEnabled: user.isLoggingEnabled(),
                dbPointer: user.dbPointer
            }).then(skills => {
                const skillAnalytics = skills.reduce((skillAnalytics, skill) => {
                    const isLXPSkillCategory = Object.values(user.getConfiguredProgramCategoriesForLXP()).contains(skill.programCategoryId);
                    const isSkillCountAllowed = excludeNonDisprzSkills ? !!skill.disprzSkillId : isLXPSkillCategory;
                    if (isSkillCountAllowed) {
                        if (skill?.isSelfEnrolled) {
                            skillAnalytics.pulledSkillCount++;
                        }
                        if (!skill?.isSelfEnrolled) {
                            skillAnalytics.pushedSkillCount++;
                        }
                    }
                    if (!skill?.isSkill) {
                        skillAnalytics.contentFolderCount++;
                    }
                    return skillAnalytics
                }, {
                    pushedSkillCount: 0,
                    pulledSkillCount: 0,
                    contentFolderCount: 0
                });
                resolve(skillAnalytics)
            });
        });
    }

    static get360AnalyticsData = () => {
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(
                    `v1/evaluations/skill-based/completed/count`),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callback: feedback360CompletedCount => {
                    new Heuristix.AjaxCaller({
                        serviceUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(
                            `v1/skill-assessments/completed/count`),
                        callType: Heuristix.AjaxCaller.MethodTypes.GET,
                        headers: [{
                            name: "Access-Token",
                            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                        }],
                        callback: response => {
                            var responseArr = JSON.parse(response);
                            var proficiencyTestCompletedCount = responseArr
                                .filter(({assessmentType}) => assessmentType !== "EVALUATION")
                                .reduce((prev, {count}) => {
                                    return prev + Number(count);
                                }, 0);
                            var selfAssessmentCompletedCount = Number(
                                responseArr.find(({assessmentType}) => assessmentType === "EVALUATION")?.count || 0
                            );
                            resolve({feedback360CompletedCount, proficiencyTestCompletedCount, selfAssessmentCompletedCount})
                        }
                    }).submitRequest();
                }
            }).submitRequest();
        });
    }

    static get360AnalyticsDataForEssentials = () => {
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(
                    `v1/skill-assessments/completed/count`),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callback: response => {
                    var responseArr = JSON.parse(response);
                    var proficiencyTestCompletedCount = responseArr
                        .filter(({assessmentType}) => assessmentType !== "EVALUATION")
                        .reduce((prev, {count}) => {
                            return prev + Number(count);
                        }, 0);
                    var selfAssessmentCompletedCount = Number(
                        responseArr.find(({assessmentType}) => assessmentType === "EVALUATION")?.count || 0
                    );
                    resolve({proficiencyTestCompletedCount, selfAssessmentCompletedCount})
                }
            }).submitRequest();
        });
    }

    static getRoleScoresForLearner = () => {
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/roleScores"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                excludeCredentials: true,
                callback: responseText => {
                    const response = JSON.parse(responseText);
                    resolve(Math.round(response.roleScore));
                }
            }).submitRequest();
        });
    }

    static getKPIMetricsForLearners = (user) => {
        return new Promise((resolve, reject) => {
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl("v1/api/kpi-scores/users/{0}".format(user.userId)),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                excludeCredentials: true,
                callback: function (responseText) {
                    const kpiMetrics = JSON.parse(responseText);
                    resolve(kpiMetrics);
                }
            }).submitRequest();
        });
    }
}

export default LearningProgressWidgetHelper;
