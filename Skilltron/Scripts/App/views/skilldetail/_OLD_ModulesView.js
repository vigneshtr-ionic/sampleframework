Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ModulesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        skillId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number.isRequired,
        user: React.PropTypes.object.isRequired
    },

    getInitialState: function () {
        return {
            modules: null,
            learnerIds: null,
            liveClassConfig: null,
            moduleLearnersEditConfig: null,
            moduleTypeForCreation: null,
            moduleIdForAccessConfiguration: null,
            selectedFilterIndex: 0,
            viewState: 1 // 1 - Module Listing, 2 - Module Type Selection for Add, 3 - Add Module Form,
                         // 4 - Add Learners, 5 - Module Learners Edit, 6 - Live Module Replay Audience
        }
    },

    componentDidMount: function () {
        var me = this,
            methodName = this.isSkillMaster() ? "getSkillDetailsSummaryForSkillMaster" : "getSkillDetailsSummaryForLearner",
            modelClass = this.isSkillMaster() ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule;

        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/{1}".format(methodName, this.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillDetailsSummary = JSON.parse(data), modules = [], liveModuleIndices = [],
                    concludedLiveModules = [], toEstablishCommServerLink = false;
                skillDetailsSummary.skillModules.forEach(function (module, i) {
                    var module = new modelClass(module);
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

                if (!me.isSkillMaster()) {
                    // Re-order modules based on their pre-req dependencies for learner.
                    modules = modelClass.reorderModules(modules);
                }

                me.setState({
                    loadingState: modules.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    modules: modules,
                    learnerIds: skillDetailsSummary.learnerIds || [],
                    liveClassConfig: skillDetailsSummary.liveClassConfig
                }, function () {
                    if (concludedLiveModules.length > 0) {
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

                    if (toEstablishCommServerLink) {
                        Skilltron.app.ConnectivityHelper.checkActiveSessions({
                            url: skillDetailsSummary.liveClassConfig.communicationServerUrl,
                            dbPointer: me.props.user.dbPointer
                        });
                    }

                    if (!me.isSkillMaster()) {
                        Skilltron.app.ConnectivityHelper.bind("liveclass:started", this.updateLiveClassesOnModulesListing);
                        Skilltron.app.ConnectivityHelper.bind("liveclass:ended", this.updateOffliveClassesOnModulesListing);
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
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.listing.fetchInProgress");
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar", message, true);
    },

    showEmptyData: function () {
        var toRender;
        var canEdit = this.isSkillMaster();
        if (this.isSkillMaster()) {
            if (this.state.viewState === 1) {
                toRender = (<div className="v-span-viewport-below-top-bar">
                    <div className="modules-container empty-modules-listing">
                        <div className="hidden-lg hidden-md col-xs-12">
                            {this.getLearnersAndModulesSummaryInfo("hidden-md hidden-lg modules-summary-info-top", canEdit, false)}
                            <div className="text-center center-message">
                                You don't have any {S.getLocaleText("common.modules")}...
                            </div>
                        </div>
                        <div className="hidden-sm hidden-xs col-xs-12">
                            <SkilltronUI.util.AddYourFirst typeName={S.getLocaleText("common.modules")}
                                                           onAdd={this.enterModuleTypeSelection}/>
                            {this.getLearnersAndModulesSummaryInfo("hidden-xs hidden-sm  modules-summary-info-side", canEdit, false)}
                        </div>
                    </div>
                </div>);

            } else if (this.state.viewState === 2) {
                toRender = <SkilltronUI.view.skilldetail.ModuleTypeSelector user={this.props.user}
                                                                            onSelect={this.enterModuleAddition}
                                                                            onCancel={this.backToListing}/>;
            } else if (this.state.viewState === 3) {
                toRender =
                    <SkilltronUI.view.skilldetail.ModuleCreationHelper moduleType={this.state.moduleTypeForCreation}
                                                                       skillId={this.props.skillId}
                                                                       user={this.props.user}
                                                                       onCreate={this.createModule}
                                                                       onCancel={this.backToListing}/>;
            }
            else if (this.state.viewState === 4) {

                toRender = this.getUserListWidget();
            }
        } else {
            toRender = this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar",
                S.getLocaleText("skillDetailedView.listing.noModulesAvailable"));
        }

        return toRender;
    },

    showData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var modulesListing = [];
            var canEdit = this.isSkillMaster(),
                filteredModules = this.getFilteredModulesToDisplay();

            filteredModules.forEach(function (module) {
                var moduleLearners = null;
                if (this.state.moduleLearnersEditConfig && this.state.moduleLearnersEditConfig.moduleId === module.moduleId) {
                    moduleLearners = [].concat(this.state.moduleLearnersEditConfig.moduleLearners);
                    module.setMetaInformation({
                        scheduledDate: this.state.moduleLearnersEditConfig.scheduledDate,
                        sessionDuration: this.state.moduleLearnersEditConfig.sessionDuration,
                        learnerCount: this.state.moduleLearnersEditConfig.moduleLearners.length,
                        sessionPresenterId: this.state.moduleLearnersEditConfig.sessionPresenterId,
                        sessionPresenterName: this.state.moduleLearnersEditConfig.sessionPresenterName
                    });
                }
                var key = "module-{0}".format(module.moduleId);
                modulesListing.push(
                    <SkilltronUI.view.skilldetail.ModuleRenderHelper key={key} editable={canEdit && module.isDraft()}
                                                                     skillId={this.props.skillId}
                                                                     moduleLearners={moduleLearners}
                                                                     onEditModuleLearners={this.showModuleLearnersEditScreen}
                                                                     liveClassConfig={this.state.liveClassConfig}
                                                                     onConfigSettings={this.showConfigSettingsScreen}
                                                                     user={this.props.user}
                                                                     userContext={this.props.userContext}
                                                                     moduleData={module}/>);
            }, this);

            if (filteredModules.length === 0) {
                modulesListing =
                    <div className="center-message text-center">{this.getFilteredModulesEmptyMessage()}</div>;
            }

            toRender = (
                <div className="row v-span-viewport-below-top-bar modules-container">
                    <div className="col-xs-12 panel-header">
                        <span className="hidden-xs hidden-sm panel-header-text">
                            {S.getLocaleText("skillDetailedView.listing.heading")}
                        </span>
                        {this.getModuleFilterDropdown()}
                        {this.getLearnersAndModulesSummaryInfo("hidden-md hidden-lg modules-summary-info-top", canEdit, true)}
                    </div>
                    <div className="hidden-xs hidden-sm col-md-2 module-filters">
                        <SkilltronUI.util.FilterHelper filterItems={this.getFilterItemsConfiguration()}
                                                       onSelect={this.filterModulesList}/>
                    </div>
                    <ul className="col-xs-12 col-md-8 modules-list-container">
                        {modulesListing}
                    </ul>
                    {this.getLearnersAndModulesSummaryInfo("hidden-xs hidden-sm col-md-2 modules-summary-info-side", canEdit, true)}
                </div>);
        } else if (this.state.viewState === 2) {
            toRender = <SkilltronUI.view.skilldetail.ModuleTypeSelector user={this.props.user}
                                                                        onSelect={this.enterModuleAddition}
                                                                        onCancel={this.backToListing}/>;
        } else if (this.state.viewState === 3) {
            toRender = <SkilltronUI.view.skilldetail.ModuleCreationHelper moduleType={this.state.moduleTypeForCreation}
                                                                          user={this.props.user}
                                                                          skillId={this.props.skillId}
                                                                          onCreate={this.createModule}
                                                                          onCancel={this.backToListing}/>;
        } else if (this.state.viewState === 4) {
            toRender = this.getUserListWidget();
        } else if (this.state.viewState === 5) {
            var getAllLearnersUnderSkillOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAllLearnersUnderSkill"),
                parameterString: JSON.stringify({
                    skillId: this.props.skillId,
                    learnerIdsToExclude: [this.props.user.userId]
                })
            });
            var config = this.state.moduleLearnersEditConfig;
            toRender = <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                                      ajaxOperation={getAllLearnersUnderSkillOperation}
                                                      identifierColumn="userId"
                                                      defaultSelectedList={config.defaultSelectedList}
                                                      title={config.title}
                                                      proceedButtonLabel={config.proceedButtonLabel}
                                                      onProcessSelection={this.registerInviteesForModuleUpdate}
                                                      onCancel={this.cancelEditAndGoBackToListing}
                                                      columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>;
        } else if (this.state.viewState === 6) {
            toRender =
                <SkilltronUI.view.skilldetail.LiveModuleSettingsConfigurator
                    liveModuleId={this.state.moduleIdForAccessConfiguration}
                    onDone={this.backToListing}
                    onCancel={this.backToListing}/>;
        }

        return toRender;
    },

    getUserListWidget: function () {
        var getAllLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAllLearners"),
            parameterString: JSON.stringify([])
        });

        return <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                              ajaxOperation={getAllLearnersOperation}
                                              identifierColumn="userId"
                                              defaultSelectedList={this.state.learnerIds}
                                              markDefaultSelectionAsReadonly={true}
                                              title={this.getSearchWidgetTitle}
                                              proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                                              onProcessSelection={this.saveNewLearners}
                                              onCancel={this.backToListing}
                                              columns={Skilltron.model.User.getUserSearchWidgetConfig()}/>;
    },

    isSkillMaster: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    },

    getModuleFilterDropdown: function () {
        var filterItemRenderer = function (filterItem) {
            return (
                <div className="module-filter-item">
                    <AppIcon iconCls={filterItem.iconCls}/>
                    <div className="item-text">{filterItem.name}</div>
                </div>);
        };

        return <SkilltronUI.util.Dropdown ctrCls="hidden-md hidden-lg module-filter-dropdown"
                                          items={this.getFilterItemsConfiguration()}
                                          valueRenderFunction={filterItemRenderer}
                                          onSelect={this.changeModuleListingFilter}/>;
    },

    getFilterItemsConfiguration: function () {
        var moduleFilterItems = this.isSkillMaster() ? [
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.allModules"),
                iconCls: "icon-all-modules",
                filterFn: function () {
                    return true;
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesAvailable")
            },
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.draftModules"),
                iconCls: "icon-draftmodule",
                filterFn: function (module) {
                    return module.isDraft();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesInDraft")
            },
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.publishedModules"),
                iconCls: "icon-publishedmodule",
                filterFn: function (module) {
                    return !module.isDraft();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModulesPublishedYet")
            }
        ] : [
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.unfinishedModules"),
                iconCls: "icon-in-progressmodule",
                filterFn: function (module) {
                    return !module.isModuleCompleted();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.finishedAllModules")
            },
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.completedModules"),
                iconCls: "icon-completedmodule",
                filterFn: function (module) {
                    return module.isModuleCompleted();
                },
                emptyMessage: S.getLocaleText("skillDetailedView.listing.noModuleFinishedYet")
            },
            {
                name: S.getLocaleText("skillDetailedView.listing.filter.allModules"),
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
            Skilltron.app.ConnectivityHelper.checkActiveSessions({
                url: this.state.liveClassConfig.communicationServerUrl,
                dbPointer: this.props.user.dbPointer
            });
        });
    },

    filterModulesList: function (selectedCategory, itemIndex) {

        this.setState({
            selectedFilterIndex: itemIndex
        }, function () {
            Skilltron.app.ConnectivityHelper.checkActiveSessions({
                url: this.state.liveClassConfig.communicationServerUrl,
                dbPointer: this.props.user.dbPointer
            });
        });
    },

    getLearnersAndModulesSummaryInfo: function (ctrCls, canEdit, includeModuleSummary) {
        var addLearnerButton = !canEdit ? "" :
            <AppButton
                buttonCls={"hidden-xs " + (this.state.learnerIds.length === 0 ? "icon-add-white" : "icon-manage-learners")}
                buttonIconCls={this.state.learnerIds.length === 0 ? "icon-add" : "icon-manage-audience"}
                clickHandler={this.addNewLearners}/>;
        var filteredModules = this.getFilteredModulesToDisplay();

        var moduleSummaryContainer = '';
        if (includeModuleSummary) {
            var addModuleButton = !canEdit ? "" :
                <AppButton buttonCls="icon-add-white" buttonIconCls="icon-add"
                           clickHandler={this.enterModuleTypeSelection}/>;

            moduleSummaryContainer = (
                <SkilltronUI.util.ChevronDisplay ctrCls="hidden-xs" chevronBgCls="hidden-xs hidden-sm">
                    <div className="display-info">
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.modules")}
                                                        displayValue={filteredModules.length} isLinear={true}
                                                        ctrCls="hidden-md hidden-lg" clsName="icon-modules"/>
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.modules")}
                                                        displayValue={filteredModules.length}
                                                        ctrCls="hidden-xs hidden-sm" clsName="icon-modules"/>
                        {addModuleButton}
                    </div>
                </SkilltronUI.util.ChevronDisplay>);
        }

        return (
            <div className={ctrCls}>
                <SkilltronUI.util.ChevronDisplay chevronBgCls="hidden-xs hidden-sm">
                    <div className="display-info">
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.learners")}
                                                        displayValue={this.state.learnerIds.length} isLinear={true}
                                                        ctrCls="hidden-md hidden-lg" clsName="icon-learner"/>
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.learners")}
                                                        displayValue={this.state.learnerIds.length}
                                                        ctrCls="hidden-xs hidden-sm" clsName="icon-learner"/>
                        {addLearnerButton}
                    </div>
                </SkilltronUI.util.ChevronDisplay>
                {moduleSummaryContainer}
            </div>
        );
    },

    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
            .format(selectedLearnerCount);
    },

    showModuleLearnersEditScreen: function (moduleLearnersEditConfig) {
        this.setState({
            viewState: 5,
            moduleLearnersEditConfig: moduleLearnersEditConfig
        });
    },

    showConfigSettingsScreen: function (moduleIdForAccessConfiguration) {
        this.setState({
            viewState: 6,
            moduleIdForAccessConfiguration: moduleIdForAccessConfiguration
        });
    },

    registerInviteesForModuleUpdate: function (selectedLearners) {
        var newLearners = selectedLearners.map(function (learner) {
            return new Skilltron.model.User(learner.data);
        });

        //modifiying meta information of the module.
        var moduleLearnersEditConfig = Utils.extend({}, this.state.moduleLearnersEditConfig);
        moduleLearnersEditConfig.moduleLearners = newLearners;

        var metaInformation = JSON.stringify({
            scheduledDate: new Date(this.state.moduleLearnersEditConfig.scheduledDate),
            sessionDuration: this.state.moduleLearnersEditConfig.sessionDuration,
            learnerCount: newLearners.length,
            sessionPresenterId: this.state.moduleLearnersEditConfig.sessionPresenterId,
            sessionPresenterName: this.state.moduleLearnersEditConfig.sessionPresenterName
        });

        //parsing learner ids
        var learnerIds = newLearners.map(function (learner) {
            return parseInt(learner.userId);
        });

        var dataToSave = {
            skillId: this.props.skillId,
            moduleId: this.state.moduleLearnersEditConfig.moduleId,
            name: this.state.moduleLearnersEditConfig.name,
            description: this.state.moduleLearnersEditConfig.description,
            lessonId: this.state.moduleLearnersEditConfig.lessonId,
            metaInformation: metaInformation,
            learnerIds: learnerIds
        };

        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Saving participant details"});

        var saveModifiedParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateLiveModule"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                var result = JSON.parse(data);
                me.setState({
                    viewState: 1,
                    moduleLearnersEditConfig: moduleLearnersEditConfig
                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveModifiedParticipantsOperation.submitRequest();

    },

    cancelEditAndGoBackToListing: function () {
        this.setState({
            viewState: 1,
            moduleLearnersEditConfig: null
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

    addNewLearners: function () {
        this.setState({
            viewState: 4
        });
    },

      saveNewLearners: function (selectedLearners) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.addLearners.saveInProgress", null, selectedLearners.length)
                .format(selectedLearners.length)
        });

        var me = this,
            newLearners = selectedLearners.filter(function (selectedLearner) {
                var selectedLearnerId = parseInt(selectedLearner.data.userId);
                return !this.state.learnerIds.contains(selectedLearnerId);
            }, this),
            newLearnerIds = newLearners.map(function (learner) {
                return parseInt(learner.data.userId);
            });
        var learnersToAdd = {
            skillId: this.props.skillId,
            learnerIds: newLearnerIds
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapLearnerstoSkill"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (result) {
                    me.state.learnerIds = me.state.learnerIds.concat(newLearnerIds); // Add all values in newLearnerIds into me.state.learnerIds
                    me.setState({
                        viewState: 1,
                        learnerIds: me.state.learnerIds
                    });
                }
            }
        });
        saveNewLearnersOperation.submitRequest();
    },

    createModule: function (topicName, moduleData) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.creationInProgress")});

        var me = this;
        var moduleToCreate = Utils.extend({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: topicName
        }, moduleData);

        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleData.getCreateMethodName()),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data),
                    modules = me.state.modules;
                moduleData.consumeCreateMethodResult(result);
                modules.push(moduleData);
                me.setState({
                    viewState: 1,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    modules: modules
                });
            }
        });
        createModuleOperation.submitRequest();
    },

    backToListing: function () {
        this.setState({
            viewState: 1
        });
    },

    updateLiveClassesOnModulesListing: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];
        if (lessonIdsOfLiveSessions.length === 0) {
            return;
        }
        var modules = this.state.modules, toReRender = false;
        modules.forEach(function (module) {
            if (lessonIdsOfLiveSessions.contains(module.lessonId)) {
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
