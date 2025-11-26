Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModulesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.UIStateMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        skillId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired,
        skillName: React.PropTypes.string,
        includeSkillNameInHeading: React.PropTypes.bool,
        onModerationMode: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            skillName: "",
            includeSkillNameInHeading: false,
            onModerationMode: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            modules: null,
            //learnerIds: null,
            liveClassConfig: null,
            moduleTypeForCreation: null,
            moduleToEdit: null,
            moduleIdForAccessConfiguration: null,
            selectedFilterIndex: 0,
            viewState: 1, // 1 - Module Listing, 2 - Module Type Selection for Add, 3 - Add/Edit Module Form,
            // --4 - Module Learners Edit, 5 - Live Module Replay Audience , --6 - Module presenter Edit 7 - Live class dashboard
            moderatableModules: [],
            presentableModules: []
        }
    },

    componentDidMount: function () {
        var me = this, apiUrl = "", methodName = "",
            modelClass = this.isSkillMaster() ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule;
        if (this.isAcrossAllSkills()) { // When this component needs to be re-used for modules across skills
            methodName = this.isSkillMaster() ?
                "getAllSkillDetailsSummaryForSkillMaster" : "getAllSkillDetailsSummaryForLearner";
            apiUrl = Skilltron.app.AppHelper.getServerUrl("api/module/{0}".format(methodName));
        } else {
            methodName = this.isSkillMaster() ?
                "getSkillDetailsSummaryForSkillMaster" : "getSkillDetailsSummaryForLearner";
            apiUrl = Skilltron.app.AppHelper.getServerUrl("api/module/{0}/{1}".format(methodName, this.props.skillId));
        }

        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var moduleList = JSON.parse(data), modules = [], liveModuleIndices = [], liveClassConfig = null,
                    moderatableModules = [], presentableModules = [],
                    concludedLiveModules = [], toEstablishCommServerLink = false;
                moduleList.forEach(function (module, i) {
                    module = new modelClass(module);
                    if (module.discoverabilityData.moduleTags) {
                        module.discoverabilityData.moduleTags = module.discoverabilityData.moduleTags.map(function (moduleTag) {
                            moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                            return moduleTag;
                        });
                    }
                    if (!me.isSkillMaster()) {
                        module.setAllLearnerModules(modules); // Populate the REFERENCE to allLearnerModules here itself
                    }
                    modules.push(module);
                    if (module.isLiveModule()) {
                        toEstablishCommServerLink = true; // when there is atleast one live class
                        if (!module.isDraft()) {
                            concludedLiveModules.push(module);
                            liveModuleIndices.push(i);
                        }
                    }
                });

                var liveModule = modules.find(function (module) {
                    return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
                });

                if (!me.isSkillMaster()) {
                    // Re-order modules based on their pre-req dependencies for learner.
                    modules = modelClass.reorderModules(modules);
                } else {
                    var liveModules = modules.filter(function (module) {
                        return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
                    });

                    moderatableModules = liveModules.filter(function (module) {
                        var meta = JSON.parse(module.metaInformation);
                        var moderators = typeof meta.moderators !== "undefined" ? meta.moderators : [];
                        return moderators.contains(me.props.user.userId);
                    });

                    presentableModules = liveModules.filter(function (module) {
                        var meta = JSON.parse(module.metaInformation);
                        var presenter = typeof meta.sessionPresenterId !== "undefined" ? meta.sessionPresenterId : 0;
                        return presenter === me.props.user.userId;
                    });
                }

                me.setState({
                    loadingState: modules.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    modules: modules,
                    moderatableModules: moderatableModules,
                    presentableModules: presentableModules,
                    //learnerIds: skillDetailsSummary.learnerIds || [],
                    liveClassConfig: (liveModule) ? liveModule.liveClassConfig : null
                }, function () {
                    if (concludedLiveModules.length > 0 && me.props.user.isLiveFeatureEnabled()) {
                        var updateConcludedModulesOnState = function (updatedLiveModules) {
                            var mainList = me.state.modules;
                            updatedLiveModules.forEach(function (m, i) {
                                var indexInMainList = liveModuleIndices[i];
                                mainList[indexInMainList] = m;
                            });
                            me.setState({
                                modules: mainList
                            });
                        };

                        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails(me.isSkillMaster(),
                            concludedLiveModules, updateConcludedModulesOnState);
                    }

                      if (moderatableModules.length > 0 || presentableModules.length > 0) {
                        me.bindModerateEvents();
                      }
                    if (toEstablishCommServerLink && me.isSkillMaster() && !Skilltron.app.LiveSessionsHelper.getSocketServerInstance() && me.props.user.isLiveFeatureEnabled() && Skilltron.app.AppHelper.IsGameinarEnabled()) {
                        Skilltron.app.LiveSessionsHelper.init({
                            apiSocketServerUrl: (liveModule) ? liveModule.liveClassConfig.communicationServerUrl : "",
                            userContext: Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                            isCorporate: true
                        }, me.props.user);
                    }

                });
            }
        });
        getModulesOperation.submitRequest();
    },
    componentWillUnmount: function () {
        if (!this.isSkillMaster()) {
            Skilltron.app.ConnectivityHelper.unbind("liveclass:started", this.updateLiveClassesOnModulesListing);
            Skilltron.app.ConnectivityHelper.unbind("liveclass:ended", this.updateOffliveClassesOnModulesListing);
        }
        if (this.state.moderatableModules.length > 0 || this.state.presentableModules.length > 0){
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateStart", this.fireLiveClassStart, this);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateEnd", this.fireLiveClassEnd, this);
        }
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"module-empty-view " + this.props.ctrCls}
                                            iconCls="icon-modules"
                                            displayMsg={S.getLocaleText("skillDetailedView.listing.fetchInProgress")}/>);
    },

    showEmptyData: function () {
        var toRender;

        if (this.isSkillMaster()) {
            if (this.state.viewState === 1) {
                toRender = (<SkilltronUI.util.EmptyDataView ctrCls={"module-empty-view " + this.props.ctrCls}
                                                            iconCls="icon-modules"
                                                            displayType={S.getLocaleText("common.modules")}
                                                            displayAddBtn={this.props.user.canAddSelfPacedModules() ||
                                                            this.props.user.canScheduleLiveModules() ||
                                                            this.props.user.canAddClassroomModules() ||
                                                            this.props.user.canAddMoocModules()}
                                                            onAdd={this.enterModuleTypeSelection}/>);
            } else if (this.state.viewState === 2) {
                toRender = <SkilltronUI.view.skilldetail.ModuleTypeSelector ctrCls={this.props.ctrCls}
                                                                            user={this.props.user}
                                                                            onSelect={this.enterModuleAddition}
                                                                            onCancel={this.backToListing}/>;
            } else if (this.state.viewState === 3) {
                toRender =
                    <SkilltronUI.view.skilldetail.ModuleCreationHelper ctrCls={this.props.ctrCls}
                                                                       moduleType={this.state.moduleTypeForCreation}
                                                                       skillId={this.props.skillId}
                                                                       user={this.props.user}
                                                                       onCreate={this.createModule}
                                                                       onCancel={this.backToListing}/>;
            }
        } else {
            var msg = S.getLocaleText("skillDetailedView.listing.noModulesAvailable");
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls="module-empty-view"
                                                iconCls="icon-modules"
                                                displayMsg={msg}/>);
        }

        return toRender;
    },

    showData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var modulesListing = [];
            var filteredModules = this.getFilteredModulesToDisplay();
            var skillNameDisplay = !this.props.includeSkillNameInHeading ? "" :
                <div
                    className="skill-name-label">{S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.skillName)}</div>;
            if (filteredModules.length === 0) {
                modulesListing =
                    <div className="center-message text-center">{this.getFilteredModulesEmptyMessage()}</div>;
            } else {
                modulesListing = this.groupModulesByDateFormat("MMM - YYYY", filteredModules);
            }

            toRender = (
                <div className={"col-xs-12 modules-container " + this.props.ctrCls}>
                    <div className="col-xs-12 panel-header">
                        {/* Commented out since this caption is no longer required and captured in the tab header itself
                         <span className="hidden-xs hidden-sm panel-header-text">
                         {S.getLocaleText("skillDetailedView.listing.heading")}
                         </span>
                         */}
                        {this.getModuleFilterDropdown()}
                        {skillNameDisplay}
                        {this.checkModulesAndRenderModerateButton()}
                    </div>
                    <ul ref="modulescontainer" className="col-xs-12 col-lg-12 grouped-modules-container">
                        {modulesListing}
                    </ul>
                    {this.checkAndShowAddModulesButton()}
                </div>);
        } else if (this.state.viewState === 2) {
            toRender = <SkilltronUI.view.skilldetail.ModuleTypeSelector ctrCls={this.props.ctrCls}
                                                                        user={this.props.user}
                                                                        onSelect={this.enterModuleAddition}
                                                                        onCancel={this.backToListing}/>;
        } else if (this.state.viewState === 3) {
            if (this.state.moduleToEdit) {
                toRender = <SkilltronUI.view.skilldetail.ModuleEditHelper ctrCls={this.props.ctrCls}
                                                                          moduleDataToEdit={this.state.moduleToEdit}
                                                                          user={this.props.user}
                                                                          skillId={this.props.skillId}
                                                                          onUpdate={this.backToListing}
                                                                          onCancel={this.backToListing}/>;

            } else {
                toRender = <SkilltronUI.view.skilldetail.ModuleCreationHelper ctrCls={this.props.ctrCls}
                                                                              moduleType={this.state.moduleTypeForCreation}
                                                                              user={this.props.user}
                                                                              skillId={this.props.skillId}
                                                                              onCreate={this.createModule}
                                                                              onCancel={this.backToListing}/>;
            }
        } else if (this.state.viewState === 5) {
            toRender =
                <SkilltronUI.view.skilldetail.LiveModuleSettingsConfigurator
                    ctrCls={this.props.ctrCls}
                    liveModuleId={this.state.moduleIdForAccessConfiguration}
                    onDone={this.backToListing}
                    onCancel={this.backToListing}/>;
        }
        else if (this.state.viewState === 7) {
            var filteredClasses = this.state.moderatableModules.map(function (module) {
                return module.lessonId;
            });
            var presentableClassIds = this.state.presentableModules.map(function (module) {
                return module.lessonId;
            });
            filteredClasses = filteredClasses.concat(presentableClassIds);
            toRender = <div className={"dashboard-container " + this.props.ctrCls}>
                <div className={"col-xs-12 back-btn-container"}>
                    <AppButton buttonCls="back-btn" buttonLabel={"common.goBack"}
                               buttonIconCls="icon-back"
                               clickHandler={this.hideLiveClassDashboard}/>
                </div>
                <SkilltronUI.view.admin.LiveClassesDashboardView user={this.props.user}
                                                                 ctrCls={"skilldetail-view-dashboard"}
                                                                 classesToFilter={filteredClasses}
                                                                 userContext={this.props.userContext}/>
            </div>;
        }

        return toRender;
    },

    isSkillMaster: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    },

    isAcrossAllSkills: function () {
        return this.props.skillId === 0;
    },

    groupModulesByDateFormat: function (categoryFormat, modules) {
        var moduleLookupByDateFormat = {},// Lookup Hashmap with structure " - YYYY": []
            otherModules = [], modulesListing = [], ctrCls = "";

        modules.forEach(function (module) {
            var orderDate = module.getDateMomentForOrdering();
            if (!orderDate) {
                otherModules.push(module);
            } else {
                var dateCategory = orderDate.format(categoryFormat);
                if (!moduleLookupByDateFormat[dateCategory]) {
                    moduleLookupByDateFormat[dateCategory] = [];
                }
                moduleLookupByDateFormat[dateCategory].push(module);
            }
        });

        // Construct a list data structure of modules grouped by datacategory
        var modulesGroupedByDateCategory = [];
        for (var category in moduleLookupByDateFormat) {
            if (moduleLookupByDateFormat.hasOwnProperty(category)) {
                var modulesUnderCategory = moduleLookupByDateFormat[category];

                // Sort modules within a category in ASC Order of date value
                modulesUnderCategory.sort(function (m1, m2) {
                    var d1 = m1.getDateMomentForOrdering(),
                        d2 = m2.getDateMomentForOrdering();
                    return d1.diff(d2);
                });

                modulesGroupedByDateCategory.push({
                    dateCategory: category,
                    modules: modulesUnderCategory
                });
            }
        }

        // Sort the data structure by DESC order of datecategory, ie NOV - 2016 comes after DEC - 2016
        modulesGroupedByDateCategory.sort(function (group1, group2) {
            var moment1 = moment(group1.dateCategory, categoryFormat),
                moment2 = moment(group2.dateCategory, categoryFormat);

            return moment2.diff(moment1);
        });

        // Add OTHER modules to top of modulesGroupedByDateCategory
        var otherModulesCategory = {
            noDates: true,
            dateCategory: "WITHOUT DATES",
            modules: otherModules
        };

        var halfWidth = 0;

        modulesGroupedByDateCategory.splice(0, 0, otherModulesCategory);

        modulesGroupedByDateCategory.forEach(function (modulesCategory, index) {
            if (modulesCategory.modules.length === 0) { // Skip this category when its list is empty
                return;
            }

            var categoryCls = modulesCategory.noDates === true ? " without-dates-category" : "";
            var nextIndex = index + 1;
            var categorizedModules = [];
            modulesCategory.modules.forEach(function (module) {
                var key = "module-{0}".format(module.moduleId);
                var dependentModules = this.getDependentModules();


                categorizedModules.push(
                    <SkilltronUI.view.skilldetail.ModuleRenderHelper key={key}
                                                                     editable={this.isSkillMaster() && module.isDraft()}
                                                                     skillId={this.props.skillId}
                                                                     dependentModules={dependentModules}
                                                                     liveClassConfig={this.state.liveClassConfig}
                                                                     onConfigSettings={this.showConfigSettingsScreen}
                                                                     onModuleEdit={this.proceedToEditModule}
                                                                     onModuleDelete={this.proceedToDeleteModule}
                                                                     onModuleMoved={this.removeModuleFromState}
                                                                     onModuleCopy={this.proceedToCopyModule}
                                                                     user={this.props.user}
                                                                     userContext={this.props.userContext}
                                                                     moduleData={module}/>);
            }, this);

            if (modulesCategory.modules.length === 1) {
                if (halfWidth === 2) {
                    ctrCls = "col "
                    halfWidth = 0;
                } else {
                    if (nextIndex < modulesGroupedByDateCategory.length) {
                        if (modulesGroupedByDateCategory[nextIndex].modules.length === 1) {
                            ctrCls = "col-md-6 col-lg-6"
                            halfWidth++;
                        } else {
                            ctrCls = "col-md-12 col-lg-12"
                            halfWidth = 0;
                        }
                    }

                }
            } else {
                ctrCls = "col";
                halfWidth = 0;
            }

            modulesListing.push(
                <div className={"col-xs-12 " + ctrCls}>
                    <div className={"module-category-item " + categoryCls} key={modulesCategory.dateCategory}>
                        {modulesCategory.dateCategory}
                    </div>
                    <ul className="col-xs-12 col-lg-12 modules-list-container"
                        key={"modules-" + modulesCategory.dateCategory}>
                        {categorizedModules}
                    </ul>
                </div>);

        }, this);

        return modulesListing;
    },

    getScrollState: function () {
        var listElement = this.refs.modulescontainer;
        if (typeof listElement !== 'undefined')
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                x: listElement.scrollLeft,
                y: listElement.scrollTop
            });
    },

    setScrollState: function (scrollState) {
        var listElement = this.refs.modulescontainer;
        if (typeof listElement !== 'undefined')
            listElement.scrollTop = scrollState.y;
    },
    bindModerateEvents:function () {
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateStart", this.fireLiveClassStart, this);
            Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateEnd", this.fireLiveClassEnd, this);
    },
    checkModulesAndRenderModerateButton: function () {
        var moderateBtn = "";
        if (this.state.moderatableModules.length > 0 || this.state.presentableModules.length > 0) {
            moderateBtn = (<div className={"moderate-btn-container"}>
                <AppButton buttonCls="moderate-btn"
                           buttonLabel={S.getLocaleText("skillDetailedView.listing.moderatebuttontext")}
                           buttonIconCls="icon-whiteboard"
                           clickHandler={this.showLiveClassDashBoard}/>
            </div>);
        }
        return moderateBtn;
    },
    isLiveClassExistInPresentOrModerate:function (liveClassDetail) {
        var isModerateOrPresentExist = false;
        var liveSessionIds = liveClassDetail.map(function (elem) {
            return elem.liveSessionId;
        });
        this.state.moderatableModules.map(function (module) {
            if(liveSessionIds.contains(module.lessonId)){
                isModerateOrPresentExist = true;
            }
        });
        if(!isModerateOrPresentExist){
            this.state.presentableModules.map(function (module) {
                if(liveSessionIds.contains(module.lessonId)){
                    isModerateOrPresentExist = true;
                }
            });
        }
        return isModerateOrPresentExist;
    },
    fireLiveClassStart: function (liveClassDetail) {
        if(this.isLiveClassExistInPresentOrModerate(liveClassDetail)){ //This condition is needed to alarm notification bar only the user has presentable/moderatable modules.
            Skilltron.app.LiveSessionsHelper.fire("liveclass:started", liveClassDetail);
        }
    },
    fireLiveClassEnd: function (liveClassDetail) {
        if(this.isLiveClassExistInPresentOrModerate(liveClassDetail)) {
            Skilltron.app.LiveSessionsHelper.fire("liveclass:ended", liveClassDetail);
        }
    },
    showLiveClassDashBoard: function () {
        this.props.onModerationMode(true);
        this.setState({
            viewState: 7
        });
    },

    hideLiveClassDashboard: function () {
        this.setState({
            viewState: 1
        }, function () {
            this.props.onModerationMode(false);
        });
    },

    getDependentModules: function () {
        var dependentModules = [];
        if (this.props.userContext !== Skilltron.app.AppHelper.UserContexts.LEARNER && module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED) {
            this.state.modules.forEach(function (otherModule) {
                if (otherModule.moduleId !== module.moduleId && otherModule.hasAsPreRequisite(module, true)) {
                    dependentModules.push(otherModule);
                }
            }, this);
        }
        return dependentModules;
    },

    checkAndShowAddModulesButton: function () {
        if (this.isAcrossAllSkills()) {
            return "";
        }
        var btn = "";
        if (this.props.user.canAddSelfPacedModules() || this.props.user.canScheduleLiveModules() ||
            this.props.user.canAddMoocModules()) {
            btn = <AppButton buttonCls="floating-action-button hidden-xs hidden-sm" buttonIconCls="icon-add2"
                             clickHandler={this.enterModuleTypeSelection}/>;
        }
        return btn;
    },

    getModuleFilterDropdown: function () {
        var me = this;
        var filterItemRenderer = function (filterItem) {
            var filteredModules = (me.state.modules) ? me.state.modules.filter(filterItem.filterFn) : [];
            return (
                <div className="module-filter-item">
                    <AppIcon iconCls={filterItem.iconCls}/>
                    <div className="item-text">{"{0} - ({1})".format(filterItem.label, filteredModules.length)}</div>
                </div>);
        };

        return <SkilltronUI.util.Dropdown ctrCls="module-filter-dropdown"
                                          items={this.getFilterItemsConfiguration()}
                                          valueRenderFunction={filterItemRenderer}
                                          onSelect={this.changeModuleListingFilter}/>;
    },

    getFilterItemsConfiguration: function () {
        var moduleFilterItems = this.isSkillMaster() ? [
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.allModules"),
                iconCls: "icon-all-modules",
                filterFn: function () {
                    return true;
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesAvailable")
            },
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.draftModules"),
                iconCls: "icon-draftmodule",
                filterFn: function (module) {
                    return module.isDraft();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesInDraft")
            },
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.publishedModules"),
                iconCls: "icon-publishedmodule",
                filterFn: function (module) {
                    return !module.isDraft();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesPublishedYet")
            }
        ] : [
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.unfinishedModules"),
                iconCls: "icon-in-progressmodule",
                filterFn: function (module) {
                    return !module.isModuleCompleted();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.finishedAllModules")
            },
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.completedModules"),
                iconCls: "icon-completedmodule",
                filterFn: function (module) {
                    return module.isModuleCompleted();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModuleFinishedYet")
            },
            {
                display: S.getLocaleText("skillDetailedView.listing.filter.allModules"),
                iconCls: "icon-all-modules",
                filterFn: function () {
                    return true;
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesAvailable")
            }
        ];
        moduleFilterItems.forEach(function (item, i) {
            item.active = this.state.selectedFilterIndex === i;
        }, this);

        return moduleFilterItems;
    },

    getFilteredModulesToDisplay: function () {
        var selectedFilterItemConfig = this.getFilterItemsConfiguration()[this.state.selectedFilterIndex];
        return this.state.modules.filter(selectedFilterItemConfig.filterFn);
    },

    getFilteredModulesEmptyMessage: function () {
        var selectedFilterItemConfig = this.getFilterItemsConfiguration()[this.state.selectedFilterIndex];
        return selectedFilterItemConfig.emptyMessage;
    },

    changeModuleListingFilter: function (selectedCategory, data, itemIndex) {
        this.setState({
            selectedFilterIndex: itemIndex
        }, function () {
            /* Skilltron.app.ConnectivityHelper.checkActiveSessions({
                 url: this.state.liveClassConfig.communicationServerUrl,
                 dbPointer: this.props.user.dbPointer
             });*/ //This is not required as we show the live class notificaiton on bell
        });
    },

    proceedToEditModule: function (moduleData) {
        this.setState({
            viewState: 3,
            moduleToEdit: moduleData
        });
    },

    proceedToDeleteModule: function (moduleId) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.deleteModuleInProgess")});
        var me = this;
        var deleteModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/delete/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data), modules = me.state.modules;
                var deletedItem = modules.findAndRemove(function (module) {
                    return module.moduleId === moduleId;
                });
                if (deletedItem) {
                    me.setState({
                        loadingState: modules.length === 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        modules: modules
                    });
                }
            }
        });
        deleteModuleOperation.submitRequest();
    },
    proceedToCopyModule: function (moduleId, moduleName) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.listing.copyLiveModuleInProgress").format(moduleName)});
        var me = this;
        var copyModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/copyLiveModule/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var newModule = JSON.parse(data), modules = me.state.modules;
                if (newModule) {
                    var moduleData = new Skilltron.model.skill.SkillModule(newModule);
                    modules.push(moduleData);
                    var liveModules = modules.filter(function (module) {
                        return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
                    });

                    var moderatableModules = liveModules.filter(function (module) {
                        var meta = JSON.parse(module.metaInformation);
                        var moderators = typeof meta.moderators !== "undefined" ? meta.moderators : [];
                        return moderators.contains(me.props.user.userId);
                    });

                    var presentableModules = liveModules.filter(function (module) {
                        var meta = JSON.parse(module.metaInformation);
                        var presenter = typeof meta.sessionPresenterId !== "undefined" ? meta.sessionPresenterId : 0;
                        return presenter === me.props.user.userId;
                    });

                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.listing.copyRenameMessage").format(moduleName),
                        okButtonClickHandler: function () {
                            me.proceedToEditModule(moduleData);
                        }
                    });
                }
                me.setState({
                    viewState: 1,
                    moderatableModules: moderatableModules,
                    presentableModules: presentableModules,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    modules: modules
                });
            }
        });
        copyModuleOperation.submitRequest();
    },
    removeModuleFromState: function (moduleId) {
        var modules = this.state.modules;
        var deletedItem = modules.findAndRemove(function (module) {
            return module.moduleId === moduleId;
        });
        this.setState({
            modules: modules
        });
    },

    showConfigSettingsScreen: function (moduleIdForAccessConfiguration) {
        this.setState({
            viewState: 5,
            moduleIdForAccessConfiguration: moduleIdForAccessConfiguration
        });
    },

    enterModuleTypeSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    enterModuleAddition: function (moduleType) {
        this.setState({
            moduleTypeForCreation: moduleType,
            viewState: 3
        });
    },

    createModule: function (topicName, moduleData) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.creationInProgress")});

        var me = this;
        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId, // moduleData will have skillId
            topicId: null, // TODO: Can be non-Null
            topicName: topicName,
            logoIdentifier: LogoLoader.getLogoIdentifier()
        }, moduleData);

        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleData.getCreateMethodName()),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data),
                    modules = me.state.modules, moderatableModules = [], presentableModules = [];
                moduleData.consumeCreateMethodResult(result);
                modules.push(moduleData);
                var liveModules = modules.filter(function (module) {
                    return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
                });

                moderatableModules = liveModules.filter(function (module) {
                    var meta = JSON.parse(module.metaInformation);
                    var moderators = typeof meta.moderators !== "undefined" ? meta.moderators : [];
                    return moderators.contains(me.props.user.userId);
                });

                presentableModules = liveModules.filter(function (module) {
                    var meta = JSON.parse(module.metaInformation);
                    var presenter = typeof meta.sessionPresenterId !== "undefined" ? meta.sessionPresenterId : 0;
                    return presenter === me.props.user.userId;
                });
                me.setState({
                    viewState: 1,
                    moderatableModules: moderatableModules,
                    presentableModules: presentableModules,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    modules: modules
                });
            }
        });
        createModuleOperation.submitRequest();
    },

    backToListing: function (moduleToUpdate) {
        this.setState({
            viewState: 1,
            moduleTypeForCreation: null,
            moduleToEdit: null
        }, function () {
            if (moduleToUpdate) {
                var modules = this.state.modules;
                var moduleRecordIndex = modules.findIndex(function (module) {
                    return module.moduleId === moduleToUpdate.moduleId;
                });
                modules[moduleRecordIndex] = moduleToUpdate;
                this.setState({
                    modules: modules
                });
            }
        });
    },

    updateLiveClassesOnModulesListing: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        if (lessonIdsOfLiveSessions.length === 0) {
            return;
        }
        var modules = this.state.modules, toReRender = false;
        modules.forEach(function (module) {
            if (lessonIdsOfLiveSessions.contains(module.moduleId)) {
                module.setLiveNow(true);
                toReRender = true;
            }
        });
        if (toReRender) {
            this.setState({
                modules: modules
            });
        }
    },

    updateOffliveClassesOnModulesListing: function (lessonIdsOfOffliveSessions) {
        lessonIdsOfOffliveSessions = lessonIdsOfOffliveSessions || [];
        if (lessonIdsOfOffliveSessions.length === 0) {
            return;
        }
        var modules = this.state.modules, toReRender = false;
        modules.forEach(function (module) {
            if (module.isLiveNow && lessonIdsOfOffliveSessions.contains(module.lessonId)) {
                module.setLiveNow(false);
                toReRender = true;
            }
        });
        if (toReRender) {
            this.setState({
                modules: modules
            });
        }
    }

});
