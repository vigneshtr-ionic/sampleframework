Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.LearnerRecommendationFullScreenView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        whatsNewData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            whatsNewData:{}
        }
    },

    getInitialState: function () {
        return {
            modules: [],
            recommendationCategories: JSON.parse(this.props.user.getLearnerLandingPageConfiguration().recommendationCategories),
            currentCategory: null,
            udfFieldValue: null,
            isLoading: false,
            userCategoryData: this.initialiseUserCategoryData()
        }
    },

    initialiseUserCategoryData: function() {
        var data = {};
        if(this.props.whatsNewData) {
            data[Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES] = {
                modules: this.props.whatsNewData.modules.recommendedModules ? this.props.whatsNewData.modules.recommendedModules : [],
                artefacts: this.props.whatsNewData.modules.recommendedArtifactResult ? this.props.whatsNewData.modules.recommendedArtifactResult.results : []
            }
        }
        return data;
    },

    componentDidMount: function () {
        this.getRecommendationConfig();
    },

    componentWillUnmount:function(){
    },

    getRecommendationConfig: function () {
        var recommendationCategories = this.state.recommendationCategories;
        var promisesList =[];
        var udfRecommendation = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
        });
        var udfId = udfRecommendation ? udfRecommendation.value.match(/(\budf_\S+\b)/ig)[0].split("_")[1] : 0;
        var defaultFieldIds = [udfId];

        if(udfRecommendation) {
            promisesList.push(new Promise(function (resolve, reject) {
                var getUserDefinedFieldsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getUserDefinedFieldsbyIds"),
                    callType: Heuristix.AjaxCaller.MethodTypes.POST,
                    parameterString: JSON.stringify(defaultFieldIds),
                    callback: function (data) {
                        resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_UDF, data:JSON.parse(data)});

                    }
                });
                getUserDefinedFieldsOperation.submitRequest();
            }));
        } else {
            recommendationCategories.findAndRemove(function (item) {
                return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
            })
        }

        var managerRecommendations = recommendationCategories.find(function (item) {
            return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
        });

        if(managerRecommendations) {
            promisesList.push(new Promise(function (resolve, reject) {
                var checkIfManagerExists = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/checkIfManagerHasLearnerContext"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    callback: function (data) {
                        resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES, data:JSON.parse(data)});

                    }
                });
                checkIfManagerExists.submitRequest();
            }));
        } else {
            recommendationCategories.findAndRemove(function (item) {
                return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
            })
        }

        this.setState({
            recommendationCategories:recommendationCategories
        });

        if(promisesList.length > 0) {
            Promise.all(promisesList).then(this.setCategoryList);
        } else {
            this.getAllRecommendations();
        }
    },

    setCategoryList: function (results) {
        var recommendationCategories = this.state.recommendationCategories;
        if(results[0].categoryType === Skilltron.model.RecommendationCategories.BASED_ON_UDF) {
            var udfDetails = results[0].data;
            var value = null;
            if(udfDetails.length > 0) {
                var udfId = udfDetails[0].fieldId;

                var udfRecommendation = recommendationCategories.find(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
                });

                var currentUdfData = this.props.user.organizationalMetaDataFields.find(function (item) {
                    return item.fieldId == udfId
                });
                value = udfDetails[0].allowedValues.find(function (item) {
                    return item.listItemId == currentUdfData.fieldValue
                })
            }
            if (value) {
                var key = "udf_" + udfId;
                // var key2 = "udf_" + udfId;
                udfRecommendation.value = udfRecommendation.value.replace(key, value.listItemValue);
                // udfRecommendation.value = udfRecommendation.value.replace(key2, currentUdfData.fieldName);
            } else {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_UDF
                })
            }
            if(results.length > 1) {
                var isManagerCategoryAllowed = results[1].data;
                if (!isManagerCategoryAllowed) {
                    recommendationCategories.findAndRemove(function (item) {
                        return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
                    })
                }
            }
        } else {
            var isManagerCategoryAllowed = results[0].data;
            if (!isManagerCategoryAllowed) {
                recommendationCategories.findAndRemove(function (item) {
                    return item.id === Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES
                })
            }
        }

        this.setState({
            udfFieldValue : value ? value.listItemValue : null,
            recommendationCategories : recommendationCategories,
            udfIdForRecommendation: udfId
        },this.getAllRecommendations)
    },

    getAllRecommendations: function () {
        var promisesList =[];
        var udfIdForRecommendation = this.state.udfIdForRecommendation
        this.state.recommendationCategories.forEach(function (item) {
            switch(item.id) {
                case Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH:
                    promisesList.push(new Promise(function (resolve, reject) {
                        var getRecommendationBasedOnRecentSearch = new Heuristix.AjaxCaller({
                            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnRecentSearch"),
                            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                            callback: function (data) {
                                resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_YOUR_SEARCH, data:JSON.parse(data)});
                            }
                        });

                        getRecommendationBasedOnRecentSearch.submitRequest();
                    }));
                    break
                case Skilltron.model.RecommendationCategories.BASED_ON_UDF:
                    promisesList.push(new Promise(function (resolve, reject) {
                        var getRecommendationBasedOnUDF = new Heuristix.AjaxCaller({
                            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnUDFForLearner?udfId={0}".format(udfIdForRecommendation)),
                            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                            callback: function (data) {
                                resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_UDF, data:JSON.parse(data)});
                            }
                        });

                        getRecommendationBasedOnUDF.submitRequest();
                    }));
                    break
                case Skilltron.model.RecommendationCategories.BASED_ON_SKILLS:
                    promisesList.push(new Promise(function (resolve, reject) {
                        var getRecommendationBasedOnUserSkills = new Heuristix.AjaxCaller({
                            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnUserSkills"),
                            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                            callback: function (data) {
                                resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_SKILLS, data:JSON.parse(data)});
                            }
                        });

                        getRecommendationBasedOnUserSkills.submitRequest();
                    }));
                    break
                case Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES:
                    promisesList.push(new Promise(function (resolve, reject) {
                        var getRecommendationBasedOnManagerContent = new Heuristix.AjaxCaller({
                            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnManagerContent"),
                            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                            callback: function (data) {
                                resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_MANAGER_LIKES, data:JSON.parse(data)});
                            }
                        });

                        getRecommendationBasedOnManagerContent.submitRequest();
                    }));
                    break
                case Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS:
                    promisesList.push(new Promise(function (resolve, reject) {
                        var getRecommendationBasedOnTrendingModules = new Heuristix.AjaxCaller({
                            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/learner/getRecommendationBasedOnNewlyAddedToSkills"),
                            callType: Heuristix.AjaxCaller.MethodTypes.GET,
                            callback: function (data) {
                                resolve({categoryType : Skilltron.model.RecommendationCategories.BASED_ON_NEWLY_ADDED_TO_SKILLS, data:JSON.parse(data)});
                            }
                        });

                        getRecommendationBasedOnTrendingModules.submitRequest();
                    }));
                    break
            }
        });

        if(promisesList.length > 0) {
            Promise.all(promisesList).then(this.setCategoryData);
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            })
        }
    },

    setCategoryData: function (results) {
        var userCategoryData = this.state.userCategoryData;
        results.forEach(function (item) {
            userCategoryData[item.categoryType] = item.data;
        })
        this.setState({
            userCategoryData: userCategoryData,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
        })
    },

    showData: function () {
        var recommendationCategories = [];
        var userCategoryData = this.state.userCategoryData;
        this.state.recommendationCategories.forEach(function (item) {
            if(item.id == Skilltron.model.RecommendationCategories.BASED_ON_YOUR_LIKES) {
                if(userCategoryData[item.id] && (userCategoryData[item.id].modules.length > 0 || userCategoryData[item.id].artefacts.length > 0)) {
                    recommendationCategories.push(this.renderRecommendations(item.id))
                }
            } else {
                if(userCategoryData[item.id].learningItems.length > 0) {
                    recommendationCategories.push(this.renderRecommendations(item.id))
                }
            }
        },this);

        return (<div className="My-new-Skills-Listing-View-ctr recommendation-fullscreen"><div className={"Skills-Listing-ctr "}>
                    <Scrollbars>
                        <div className={"programs"}>{recommendationCategories}</div>
                    </Scrollbars>
                </div></div>)
    },

    renderRecommendations: function (id) {
        var data = this.state.userCategoryData[id];
        var content = this.getMergedList(data.modules,data.artefacts);
        var category = this.state.recommendationCategories.find(function (item) {
            return item.id === id;
        });
        var toRender  = [];
        content.forEach(function (moduleObject, i) {
            var moduleClassFn = moduleObject.isArtifact() ? Skilltron.model.ArtifactModule : Skilltron.model.skill.SkillModule;
            var module =  new moduleClassFn(moduleObject)
            module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                    toRender.push(
                        <div ref={module.moduleId} key={"div"+module.moduleId}>
                            <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                                    user={this.props.user}
                                                                                    userContext={this.props.userContext}
                                                                                    moduleData={module}
                                                                                    showSkillInfo={true}
                                                                                    onModuleItemClick={this.renderModuleDetails}
                                                                                    renderNewModuleItem={true}
                                                                                    isActive={false}
                                                                                    isExpandedViewRequired={false}
                            />
                        </div>
                    );
                    break;
            }
        }, this);

        return <div className={"program-with-skills-ctr"} key={"program-with-skills-" + id}>
                    <div className={"program-name-ctr item-differentiator "} key={"program-name-" + id}>
                        <div className={"program-name "} key={id}>
                            {Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(category,"value"))}
                        </div>
                        <div className={"description-tooltip-ctr"}>
                            <div className="description-trigger-ctr">
                                <AppIcon iconCls={category.iconCls} ctrCls={"item-image"} isNewIcon={true}/>
                            </div>
                        </div>
                    </div>
                    <div className={"Skills-Listing-View"}>
                        <SkilltronUI.util.HorizontalScroller key={4}
                                                             isLoading={this.state.isLoading}>
                            <div className={"skills"}>{toRender}</div>
                        </SkilltronUI.util.HorizontalScroller>
                    </div>
                </div>

    },


    renderModuleDetails: function (module) {
        var isArtifact = module.isArtifact();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay "}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                onEnrolled={this.removeModuleFromHistory}
                                                                                onModuleOpen={isArtifact ? this.setSelectedArtifact : Utils.emptyFn}
                                                                                user={this.props.user}
                                                                                viewSource={Skilltron.model.Artifact.ViewSource.RECOMMENDATION}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    removeModuleFromHistory: function (enrolledModule) {
        var userCategory = this.state.userCategoryData;
        Object.keys(userCategory).forEach(function(k){
            var modules = userCategory[k].modules;
            modules.findAndRemove(function(module){
                return module.moduleId===enrolledModule.moduleId
            });
        });
        this.setState({
            userCategory:userCategory
        });
    },

    setSelectedArtifact: function(module, viewSource){
        Skilltron.app.AppHelper.openArtifact(module, viewSource, true)
    },



    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-assignment"
                                            displayMsg={S.getLocaleText("corpLandPageView.recommendationsView.fetchingRecommendations")}/>);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView iconCls="icon-assignment"
                                            displayMsg={S.getLocaleText("corpLandPageView.recommendationsView.noRecommendationsFound")}/>
        );
    },

    getMergedList: function(recommendedModules,recommendedArtifacts){
        var modulesFromProps=recommendedModules;
        var artifacts = (recommendedArtifacts || []).map(Skilltron.model.ArtifactModule.getArtifactModuleData);
        var modelledModules = modulesFromProps.map(function(module){
            return new Skilltron.model.skill.SkillModule(module);
        });
        var mergedList = [];
        var j = 0;
        for (var i = 0; i < artifacts.length; i+=2, j++) {
            if(modelledModules[j]){
                mergedList = mergedList.concat(modelledModules[j]);
            }
            mergedList = mergedList.concat(artifacts.slice(i, i + 2));
        }
        if(modelledModules[j]){
            mergedList = mergedList.concat(modelledModules.slice(j));
        }
        return mergedList;
    },



});
