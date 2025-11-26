Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";
import Toast from "../../../components/Toast";
import LxpSkillsWebExternalPageView from "./LxpSkillsWebExternalPageView";
import LxpSkillsWebPostMessageType from "../../../model/skill/LxpSkillsWebPostMessageType";
const PersonalizedSkillsListingView = React.createClass({
    displayName: "PersonalizedSkillsListingView",

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isFullScreen: false,
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
        }
    },

    getInitialState: function () {
        var mockSkills = [], me = this;
        if (!this.props.isFullScreen) {
            Array.apply(null, Array(5)).forEach(function (skill, index) {
                mockSkills.push(new Skilltron.model.Skill({
                    skillId: index + Math.floor(Math.random() * 1000),
                    name: "Skill Name-{0}".format(index),
                    enrollmentType: (index + 1) % 3,
                    imageUrl: "",
                    programCategoryName: "Skill category name-{0}-{1}".format(index, Math.floor(Math.random() * 1000)),
                    previousSkillScore: index + Math.floor(Math.random() * 1000),
                    currentSkillScore: index + Math.floor(Math.random() * 1000),
                    assessmentId: null,
                    assessmentType: null,
                    assessmentConfig: null,
                    assessmentEntityId: null,
                    assessmentStatus: null,
                    assessmentResult: null
                }));
            });
        }

        return {
            skills: mockSkills,
            skillsCopy: [],
            isLoading: false,
            skillScores: [],
            toShowStartLearningView: false,
            openedSkill: {
                skillId: 0,
                name: 0
            },
            isSearchPerformed: false,
            searchText: "",
            inputSearchtext: "",
            sortOrder: this.sortOrder.ASC,
            programCategories: [],
            selectedEnrollmentTypeFilter: [], // 1 - Role-based, 2 - Interest-based
            stateManager: [],
            searchResults: [],
            showSelectedSkillAsOverlay: false,
            skillToOpen: null,
            selectedSkillProficiencyLevel: 0,
            viewState: null,
            fetched: false,
            showAddSkillView: false,
            roleDetails: null,
            completionMetricsDetails: null,
            showJourneyUpdateInfo : false,
            isJourneyWidgetRendered : false,
            careerSkills: [],
            managerComments: "",
            targetRoleName: "",
            showCareerAdvancementCompletionPopup: false,
            showCareerAdvancementCompletionloader: false,
            showFlipAnimation: false,
            systemGeneratedJourneys : null,
            skillProgressData : [],
            showCompletionMetricsTile: false,
            openInterestBasedSkillAssessment: false,
            interestBasedAssessmentData: null,
            tabID:null,
            isEmptyWidget: false,
            showManagerFeedback: false
        };
    },

    componentDidMount: function () {
        this.props.user.isLxpProClient() && this.getPersonalisedSkillsForLearner();
        this.props.user.isLxpGrowthClient() && this.props.user.isSkillAssessmentsEnabled() && this.getCompletionMetrics();
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        Skilltron.app.AppHelper.bind("corporateflow:journeyWidgetRendered",this.setJourneyRenderedState);
        if (this.props.isFullScreen) {
            this.props.updateWidgetTitle(S.getLocaleText("common.viewAllButton"));
            this.getAllProgramCategories(true);
        }
    },

    componentWillMount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "personalizedSkillsView") {
            if (!this.state.fetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getPersonalisedSkillsForLearner();
            }
        }
    },

    onNewModuleEnrollment: function () {
        if (!this.props.isFullScreen) {
            this.getPersonalisedSkillsForLearner(true);
        } else {
            Skilltron.app.StaticDataHelper.clearCacheForPersonalisedSkills({
                userName: this.props.user.userName,
                loggingEnabled: this.props.user.isLoggingEnabled(),
                logSender: "MyPersonalisedSkillsListing",
                dbPointer: this.props.user.dbPointer,
                includeAssessmentDetails: this.props.user.isLxpProClient() || this.props.user.isSkillAssessmentsEnabled(),
                excludeNonDisprzSkills: !!this.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
                includeUserRoleInfo: this.props.user.isLxpProClient() && !!this.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile
            });
        }
    },

    getAllProgramCategories: function(isRenderOnMount) {
        var me = this;
        var apiUrl = me.state.searchText && me.state.searchText.length > 0
                        ? "api/skills/user/{0}/program-category/metrics?includeSkillsCount=true&excludeNonDisprzSkills={1}&searchText={2}".format(this.props.user.userId, !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills, this.state.searchText)
                        : "api/skills/user/{0}/program-category/metrics?includeSkillsCount=true&excludeNonDisprzSkills={1}".format(this.props.user.userId, !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills)
        var getSkillCountByProgramCategoryId = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(apiUrl),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                if(isRenderOnMount) {
                    var programCategories = JSON.parse(responseText);
                    var allowedProgramCategories = Object.values(me.props.user.getConfiguredProgramCategoriesForLXP());
                    var filteredProgramCategories = programCategories.filter(function(category){
                        return allowedProgramCategories.includes(category.programCategoryId);
                    });

                        filteredProgramCategories = filteredProgramCategories.filter(function(category){
                            return category.skillsCount > 0;
                        });

                        filteredProgramCategories = filteredProgramCategories.sort(function(category1,category2) {
                        var firstValue = category1.programCategoryName.toLowerCase();
                        var nextValue = category2.programCategoryName.toLowerCase();
                        if (firstValue < nextValue) {
                            return -1;
                        }
                        if (firstValue > nextValue) {
                            return 1;
                        }
                        // names must be equal
                        return 0;
                    });

                    filteredProgramCategories.forEach(function(programCategory) {
                        programCategory.skills = null;
                        programCategory.isSkillsLoading = true;
                    });

                    var maxSkillCount = -1, programCategoryId = me.state.viewState;
                    var storedViewState = me.getTabCategoryFromSession();
                    if(storedViewState) {
                        programCategoryId = parseInt(storedViewState);
                        me.removeTabCategoryFromSession();
                    } else {
                        filteredProgramCategories.forEach(function (skillItem) {
                            if(maxSkillCount < skillItem.skillsCount) {
                                maxSkillCount = skillItem.skillsCount;
                                programCategoryId = skillItem.programCategoryId;
                            }
                        });
                    }
                } else {
                    var updatedProgramCategories = JSON.parse(responseText), programCategories = me.state.programCategories;
                    programCategories.forEach(function(programCategory) {
                        var matchedProgramCategory = updatedProgramCategories.find(function(updatedProgramCategory) {
                            return updatedProgramCategory.programCategoryId === programCategory.programCategoryId;
                        });
                        programCategory.skillsCount = matchedProgramCategory
                            ? matchedProgramCategory.skillsCount
                            : null;
                        programCategory.isSkillsLoading = false;
                    });
                    var filteredProgramCategories = programCategories;
                    var programCategoryId = me.state.viewState;
                }

                //Adding property to store skills under program category array
                if(!isRenderOnMount) {
                    var isCurrentActiveTabHasSKill = filteredProgramCategories.find(function(programCategory) {
                        return programCategory.skillsCount > 0 && programCategoryId === programCategory.programCategoryId;
                    });
                    if(!isCurrentActiveTabHasSKill) {
                        var programCategoryWithSkill = filteredProgramCategories.find(function(programCategory) {
                            return programCategory.skillsCount > 0;
                        });
                        if(programCategoryWithSkill) {
                            programCategoryId = programCategoryWithSkill.programCategoryId;
                        }
                    }
                }

                var viewState = programCategoryId > 0 ? programCategoryId : 0;

                let stateManager = {}, selectedEnrollmentTypeFilter = [];
                if(isRenderOnMount)
                {
                    var enrollmentTypeFilter = window.sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET);
                    if (typeof enrollmentTypeFilter !== "undefined" && enrollmentTypeFilter !== null) {
                        enrollmentTypeFilter = parseInt(enrollmentTypeFilter);
                        window.sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET);

                        stateManager = filteredProgramCategories.reduce((result, cat) => ({
                            ...result,
                            [cat.programCategoryId]: {
                                sortOrder: me.sortOrder.ASC,
                                selectedEnrollmentTypeFilter: [enrollmentTypeFilter]
                            }
                        }), {})
                    }
                    
                    selectedEnrollmentTypeFilter = stateManager[viewState]?.selectedEnrollmentTypeFilter || [];
                }


                me.setState({
                    loadingState: filteredProgramCategories.length === 0
                            ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ,
                    programCategories: filteredProgramCategories,
                    viewState: viewState,
                    stateManager: stateManager,
                    selectedEnrollmentTypeFilter: selectedEnrollmentTypeFilter
                }, function () {
                    me.updateWidget();
                    var programCategoryDetails = me.state.programCategories.find(function(programCategory) {
                        return programCategory.programCategoryId === programCategoryId;
                    });

                    if(programCategoryDetails && !programCategoryDetails.skills) {
                        me.getSkillsForLearner(programCategoryId);
                    }
                    if(isRenderOnMount) {
                        Skilltron.app.StaticDataHelper.clearCacheForPersonalisedSkills({
                            userName: me.props.user.userName,
                            loggingEnabled: me.props.user.isLoggingEnabled(),
                            logSender: "MyPersonalisedSkillsListing",
                            dbPointer:  me.props.user.dbPointer,
                            includeAssessmentDetails: me.props.user.isLxpProClient() || me.props.user.isSkillAssessmentsEnabled(),
                            excludeNonDisprzSkills: !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
                            includeUserRoleInfo: me.props.user.isLxpProClient() && !!me.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile
                        });
                    }
                });
            }
        });
        getSkillCountByProgramCategoryId.submitRequest();
    },

    getSkillProgress : async function (skills) {
        var me = this;
        var getSkillProgress =  new Heuristix.AjaxCaller({
            serviceUrl : Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-progress/bulk"),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify([...new Set(skills?.map((skill)=>  skill.skillId))]),
            callback: function (data){
                var skillProgressData = JSON.parse(data);
                var programCategories = me.state.programCategories;
                skillProgressData?.forEach((skillData) => {
                    var skill = skills?.find(s => s.skillId === skillData.skillId);
                    var index = skills.findIndex((skill) => skillData.skillId === skill.skillId);
                    if(skill){
                        skill = {
                            ...skill,
                            competencyLevel: skillData?.currentProficiencyLevel,
                            completionPercentage: skillData?.progressPercentage,
                            completedLearningMinutes : skillData?.completedLearningMinutes,
                            targetLearningMinutes : skillData?.targetLearningMinutes
                        }
                        skills[index] = new Skilltron.model.Skill(skill);
                    }
                })
                const skillsByProgramCategoryId = skills.reduce((acc, value) => {
                    if (!acc[value.programCategoryId]) {
                      acc[value.programCategoryId] = [];
                    }
                    acc[value.programCategoryId].push(value);
                    return acc;
                  }, {});

                programCategories.forEach(function (category) {
                   category.skills = skillsByProgramCategoryId[category.programCategoryId];
                });

                me.setState({
                    skills: skills,
                    programCategories : programCategories
                })
            }
        })
        getSkillProgress.submitRequest();
    },

    getCompletionMetrics: function (reFetch) {
        var me = this;
        Skilltron.app.StaticDataHelper.getCompletionMetrics(reFetch)
            .then((completionMetrics) => {
                if(completionMetrics.pendingAssessmentsCount > 0) {
                    me.setState({
                        showCompletionMetricsTile: true,
                        completionMetricsDetails: completionMetrics
                    }, me.getManagerAssignedStatus);
                }
            })
    },

    getManagerAssignedStatus: function (reFetch) {
        var me = this;
        Skilltron.app.StaticDataHelper.getManagerAssignedStatus(reFetch)
            .then(() => {
                me.setState({
                    isManagerAssigned: true,
                }, () => {
                    me.updateWidget();
                });
            }).catch(() => {
                me.setState({
                    isManagerAssigned: false,
                }, () => {
                    me.updateWidget();
                })
            })
    },

    getPersonalisedSkillsForLearner: function (reFetch) {
        var me = this;
        me.setState({
            fetched: true
        });
        Skilltron.app.StaticDataHelper.getPersonalisedSkillsForLearner({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "MyPersonalisedSkillsListing",
            dbPointer: me.props.user.dbPointer,
            includeAssessmentDetails: me.props.user.isLxpProClient() || me.props.user.isSkillAssessmentsEnabled(),
            excludeNonDisprzSkills: !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
            includeUserRoleInfo: me.props.user.isLxpProClient() && !!me.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile
        }, reFetch).then(function (data) {
            var skills = data?.skills || [];
            me.logLoadedTime()
            var personalisedSkillsStrObj = sessionStorage.getItem("personalizedSkills") || "{}";
            var personalisedSkills = JSON.parse(personalisedSkillsStrObj);
            var cachedSkillOrder = [];

            if(personalisedSkills.expiry === new Date().setHours(0,0,0,0) && 
                personalisedSkills.userId === me.props.user.userId &&
                personalisedSkills.skills && personalisedSkills.skills.length > 0) {
                cachedSkillOrder = personalisedSkills.skills;
            }

            //place skill in the order how it is stored in session storage
            var reorderedSkills = cachedSkillOrder.map(function(cachedSkillId) {
                var matchedSkill = skills.find(function(skillItem){
                    return skillItem.skillId === cachedSkillId;
                });
                return matchedSkill || -1;
            });

            //get skills not present in stored skill order
            var newSkills = skills.filter(function(skill) {
                return !cachedSkillOrder.includes(skill.skillId);
            });

            //fill the empty array cells with remaining skills
            var newSkillIndexToUpdate = 0;
            reorderedSkills = Array.apply(null, {length: Math.max(skills.length, cachedSkillOrder.length)}).map(function(reorderedSkillItem, index) {
                if(!reorderedSkills[index] || reorderedSkills[index] === -1) {
                    return newSkills[newSkillIndexToUpdate++];
                } else {
                    return reorderedSkills[index];
                }
            }).filter(function(reorderedSkillItem) { return reorderedSkillItem && reorderedSkillItem !== -1 });

            //put add skill in last position
            var addSkillIndex = reorderedSkills.findIndex(function(skill) {
                return skill.skillId === -1;
            });
            if(addSkillIndex > 0) {
                reorderedSkills.push(reorderedSkills[addSkillIndex]);
                reorderedSkills.splice(addSkillIndex, 1);
            }

            var skillOrderToPreserve = [];
            (reorderedSkills || []).forEach(function(skill) {
                skillOrderToPreserve.push(skill.skillId);
            });
            var personalisedSkills = {
                skills : skillOrderToPreserve,
                expiry: new Date().setHours(0,0,0,0),
                userId: me.props.user.userId
            };
            sessionStorage.setItem("personalizedSkills",JSON.stringify(personalisedSkills));
            me.setState({
                loadingState: skills.length === 0
                        ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                        : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ,
                skills: reorderedSkills,
                roleDetails: data?.roleDetails,
                showRoleTile: me.props.user.isLxpProClient() &&
                              !!me.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile &&
                              !!data?.roleDetails,
                showFlipAnimation: false
            }, function () {
                me.updateWidget()
                if(me.props.user.isLxpGrowthClient()){
                    me.getSkillProgress(reorderedSkills);
                }
            });
        });
    },

    getSkillsForLearner: function (programCategoryId) {
        var me = this;
        Skilltron.app.StaticDataHelper.getSkillsForLearnerByProgramCategory({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "MySkillsListing",
            dbPointer: me.props.user.dbPointer,
            userId: me.props.user.userId,
            programCategoryId: programCategoryId,
            includeAssessmentDetails: me.props.user.isLxpProClient() || me.props.user.isSkillAssessmentsEnabled(),
            excludeNonDisprzSkills: !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills
        }, true).then(function (skills) {
            var existingSkills = me.state.skills;
            skills.forEach(function (skill) {
                existingSkills.push(skill);
            });

            var programCategories = me.state.programCategories;
            var selectedProgramCategory = programCategories.find(function (category) {
                return category.programCategoryId === programCategoryId;
            });

            selectedProgramCategory.skills = skills;
            selectedProgramCategory.isSkillsLoading = false;
            programCategories.forEach(function (category) {
                if(category.programCategoryId === programCategoryId) {
                    category = selectedProgramCategory;
                }
            });

            me.setState({
                programCategories: programCategories,
                skills: existingSkills
            }, function () {
                if(me.props.user.isLxpGrowthClient()){
                    me.getSkillProgress(selectedProgramCategory.skills);
                }
            });
        });
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
        Skilltron.app.AppHelper.unbind("corporateflow:journeyWidgetRendered",this.setJourneyRenderedState);
    },

    updateWidget: function () {
        var isViewAll = this.props.isFullScreen;
        var isEmptyWidget = isViewAll ? this.state.programCategories.length === 0 : this.state.skills.length === 0;
        var onRender = {
            isEmptyWidget: isEmptyWidget,
            showViewAll: isViewAll ? this.state.programCategories.length > 0 : this.state.skills.length > 0,
            additionalItemsToRender: isEmptyWidget ? [] :[(this.isUserAddedSkill() || this.props.user.isNewLearnerLandingPageEnabled()) &&
                this.addSkillBtn()],
            fullscreenAdditionalItems: isEmptyWidget ? [] : [this.addSkillBtn()]
        };
        if(this.state.isEmptyWidget != isEmptyWidget) {
            this.setState({
                isEmptyWidget: isEmptyWidget
            })
        }
        this.props.onRendered(onRender);
    },

    showFetchingMessage: function () {
        if (this.props.isFullScreen) {
            var message = S.getLocaleText("categorizedSkillsView.fetchingMessage");
            return (
                <div className="full-height">
                    {this.getCenteredMessageDisplay("full-height learner-landing-my-skills-fetching-message", message, true)}
                </div>
            );
        } else {
            var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
            return (
                <div
                    className={"My-new-Skills-Listing-View-ctr row Personalized-Skills-Listing-View-ctr {0} ".format(isLoading ? "loading-view" : "")}>
                    {this.renderskillCards()}
                    {this.state.showJourneyUpdateInfo && this.renderJourneyUpdatesTooltip()}
                </div>
            );
        }
    },
    renderJourneyUpdatesTooltip : function () {
        return (<Toast
        toastId={new Date().valueOf()}
        type={Toast.Type.INFO}
        showCloseIcon={true}
        autoDismiss={false}
        showActionButton={true}
        position={Toast.Position.BOTTOM_LEFT}
        message={S.getLocaleText("personalisedSkillsView.viewJourneyUpdates")}
        onClose={() => {
            this.setState({
                showJourneyUpdateInfo: false
            })
            var systemJourneys = JSON.parse(sessionStorage.getItem('systemGeneratedJourneys')) || null
            if(systemJourneys?.checkedForSystemJourneys){
                systemJourneys['checkedForSystemJourneys'] = false
            }
        }}
        actionButtonText={S.getLocaleText("personalisedSkillsView.viewNow")}
        onClickAction={() => {
            if(this.props.isFullScreen){
                if(this.props.user.isNewLearnerLandingPageEnabled()){
                 sessionStorage.setItem('tabViewStateForDashboardview' , 'developmentPlan');
                }
                Skilltron.app.AppHelper.fire("corporateflow:goToHome", true)
            } else
            this.handleJourneyUpdates(true,this.props.isFullScreen)
        }}/>
        )
    },

    showEmptyData: function () {
        return (
            <div className="full-height">
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
                {this.state.showAddSkillView &&
                 <SkilltronUI.view.skills.AllPersonalizedSkillsView
                 user={this.props.user}
                 ctrCls={'v-span-viewport-below-top-bar gr-full-width'}
                 userContext={this.props.userContext}
                 key={this.props.userContext}
                 loadAsOverlay={true}
                 onBack={() => this.toggleAddSkillView(true)}
                 />
                }
            </div>
        );
    },

    showData: function () {
        var showRoleTile = this.state.showRoleTile;
        var isRoleScoreAnalyticsEnabled = this.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled;

        var toRender;

        if (this.props.isFullScreen) {
            toRender = (this.renderViewAllScreen());
        } else {
            toRender = (
                <div className={"My-new-Skills-Listing-View-ctr row Personalized-Skills-Listing-View-ctr {0}".format(
                    showRoleTile && isRoleScoreAnalyticsEnabled ? 'Personalized-Skills-viewall-ctr role-tile-show-skills-overlay' : "")} 
                >
                    {this.renderskillCards()}
                    {
                        this.state.showAddSkillView &&
                        <SkilltronUI.view.skills.AllPersonalizedSkillsView
                            user={this.props.user}
                            ctrCls="v-span-viewport-below-top-bar gr-full-width"
                            userContext={this.props.userContext}
                            key={this.props.userContext}
                            loadAsOverlay={true}
                            onBack={this.toggleAddSkillView}
                        />
                    }
                    {this.renderStartLearningPopup()}
                    {this.state.showJourneyUpdateInfo && this.renderJourneyUpdatesTooltip()}
                    {showRoleTile && isRoleScoreAnalyticsEnabled && this.renderSelectedSkillAsOverlay()}
                    {this.props.user.isLxpGrowthClient() && this.renderInterestBasedSkillAssessmentView()}
                </div>
            );
        }
        return toRender;
    },

    updateSkillPin: function (skillIds) {
        var skills = this.state.skills;
        skillIds.forEach(function (id) {
            var skill = skills.find(function (item) {
                return item.skillId === id
            })
            if (skill) {
                skill.isSkillPinned = false
            }
        });

        this.setState({
            skills: skills
        })
    },

    updateCareerSkillPin: function (skillIds) {
        var skills = this.state.careerSkills;
        skillIds.forEach(function (id) {
            var skill = skills.find(function (item) {
                return item.skillId === id
            })
            if (skill) {
                skill.isSkillPinned = false
            }
        });

        this.setState({
            careerSkills: skills
        })
    },

    navigateToSkillAssessmentsPage: function (e) {
        e.preventDefault();
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/l/skill/{0}".format(LxpSkillsWebExternalPageView.MFERouteTypes.SKILL_ASSESSMENT_LISTING), false);
    },

    renderCompletionMetricsBanner: function() {
        var {completedAssessmentsCount = 0, pendingAssessmentsCount = 0} = this.state.completionMetricsDetails;
        var totalValue = pendingAssessmentsCount + completedAssessmentsCount;
        var completedValue = completedAssessmentsCount;
        var percentageDetails = `${completedValue} / ${totalValue}`;
        var assessmentCompleted = S.getLocaleText("personalisedSkillsView.assessmentsCompleted");

        return(
            <div className="completion-metrics-tile-container fullscreen">
                <div className="completion-metrics-tile-wrapper">
                    <div className="heading-container">
                        <div className="completion-metrics-tile-heading">{S.getLocaleText("personalisedSkillsView.unlockPersonalizedLearning")}</div>
                        <div className="completion-metrics-tile-sub-heading">{S.getLocaleText("personalisedSkillsView.unlockPersonalizedLearningInfo")}</div>
                        <div className="progress-container">
                            <div className="completion-text-status">
                                <div><p>{assessmentCompleted}</p></div>
                                <div className="completion-metrics-tile-pending-details">{percentageDetails}</div>
                            </div>
                            <SkilltronUI.view.corporate.skills.CompletionMetricsProgressBar 
                                completionMetricsDetails={this.state.completionMetricsDetails}
                            />
                        </div>
                    </div>
                    <div className="action-container">
                        <div className="complete-assessment-btn" onClick={this.navigateToSkillAssessmentsPage}>
                            <span>{S.getLocaleText("personalisedSkillsView.completeSkillAsssessment")}</span>
                            <AppIcon iconCls={'right-arrow-pointed'} isNewIcon={true} />
                        </div>
                    </div>
                </div>
            </div>
        )
    },

    renderRoleScoreTile: function () {
        const isRoleScoreAnalyticsEnabled = this.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled;
        const status = this.state?.roleDetails?.careerProgressionStatus;
        const isMappingAvailable = status > 0 ? this.state?.roleDetails?.isMappingAvailable : true;
        const isCareerProgressionAvailable = this.state?.roleDetails?.isCareerProgressionAvailable;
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
            clickHandler={this.handleCareerAdvancement}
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
        <div className="role-tile-container {0} {1} fullscreen">
            <div className={" role-tile-container-wrapperllp {0}".format(
                status === statusTypes.APPROVED && isCareerProgressionEnabled ? "confetti-animation" : ""
                )}
                onClick={() => {
                    if (!this.state.showManagerFeedback) {
                        this.navigateToRoleScoreAnalytics();
                    }
                }}
            >
                <SkilltronUI.util.Tooltip
                    message={this.state.roleDetails?.role}
                    position={"bottom"}
                    ctrCls={"role-tile-heading-tooltip"}
                >
                <div className={`role-tile-headingllp ${status === statusTypes.REJECTED ? 'small-margin': ''}`}>{this.state.roleDetails?.role}</div>
                </SkilltronUI.util.Tooltip>
                <div className={`role-tile-detailsllp ${canShowCareerProgression ? 'center' : ''}`}>
                    <div className="role-score-container">
                        <img src="Images/skills/personalized-skills/roleScore.svg" alt="role score" />
                        <div className="role-score">{Math.round(this.state.roleDetails?.roleScore) || 0}</div>
                        <div className="role-score-max">
                            {Skilltron.app.AppHelper.isRtl() ? `\\` :`/`}
                            {"100"}
                        </div>
                    </div>
                    <div className={'role-score-heading'}>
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
                {(managerApprovalRequiredRenderer || careerProgressionBtnRenderer) && <div className="career-progression-container">
                 {managerApprovalRequiredRenderer}
                 {careerProgressionBtnRenderer}
                </div>}
                {this.renderManagerFeedbackPopUp()}
            </div>
        </div>
    )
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

     navigateToRoleScoreAnalytics: function (e) {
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
                    <div className="body">{this.state?.roleDetails?.managerComments}</div>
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

    renderViewAllScreen: function () {
        var selectedProgramCategory = this.state.programCategories.find(function (category) {
            return category.programCategoryId === this.state.viewState;
        }, this);
        var showCompletionMetrics = this.props.user.isLxpGrowthClient() && this.props.user.isSkillAssessmentsEnabled() && this.state.showCompletionMetricsTile && this.state.completionMetricsDetails;
        var showRoleTile = this.state.showRoleTile;
        var isSkillsFetching = selectedProgramCategory.isSkillsLoading;
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;

        var skills = isSkillsFetching ? [] : this.getSkillsToShow();
        var renderSkillsListing = skills.map(function (skill) {
            return (
                <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                    key={skill.skillId}
                    skill={skill}
                    user={this.props.user}
                    isLoading={isLoading}
                    toShowSkillDetails={false}
                    isManagerAssigned={this.state.isManagerAssigned}
                    onSkillPin={this.updateSkillPin}
                    updateSkill={this.updateSkill}
                    showStartLearningView={this.showStartLearningView}
                    onSKillSelect={this.openSkillOverlay}
                    canShowPinning={true}
                    isFullScreenView={this.props.isFullScreen}
                    setTabCategoryInSession={this.setTabCategoryInSession}
                    getAllProgramCategories={this.getAllProgramCategories}
                    handleJourneyUpdates={this.handleJourneyUpdates}
                    setSystemGeneratedJourneys={this.setSystemGeneratedJourneys}
                    systemGeneratedJourneys={this.state.systemGeneratedJourneys}
                    openInterestBasedAssessment={this.navigateToInterestBasedSkillAssessmentsPage}
                />
            );
        }, this);

        var emptySkillsMessage = "";
        if (!isSkillsFetching && skills.length === 0) {
            emptySkillsMessage = (
                <div className="empty-skills-view">
                    <AppIcon iconCls="icon-empty-search" ctrCls="search-icon" isNewIcon={true}/>
                    <div className="empty-msg-head">{S.getLocaleText("personalisedSkillsView.noSearchResult")}</div>
                    <div className="empty-msg">{S.getLocaleText("personalisedSkillsView.noMatchingMsg")}</div>
                </div>
            );
        }

        var loadingSkillsView = "";
        if (isSkillsFetching) {
            loadingSkillsView = (
                <div className="skills-loading-view text-center center-message">
                    <div className="loading-spinner"/>
                    {S.getLocaleText("categorizedSkillsView.fetchingMessage")}
                </div>
            );
        }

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

        return (               
            <div className={"My-new-Skills-Listing-View-ctr row Personalized-Skills-viewall-ctr Personalized-Skills-Listing-View-ctr {0}"}>
                    <div className="search-sort-block">
                        {this.renderSearchForm()}
                        {this.renderSortOptions()}
                    </div>

                    {showCompletionMetrics && this.renderCompletionMetricsBanner()}
                    {showRoleTile && this.renderRoleScoreTile()}

                <TabbedComponent
                    tabs={this.getTabs()}
                    ctrCls={"new-tabs-container hidden-xs"}
                    onTabSelection={this.changeViewState}
                />
                <Scrollbars className="skills-listing-scrollbar">
                    {(skills.length > 0 || this.state.selectedEnrollmentTypeFilter.length > 0) && this.renderEnrollmentFilters()}
                    <div className="skills-listing">
                        {renderSkillsListing}
                    </div>
                    {emptySkillsMessage}
                    {loadingSkillsView}
                </Scrollbars>
                {this.renderStartLearningPopup()}
                {this.renderSelectedSkillAsOverlay()}
                {this.state.showJourneyUpdateInfo && this.renderJourneyUpdatesTooltip()}
                {this.props.user.isLxpGrowthClient() && this.renderInterestBasedSkillAssessmentView()}
                {
                    this.state.showAddSkillView &&
                    <SkilltronUI.view.skills.AllPersonalizedSkillsView
                        user={this.props.user}
                        ctrCls="v-span-viewport-below-top-bar gr-full-width"
                        userContext={this.props.userContext}
                        key={this.props.userContext}
                        loadAsOverlay={true}
                        onBack={this.toggleAddSkillView}
                    />
                }
                {renderAssessment}
            </div>
        );
    },

    renderSelectedSkillAsOverlay: function () {
        if (this.state.showSelectedSkillAsOverlay) {
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"personalized-skill-details-overlay"}>
                    <AppButton buttonIconCls="corp-close-icon"
                               buttonCls="close-btn"
                               buttonIconCtrCls="corp-close-icon"
                               isNewIcon={true}
                               clickHandler={this.hideSkillOverlay}/>
                    <SkilltronUI.view.corporate.PersonalizedSkillDetailsPageView
                        user={this.props.user}
                        userContext={this.props.userContext}
                        skillId={this.state.skillToOpen}
                        currentProficiencyLevel={this.state.selectedSkillProficiencyLevel}
                        skillDetailViewState={2}
                        tabViewState={this.state.tabID}
                        hideNavBar={true}
                        canChangeTabUrl={false}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
    },

    openSkillOverlay: function (skillId,tabID =1) {
        this.setState({
            showSelectedSkillAsOverlay: true,
            skillToOpen: skillId,
            tabID:tabID,
            selectedSkillProficiencyLevel: this.state.skills?.find((skill) => skill.skillId === skillId)?.competencyLevel
        });
    },

    hideSkillOverlay: function () {
        this.setState({
            showSelectedSkillAsOverlay: false,
            skillToOpen: null,
            selectedSkillProficiencyLevel:0
        });
    },

    renderEnrollmentFilters: function () {
        var selectedProgramCategory = this.state.programCategories.find(function (category) {
            return category.programCategoryId === this.state.viewState;
        }, this);
        var isSkillsFetching = selectedProgramCategory.isSkillsLoading;
        if (isSkillsFetching) {
            return "";
        }
        var me = this;
        var filtersBasedOnType = [
            {
                value: this.enrollmentTypes.ROLE_BASED_SKILL,
                label: S.getLocaleText("personalisedSkillsView.roleBasedSkillLabel"),
                isSelected: this.state.selectedEnrollmentTypeFilter.includes(this.enrollmentTypes.ROLE_BASED_SKILL)
            },
            {
                value: this.enrollmentTypes.INTEREST_BASED_SKILL,
                label: S.getLocaleText("personalisedSkillsView.interestBasedSkillLabel"),
                isSelected: this.state.selectedEnrollmentTypeFilter.includes(this.enrollmentTypes.INTEREST_BASED_SKILL)
            }
        ];

        if(!!this.props.user.getCareerProgressionConfiguration()?.isEnabled) {
            filtersBasedOnType.push({
                value: this.enrollmentTypes.CAREER_BASED_SKILL,
                label: S.getLocaleText("personalisedSkillsView.careerBasedSkillLabel"),
                isSelected: this.state.selectedEnrollmentTypeFilter.includes(this.enrollmentTypes.CAREER_BASED_SKILL)
            });
        }

        var renderTypeFilters = filtersBasedOnType.map(function (filterOpt) {
            return (
                <div
                    key={filterOpt.value}
                    className={"type-filter-item {0}".format(filterOpt.isSelected ? "selected" : "")}
                    onClick={me.onEnrollmentFilterTypeClick.bind(null, filterOpt.value)}
                >
                    {filterOpt.label}
                </div>
            );
        });
        return (
            <div className="type-filter-container">
                {renderTypeFilters}
            </div>
        );
    },

    onEnrollmentFilterTypeClick: function (selectedEnrollmentType) {
        var selectedEnrollmentTypeFilter = this.state.selectedEnrollmentTypeFilter;
        if (selectedEnrollmentTypeFilter.includes(selectedEnrollmentType)) {
            selectedEnrollmentTypeFilter = selectedEnrollmentTypeFilter.filter(function (enrollmentType) {
                return enrollmentType !== selectedEnrollmentType;
            });
        } else {
            selectedEnrollmentTypeFilter.push(selectedEnrollmentType);
        }

        this.setState({
            selectedEnrollmentTypeFilter: selectedEnrollmentTypeFilter
        });
    },

    renderSearchForm: function () {
        var renderClearIcon = "";
        if (this.state.inputSearchtext) {
            renderClearIcon = (
                <div
                    className={"clear-search"}
                    onClick={this.clearSearch}>
                    <AppIcon
                        isNewIcon={true}
                        iconCls="corp-close-icon"
                    />
                </div>
            );
        }
        return (
            <div className="skill-search-container">
                <form
                    onSubmit={this.triggerSearch}
                    className={"search-form"}>
                    <div className={"search-container"}>
                        <AppIcon ctrCls="search-icon" iconCls={"learner-search-icon"}/>
                        <input
                            type="text"
                            placeholder={S.getLocaleText("personalisedSkillsView.searchPlaceholderText")}
                            className={"search-input"}
                            onChange={this.setSearchText}
                            value={this.state.inputSearchtext}
                        />
                        {renderClearIcon}
                    </div>
                </form>
            </div>
        );
    },

    setSearchText: function (e) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        if (!isLoading) {
            var value = e.currentTarget.value;
            this.setState({
                inputSearchtext: value
            });
        }
    },

    triggerSearch: function (e) {
        e.preventDefault();
        e.stopPropagation();
        var isValidSearch = this.state.inputSearchtext !== this.state.searchText || (this.state.inputSearchtext && this.state.inputSearchtext.length > 0);
        if (isValidSearch) {
            var me = this, programCategories = this.state.programCategories;
            programCategories.forEach(function(programCategory) {
                programCategory.skillsCount = null;
                programCategory.isSkillsLoading = true;
            });
            this.setState({
                isLoading: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                programCategories: programCategories,
                searchText: this.state.inputSearchtext,
                isSearchPerformed: this.state.inputSearchtext ? false : true
            }, function() {
                me.getAllProgramCategories(false);
            });
        }
    },

    clearSearch: function (e) {
        e.preventDefault();
        e.stopPropagation();
        var me = this, programCategories = this.state.programCategories;
        programCategories.forEach(function(programCategory) {
            programCategory.skillsCount = null;
            programCategory.isSkillsLoading = true;
        });
        this.setState({
            searchText: "",
            inputSearchtext: "",
            isSearchPerformed: true,
            programCategories: programCategories
        }, function() {
            me.getAllProgramCategories(false);
        })
    },

    renderSortOptions: function () {
        var tooltipTitle = this.state.sortOrder === this.sortOrder.ASC
                ? S.getLocaleText("personalisedSkillsView.skillNameDesc")
                : S.getLocaleText("personalisedSkillsView.skillNameAsc"),
            sortValue = this.state.sortOrder === this.sortOrder.ASC
                ? this.sortOrder.DESC
                : this.sortOrder.ASC;
        return (
            <div className={"options-button-container corp-template-options-container Select skill-sort-wrapper"}
                 onClick={this.triggerSort.bind(null, sortValue)}>
                <div className={"Select-control"}>
                    <AppIcon isNewIcon={true} iconCls={"icon-sort"} ctrCls={"sort-cls"}/>
                    <div className="sort-tooltip">
                        {tooltipTitle}
                    </div>
                </div>
            </div>
        )
    },

    triggerSort: function (selectedSortValue) {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        if (!isLoading) {
            this.setState({
                sortOrder: selectedSortValue
            });
        }
    },

    changeViewState: function (tabIndex, viewState) {
        var selectedProgramCategory = this.state.programCategories.find(function (programCategory) {
            return programCategory.programCategoryId === viewState;
        });
        var isSkillsAvailable = true;
        if (!selectedProgramCategory.skills) {
            isSkillsAvailable = false
        }
        var me = this, stateManager = this.state.stateManager;
        stateManager[this.state.viewState] = {
            sortOrder: this.state.sortOrder,
            selectedEnrollmentTypeFilter: this.state.selectedEnrollmentTypeFilter
        }

        var availableState = stateManager[viewState], sortOrder = this.sortOrder.ASC, selectedEnrollmentTypeFilter = [];
        if (availableState) {
            sortOrder = availableState.sortOrder;
            selectedEnrollmentTypeFilter = availableState.selectedEnrollmentTypeFilter;
        }

        this.setState({
            viewState: viewState,
            sortOrder: sortOrder,
            stateManager: stateManager,
            selectedEnrollmentTypeFilter: selectedEnrollmentTypeFilter
        }, function () {
            !isSkillsAvailable && me.getSkillsForLearner(selectedProgramCategory.programCategoryId);
        });
    },

    getSkillsToShow: function () {
        var me = this;
        //get skills for selected tab
        var selectedProgramCategory = this.state.programCategories.find(function (programCategory) {
            return programCategory.programCategoryId === this.state.viewState;
        }, this);

        var skillsToShow = selectedProgramCategory.skills || [];

        //handle search
        if (this.state.searchText.length > 0) {
            skillsToShow = skillsToShow.filter(function (skill) {
                return skill.name.toLowerCase().includes(this.state.searchText.toLowerCase());
            }, this);
        }

        //handle enrollmentFilter change
        if (this.state.selectedEnrollmentTypeFilter.length > 0) {
            skillsToShow = skillsToShow.filter(function (skill) {
                return this.state.selectedEnrollmentTypeFilter.includes(skill.enrollmentType);
            }, this);
        }

        //handle sort
        skillsToShow = skillsToShow.sort(function (skillItem1, skillItem2) {
            var firstValue = '';
            var nextValue = '';

            if (me.state.sortOrder === me.sortOrder.ASC) {
                firstValue = skillItem1.name.toLowerCase();
                nextValue = skillItem2.name.toLowerCase();
            } else {
                firstValue = skillItem2.name.toLowerCase();
                nextValue = skillItem1.name.toLowerCase();
            }
            if (firstValue < nextValue) {
                return -1;
            }
            if (firstValue > nextValue) {
                return 1;
            }
            // names must be equal
            return 0;
        });
        skillsToShow.sort(function (s1, s2) {
            return s2.isSkillPinned - s1.isSkillPinned
        })
        return skillsToShow;
    },

    getTabs: function () {
        //getting tabs to render
        var me = this;
        var tabs = this.state.programCategories.map(function (category, index) {
            return {
                name: category.programCategoryName,
                data: category.programCategoryId,
                ctrCls: "",
                active: this.state.viewState === category.programCategoryId,
                count: me.state.searchText && me.state.searchText.length > 0
                        && category.skillsCount > 0
                            ? category.skillsCount
                            : null
            }
        }, this);

        return tabs;
    },

    renderAddSkillTile: function () {
        var me = this;
        return (
            <div className={"personalised-skill-item col-md-4"}
                 key={new Date().valueOf()}
                 onClick={function() { me.toggleAddSkillView(false) }}
            >
                <div className={"add-skill"}>
                    <div className={"add-button"}>
                        <AppIcon iconCls="add-icon" ctrCls={"add-icon"} isNewIcon/>
                    </div>
                    <div className={"add-text"}>
                        {S.getLocaleText("personalisedSkillsView.addSkillLabel")}
                    </div>
                </div>
            </div>
        );
    },

    renderskillCards: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var toRender = this.state.skills.map(function (skill, index) {
            if (skill.skillId === -1 && skill.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.USER_ADDED_SKILL) {
                return (this.renderAddSkillTile());
            }
            return (
                <div className={"{0} {1}".format(!!this.state.showFlipAnimation ? "flip-card" : "" , this.state.skillsCopy.length > 0 && (skill.skillId !== this.state.skillsCopy[index].skillId || skill.enrollmentType !== this.state.skillsCopy[index].enrollmentType) ? "rotate" : "")}>
                    <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                        key={skill.skillId + skill.enrollmentType}
                        ctrCls={"card-front {0}".format(this.state.skillsCopy.length > 0 && (skill.skillId !== this.state.skillsCopy[index].skillId || skill.enrollmentType !== this.state.skillsCopy[index].enrollmentType) ? "glow" : "")}
                        skill={skill}
                        user={this.props.user}
                        isLoading={isLoading}
                        toShowSkillDetails={true}
                        isManagerAssigned={this.state.isManagerAssigned}
                        showStartLearningView={this.showStartLearningView}
                        updateSkill={this.updateSkill}
                        canShowPinning={true}
                        isFullScreenView={this.props.isFullScreen}
                        handleJourneyUpdates={this.handleJourneyUpdates}
                        setSystemGeneratedJourneys={this.setSystemGeneratedJourneys}
                        systemGeneratedJourneys={this.state.systemGeneratedJourneys}
                        openInterestBasedAssessment={this.navigateToInterestBasedSkillAssessmentsPage}
                    />
                    {
                        !!this.state.showFlipAnimation && this.state.skillsCopy.length > 0 &&
                        <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                            key={"career"+this.state.skillsCopy[index].skillId}
                            ctrCls="card-back"
                            skill={this.state.skillsCopy[index]}
                            user={this.props.user}
                            isLoading={isLoading}
                            toShowSkillDetails={false}
                            showStartLearningView={this.showStartLearningView}
                            canShowPinning={true}
                            isFullScreenView={this.props.isFullScreen}
                        />
                    }
                 </div>
            );
        }, this);

        var showRoleTile = this.props.user.isLxpProClient()
            && this.state.roleDetails
            && this.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile;
        var showCompletionMetrics = this.props.user.isLxpGrowthClient() 
            && this.props.user.isSkillAssessmentsEnabled()
            && this.state.showCompletionMetricsTile
            && this.state.completionMetricsDetails;

        return (
            <div className={`Personalized-Skills-Listing-View ${showRoleTile || showCompletionMetrics ? "role-tile-hide-horizontal-arrow" : ""}`}>
                {showRoleTile && <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                    roleDetails={this.state.roleDetails}
                    isRoleScoreTile={true}
                    user={this.props.user}
                    isLoading={false}
                    skill={new Skilltron.model.Skill({})}
                    onSKillSelect={this.openSkillOverlay}
                    handleCareerAdvancement={this.handleCareerAdvancement}
                />}
                {showCompletionMetrics && <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                    completionMetricsDetails={this.state.completionMetricsDetails}
                    isCompletionMetricsTile={true}
                    user={this.props.user}
                    isLoading={false}
                    skill={new Skilltron.model.Skill({})}
                />}
                <SkilltronUI.util.HorizontalScroller
                    key={"personalized-skill-widget"}
                    isLoading={this.state.isLoading}>
                    <ul className={"skills"}>
                        {toRender}
                    </ul>
                </SkilltronUI.util.HorizontalScroller>
                {this.checkAndRenderCareerAdvancementCompletionPopup()}
            </div>
        );
    },

    showStartLearningView: function (skillId, name) {
        this.setState({
            toShowStartLearningView: true,
            openedSkill: {
                skillId: skillId || 0,
                name: name || ""
            }
        });
    },

    handleCareerAdvancement: function(e) {
        const status = this.state?.roleDetails?.careerProgressionStatus;
        const statusTypes = SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes;
        e.stopPropagation();
        switch(status)
        {
            case statusTypes.APPROVED:
                this.getCareerProgressionSkills();
                break;
            case statusTypes.REJECTED:
                Skilltron.app.AppHelper.navigateToUrl(`/l/careeradvancement/1/0`);
                break;
            case statusTypes.COMPLETED:
                Skilltron.app.AppHelper.navigateToUrl(`/l/careeradvancement/2/0`);
                break;
            default:
                Skilltron.app.AppHelper.navigateToUrl(`/l/careeradvancement/1/0`);
        }
    },

    getCareerProgressionSkills: function() {
        this.setState({ showCareerAdvancementCompletionloader: true });
        var me = this;
        var getCareerProgressionSkills = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/career-progression/complete"),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.PUT,
            excludeCredentials: true,
            callback: function (responseText) {
                const response = JSON.parse(responseText);
                const roleDetails = me.state.roleDetails;
                roleDetails.careerProgressionStatus = SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes.COMPLETED;
                me.setState({
                    careerSkills: response.skills?.map(skillData => new Skilltron.model.Skill(skillData)),
                    managerComments: response.managerComments,
                    targetRoleName: response.targetRoleName,
                    showCareerAdvancementCompletionPopup: true,
                    showCareerAdvancementCompletionloader: false,
                    roleDetails: roleDetails
                });
            }
        });
        getCareerProgressionSkills.submitRequest();
    },

    checkAndRenderCareerAdvancementCompletionPopup: function() {
        if(!this.state.showCareerAdvancementCompletionPopup && !this.state.showCareerAdvancementCompletionloader) {
            return "";
        }

        if(this.state.showCareerAdvancementCompletionloader) {
            return (
                <div className="career-advancement-overlay full-app-overlay" onClick={function(e){ e.stopPropagation(); }}>
                    <div className="loading-spinner"/>
                    {S.getLocaleText("common.loading")}
                </div>
            );
        }

        return (
            <div className="career-advancement-overlay full-app-overlay">
                <div className="career-advancement-completion-wrapper">
                    <Scrollbars>
                        <div className="header">
                            {S.getLocaleText("personalisedSkillsView.careerAdvancement.heading")}
                        </div>
                        <div className="user-approved-msg-container">
                            <div className="user-approved-msg-wrapper">
                                <SkilltronUI.util.SlickImage
                                    ctrCls="user-approved-image"
                                    imageUrl={"Images/skills/personalized-skills/complete-career-advancement.png"}
                                />
                                <div className="user-msg-wrapper">
                                    <div className="title-1">
                                        {S.getLocaleText("personalisedSkillsView.careerAdvancement.primaryTitle1").format(this.state.targetRoleName)}
                                        <span>{S.getLocaleText("personalisedSkillsView.careerAdvancement.primaryTitle2")}</span>
                                    </div>
                                    <div className="title-2">
                                        {S.getLocaleText("personalisedSkillsView.careerAdvancement.secondaryTitle")}
                                    </div>
                                </div>
                            </div>
                        </div>
                        <div className="manager-remarks-wrapper">
                            <div className="manager-heading">
                                {S.getLocaleText("personalisedSkillsView.careerAdvancement.managerRemarks")}
                            </div>
                            <div className="manager-msg">
                                {this.state.managerComments}
                            </div>
                        </div>
                        {
                            this.state.careerSkills.length > 0 &&
                            <div className="skills-container">
                                {/* <div className="heading">
                                    {S.getLocaleText("personalisedSkillsView.careerAdvancement.skillsAddedText")}
                                </div> */}
                                <div className="info-content">
                                    <AppIcon
                                        ctrCls={"info-icon"}
                                        iconCls={"icon-info-toast"}
                                        isNewIcon={true}
                                    />
                                    <span>{S.getLocaleText("personalisedSkillsView.careerAdvancement.skillsPinnedText")}</span>
                                </div>
                                <div className="skills-wrapper">
                                    {
                                        this.state.careerSkills.map(skill => (
                                            <SkilltronUI.view.corporate.skills.PersonalizedSkillItem
                                                key={skill.skillId}
                                                skill={skill}
                                                user={this.props.user}
                                                isLoading={false}
                                                onSkillPin={this.updateCareerSkillPin}
                                                toShowSkillDetails={false}
                                                showStartLearningView={this.showStartLearningView}
                                                updateSkill={this.updateSkill}
                                                canShowPinning={true}
                                                setSystemGeneratedJourneys={this.setSystemGeneratedJourneys}
                                                systemGeneratedJourneys={this.state.systemGeneratedJourneys}
                                            />
                                        ))
                                    }
                                </div>
                            </div>
                        }
                        <div className="footer">
                            <div className="info-wrapper">
                                <AppIcon
                                    ctrCls={"info-icon"}
                                    iconCls={"icon-info-toast"}
                                    isNewIcon={true}
                                />
                                <div>
                                    {S.getLocaleText("personalisedSkillsView.careerAdvancement.viewAllText1")}
                                    <span className="bold">{S.getLocaleText("common.viewAllButton")}</span>
                                    {S.getLocaleText("personalisedSkillsView.careerAdvancement.viewAllText2")}
                                </div>
                            </div>
                            <AppButton
                                buttonCls="secondary-button career-advancement-close"
                                buttonIconCls=""
                                buttonLabel={S.getLocaleText("common.closeButton")}
                                clickHandler={this.handleCareerAdvancementPopupClose}
                            />
                        </div>
                    </Scrollbars>
                    {/* <AppButton buttonIconCls="corp-close-icon"
                        buttonCls="close-btn"
                        buttonIconCtrCls="corp-close-icon"
                        isNewIcon={true}
                        clickHandler={this.handleCareerAdvancementPopupClose}
                    /> */}
                </div>
            </div>
        );
    },

    handleCareerAdvancementPopupClose:function () {
        var skillsToReplace = this.state.careerSkills.sort((a, b) => Number(b.isSkillPinned) - Number(a.isSkillPinned)).slice(0, 2);
        var replacedSkillIds = [];
        var enrollmentTypes = this.enrollmentTypes;
        var skillsCopy = JSON.parse(JSON.stringify(this.state.skills)).map(skill => new Skilltron.model.Skill(skill));
        var newSkills = JSON.parse(JSON.stringify(this.state.skills)).map(skill => new Skilltron.model.Skill(skill));

        skillsToReplace.forEach(skill => {
            var idx = newSkills.findIndex(s => skill.skillId === s.skillId);
            if(idx >= 0)
            {
                replacedSkillIds.push(skill.skillId);
                Object.assign(newSkills[idx],skill);
            }
        });

        newSkills = newSkills.reverse().map(skill => {
            if(!skillsToReplace.includes(skill))
            {
                if(!skill.isSkillPinned && ( skill.enrollmentType === enrollmentTypes.ROLE_BASED_SKILL || skill.enrollmentType === enrollmentTypes.INTEREST_BASED_SKILL) ) {
                    var careerSkill = skillsToReplace.find(s => !replacedSkillIds.includes(s.skillId));
                    if(careerSkill) {
                        replacedSkillIds.push(careerSkill.skillId);
                        return careerSkill;
                    } else {
                        return skill;
                    }
                } else {
                    return skill;
                }
            } else {
                return skill;
            }
        }).reverse();

        newSkills = newSkills.reverse().map(skill => {
            if(!skillsToReplace.includes(skill))
            {
                if(skill.isSkillPinned && ( skill.enrollmentType === enrollmentTypes.ROLE_BASED_SKILL || skill.enrollmentType === enrollmentTypes.INTEREST_BASED_SKILL) ) {
                    var careerSkill = skillsToReplace.find(s => s.isSkillPinned && !replacedSkillIds.includes(s.skillId));
                    if(careerSkill) {
                        replacedSkillIds.push(careerSkill.skillId);
                        return careerSkill;
                    } else {
                        return skill;
                    }
                } else {
                    return skill;
                }
            } else {
                return skill;
            }
        }).reverse();

        if(replacedSkillIds.length !== skillsToReplace.length && newSkills.length < 5) {
            newSkills.unshift(...skillsToReplace.filter(s => !replacedSkillIds.includes(s.skillId)).slice(0, 5 - newSkills.length));
            skillsCopy.unshift(...skillsToReplace.filter(s => !replacedSkillIds.includes(s.skillId)).slice(0, 5 - newSkills.length));
        }

        var me = this;

        Skilltron.app.StaticDataHelper.updateCacheForPersonalisedSkills({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "MyPersonalisedSkillsListing",
            dbPointer:  me.props.user.dbPointer,
            includeAssessmentDetails: me.props.user.isLxpProClient(),
            excludeNonDisprzSkills: !!me.props.user.getPersonalisedSkillsWidgetConfig()?.excludeNonDisprzSkills,
            includeUserRoleInfo: me.props.user.isLxpProClient() && !!me.props.user.getPersonalisedSkillsWidgetConfig()?.showRoleTile
        }, { skills: newSkills, roleDetails: me.state.roleDetails} );

        this.setState({
            showCareerAdvancementCompletionPopup: false,
            skills: newSkills,
            skillsCopy: skillsCopy,
        }, function () {
            setTimeout(() => {
                me.setState({showFlipAnimation: true});
            }, 300);
        });
    },

    hideStartLearningView: function () {
        this.setState({
            toShowStartLearningView: false,
            openedSkillId: 0
        });
    },

    isUserAddedSkill: function () {
        var userAddedSkillIndex = this.state.skills.findIndex(function (skill) {
            return skill.enrollmentType === Skilltron.model.Skill.EnrollmentTypes.USER_ADDED_SKILL && skill.skillId === -1;       //user added enrolement Type
        });

        return userAddedSkillIndex === -1;
    },

    renderStartLearningPopup: function () {
        if (this.state.toShowStartLearningView) {
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay personalized-skill-module-listing-ctr"}
                                                   key={"module-listing"}>
                    <div className={"module-listing-ctr"}>
                        <div className={"header-ctr"}>
                            <div className="artefact-header">
                                {S.getLocaleText("personalisedSkillsView.moduleHeadingLabel")}
                                <span className="header-bold">{this.state.openedSkill.name}</span>
                            </div>
                            <AppButton buttonIconCls="corp-close-icon"
                                       buttonCls="close-btn"
                                       buttonIconCtrCls="corp-close-icon"
                                       isNewIcon={true}
                                       clickHandler={this.hideStartLearningView}/>
                        </div>
                        <SkilltronUI.view.corporate.ListingViewPersonalizedSkillDetails
                            ctrCls="v-span-viewport-below-top-bar gr-full-width"
                            user={this.props.user}
                            userContext={this.props.userContext}
                            searchText={""}
                            skillId={this.state.openedSkill.skillId}
                            onSearchPerformed={this.onSearchPerformed}
                            tabViewState={2}
                            canShowInfoView={false}
                            isLoading={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                            key={this.state.openedSkill.skillId}
                            canShowMyLearningTab={true}
                        />
                    </div>
                </SkilltronUI.util.LocalizedOverlay>
            )
        }
    },

    onSearchPerformed: function (isSearchPerformed) {
        this.setState({
            isSearchPerformed: isSearchPerformed
        });
    },

    navigateToSkill: function (skillId, name, imageUrl,proficiencyLevel) {
        if (skillId !== 0) {
            Skilltron.app.AppHelper.navigateToUrl("/personalizedSkill/{0}/1/1/{1}".format(skillId,proficiencyLevel), true);
        }
    },

    toggleAddSkillView: function (toReRender) {
        var me = this;
        this.setState({
            showAddSkillView : !this.state.showAddSkillView,
            loadingState: !this.state.showAddSkillView 
                            ? this.state.loadingState
                            : toReRender
                            ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
        }, function () {
            if(!me.state.showAddSkillView) {
                var replaceUrl = me.props.isFullScreen
                        ? "/l/landingpage/fullscreen/personalizedSkillsView"
                        : "/l/landingpage";
                Skilltron.app.AppHelper.replaceUrl(replaceUrl);

                if(toReRender) {
                    if(me.props.isFullScreen) {
                        me.getAllProgramCategories(true);
                    }
                    else {
                        me.getPersonalisedSkillsForLearner(true);
                    }
                }
            }
        });
    },

    addSkillBtn: function () {
        var me = this;
        return this.props.user.toDisplayExploreTab()
            ? (<AppButton
                clickHandler={function() { me.toggleAddSkillView(false) }}
                buttonLabel={S.getLocaleText("personalisedSkillsView.addSkillsLabel")}
                buttonCls="primary-button"
                key={"add-skill-btn"}
            />)
            : null;
    },

    navigateToInterestBasedSkillAssessmentsPage: function (e, data) {
        e.preventDefault();
        e.stopPropagation();
        this.setState({
            openInterestBasedSkillAssessment: true,
            interestBasedAssessmentData: data
        })
    },

    closeInterestBasedSkillAssessmentsPage: function (e) {
        this.setState({
            openInterestBasedSkillAssessment: false,
            interestBasedAssessmentData: null
        })
    },

    updateSkillDetails: function ({skillId, competencyLevel}) {
        this.setState({
            skills: this.state.skills.map(skill => {
                if (skill.skillId === skillId) {
                    skill.status = 1;
                    skill.competencyLevel = competencyLevel;
                }
                return skill;
            })
        })
    },

    renderInterestBasedSkillAssessmentView: function () {
        const {user, userContext} = this.props;
        if (this.state.openInterestBasedSkillAssessment) {
            return (
                <LxpSkillsWebExternalPageView
                    user={user}
                    userContext={userContext}
                    postMessage={this.state.interestBasedAssessmentData}
                    onCloseIframe={this.closeInterestBasedSkillAssessmentsPage}
                    updateInterestBasedSkill={this.updateSkillDetails}
                    routeToLoad={LxpSkillsWebExternalPageView.MFERouteTypes.INTEREST_BASED_SKILL_ASSESSMENT}
                />
            )
        }
    },

    updateSkill: function (newSkillDetails, toRefreshWidget, systemGeneratedJourneys = {},journeyUpdatesExists = false) {
        var personalisedSkills = this.state.skills, me = this, viewAllSkills = this.state.programCategories;
        if(this.props.isFullScreen) {
            var selectedProgramCategoryTab = viewAllSkills.find(function(programCategory){
                return programCategory.programCategoryId === me.state.viewState;
            });
            selectedProgramCategoryTab.skills.forEach(function(skill){
                if(skill.skillId === newSkillDetails.skillId)
                {
                    Object.assign(skill,newSkillDetails);
                }
            });
        } else {
            personalisedSkills.forEach(function(skill){
                if(skill.skillId === newSkillDetails.skillId)
                {
                    Object.assign(skill,newSkillDetails);
                }
            });
        }

        this.setState({
            skills: personalisedSkills,
            programCategories: viewAllSkills,
            loadingState: !!toRefreshWidget
                ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        }, function () {
            if (!!toRefreshWidget) {
                me.getPersonalisedSkillsForLearner(true);
            }

            if(systemGeneratedJourneys?.checkedForSystemJourneys){
                //setting data to session storage as storing it as a state won't work after redirection
                sessionStorage.setItem('systemGeneratedJourneys',JSON.stringify(systemGeneratedJourneys));
                sessionStorage.setItem('journeyUpdatesExists',journeyUpdatesExists);
                this.redirectOrShowTooltip(systemGeneratedJourneys?.journeyData, this.state.isJourneyWidgetRendered || this.props.isFullScreen, journeyUpdatesExists)
            }
        });

    },

    redirectOrShowTooltip : function (systemJourneys,isJourneyWidgetRendered = false,journeyUpdatesExists) {
            if ( isJourneyWidgetRendered && systemJourneys ) {
                if (systemJourneys?.length === 1 && !journeyUpdatesExists) {
                    this.handleJourneyUpdates(true);
                } else if (systemJourneys?.length > 1 || journeyUpdatesExists) {
                    this.handleJourneyUpdates(false);
                }
            }
    },

    setJourneyRenderedState : function ( isComponentRendered = false ) {
        var systemJourneys , journeyUpdatesExists;
       try{
          systemJourneys = JSON.parse(sessionStorage.getItem('systemGeneratedJourneys'))
          journeyUpdatesExists = JSON.parse(sessionStorage.getItem('journeyUpdatesExists')) || false
       }
       catch {
          systemJourneys = {}
          journeyUpdatesExists = false
       }
       this.setState({
         isJourneyWidgetRendered : isComponentRendered
       }, function () {
        if(systemJourneys?.checkedForSystemJourneys){
            this.handleJourneyUpdates(true)
        }
       })
    },

    scrollUntilInView : function (widgetToScroll) {
        const intervalId = setInterval(() => {
            const flag = Skilltron.app.AppHelper.isComponentInView(widgetToScroll);
            if (flag) {
                clearInterval(intervalId);
                return;
            }
            Skilltron.app.AppHelper.autoScrollToWidget(widgetToScroll);
        }, 1000); 
    },

    handleJourneyUpdates : function (redirectToJourney) { 
        if(redirectToJourney) {
            if(this.props.isFullScreen){
                Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
            }
            else {
            const widgetToScroll = document.getElementById("developmentPlan");
            this.scrollUntilInView(widgetToScroll);
            Heuristix.appEvents.fire(
                "corporateflow:learnerWidgetInView",
                "developmentPlan",
                true
            );
            }
        }
        else {
            this.setState({
                showJourneyUpdateInfo: true
            })
        }
        var systemJourneys = JSON.parse(sessionStorage.getItem('systemGeneratedJourneys')) || null
        if(systemJourneys?.checkedForSystemJourneys){
            systemJourneys['checkedForSystemJourneys'] = !(redirectToJourney && !this.props.isFullScreen)
        }
        sessionStorage.setItem('systemGeneratedJourneys',JSON.stringify(systemJourneys))
    },

    setTabCategoryInSession: function() {
        window.sessionStorage.setItem("ps_ViewAllTabCategoryStorage", this.state.viewState);
    },

    getTabCategoryFromSession: function() {
        return window.sessionStorage.getItem("ps_ViewAllTabCategoryStorage");
    },

    removeTabCategoryFromSession: function() {
        window.sessionStorage.removeItem("ps_ViewAllTabCategoryStorage");
    },

    sortOrder: {
        ASC: "asc",
        DESC: "desc"
    },

    enrollmentTypes: {
        ROLE_BASED_SKILL: 1,
        INTEREST_BASED_SKILL: 2,
        CAREER_BASED_SKILL: 3
    }

});


SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView = withUniqueId(PersonalizedSkillsListingView, "personalizeds-skills-listing-view")
const CareerAdvancementStatusTypes = {
    REQUESTED: 1,
    APPROVED: 2,
    REJECTED: 3,
    COMPLETED: 4
};

SkilltronUI.view.corporate.skills.PersonalizedSkillsListingView.CareerAdvancementStatusTypes = CareerAdvancementStatusTypes;
