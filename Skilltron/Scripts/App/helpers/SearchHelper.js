Utils.namespace("Skilltron.app");

Skilltron.app.SearchHelper = (function(){
    /**
     * 1. Local storage for maintaining search results
     * 2. Perform search => Do nlp or non-nlp search based on user
     * 3. Retrieve search results as promise object
     */

    //caches the search result for a given search text
    var _localCache = {};
    var _SearchTypes = {
        MODULES: 1,
        ARTIFACTS: 2,
        JOURNEY: 3,
        MODULEWITHACTIVITY: 4
    };

    var _performSearch = function(params, ignoreCache){
        ignoreCache     = !!ignoreCache;
        params          = params || {};
        var user        = params.user,
            userContext = params.userContext,
            searchType  = params.searchType || _SearchTypes.MODULES;
        if(!user || user._retrievingUser === true) { return; }
        //clear cache
        _clearCache(params);

        /**
         * check search term and based on conditions
         * perform search or fake search
         * USECASE: Targeted search is only allowed for module therefore
         * artifact search can just return empty results (perform fake search)
         */
        var deferred;
        if(_canPerformSearch(params, searchType)){
            deferred = new Promise(function(resolve, reject){
                //pick the right url
                var reqUrl = _getApiUrl(user, userContext, searchType);

                //construct the payload
                var payload = JSON.stringify(_getSearchPayload(params,user));
                var searchOpertaion = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl(reqUrl),
                    parameterString: payload,
                    suppressEvents: true,
                    callback: function(responseText){
                        var response = JSON.parse(responseText);
                        var searchResult = _parseResult(response, params);
                        if(params.canMapArtifactsToSkillId && params.searchType === _SearchTypes.ARTIFACTS && searchResult.searchResults.length > 0) {
                            searchResult.searchResults.forEach(function(artifacts) {
                                artifacts.skillId = params.skillId;
                            });
                        }
                        //store the cache
                        return resolve(searchResult);
                    }
                });
                searchOpertaion.submitRequest();
            });
        } else {
            deferred = new Promise(function(resolve, reject){
                setTimeout(function() {
                    resolve(_getEmptyResult(params, searchType, userContext));
                }, 1000);
            })
        }
        if(!ignoreCache){
            _setCache(params, deferred);
        }
        return deferred;
    }

    var _canPerformSearch = function(params, searchType){
        //only artifact search has restrictions on when not to search
        //i.e. targeted column search should not trigger artifact search
        if(searchType !== _SearchTypes.ARTIFACTS) { return true; }
        var columnSearchTerms = ["program", "module", "type", "partner", "skill"];
        return columnSearchTerms.findIndex(function(col){
            var regex = new RegExp("\\b{0}:(.*?)".format(col));
            return regex.test(params.searchText);
        }) === -1;

    }

    var _getEmptyResult = function(params, searchType, userContext){
        if(Skilltron.model.User.isTeacher(userContext)){
            return {
                programs    : [],
                skills      : [],
                modules     : [],
                searchText  : params.searchText,
                currentPath : params.currentPath
            };
        }
        if(searchType == _SearchTypes.ARTIFACTS){
            return {
                searchText          : params.searchText,
                skillIdFilter       : params.skillId || 0,
                skillFilterName     : params.skillFilterName,
                searchResults       : [],
                facets              : [],
                totalRecordsCount   : 0,
                currentPath         : params.currentPath,
                duration            : 0
            };
        } else {
            return {
                searchText          : params.searchText,
                skillIdFilter       : params.skillId || 0,
                skillFilterName     : params.skillFilterName,
                searchResults       : [],
                pageSize            : params.pageSize || 50,
                skipCount           : params.skipCount || 0,
                facets              : [],
                totalRecordsCount   : 0,
                currentPath         : params.currentPath
            };
        }
    }

    var _getApiUrl = function(user, userContext, searchType){
        if(searchType === _SearchTypes.ARTIFACTS){
            return "api/artifacts/search";
        }
        if(searchType === _SearchTypes.MODULEWITHACTIVITY)
        {
            return "api/module/getSkillMasterModules";
        }
        if(searchType === _SearchTypes.JOURNEY)
        {
            return "api/module/{0}".format(user.isNLPSearchEnabled() ? "nlpSearch" : "getSkillMasterModules");
        }
        if(Skilltron.model.User.isLearner(userContext)) {
            return "api/module/{0}".format(user.isNLPSearchEnabled() ? "nlpsearch" : "safesearch");
        }else if(Skilltron.model.User.isTeacher(userContext)){
            return "api/program/getTrainerSearchResultCount";
        }
    }

    var _getSearchPayload = function(params,user){
        if(params.searchType === _SearchTypes.ARTIFACTS){
            return _artifactsSearchPayload(params);
        }

        if(params.searchType === _SearchTypes.JOURNEY || params.searchType === _SearchTypes.MODULEWITHACTIVITY) {
            return _journeySearchPayload(params,user);
        }

        if(Skilltron.model.User.isLearner(params.userContext)) {
            return _learnerSearchPayload(params);
        } else if(Skilltron.model.User.isTeacher(params.userContext)){
            return _trainerSearchPayload(params);
        }
    }

    var _learnerSearchPayload = function(params){
        params = params || {};
        return {
            skillId         : params.skillId || 0,
            stringParameter : params.searchText,
            pageSize        : params.pageSize === 0 ? 0 : params.pageSize || 50, // Considering 0 as well, to get only Facets
            skipCount       : params.skipCount || 0,
            filters         : params.filters,
            sortType        : params.sortType,
            toExcludeEnrolledModules : !!params.toExcludeEnrolledModules,
            defaultFilters: params.defaultFilters || [],
            toIncludeProficiecyLevelFilter: !!params.toIncludeProficiecyLevelFilter,
            includeClassRoomBatchDetails: false
        };
    }

    var _trainerSearchPayload = function(params){
        params = params || {};
        return {
            stringParameter: params.searchText,
            includeClassRoomBatchDetails: false
        }
    }

    var _artifactsSearchPayload = function(params){
        params = params || {};
        return {
            stringParameter : params.searchText,
            filters         : params.filters,
            skillId         : params.skillId || 0,
            pageSize        : params.pageSize || 50,
            skipCount       : params.skipCount || 0,
            filterEnrolledArtifacts: !!params.filterEnrolledArtifacts,
            isTrainerSearch: Skilltron.model.User.isTeacher(params.userContext)
        }
    }

    var _journeySearchPayload = function (params,user) {
        params = params || {};
        if(user.isNLPSearchEnabled() && !params.isActivitySearch)
        {
            return {
                skillId: params.skillId || 0,
                stringParameter: params.searchText,
                pageSize: params.pageSize || 50,
                skipCount: params.skipCount || 0,
                filters: params.filters,
                defaultFilters: params.defaultFilters,
                isTrainerSearch: true,
                moduleIdsToExclude: params.moduleIdsToExclude || [],
                toIncludeProficiecyLevelFilter: !!params.toIncludeProficiecyLevelFilter,
                includeClassRoomBatchDetails :false
            }
        } else {
            return {
                skillId : params.skillId || 0,
                isJourneyMode: true,
                stringParameter: params.searchText,
                isActivitySearch: params.isActivitySearch
            }
        }
    }

    var _parseResult = function(response, params){
        //localize duration facet options labels
        response = _localizeFacetLabels(response);
        if(params.searchType === _SearchTypes.ARTIFACTS){
            return _parseArtifactResult(response, params);
        }
        if(params.searchType === _SearchTypes.JOURNEY || params.searchType === _SearchTypes.MODULEWITHACTIVITY){
            return _parseJourneyResult(response,params);
        }
        if(Skilltron.model.User.isLearner(params.userContext)) {
            return _parseLearnerResult(response, params);
        } else if (Skilltron.model.User.isTeacher(params.userContext)) {
            return _parseTrainerContentResult(response, params);
        }
    }

    var _localizeFacetLabels = function(response){
        (response.facets || []).forEach(function(facet){
            if(facet.fieldName === "ESTIMATED_DURATION"){
                (facet.options || []).forEach(function(opt){
                    switch (opt.value) {
                        case "S":
                            opt.label = S.getLocaleText("exploreView.resultsFilter.moduleDurationOptions.short");
                            break;
                        case "M":
                            opt.label = S.getLocaleText("exploreView.resultsFilter.moduleDurationOptions.medium");
                            break;
                        case "L":
                            opt.label = S.getLocaleText("exploreView.resultsFilter.moduleDurationOptions.long");
                            break;

                        default:
                            break;
                    }
                })
            }
        });
        return response;
    }

    var _parseTrainerContentResult = function(response, params){
        return {
            moduleSearchCount : (response.moduleSearchCount || 0),
            moduleWithActivitySearchCount : (response.moduleWithActivitySearchCount || 0),
            skillSearchCount : (response.skillSearchCount || 0),
            programSearchCount : (response.programSearchCount || 0),
            searchText : params.searchText,
            currentPath : params.currentPath
        }
    }

    var _parseLearnerResult = function(response, params){
        params = params || {};
        var modules = (response.results || response).map(function (module) {
            return new Skilltron.model.skill.LearnerSkillModule(module);
        });
        return {
            searchText          : params.searchText,
            skillIdFilter       : params.skillId || 0,
            skillFilterName     : params.skillFilterName,
            searchResults       : modules,
            pageSize            : params.pageSize || 50,
            skipCount           : params.skipCount || 0,
            facets              : response.facets,
            totalRecordsCount   : response.totalRecordsCount || modules.length,
            currentPath         : params.currentPath
        };
    };

    var _parseArtifactResult = function(response, params){
        params = params || {};

        //move the skills that applied as filter to top of skill list within artifacts
        if(params.filters
            && params.filters.length > 0
            && params.filters.findIndex(function(f){return f.fieldName == 'disprz_skill_ids'}) > -1
        ){
            var filteredSkillNames = (params.filters
                .find(function(f){return f.fieldName == 'disprz_skill_ids'})
                .options || []).map(function(skills) {
                return skills.label;
            });

            response.results.forEach(function(rec){
                if(rec.skills && rec.skills.length > 1) {
                    var skillName = rec.skills.find(function(skill) {
                        return filteredSkillNames.contains(skill);
                    })
                    if(skillName){
                        var index = rec.skills.indexOf(skillName)
                        rec.skills[index] = rec.skills[0];
                        rec.skills[0] = skillName;

                        var skillId = rec.disprz_skill_ids[index];
                        rec.disprz_skill_ids[index] = rec.disprz_skill_ids[0];
                        rec.disprz_skill_ids[0] = skillId;
                    }
                }
            });
        }

        var artifacts = response.results.map(function(artifact){
            return Skilltron.model.ArtifactModule.getArtifactModuleData(artifact);
        });
        var filterOrder = {'type': 1, 'source': 2, 'disprz_skill_ids': 3};
        var knownFiltersCount = Object.keys(filterOrder).length;
        var sortedFacets = response.filterFacets.sort(function(a,b){
                return (filterOrder[a.fieldName] || knownFiltersCount) - (filterOrder[b.fieldName] || knownFiltersCount)
        });
        var skillFilterFacet = sortedFacets.find(function(facet){
            return facet.fieldName === 'disprz_skill_ids';
        });
        if(!!skillFilterFacet){
            var skillsInTop50 = artifacts.reduce(function(skillMap, artifact){
                (artifact.skills || []).forEach(function(s){
                    if(!skillMap[s]){
                        skillMap[s] = 0;
                    }
                    skillMap[s]++;
                });
                return skillMap
            }, {});
            var facetOptions = skillFilterFacet.options;
            var topOptions = facetOptions.filter(function(o) { return !!skillsInTop50[o.value]; });
            var otherOptions = facetOptions.filter(function(o){
                return topOptions.findIndex(function(tOption){
                    return tOption.value === o.value;
                }) === -1;
            });
            topOptions.sort(function(a,b){
                return skillsInTop50[b.value] - skillsInTop50[a.value];
            });
            otherOptions.sort(function(a,b){
                return b.count - a.count;
            });
            skillFilterFacet.options = topOptions.concat(otherOptions);
            //place none at bottom
            var noneIndex = skillFilterFacet.options.findIndex(function(o){ return o.value.toLowerCase() === 'none'; });
            if(noneIndex > -1){
                var noneOption = skillFilterFacet.options.splice(noneIndex, 1);
                skillFilterFacet.options = skillFilterFacet.options.concat(noneOption);
            }
        }

        //delete all the counts in facet options
        // sortedFacets.forEach(function(f){
        //     f.options.forEach(function(o){
        //         delete o.count;
        //     });
        // });
        return {
            searchText          : params.searchText,
            skillIdFilter       : params.skillId || 0,
            skillFilterName     : params.skillFilterName,
            searchResults       : artifacts,
            facets              : sortedFacets,
            totalRecordsCount   : response.count,
            currentPath         : params.currentPath,
            duration            : response.searchDuration,
            scrollId            : response.scrollId
        }
    }

    var _parseJourneyResult = function(response, params){
        params = params || {};
        var modules = (response.results || response.recommendedModules || []).map(function (module) {
            return new Skilltron.model.JourneyModule(module);
        });
        return {
            searchText          : params.searchText,
            skillIdFilter       : params.skillId || 0,
            skillFilterName     : params.skillFilterName,
            searchResults       : modules,
            pageSize            : params.pageSize || 50,
            skipCount           : params.skipCount || 0,
            facets              : response.facets,
            totalRecordsCount   : response.totalRecordsCount || modules.length,
            currentPath         : params.currentPath
        };
    };

    var _prepCachedResult = function(deferred,params) {
        var artifactResults;
        var viewedOrCompletedArtifacts = null;
        try {
            viewedOrCompletedArtifacts = JSON.parse(sessionStorage.getItem('viewedOrCompletedArtifacts'));
        }
        catch (e) {
            viewedOrCompletedArtifacts = null;
        }
        if(viewedOrCompletedArtifacts && viewedOrCompletedArtifacts?.length > 0){
            deferred.then((result) => {
                if (params.searchType === _SearchTypes.ARTIFACTS && result.searchResults.length > 0) {
                        result["searchResults"] = result?.searchResults?.map((searchResult) => {
                            var viewedOrCompletedArtifact =
                                viewedOrCompletedArtifacts.find((artifact) => {
                                    return (
                                        artifact.moduleId ==
                                        searchResult?.moduleId
                                    );
                                });
                            //Update status for Artifact 
                            if(viewedOrCompletedArtifact) {
                                Object.keys(viewedOrCompletedArtifact.status)?.map((key) => {
                                    searchResult[key] = viewedOrCompletedArtifact.status[key]
                                })
                                return new Skilltron.model.ArtifactModule(searchResult);
                            }
                            return searchResult;
                        })
                }
                artifactResults = result;
            })
        }
        if (artifactResults) {
            deferred = new Promise(function (resolve, reject) {
                resolve(artifactResults)
            })
        }
        return deferred;
    }


    var _getSafeResults = function(params, ignoreCache = false){
        params = params || {};
        if(_isCached(params) && !ignoreCache){
            var deferred = _getCache(params);
            deferred = _prepCachedResult(deferred,params);
            return deferred;
        }
        return _performSearch(params);
    }

    var _getHash = function(params){
        params = params || {};
        return btoa(unescape(encodeURIComponent(JSON.stringify({
            searchText: params.searchText,
            skillId: params.skillId || 0,
            searchType: params.searchType || _SearchTypes.MODULES
        }))));
    }

    var _getCache = function(params){
        return _localCache[_getHash(params)];
    }

    var _isCached = function(params){
        return _localCache.hasOwnProperty(_getHash(params));
    }

    var _setCache = function(params, result){
        _localCache[_getHash(params)] = result;
    }

    var _clearCache = function(params){
        delete _localCache[_getHash(params)];
    }

    var _clearAllCache = function(){
        _localCache = {};
    };
    var _getFilterConfig = function () {
        return {
            "completionStatus": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts",
                optionCtrCls: "artifact-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.completionFilterHeading");
                }
            },
            "MODULE_AUTHOR": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "",
                optionCtrCls: "",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.relevanceHeading");
                }
            },
            "SKILL_ID": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "skills competency-level",
                optionCtrCls: "skill-option",
                getTitle: function(titleKey){
                    return "{0} {1}".format(titleKey, S.getLocaleText("common.conditionalSkills"));
                }
            },
            "PROGRAM_ID": {
                getCtrCls:function(){ return "program-filters-ctr"; },
                titleCtrCls: "programs competency-level",
                optionCtrCls: "program-option",
                getTitle: function(titleKey){
                    return "{0} {1}".format(titleKey, S.getLocaleText("common.programs"));
                }
            },
            "PARTNER_NAME": {
                getCtrCls:function(){ return "module-type-filters-ctr"; },
                titleCtrCls: "module-types",
                optionCtrCls: "module-type-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleSegmentHeading");
                }
            },
            "PRIMARY_MODULE_TAGS": {
                getCtrCls:function(){ "module-tag1-filters-ctr" },
                titleCtrCls: "module-tags",
                optionCtrCls: "module-tag-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.tag1Heading");
                }
            },
            "SECONDARY_MODULE_TAGS": {
                getCtrCls:function(){ "module-tag2-filters-ctr"; },
                titleCtrCls: "module-tags",
                optionCtrCls: "module-tag-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.tag2Heading");
                }
            },
            "UDF_ASSOCIATIONS": {
                getCtrCls:function(){ return "module-udf-filters-ctr"; },
                titleCtrCls: "user-defined-field",
                optionCtrCls: "field-list-item-option",
                getTitle: function(titleKey){
                    return S.getLocaleText("exploreView.resultsFilter.targetUDFheading").format(titleKey);
                }
            },
            "MODULE_DATES": {
                getCtrCls:function(){ return "module-date-filters-ctr"; },
                titleCtrCls: "module-date-options",
                optionCtrCls: "module-date-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleDatesHeading");
                }
            },
            "LANGUAGES": {
                getCtrCls:function(){ return "module-language-filters-ctr"; },
                titleCtrCls: "module-language-options",
                optionCtrCls: "module-language-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleLanguageHeading");
                }
            },
            "TARGET_COMPETENCY_LEVEL": {
                getCtrCls:function(){ return "module-competency-filters-ctr"; },
                titleCtrCls: "module-competency-options",
                optionCtrCls: "module-competency-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleCompetencyLevelHeading");
                }
            },
            "ESTIMATED_DURATION": {
                getCtrCls:function(){ return "module-language-filters-ctr"; },
                titleCtrCls: "module-language-options",
                optionCtrCls: "module-language-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleDurationHeading");
                }
            },
            "type": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts-type",
                optionCtrCls: "artifact-type-option",
                titleKey: "artifactTypes",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.artefactTypesHeading");
                }
            },
            "source": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts-source",
                optionCtrCls: "artifact-source-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.sources");
                }
            },
            "disprz_skill_ids": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts",
                optionCtrCls: "artifact-option",
                getTitle: function(){
                    return S.getLocaleText("common.conditionalSkills");
                }
            },
            "language": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts",
                optionCtrCls: "artifact-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.moduleLanguageHeading");
                }
            },
            "published_date": {
                getCtrCls:function(){ return ""; },
                titleCtrCls: "artifacts",
                optionCtrCls: "artifact-option",
                getTitle: function(){
                    return S.getLocaleText("exploreView.resultsFilter.publishedOnHeading");
                }
            },
        };
    };

    var _getSelectedFilters = function (selectedFilters, filterProps) {
        var existingFilter = selectedFilters.find(function(filter){
            return filter.fieldName === filterProps.fieldName
        });
        if (existingFilter && existingFilter.options.length > 0) {
            existingFilter.options = filterProps.selectedOptions;
        }
        else {
            selectedFilters.push({
                "fieldName": filterProps.fieldName,
                "options": filterProps.selectedOptions,
                "titleKey": filterProps.facetTitleKey
            });
        }
        return selectedFilters.filter(function (filter) {
            return filter.options && filter.options.length > 0
        });
    };

    var _storeArtifact = function(artifact, status) {
        var artifactResult;
        try{
            artifactResult = JSON.parse(sessionStorage.getItem('viewedOrCompletedArtifacts') || []);
        }
        catch(e) { 
            artifactResult = [];
        }
        var existingArtifactIndex = artifactResult.findIndex((result) => { return  result.moduleId === artifact})
        if(existingArtifactIndex !== -1){
            artifactResult[existingArtifactIndex]["status"] = {...existingArtifactIndex["status"], ...status}
        }
        else{
            artifactResult = [...artifactResult,  { moduleId : artifact , status : status}]
        }
        sessionStorage.setItem('viewedOrCompletedArtifacts', JSON.stringify(artifactResult))
    }

    return {
        search: _performSearch,
        retrieve: _getSafeResults,
        isCached: _isCached,
        SearchTypes: _SearchTypes,
        getfilterConfig: _getFilterConfig,
        getSelectedFilters: _getSelectedFilters,
        storeArtifact : _storeArtifact,
        clearAllCache: _clearAllCache
    };
})();

module.exports = Skilltron.app.SearchHelper;
