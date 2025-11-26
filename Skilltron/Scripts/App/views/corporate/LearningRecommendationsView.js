import Toast from "../../components/Toast";
import { getArtifactDetail } from "../../helpers/ArtifactHelper";
import NSFWReportTypes from "../../model/enum/NSFWReportTypes";
import {SearchVersions} from '../../model/enum/SearchVersions'
import DisprzChip from "../../components/disprz-components/DisprzChip/DisprzChip";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import { cloneDeep } from "lodash";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const LearningRecommendationsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        onEnrollment: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isFullScreen: false,
            onEnrollment: Utils.emptyFn
        }
    },

    getInitialState: function () {
        var recommendationWidgetConfig = this.props.user.getRecommendationsWidgetConfig();
        return {
            modules: [],
            activeModuleIndex: 0,
            fetched: false,
            artifactModuleId: null,
            selectedArtifact: null,
            artifactViewSource: Skilltron.model.Artifact.ViewSource.RECOMMENDATION,
            recommendedModules: [],
            recommendedArtifacts: [],
            recommendedArtifactResult: {},
            isFetched: false,
            isSkillAssessmentTaken : false,
            udfIdForRecommendation: null,
            recommendationCategories: JSON.parse(this.props.user.getLearnerLandingPageConfiguration().recommendationCategories),
            defaultCategory: recommendationWidgetConfig ? recommendationWidgetConfig.defaultCategory : 0,
            currentCategory: null,
            udfFieldValue: null,
            isLoading: false,
            searchText: "",
            isSearchInProgress: false,
            userCategoryData: {},
            canShowRolebasedSkillFilter: false,
            availableSkillEnrollmentTypes: [],
            selectedEnrollmentTypeFilters: {},
            showToast: false
        };
    },

    getMergedList: function () {
        var modulesFromProps = this.state.recommendedModules;
        var artifacts = (this.state.recommendedArtifacts || []).map(Skilltron.model.ArtifactModule.getArtifactModuleData);
        var modelledModules = modulesFromProps.map(function (module) {
            return new Skilltron.model.skill.SkillModule(module);
        });
        var mergedList = [];
        var j = 0;
        for (var i = 0; i < artifacts.length; i += 2, j++) {
            if (modelledModules[j]) {
                mergedList = mergedList.concat(modelledModules[j]);
            }
            mergedList = mergedList.concat(artifacts.slice(i, i + 2));
        }
        if (modelledModules[j]) {
            mergedList = mergedList.concat(modelledModules.slice(j));
        }
        if(this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS){
            mergedList = mergedList.slice().sort(function(a, b) {
                    const dateA = new Date(a.publishDate || a.publishedOn || 0);
                    const dateB = new Date(b.publishDate || b.publishedOn || 0);
                    return dateB - dateA;
            });
         }
         if(this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_UDF || this.state.currentCategory===Skilltron.model.RecommendationCategories.BASED_ON_SKILLS){
            mergedList = mergedList.slice().sort(function(a, b) {
                return b.enrolledUsers-a.enrolledUsers;
            }); 
         }
        return mergedList;
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        Skilltron.app.AppHelper.bind("corporateflow:refreshRecommendations", this.refreshRecommendations, this);
        Skilltron.app.AppHelper.bind('corporateflow:onNSFWContentReport', this.refreshRecommendations, this);
        if (this.props.isFullScreen) {
            this.onWidgetInView("learningRecommendations");
        }
        window.addEventListener("on-search", this.newSearch)
        window.addEventListener("open-module",this.goToContent);

        if(this.props.isDashboardView){
            this.onWidgetInView("learningRecommendations");
        }
    },

    refreshRecommendations : function () {
        this.setState({
            userCategoryData : {}
        }, () => {
            if(this.state.currentCategory > 0){
                this.getRecommendationAsPerCetgory(false,true)
            }
        })
    },

    recommendationConfigData: function () {
        var recommendationCategories = this.state.recommendationCategories;
        var udfRecommendation = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
        });
        var udfId = udfRecommendation?.udfId ?? 0;
        var defaultFieldIds = [udfId];

        var me = this;
        if (!udfRecommendation) {
            recommendationCategories.findAndRemove(function (item) {
                return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
            });
        }

        var managerRecommendations = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
        });

        if (!managerRecommendations) {
            recommendationCategories.findAndRemove(function (item) {
                return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
            })
        }

        var hasBasedOnSkillCategory = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILLS
        });

        var hasBasedOnSkillGap = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
        });

        this.setState({
            recommendationCategories: recommendationCategories
        });

        if (!udfRecommendation && !managerRecommendations && !hasBasedOnSkillCategory) {
            this.getAndSetRandomCategory();
            return;
        }

        const emptyPromise = defaultResponse => new Promise((res, rej) => { res(defaultResponse) });
        const promiseWrapper = ([promise, type]) => new Promise((res, rej) => { promise.then(response => res([response, type])) })
        var promises = [
            [udfRecommendation ? this.getUdfRecommendationPromise(defaultFieldIds) : emptyPromise(null), this.ApiTypes.UDF_RECOMMENDATIONS],
            [managerRecommendations ? this.checkIfManagerHasLearnerContextPromise() : emptyPromise(null), this.ApiTypes.MANAGER_RECOMMENDATIONS],
            [hasBasedOnSkillGap ? this.checkRoleBasedSkillExistsForUserPromise() : emptyPromise(null), this.ApiTypes.ROLEBASED_SKILL_EXISTS_CHECK],
            [hasBasedOnSkillCategory  ? this.checkSkillRolebasedSkillContentExistsPromise() : emptyPromise(null), this.ApiTypes.ROLEBASED_SKILL_CONTENT_AVAILABLE_CHECK],
        ].map(promiseWrapper);

        const filterOutNull = a => a !== null;

        Promise.all(promises).then(resolvedPromises => {
            const resultsMap = resolvedPromises.reduce((res, curr) => ({...res, [curr[1]]: curr[0]}), {});
            const results = [
                resultsMap[this.ApiTypes.UDF_RECOMMENDATIONS],
                resultsMap[this.ApiTypes.MANAGER_RECOMMENDATIONS],
                resultsMap[this.ApiTypes.ROLEBASED_SKILL_EXISTS_CHECK],
                resultsMap[this.ApiTypes.ROLEBASED_SKILL_CONTENT_AVAILABLE_CHECK]
            ].filter(filterOutNull);
            const canShowRolebasedSkillFilter = !!resultsMap[this.ApiTypes.ROLEBASED_SKILL_CONTENT_AVAILABLE_CHECK];
            me.setState({
                canShowRolebasedSkillFilter: canShowRolebasedSkillFilter,
                availableSkillEnrollmentTypes: [
                    ...canShowRolebasedSkillFilter ? [Skilltron.model.Skill.EnrollmentTypes.ROLE_BASED_SKILL] : [],
                    Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL
                ],
                selectedEnrollmentTypeFilters: {
                    ...!canShowRolebasedSkillFilter ? {[Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL]: true} : {}
                }
            }, function() {
                (udfRecommendation || managerRecommendations || hasBasedOnSkillCategory) 
                    ? me.setCategoryList(results)
                    : me.getAndSetRandomCategory();
            });
        });
    },

    updateWidget: function () {
        var onRender = {
            canRemoveWidget: false,
            showViewAll: false,
            additionalItemsToRender: [this.renderEnrollmentFilters()],
            fullscreenAdditionalItems: [this.renderEnrollmentFilters()]
        };
        this.props.onRendered(onRender);
    },

    newSearch: function (e) {
        var value = e.detail.term;
        this.setState({
            searchText: value
        });
        this.triggerSearch()
    },

    goToContent: function (e) {

        var id = e.detail.id;
        if (isNaN(id)) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText(
                    "skillDetailedView.journey.fetchingDetailLabel"
                ),
            });
            getArtifactDetail(id, this.getArtifactData);
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(id));
        }
    },

    getArtifactData: function (moduleData) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.showArtifact(moduleData);
    },

    showArtifact: function (module) {
        Skilltron.app.AppHelper.openArtifact(
            module,
            Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH,
            true
        );
    },

    renderEnrollmentFilters: function () {
        if(this.state.currentCategory !== Skilltron.model.RecommendationCategories.BASED_ON_SKILLS) {
            return null;
        }
        
        const isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        const me = this;

        const skillEnrollmentTypeToTitleMap = {
            [Skilltron.model.Skill.EnrollmentTypes.ROLE_BASED_SKILL]: S.getLocaleText("corpLandPageView.recommendationsView.roleBasedSkillLabel"),
            [Skilltron.model.Skill.EnrollmentTypes.INTEREST_BASED_SKILL]: S.getLocaleText("corpLandPageView.recommendationsView.interestBasedSkillLabel")
        };

        const renderEnrollmentTypeFilter = this.state.availableSkillEnrollmentTypes.map(skillEnrollmentType => {
            const isSelected = this.state.selectedEnrollmentTypeFilters[skillEnrollmentType];
            if(this.props.isDashboardView) {
                return (
                    <div key={skillEnrollmentType} className={"recom-filter-type {0} show-loading-placeholder".format(isSelected ? "selected" : "")}>
                        <DisprzChip 
                            uniqueId={1739605335422}
                            isSelected={isSelected}
                            label={skillEnrollmentTypeToTitleMap[skillEnrollmentType]}
                            onClick={me.onEnrollmentFilterTypeClick.bind(null, skillEnrollmentType)}
                            selectionType={"multi"}
                            ctrCls={"recom-filter-item"}
                        />
                    </div>
                );
            } else {
                return (
                    <div
                        key={skillEnrollmentType}
                        className={"type-filter-item {0} show-loading-placeholder".format(isSelected ? "selected" : "")}
                        onClick={me.onEnrollmentFilterTypeClick.bind(null, skillEnrollmentType)}>
                        {skillEnrollmentTypeToTitleMap[skillEnrollmentType]}
                    </div>
                );
            }
        });

        return (
            <div className={`enrollment-type-filter-container ${isLoading ? "loading-view" : ""}`}>
                {renderEnrollmentTypeFilter}
            </div>
        );
    },

    onEnrollmentFilterTypeClick: function (selectedEnrollmentType) {
        if(this.state.isLoading || !this.state.canShowRolebasedSkillFilter) {
            return;
        }

        const selectedEnrollmentTypeFilters = {...this.state.selectedEnrollmentTypeFilters};
        selectedEnrollmentTypeFilters[selectedEnrollmentType] = !selectedEnrollmentTypeFilters[selectedEnrollmentType];

        this.setState({
            selectedEnrollmentTypeFilters: selectedEnrollmentTypeFilters
        }, function() {
            this.updateWidget();
            this.getRecommendationAsPerCetgory(false, true);
        });
    },

    getUdfRecommendationPromise: function (defaultFieldIds) {
        var me = this;
        me.logInitialTime(me.props.user, me.props.logInfo);
        return new Promise(function(resolve, reject) {
            var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/admin/getUserDefinedFieldsbyIds")
            var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(defaultFieldIds),
                callback: function (data) {
                    me.logLoadedTime({}, {serviceUrl: serviceUrl})
                    resolve({
                        categoryType: Skilltron.model.RecommendationCategories.BASED_ON_UDF,
                        data: JSON.parse(data)
                    });
                }
            });
            getUserDefinedFieldsOperation.submitRequest();
        });
    },

    checkIfManagerHasLearnerContextPromise: function () {
        var me = this;
        me.logInitialTime(me.props.user, me.props.logInfo);
        return new Promise(function(resolve, reject) {
            var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/checkIfManagerHasLearnerContext");
            var checkIfManagerExists = new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    me.logLoadedTime({}, {serviceUrl: serviceUrl})
                    resolve({
                        categoryType: Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES,
                        data: JSON.parse(data)
                    });
                }
            });
            checkIfManagerExists.submitRequest();
        });
    },

    checkSkillRolebasedSkillContentExistsPromise: function () {
        var me = this;
        me.logInitialTime(me.props.user, me.props.logInfo);
        return new Promise(function(resolve, reject) {
            var serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/recommendations/skills/rolebased/exist");
            var getSkillDetailsForReco = new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    me.logLoadedTime({}, {serviceUrl: serviceUrl})
                    resolve(JSON.parse(data));
                }
            });
            getSkillDetailsForReco.submitRequest();
        });
    },

    checkRoleBasedSkillExistsForUserPromise : function () {
        var me  = this;
        return new Promise(function(resolve, reject) 
        {
            var serviceUrl = Skilltron.app.AppHelper.getServerUrl('api/learner/recommendations/skills/rolebased');
            var checkForRolebasedSkills = new Heuristix.AjaxCaller({
                serviceUrl: serviceUrl,
                callType: Heuristix.AjaxCaller.MethodTypes.HEAD,
                callback: function (data) {
                    me.logLoadedTime({}, {serviceUrl: serviceUrl})
                    resolve({
                        categoryType: Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP,
                        data: true});
                }
            });
            checkForRolebasedSkills.submitRequest({
                errorHandler: function (status, statusText, responseText) {
    
                    if (status === 404) {
                        // No Role based skills found
                        resolve({
                            categoryType: Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP,
                            data: false});
                    }
                }.bind(this)
            });
        });
    },

    //ToDo - Whole method to be rewritten for simplification
    setCategoryList: function (results) {
        var recommendationCategories = this.state.recommendationCategories;
        if (results[0].categoryType === Skilltron.model.RecommendationCategories.BASED_ON_UDF) {
            var udfDetails = results[0].data;
            var value = null;
            if (udfDetails.length > 0) {
                var udfId = udfDetails[0].fieldId;

                var udfRecommendation = recommendationCategories.find(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
                });

                var currentUdfData = this.props.user.organizationalMetaDataFields.find(function (item) {
                    return item.fieldId == udfId;
                });
                value = udfDetails[0].allowedValues.find(function (item) {
                    return item.listItemId == currentUdfData.fieldValue;
                })
            }
            if (value) {
                var key = "udf_" + udfId;
                // var key2 = "udf_" + udfId;
                udfRecommendation.value = udfRecommendation.value.replace(key, value.listItemValue);
                // udfRecommendation.value = udfRecommendation.value.replace(key2, currentUdfData.fieldName);
            } else {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF;
                })
            }
            if (results.length > 1) {
                if (results[1].categoryType === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES) { 
                    var isManagerCategoryAllowed = results[1].data;
                    if (!isManagerCategoryAllowed) {
                        recommendationCategories.findAndRemove(function (item) {
                            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
                        })
                    }

                    if(results.length > 2) {
                        var canShowSkillGapCategory = results[2].data || this.props.user.isLxpGrowthClient();
                    if (!canShowSkillGapCategory) {
                        recommendationCategories.findAndRemove(function (item) {
                            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
                            })
                        }
                    }
                } else {
                    var canShowSkillGapCategory = results[1].data  || this.props.user.isLxpGrowthClient();
                    if (!canShowSkillGapCategory) {
                    recommendationCategories.findAndRemove(function (item) {
                        return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
                        })
                    }
                }
                
            }
        } else if(results[0].categoryType === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES) {
            var isManagerCategoryAllowed = results[0].data;
            if (!isManagerCategoryAllowed) {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
                })
            }

            if(results.length > 1) {
                var canShowSkillGapCategory = results[1].data  || this.props.user.isLxpGrowthClient();
                if (!canShowSkillGapCategory) {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
                    })
                }
            }
        } else {
            var canShowSkillGapCategory = results[0].data;
            if (!canShowSkillGapCategory) {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
                    })
            }
        }

        this.setState({
            udfFieldValue: value ? value.listItemValue : null,
            recommendationCategories: recommendationCategories,
            udfIdForRecommendation: udfId
        }, this.getAndSetRandomCategory)
    },

    getAndSetRandomCategory: function () {
        var currentItem = null;
        if (this.state.defaultCategory && this.state.defaultCategory > 0) {
            currentItem = this.state.recommendationCategories.find(function (item) {
                return item.id === this.state.defaultCategory
            }, this)
            currentItem = currentItem ? currentItem.id : null;
        }

        if (!currentItem) {
            var recommendationCategories = this.state.recommendationCategories;
            var randomIndex = Math.floor(Math.random() * recommendationCategories.length);
            currentItem = recommendationCategories[randomIndex].id;
        }
        this.setState({
            currentCategory: currentItem
        }, this.getRecommendationAsPerCetgory.bind(null, true));
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        Skilltron.app.AppHelper.unbind("corporateflow:refreshRecommendations", this.refreshRecommendations, this);
        Skilltron.app.AppHelper.unbind('corporateflow:onNSFWContentReport', this.refreshRecommendations, this);

        window.removeEventListener("on-search", this.newSearch)
        window.removeEventListener("open-module",this.goToContent);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "learningRecommendations") {
            if (this.props.isFullScreen && !this.props.isDashboardView) {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    isFetched: true
                })
            } else if (!this.state.isFetched) {
                this.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                    isFetched: true
                }, function () {
                    if (!this.props.isFullScreen || this.props.isDashboardView) {
                        this.recommendationConfigData();
                    }
                })
            }
        }
    },

    onNewModuleEnrollment: function (enrolledModule) {
        var modules = this.state.modules;
        var titleOfTodoWidget = this.getTitleOfTodoWidget() || "TODO list";
        modules.findAndRemove(function (module) {
            return module.moduleId === enrolledModule.moduleId;
        });

        this.removeModuleFromHistory(enrolledModule);
        this.setState({
            modules: modules,
            activeModuleIndex: 0
        });

        var logData = {
            action: Skilltron.model.ModuleActionTypes.ENROLL,
            viewSource: Skilltron.model.Artifact.ViewSource.RECOMMENDATION,
            itemType: Skilltron.model.skill.SkillModule.UserEventLoggerItemType.MODULE,
            itemId: enrolledModule.moduleId,
            category: Skilltron.model.skill.SkillModule.getCategoryNameForLogging(this.state.currentCategory)
        };

        Skilltron.app.AppHelper.logModuleAction(logData);
    },

    removeModuleFromHistory: function (enrolledModule) {
        var userCategory = this.state.userCategoryData;
        Object.keys(userCategory).forEach(function (k) {
            var modules = userCategory[k].modules;
            modules.findAndRemove(function (module) {
                return module.moduleId === enrolledModule.moduleId
            });
        });
        this.setState({
            userCategory: userCategory
        });
    },

    getTitleOfTodoWidget: function () {
        var pageConfig = this.props.user.getLearnerLandingPageConfiguration();
        var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
        var todoWidgetConfig = learnerPageWidgets.find(function (widget) {
            return widget.componentId === "pendingCourses";
        });
        if (!todoWidgetConfig) {
            return null;
        }
        var widgetTitle = Skilltron.app.TerminologyHelper.curateTerms(todoWidgetConfig.title);
        return widgetTitle;

    },

    onModuleSelection: function (selectedModule) {
        var selectedModuleIndex = this.state.modules.findIndex(function (module) {
            return module.moduleId === selectedModule.moduleId;
        });
        this.setState({
            activeModuleIndex: selectedModuleIndex
        });
    },

    showData: function () {
        /*if(this.props.isFullScreen) {
            return this.renderFullScreenView()
        }*/
        return this.renderModules();
    },

    showEmptyData: function () {
        var style = {height: (60 * this.state.recommendationCategories.length) + "px"}
        var learnerSearchPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;

        return (
            <div className="learning-recommendations-view-ctr">
                {!this.props.isDashboardView ? <div className={"recommendation-categories {0}".format(isLoading ? "loading-view" : "")} style={style}>
                    <Scrollbars ref={"recommendation-categories-scroll"}>
                        {this.renderRecommendationCategories()}
                    </Scrollbars>
                </div> : this.renderRecommendationCategoriesForDashboard(isLoading, style)}
                <div className={"recommended-modules-listing empty-view" + `${learnerSearchPreference == SearchVersions.CEREBRO ? ' new-empty-position':''}`}>
                    {this.renderEmptyScreenBasedOnCategory()}
                </div>
            </div>
        );
    },

    showFetchingMessage: function () {
        return this.renderModules()
    },

    renderRecommendationCategoriesForDashboard: function (isLoading, style){
        return (<div className="learning-recommendations-container">
            <SkilltronUI.util.HorizontalScroller>
                <div className={"recommendation-categories {0}".format(isLoading ? "loading-view" : "")} style={style}>
                    {this.renderRecommendationCategories()}
                </div>
            </SkilltronUI.util.HorizontalScroller>
        </div>);
    },

    renderModules: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var style = {height: (60 * this.state.recommendationCategories.length) + "px"};
        return (
            <div className="learning-recommendations-view-ctr">
                {!this.props.isDashboardView ? <div className={"recommendation-categories {0}".format(isLoading ? "loading-view" : "")} style={style}>
                    <Scrollbars ref={"recommendation-categories-scroll"}>
                        {this.renderRecommendationCategories()}
                    </Scrollbars>
                </div> : this.renderRecommendationCategoriesForDashboard(isLoading, style)} 
                <div className="recommended-modules-listing">
                    {this.renderModulesListing()}
                </div>
            </div>
        );
    },

    renderRecommendationCategories: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var recommendationCategories = JSON.parse(JSON.stringify(this.state.recommendationCategories));
        const options = recommendationCategories.map((item, i) =>{
            return this.createRecommendationCategoryItem(item, i, isLoading, recommendationCategories)
        });
        return options;
    },
    
    createRecommendationCategoryItem: function (item, i, isLoading,recommendationCategories) {
        var msg = Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(item, "value"));
        var configuredUdf = this.props.user.organizationalMetaDataFields
        .find(function(udfItem) {
            return udfItem?.fieldId === (recommendationCategories.find(function(category) {
                return category?.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF;
            })?.udfId);
        });

        var translatedCategoryToolTipData = {
            [Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH]: S.getLocaleText('recommendationtooltipMessages.yourRecentSearch'),
            [Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES]: S.getLocaleText('recommendationtooltipMessages.topicsYouLike'),
            [Skilltron.model.RecommendationCategories.BASED_ON_UDF]: S.getLocaleText('recommendationtooltipMessages.whatOthersInYourUDFLike').format(configuredUdf?.fieldName||""),
            [Skilltron.model.RecommendationCategories.BASED_ON_SKILLS]: S.getLocaleText('recommendationtooltipMessages.WhatIsTrendingOnYourSkill'),
            [Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS]: S.getLocaleText('recommendationtooltipMessages.newlyAddedOnYourSkill'),
            [Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES]: S.getLocaleText('recommendationtooltipMessages.whatYourManagerLikes'),
            [Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP] : S.getLocaleText('recommendationtooltipMessages.skillGap')
        }

        if (this.props.isDashboardView){
            item.newIconCls = this.getNewRecommendationIconCls(item.id);
            return (
                <div key={item.id} className={`recommendation-category-item show-loading-placeholder ${this.state.currentCategory === item.id && !isLoading ? "active" : ""}`}
                    onClick={this.setCategoryType.bind(null, item, i)}
                    data-dz-unique-id={`${this.getUniqueId()}-${item.id}`}>
                    <div className="header-icon-container">
                        {!isLoading ? <AppIcon isNewIcon={true} iconCls={item.newIconCls} ctrCls={`info-icon ${this.state.currentCategory === item.id && !isLoading ? "active" : ""}`}/> : ""}
                        <div data-dz-unique-id={`${this.getUniqueId()}-${item.id}-msg`} className={`recommendation-item-header ${this.state.currentCategory === item.id && !isLoading ? "active" : ""}`}>{msg}</div>
                    </div>
                    <div className={"recommemndation-lbl {0}".format(isLoading ? "show-loading-placeholder" : "")}>
                        <div data-dz-unique-id={`${this.getUniqueId()}-${item.id}-desc`} className="recommendation-category-description">{translatedCategoryToolTipData[item?.id]}</div>
                    </div>
                </div>
            );
        } else {
            return (
                <div key={item.id}
                    className={`recommendation-category-item ${this.state.currentCategory === item.id && !isLoading ? "active" : ""}`}
                    onClick={this.setCategoryType.bind(null, item, i)}
                    data-dz-unique-id={`${this.getUniqueId()}-${item.id}`}>
                    {!isLoading ? <AppIcon isNewIcon={true} iconCls={item.iconCls} ctrCls={"info-icon"}/> : ""}
                    <div data-dz-unique-id={`${this.getUniqueId()}-${item.id}-msg`}
                        className={"recommemndation-lbl {0}".format(isLoading ? "show-loading-placeholder " : "")}>{msg}
                        <div data-dz-unique-id={`${this.getUniqueId()}-${item.id}-desc`} className="recommendation-category-description">{translatedCategoryToolTipData[item?.id]}</div>
                    </div>
                </div>
            );
        }
        
    },  

    getNewRecommendationIconCls: function(id){
        var toReturn = ""; 
        switch(id){
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH: 
                toReturn = "recommendation-search-icon";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES: 
                toReturn = "recommendation-thumbs-up";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILLS: 
                toReturn = "recommendation-trending-icon";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES: 
                toReturn = "recommendation-manager-icon";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS: 
                toReturn = "recommendation-new-doc";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_UDF:
                toReturn = "recommendation-peer-learning";
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP:
                toReturn = "recommendation-skill-gap";
                break;
        }
        return toReturn;
    },
    setCategoryType: function (item, i) {
        this.setState({
            currentCategory: item.id,
            recommendedModules: [],
            recommendedArtifacts: []
        }, function() {
            this.updateWidget();
            this.getRecommendationAsPerCetgory(false);
        });
    },

    renderReportToast: function () {
        if(!this.state.showToast) {
            return null;
        }
        
        return (
            <Toast
                toastId={new Date().valueOf()}
                message={S.getLocaleText("nsfwReportContent.miscellaneous.toastSuccess")}
                autoDismiss={true}
                autoDismissTime={2000}
                type={Toast.Type.SUCCESS}
                position={Toast.Position.BOTTOM_LEFT}
                showTitle={false}
                onClose={this.toggleReportShowToast}
            />
        );
    },

    toggleReportShowToast: function () {
        this.setState((prevState) => (
            { showToast: !prevState.showToast }
        ));
    },

    renderModulesListing: function () {

        if(
            this.props.user.getLxpConfigurations()?.isEnabled
                && this.state.userCategoryData?.[this.state.currentCategory] 
                && this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP
        ) {
            return (
                <SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
                        user={this.props.user}
                        userContext={this.props.userContext}
                        onRendered={this.onRendered}
                        basedOnSkillGapData={this.state.userCategoryData?.[this.state.currentCategory] || []}
                        landingPageRoute={SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.SKILL_GAP}
                        onContentReport={(reasonText) => {
                            if(reasonText === NSFWReportTypes.INAPPROPRIATE) {
                                this.refreshRecommendations()
                                this.toggleReportShowToast();
                            }
                        }}
                    />
            )
        }
        var toRender = [],
            isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING || this.state.isLoading,
            modulesMockData = Skilltron.model.skill.SkillModule.getLoadingStateMockData(),
            modulesForListing = !isLoading ? this.getMergedList() : modulesMockData.recommendedModules;

        modulesForListing.forEach(function (moduleObject) {
            var moduleClassFn = (!isLoading && moduleObject.isArtifact()) ? Skilltron.model.ArtifactModule : Skilltron.model.skill.SkillModule;
            var module = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ?
                new moduleClassFn(moduleObject) : moduleObject;
            module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                    toRender.push(
                        <div ref={module.moduleId} key={"div" + module.moduleId}>
                            <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                                    user={this.props.user}
                                                                                    userContext={this.props.userContext}
                                                                                    moduleData={module}
                                                                                    showSkillInfo={true}
                                                                                    onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}
                                                                                    renderNewModuleItem={true}
                                                                                    isActive={false}
                                                                                    onModuleSelection={this.onModuleSelection}
                                                                                    isExpandedViewRequired={false}
                                                                                    canShowVersionTag = {true}
                                                                                    showPublishedDate={this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS}
                                                                                    showEnrolledCount={this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_UDF || this.state.currentCategory===Skilltron.model.RecommendationCategories.BASED_ON_SKILLS}
                            />
                        </div>
                    );
                    break;
            }
        }, this);

        return (
            <div ref="moduleRecommendationsCtr"
                 className={"full-height module-category recommended-modules-row {0}".format(isLoading ? "loading-view" : "")}>
                {/* <SkilltronUI.util.HorizontalScroller ctrCls="module-listing-scrolling-element">
                    <div ref="moduleListing"
                         className={"module-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")}>
                        {toRender}
                    </div>
                </SkilltronUI.util.HorizontalScroller> */}
                <Scrollbars ref={"module-listing-scrolling-element"}>
                    <div ref="moduleListing"
                         className={"module-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")}>
                        {toRender}
                    </div>
                </Scrollbars>
                {this.renderReportToast()}
            </div>
        );
    },

    getEmptyMessage: function () {
        return S.getLocaleText("corpLandPageView.recommendationsView.noModulesMessage");
    },

    renderModulesInFullScreen: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var modulesToRender = !isLoading ? this.getMergedList() : Skilltron.model.skill.SkillModule.getLoadingStateMockData();
        var moduleCardSize = {
            height: 367,
            width: 277,
            margin: 20
        };

        return (
            <div className="full-screen-learning-partners-ctr recommendations-ctr">
                <SkilltronUI.util.ShowMoreWidget tag="div"
                                                 className="learning-partner-fullscreen-container flex-row-with-wrap"
                                                 itemSize={moduleCardSize} rowsToShow={10}>
                    {modulesToRender.map(function (module) {
                        return (<SkilltronUI.view.exploration.ModuleExplorationItemView
                            key={module.moduleId}
                            user={this.props.user}
                            userContext={this.props.userContext}
                            moduleData={module}
                            showSkillInfo={true}
                            onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}
                            canShowVersionTag = {true}
                        />);
                    }, this)}
                </SkilltronUI.util.ShowMoreWidget>
            </div>);
    },

    renderModuleDetails: function (module) {
        var logData = {
            action: Skilltron.model.ModuleActionTypes.CLICK,
            viewSource: Skilltron.model.Artifact.ViewSource.RECOMMENDATION,
            itemType: module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT ?
                Skilltron.model.skill.SkillModule.UserEventLoggerItemType.ARTIFACT : Skilltron.model.skill.SkillModule.UserEventLoggerItemType.MODULE,
            itemId: module.moduleId,
            category: Skilltron.model.skill.SkillModule.getCategoryNameForLogging(this.state.currentCategory)
        };
        Skilltron.app.AppHelper.logModuleAction(logData);
        var extraCls = (this.props.isJourneyMode) ? "journey-mode" : "";
        var isArtifact = module.isArtifact();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay {0}".format(extraCls)}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                onEnrolled={this.onNewModuleEnrollment}
                                                                                onModuleOpen={isArtifact ? this.setSelectedArtifact : this.openModule.bind(null, module)}
                                                                                user={this.props.user}
                                                                                viewSource={Skilltron.model.Artifact.ViewSource.RECOMMENDATION}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openModule: function (module) {
        var me = this;
        if (module.isMOOCMOdule()) {
            window.open(module.partnerRedirectUrl);
        } else if (module.isLiveModule()) {
            this.viewClass(module, this.props.liveConfig);
        } else if (module.isArtifact()) {
            Skilltron.app.AppHelper.navigateToUrl(module.getShareUrl(Skilltron.model.Artifact.ViewSource.JOURNEY, false));
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    setSelectedArtifact: function (module, viewSource) {
        var modules = this.state.modules;
        var artifact = (modules || []).find(function (a) {
            return a.moduleId === module.moduleId;
        });
        if (!!artifact) {
            artifact.setEnrollmentState(true);
        }
        this.setState({
            selectedArtifact: module,
            artifactViewSource: viewSource,
            modules: modules
        }, function () {
            Skilltron.app.AppHelper.openArtifact(module, viewSource, true);
        });

        var logData = {
            action: Skilltron.model.ModuleActionTypes.ENROLL,
            viewSource: Skilltron.model.Artifact.ViewSource.RECOMMENDATION,
            itemType: Skilltron.model.skill.SkillModule.UserEventLoggerItemType.ARTIFACT,
            itemId: module.moduleId,
            category: Skilltron.model.skill.SkillModule.getCategoryNameForLogging(this.state.currentCategory)
        };

        Skilltron.app.AppHelper.logModuleAction(logData);
    },

    getRecommendationAsPerCetgory: function (isInitialRender, canFetchNew) {
        this.logInitialTime(this.props.user, this.props.logInfo);
        if (this.state.userCategoryData[this.state.currentCategory] && !canFetchNew) {
            this.setDataFromState(this.state.currentCategory);
            return;
        }
        var currentCategoryState = cloneDeep(this.state.currentCategory);
        var serviceUrl = "";
        switch (this.state.currentCategory) {
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH:
                serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnRecentSearch");
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES:
                var learnerSearchPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                serviceUrl = Skilltron.app.AppHelper.getServerUrl(`api/learner/getRecommendationBasedOnTopicsLiked?isUserOnNewSearch=${learnerSearchPreference === SearchVersions.CEREBRO}`);
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_UDF:
                serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnUDFForLearner?udfId={0}".format(this.state.udfIdForRecommendation));
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILLS:
                const selectedEnrollmentTypes = Object.entries(this.state.selectedEnrollmentTypeFilters)
                        .filter(([enrollmentType, isSelected]) => isSelected)
                        .map(([enrollmentType, isSelected]) => enrollmentType);
                const enrollmentType = selectedEnrollmentTypes.length === 1 
                    ? selectedEnrollmentTypes[0]
                    : null;
                serviceUrl = Skilltron.app.AppHelper.getServerUrl(`api/learner/getRecommendationBasedOnUserSkills?enrollmentType=${enrollmentType}`);
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES:
                serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnManagerContent");
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS:
                serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnNewlyAddedToSkills");
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP : 
                serviceUrl = this.props.user.getLxpConfigurations()?.isEnabled 
                    ? Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skills/skillGapRecommendations")
                    : Skilltron.app.AppHelper.getServerUrl("api/learner/recommendations/skill-gap")
                break;
        }

        this.setState({
            isLoading: true,
            loadingState: isInitialRender 
                            ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
                            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });
        var me = this;
        var getRecommendationBasedOnCategoryInState = new Heuristix.AjaxCaller({
            serviceUrl: serviceUrl,
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.logLoadedTime({}, {serviceUrl: serviceUrl})
                var resp = JSON.parse(data);
                me.updateUserCategoryDataInState(currentCategoryState, resp);
            }
        });
        getRecommendationBasedOnCategoryInState.submitRequest({
            errorHandler: function (status,text,messageJSON) {
                var errorMsg = "Something went wrong";
                if(messageJSON){
                    try{
                       errorMsg = JSON.parse(messageJSON)?.message
                    }
                    catch{
                        errorMsg = errorMsg
                    }
                }
                Skilltron.app.AppHelper.showToast({
                    toastText: errorMsg
                });
            }
        });
    },

    setEmptyValue: function () {
        this.setState({
            modules: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
        })
    },

    updateSkillGapDetails: function (resp) {
        this.setState({
            loadingState: resp.length > 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            isFetched: true,
            isLoading: false,
            userCategoryData: this.state.userCategoryData
        }, function () {
            this.updateWidget();
        })
    },

    updateUserCategoryDataInState: function (categoryId, resp) {
        var userCategoryData = this.state.userCategoryData;
        userCategoryData[categoryId] = resp;
        if(this.props.user.getLxpConfigurations()?.isEnabled 
            && this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP) {
            return this.updateSkillGapDetails(resp);
        }
        if(categoryId == this.state.currentCategory){
             this.setState({
            loadingState: resp.learningItems.length > 0 && (resp.modules?.length > 0 || resp.artefacts?.length > 0)?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            recommendedModules: resp.modules,
            recommendedArtifacts: resp.artefacts,
            isSkillAssessmentTaken : resp.isSkillAssessmentTaken,
            isFetched: true,
            isLoading: false,
            userCategoryData: userCategoryData
        }, function () {
            this.updateWidget();
        });
        }
        else this.updateWidget();
       
    },

    setDataFromState: function (categoryId) {
        var data = this.state.userCategoryData[categoryId];
        if(this.props.user.getLxpConfigurations()?.isEnabled 
            && this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP) {
            return this.updateSkillGapDetails(data);
        }
        this.setState({
            loadingState: data.learningItems.length > 0 && (data.modules?.length > 0 || data.artefacts?.length > 0) ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            recommendedModules: data.modules,
            recommendedArtifacts: data.artefacts,
            isSkillAssessmentTaken : data.isSkillAssessmentTaken,
            isFetched: true
        }, function () {
            this.updateWidget();
        });
    },

    renderEmptyScreenBasedOnCategory: function () {
        var toRender = <SkilltronUI.util.EmptyDataView displayMsg={this.getEmptyMessage()}
                                                       displayAddBtn={false}
                                                       iconCls="icon-modules"/>;
        switch (this.state.currentCategory) {
            case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH :
                toRender = this.renderEmptyScreenBasedOnSearch();
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILLS :
                toRender = this.renderEmptyScreenForTrendingSkills();
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS :
                toRender = this.renderEmptyScreenForTrendingSkills();
                break;
            case Skilltron.model.RecommendationCategories.BASED_ON_SKILL_GAP : 
                toRender =  this.state.isSkillAssessmentTaken ? this.renderEmptyScreenForSkillGap() : this.renderLockScreenForSkillGap();
                break;
        }
        return toRender;
    },

    renderEmptyScreenForSkillGap: function () {
        return  <div className="recommendation-empty-screen-ctr">
        <div className="recommendation-empty-screen-icon skill-icon skill-gap-icon ">
            <img className={"corp-empty-icon empty-skills-icon"} src="Images/recommendation/EmptyResultImage.svg"
                 alt=" "/>
        </div>
        <div className="empty-view-data skill-gap-view">
            <div className="empty-view-title">
                 {S.getLocaleText("corpLandPageView.recommendationsView.noResultFound")}
            </div>
            <div className="empty-view-msg">
                {S.getLocaleText("corpLandPageView.recommendationsView.noRecommendationsAvailable")}
            </div>
        </div>
    </div>
    },

    renderLockScreenForSkillGap: function () {
        return <div className="recommendation-empty-screen-ctr">
        <div className="recommendation-empty-screen-icon skill-icon skill-gap-icon ">
            <img className={"corp-empty-icon empty-skills-icon"} src="Images/recommendation/Lock.svg"
                 alt=" "/>
        </div>
        <div className="empty-view-data skill-gap-view">
            <div className="empty-view-title">
                 {S.getLocaleText("corpLandPageView.recommendationsView.unlockSkillAssessments")}
            </div>
            <AppButton
                clickHandler={() => this.navigateToMySkillsView(true)}
                buttonLabel={S.getLocaleText("corpLandPageView.recommendationsView.takeSkillAssessment")}
                buttonCls={"take-assessment-btn"}
            />
            
        </div>
    </div>
    },

    renderEmptyScreenBasedOnSearch: function () {
        var placeHolderKey = "exploreView.{0}".format(this.props.user.isArtifactSearchEnabled() ? "searchArtifactInputPlaceHolder" : "searchInputPlaceHolder");
        var placeholder = S.getLocaleText(placeHolderKey);
        var learnerSearchPreference = this.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
        
        var searchBtn = !this.state.isSearchInProgress ?
            <AppButton buttonCls="search-button" buttonIconCls="icon-search" buttonLabel={""}
                       clickHandler={this.triggerSearch}/> :
            <div className={"spinner-container"}>
                <div className="loading-spinner enabled-status"/>
            </div>;
        return (
            <div className="recommendation-empty-screen-ctr">
                <div className="recommendation-empty-screen-icon">
                    <img className={"corp-empty-icon empty-skills-icon"} src="Images/illustrations/EmptySearchView.svg"
                         alt=" "/>
                </div>
                <div className="empty-view-data">
                    <div className="empty-view-title">
                        {S.getLocaleText("corpLandPageView.recommendationsView.getStarted")}
                    </div>
                    <div className="empty-view-msg">
                        {S.getLocaleText("corpLandPageView.recommendationsView.startSearch")}
                    </div>

                    {(learnerSearchPreference == SearchVersions.CEREBRO) ? 
                    <div className="new-search-widget">
                        <SkilltronUI.view.searchV2.SearchBarV2
                        searched={this.state.searchText?.trim().length > 0 && this.state.searchText!=="*"}
                        value={this.state.searchText}
                        userContext={this.props.userContext}
                        isArtifactSearchEnabled={this.props?.user?.isArtifactSearchV2Enabled() && this.props?.user?.isArtifactSearchEnabled()}
                        />
                    </div> :
                    <form className={"recommended-module-container " + this.props.ctrCls} onSubmit={this.triggerSearch} key={1}>
                    <div className="search-container">
                        <input type="text"
                               placeholder={placeholder}
                               title={placeholder}
                               className={"search-input "}
                               onChange={this.setSearchText}
                               value={this.state.searchText}/>
                        {searchBtn}
                    </div>
                </form>  
                    }

                </div>
            </div>);
    },

    renderEmptyScreenForTrendingSkills: function () {
        var isBasedOnSkillsCategoryActive = this.state.currentCategory === Skilltron.model.RecommendationCategories.BASED_ON_SKILLS;
        return (
            <div className="recommendation-empty-screen-ctr">
                <div className="recommendation-empty-screen-icon skill-icon">
                    <img className={"corp-empty-icon empty-skills-icon"} src="Images/illustrations/EmptySkills.svg"
                         alt=" "/>
                </div>
                <div className="empty-view-data">
                    <div className="empty-view-title">
                        {isBasedOnSkillsCategoryActive 
                            ? S.getLocaleText("corpLandPageView.recommendationsView.yourInterestBasedSkill")
                            : S.getLocaleText("corpLandPageView.recommendationsView.yourSkill")
                        }
                    </div>
                    <div className="empty-view-msg">
                        {S.getLocaleText("corpLandPageView.recommendationsView.addSkill")}
                    </div>
                    <div className="add-skill-btn-ctr">
                        <AppButton
                            clickHandler={() => this.navigateToMySkillsView()}
                            buttonLabel={S.getLocaleText("categorizedSkillsView.addSkillsBtn")}
                            buttonCls={"add-skill-btn"}
                            key={"add-skill-btn"}
                        />
                    </div>

                </div>
            </div>);
    },

    navigateToMySkillsView: function (showAllSkills = false) {
        var navUrl = this.props.user.isPersonalisedSkillEnabled() ? 
                     showAllSkills ? "/l/landingpage/fullscreen/personalizedSkillsView" : "/l/allPersonalizedSkillsListingView" :
                     "/l/myskillslandingpage/1";
        Skilltron.app.AppHelper.navigateToUrl(navUrl);
    },

    setSearchText: function (e) {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        });
    },

    triggerSearch: function (e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }
        var searchText = this.state.searchText ? this.state.searchText : '*';

        if(this.props.user.isCerebroSearchEnabled()) {
            Skilltron.app.AppHelper.navigateToUrl("/l/searchV2/{1}".format(encodeURIComponent(searchText)), false);
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/l/search/0/{1}".format(searchText), false);
        }
    },

    getUniqueId: function() {
        return `learning-recommendation-view-1744012688505`
    },

    ApiTypes:{
        UDF_RECOMMENDATIONS: 'UDF_RECOMMENDATIONS',
        MANAGER_RECOMMENDATIONS: 'MANAGER_RECOMMENDATIONS',
        ROLEBASED_SKILL_CONTENT_AVAILABLE_CHECK: 'ROLEBASED_SKILL_CONTENT_AVAILABLE_CHECK',
        ROLEBASED_SKILL_EXISTS_CHECK : 'ROLEBASED_SKILL_EXISTS_CHECK'
    }

});

SkilltronUI.view.corporate.LearningRecommendationsView = withUniqueId(LearningRecommendationsView)