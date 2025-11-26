/**
 * Only one api request at a time, avoiding duplicate api calls.
 * Handles data expiration and makes fresh call if data is stale.
 * Returns promise object
 */

Utils.namespace("Skilltron.app");

var EXPIRY_DURATION = 5 * 60 * 1000; // 5 minutes

var ApiCfg = {
    LEARNER_SKILLS: {
        url: function (params) {
            return "api/skill/getSkillsForLearner/{0}".format(params.programId || 0)
        },
        parseResponse: function (response) {
            return response.map(function (skillData) {
                return new Skilltron.model.Skill(skillData);
            });
        }
    },
    LEARNER_SKILLS_BY_PROGRAM_CATEGORY: {
        url: function (params) {
            return params.searchText && params.searchText.length > 0 
                    ? Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/user/{0}/program-category?programCategoryId={1}&includeAssessmentDetails={2}&excludeNonDisprzSkills={3}&searchText={4}".format(params.userId , params.programCategoryId || 0, params.includeAssessmentDetails, params.excludeNonDisprzSkills, params.searchText))
                    : Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/user/{0}/program-category?programCategoryId={1}&includeAssessmentDetails={2}&excludeNonDisprzSkills={3}".format(params.userId , params.programCategoryId || 0, params.includeAssessmentDetails, params.excludeNonDisprzSkills));
        },
        parseResponse: function (response) {
            return response.map(function (skillData) {
                return new Skilltron.model.Skill(skillData);
            });
        }
    },
    PERSONALIZED_LEARNER_SKILLS: {
        url: function (params) {
            return Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/skills/personalised?excludeNonDisprzSkills={0}&includeUserRoleInfo={1}&includeAssessmentDetails={2}".format(!!params.excludeNonDisprzSkills, !!params.includeUserRoleInfo, !!params.includeAssessmentDetails))
        },
        parseResponse: function (response) {
            const skills = (response?.skills || response)?.map(skillData => new Skilltron.model.Skill(skillData)) || [];
            return { skills, roleDetails: response?.roleDetails || null }
        }
    },
    CHECK_SKILL_ASSESSMENT_AVAILABLE_FOR_GROWTH_LEARNER: {
        url: function () {
            return Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-assessments/pending")
        },
        callType: Heuristix.AjaxCaller.MethodTypes.HEAD,
    },
    CHECK_MANAGER_ASSESSMENT_PENDING_FOR_GROWTH_USER: {
        url: function () {
            return Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-assessments/reportees/pending")
        },
        callType: Heuristix.AjaxCaller.MethodTypes.HEAD,
    },
    GET_COMPLETION_METRICS: {
        url: function () {
            return Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-assessments/completion-metrics")
        },
        callType: Heuristix.AjaxCaller.MethodTypes.GET,
    },
    GET_MANAGER_ASSIGNED_STATUS: {
        url: function () {
            return Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl("v1/skill-assessments/manager-assigned")
        },
        callType: Heuristix.AjaxCaller.MethodTypes.HEAD,
    },
    ALL_PROGRAM_CATEGORIES: {
        url: function () {
            return "api/program/getAvailableProgramCategories";
        }
    },
    COMPETENCY_LEVELS: {
        url: function (params) {
            return "api/skill/getCompetencyLevels/{0}".format(params.programId || 0)
        }
    },
    LEARNER_MY_PROGRESS: {
        url: function (params) {
            return "api/analytics/getHomePageAnalyticsSummaryForLearner";
        }
    },
    GET_LEADERBOARD_DATA: {
        url: function (params) {
            return "api/leaderboard/getLeaderboardData";
        }
    },
    LEADERBOARD_POINT_DEFINITIONS: {
        url: function (params) {
            return "api/admin/getLeaderboardPointDefinitions";
        }
    },
    AUTHENTICATE_ADMIN_USER: {
        url: function () {
            return "api/admin/checkAuthenticatedAdminUser";
        }
    },
    MOOC_PARTNERS: {
        url: function () {
            return "api/module/getMoocPartners";
        }
    },
    PENDING_EVALUATIONS: {
        url: function () {
            return Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(`api/evaluation/getMyPendingEvaluations?timezoneOffsetInMins=${Skilltron.app.DateHelper.getTimezoneOffsetInMinutes()}`)
        },
        parseResponse: function (response) {
            return response.map(function (e) {
                return new Skilltron.model.EvaluationFeedback(e);
            }).filter(function (e) {
                var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(window.appContainer.state.appUser.getPeopleEvaluationConfig());
                return (peopleEvalConfig.isSkillBasedAssessmentEnabled() && e.is360DegreeFeedback()) ||
                    (peopleEvalConfig.isStandaloneSurveysEnabled() && e.isStandaloneFeedback()) || e.isModuleFeedback() || e.isJourneyFeedback();
            });
        }
    },
    LANGUAGE_DATA: {
        url: function (params) {
            var resFileUrl = (!params.lang || params.lang === "en") ?
                "{0}{1}Scripts/App/data/resfiles/res-{2}.json".format(location.origin, location.pathname, params.lang || "en") :
                "{0}res-{1}.json".format(LogoLoader.getLogoConfig().resFilesBlobLocation, params.lang);
            return resFileUrl;
        }
    },
    SEARCH_QUOTES: {
        url: function () {
            return "https://disprzblobindia.blob.core.windows.net/clientcontents/search-quotes.json";
        }
    },
    REPORT_BUILDER: {
        url: function () {
            return "api/admin/getReportBuilderAccessToken";
        }
    },
    GET_ALL_PROVIDERS: {
        url: function () {
            return "api/module/getAllProviders"
        }
    },
    MANAGER_TYPE_DEFINITIONS_REPORTING_TREE: {
        url: function () {
            return "api/organisationalanalytics/getManagerTypeDefinitions"
        }
    },
    MANAGER_TYPE_DEFINITIONS: {
        url: function () {
            return "api/admin/getManagerTypeDefinitions"
        }
    },
    USER_DEFINED_FIELDS: {
        url: function (toIncludeSensitiveFields) {
            return "api/user/getConfigurationDataForUserAdministration?toIncludeSensitiveFields={0}".format(toIncludeSensitiveFields ?? false);
        }
    },
    PRODUCT_PERMISSIONS: {
        url: function () {
            return "api/admin/product-permissions"
        }
    },
    UDF_FIELDS_SUMMARY: {
        url: function () {
            return "api/admin/getLimitedUserDefinedFieldsSummary"
        }
    },
    UDF_FIELDS_METADATA: {
        url: function () {
            return "api/admin/getGranularUserDefinedFieldsMetadata"
        },
        customExpiry: 5 * 60 * 1000 //60 mins
    },
    UDF_FIELDS_ALLOWED_VALUES: {
        url: function (fieldId) {
            return "api/admin/getGranularUserDefinedFieldsAllowedValues/{0}".format(fieldId)
        },
        customExpiry: 5 * 60 * 1000 //60 mins
    },
    CONTENT_ASSIGNMENT_TEAMS: {
        url: function () {
            return "api/team/getContentAssignmentTeams"
        }
    },
    PROGRAM_LISTS: {
        url: function () {
            return "api/program/getAllPrograms"
        }
    },
    SKILL_SCORES: {
        url: function () {
            return Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(
                "api/skillScores"
            );
        },
    },
    FROALA_KEY: {
        url: function () {
            return "api/system/config/froala-key";
        },
        parseResponse: function (response) {
            return response.froalaConfig;
        },
    },
    GCP_KEY: {
        url:function () {
            return "api/system/config/gcp-key";
        },
         parseResponse: function (response) {
            return response.gcpKey;
        },
    }
};

var _LearnerViewCachedItems = {
    todoWidget: "todoWidget",
    leaderboardWidget: "leaderboardWidget",
    certificatesWidget: "certificatesWidget",
    buzzWidget: "buzzWidget",
    journeyWidget: "journeyWidget",
    courseCollectionsWidget: "courseCollectionsWidget"
};

var RequestStatus = {
    PENDING: 0,
    SUCCESS: 1,
    FAILED: 2
};

Skilltron.app.StaticDataHelper = (function () {
    var _promiseCache = {};
    var _dataCache = {};

    var _setDataInCache = function (key, value) {
        _dataCache[key] = value;
    };

    var _getDataFromCache = function (key) {
        return _dataCache[key];
    };

    var _handleApiCall = function (cfg) {
        return function (params, ignoreCache) {
            params = params || {};
            return _getApiPromise(cfg, params, ignoreCache);
        }
    };

    var _getApiPromise = function (cfg, params, ignoreCache) {
        //check if the previous ajax call has expired
        var prevDeferredObj = _promiseCache[_getHash(cfg, params)];
        ignoreCache = !!ignoreCache;
        if (!_isExpired(prevDeferredObj,cfg?.customExpiry) && !ignoreCache && prevDeferredObj.status != RequestStatus.FAILED) {
            console.log("Getting data for '{0}' from promise cache".format(_getSafeUrl(cfg.url, params)));
            return prevDeferredObj;
        }

        var apiUrl = _getSafeUrl(cfg.url, params);

        var deferred = new Promise(function (resolve, reject) {
            var ajaxParams = Utils.extend({
                serviceUrl: apiUrl.startsWith("http") ? apiUrl : Skilltron.app.AppHelper.getServerUrl(apiUrl),
                callType: params.callType || cfg.callType || Heuristix.AjaxCaller.MethodTypes.GET,
                userName: params.userName,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                parameterString: params.parameterString,
                callback: function (responseText) {
                    var parseFn = cfg.parseResponse || function (d) {
                            return d
                        },
                        response = responseText ? JSON.parse(responseText) : "";
                    deferred.status = RequestStatus.SUCCESS;
                    resolve(parseFn(response));
                }
            }, params);
            var ajaxOperation = new Heuristix.AjaxCaller(ajaxParams);
            ajaxOperation.submitRequest({
                suppressServerAccessCheck: apiUrl.startsWith("http"),
                errorHandler: function (status, statusText, responseText) {
                    deferred.status = RequestStatus.FAILED;
                    reject({
                        status: status,
                        statusText: statusText,
                        responseText: responseText
                    });
                }
            });
        });
        deferred.noPeriodicExpiry = params.noPeriodicExpiry === true;
        deferred.executionTime = new Date().valueOf();
        deferred.status = RequestStatus.PENDING;
        _promiseCache[_getHash(cfg, params)] = deferred;
        console.log("Getting data for '{0}' from API".format(_getSafeUrl(cfg.url, params)));
        return deferred;
    };

    var _getSafeUrl = function (url, params) {
        //check if url is string
        if (typeof url === "string") {
            return url;
        }
        if (typeof url === "function") {
            return url.call(null, params);
        }
        throw "Unsupported typeof url. Supported types are string/function";
    };

    var _getHash = function (cfg, params) {
        if (!!cfg.hashFn) {
            return cfg.hashFn(params);
        }
        return Skilltron.app.AppHelper.encodeTo64(JSON.stringify({
            url: _getSafeUrl(cfg.url, params),
            userName: params?.userName || "",
            callType: params?.callType || cfg.callType || Heuristix.AjaxCaller.MethodTypes.GET,
            parameterString: params?.parameterString || ''
        }));
    };

    var _isExpired = function (deferredObj,customExpiry = null) {
        if (!deferredObj || !deferredObj.executionTime) {
            return true;
        }
        if (deferredObj.status == RequestStatus.PENDING) {
            return false;
        }
        const expiry = customExpiry ?? EXPIRY_DURATION
        return deferredObj.noPeriodicExpiry === true ? false : ((new Date().valueOf() - deferredObj.executionTime) > expiry);
    };

    var _handleDateFormat = function () {
        return "MMM D, YYYY [at] h:mm A";
    };

    var _handleDateFormatWithoutTime = function () {
        return "MMM D, YYYY";
    };

    var _handleDateFormatWithSuffix = function () {
        return "Do MMM YYYY"
    }

    var _clearAll = function () {
        _promiseCache = {};
        _dataCache = {};
    };

    var _clearCache = function (cfg) {
        return function (params) {
            _promiseCache[_getHash(cfg, params)] = {};
        }
    }

    var _updateCache = function (cfg) {
        return function (params, data) {
            var deferred = new Promise(function (resolve, reject) {resolve(data)});

            deferred.executionTime = _promiseCache[_getHash(cfg, params)].executionTime;
            deferred.noPeriodicExpiry = _promiseCache[_getHash(cfg, params)].noPeriodicExpiry;
            deferred.status = _promiseCache[_getHash(cfg, params)].status;

            _promiseCache[_getHash(cfg, params)] = deferred;
        };
    }

    var _splitString = (stringValue = "", charForSplit = "", removeEmptyValue = true) => {
        let splitString = stringValue.split(charForSplit);
        if (removeEmptyValue) {
            splitString = splitString.filter(value => !!(value.trim()))
        }   
        return splitString;
    }

    var _isUrlValuesMatched = (splitPathName, targetUrlSplit) => {
        return splitPathName.every((sourceText, i) => targetUrlSplit[i].startsWith("{") || targetUrlSplit[i].toLowerCase() === sourceText.toLowerCase())
    }

    var _findMatchedEventForFeedback = (events, splitPathName, callType) => {
        return events.find(event => {
            const targetUrlSplit = _splitString(event?.Event_Url, "/");
            return targetUrlSplit?.length === splitPathName?.length && _isUrlValuesMatched(splitPathName, targetUrlSplit) && (event.Method_Type === undefined || (callType !== null && event.Method_Type === callType));
        })
    }

    var _checkForSameUrl = (events, urlToCheck, callType) => {
        let matchedEvent = null;
        if (!!urlToCheck) {
            const apiUrl = new URL(urlToCheck);
            const splitPathName = _splitString(apiUrl.pathname, "/"); 
            matchedEvent = _findMatchedEventForFeedback(events, splitPathName, callType);
        }
        return matchedEvent ? [ matchedEvent ] : [];
    }

    return {
        clearAll: _clearAll,
        getLeaderboardPointDefinitions: _handleApiCall(ApiCfg.LEADERBOARD_POINT_DEFINITIONS),
        getCompetencyLevels: _handleApiCall(ApiCfg.COMPETENCY_LEVELS),
        checkAuthenticatedAdminUser: _handleApiCall(ApiCfg.AUTHENTICATE_ADMIN_USER),
        getMOOCPartners: _handleApiCall(ApiCfg.MOOC_PARTNERS),
        getReportBuilderAccessToken: _handleApiCall(ApiCfg.REPORT_BUILDER),
        getUserDefinedFields: _handleApiCall(ApiCfg.USER_DEFINED_FIELDS),
        getProductPermissions: _handleApiCall(ApiCfg.PRODUCT_PERMISSIONS),
        getUDFFieldsSummary: _handleApiCall(ApiCfg.UDF_FIELDS_SUMMARY),
        getUDFFieldsMetaData: _handleApiCall(ApiCfg.UDF_FIELDS_METADATA),
        getUDFFieldsAllowedValues: _handleApiCall(ApiCfg.UDF_FIELDS_ALLOWED_VALUES),
        getContentAssignmentTeams: _handleApiCall(ApiCfg.CONTENT_ASSIGNMENT_TEAMS),
        getAllPrograms: _handleApiCall(ApiCfg.PROGRAM_LISTS),
        getManagerTypeDefinitions: _handleApiCall(ApiCfg.MANAGER_TYPE_DEFINITIONS),
        getManagerTypeDefinitionsForMyReportingTrees: _handleApiCall(ApiCfg.MANAGER_TYPE_DEFINITIONS_REPORTING_TREE),
        checkForSameUrl:  _checkForSameUrl,
        getSkillScores: function (ignoreCache) {
            return _handleApiCall(ApiCfg.SKILL_SCORES)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
            }, ignoreCache);
        },
        getMyPendingEvaluations: function (ignoreCache) {
            return _handleApiCall(ApiCfg.PENDING_EVALUATIONS)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
            }, ignoreCache);
        },
        getSkillsForLearner: function (params, ignoreCache) {
            return new Promise(function (resolve, reject) {
                Promise.all([
                    _handleApiCall(ApiCfg.LEARNER_SKILLS)(params, ignoreCache),
                    _handleApiCall(ApiCfg.COMPETENCY_LEVELS)(params, ignoreCache)
                ]).then(function (values) {
                    var skills = values[0],
                        competencyLevels = values[1];
                    skills.forEach(function (s) {
                        s.competencyLevels = competencyLevels;
                    });
                    resolve(skills);
                });
            });
        },
        getSkillsForLearnerByProgramCategory: function (params, ignoreCache) {
            params.headers = [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }];
            return _handleApiCall(ApiCfg.LEARNER_SKILLS_BY_PROGRAM_CATEGORY)(params, ignoreCache);
        },
        getPersonalisedSkillsForLearner: function (params, ignoreCache) {
            params.headers = [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }];
            return _handleApiCall(ApiCfg.PERSONALIZED_LEARNER_SKILLS)(params, ignoreCache);
        },
        
        checkSkillAssessmentAvailableForGrowthLearner: function (ignoreCache) {
            return _handleApiCall(ApiCfg.CHECK_SKILL_ASSESSMENT_AVAILABLE_FOR_GROWTH_LEARNER)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }]
            }, ignoreCache);
        },
        checkManagerAssessmentPendingForGrowthUser: function (ignoreCache) {
            return _handleApiCall(ApiCfg.CHECK_MANAGER_ASSESSMENT_PENDING_FOR_GROWTH_USER)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }]
            }, ignoreCache);
        },
        getCompletionMetrics: function (ignoreCache) {
            return _handleApiCall(ApiCfg.GET_COMPLETION_METRICS)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }]
            }, ignoreCache);
        },
        getManagerAssignedStatus: function (ignoreCache) {
            return _handleApiCall(ApiCfg.GET_MANAGER_ASSIGNED_STATUS)({
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }]
            }, ignoreCache);
        },
        clearCacheForCheckSkillAssessment: function () {
            return _clearCache(ApiCfg.CHECK_SKILL_ASSESSMENT_AVAILABLE_FOR_GROWTH_LEARNER)();
        },
        clearCacheForCheckManagerAssessment: function () {
            return _clearCache(ApiCfg.CHECK_MANAGER_ASSESSMENT_PENDING_FOR_GROWTH_USER)();
        },
        clearCacheForCompletionMetrics: function () {
            return _clearCache(ApiCfg.GET_COMPLETION_METRICS)();
        },
        clearManagerAssignedStatus: function () {
            return _clearCache(ApiCfg.GET_MANAGER_ASSIGNED_STATUS)();
        },
        clearCacheForPersonalisedSkills: function (params) {
            return _clearCache(ApiCfg.PERSONALIZED_LEARNER_SKILLS)(params);
        },
        updateCacheForPersonalisedSkills: function (params, data) {
            return _updateCache(ApiCfg.PERSONALIZED_LEARNER_SKILLS)(params, data);
        },
        getAllProgramCategories: _handleApiCall(ApiCfg.ALL_PROGRAM_CATEGORIES),
        clearCacheForHomePageAnalyticsSummaryForLearner: function (params) {
            return _clearCache(ApiCfg.LEARNER_MY_PROGRESS)(params);
        },
        clearCacheForUDFFieldsMetaData: function () {
            return _clearCache(ApiCfg.UDF_FIELDS_METADATA)();
        },
        clearCacheForUDFFieldsAllowedValues: function (fieldId) {
            return _clearCache(ApiCfg.UDF_FIELDS_ALLOWED_VALUES)(fieldId);
        },
        getReportDateFormat: _handleDateFormat,
        getDateFormatWithSuffix: _handleDateFormatWithSuffix,
        getReportDateFormatWithoutTime: _handleDateFormatWithoutTime,
        getHomePageAnalyticsSummaryForLearner: function (params, ignoreCache) {
            console.log("StaticDataHelper: getHomePageAnalyticsSummaryForLearner()");
            return _handleApiCall(ApiCfg.LEARNER_MY_PROGRESS)(params, ignoreCache);
        },
        getLeaderboardData: function (params, ignoreCache) {
            return _handleApiCall(ApiCfg.GET_LEADERBOARD_DATA)(params, ignoreCache);
        },
        setDataInCache: _setDataInCache,
        getDataFromCache: _getDataFromCache,
        LearnerViewCachedItems: _LearnerViewCachedItems,
        getLanguageFile: function (lang) {
            return _handleApiCall(ApiCfg.LANGUAGE_DATA)({
                lang: lang,
                // Below AjaxCaller props are important to avoid CORS
                isAnonymous: true,
                excludeCredentials: true
            });
        },
        getModularApiConfig: function(featureFlagUrl){
            var MODULAR_API_CONFIG = {
                url: function(){
                    return featureFlagUrl;
                }
            }
            return _handleApiCall(MODULAR_API_CONFIG)({
                isAnonymous: true,
                excludeCredentials: true,
                headers: [{
                    name: "accessToken",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }]
            });
        },
        getSearchQuotes: function () {
            return _handleApiCall(ApiCfg.SEARCH_QUOTES)({
                // Below AjaxCaller props are important to avoid CORS
                isAnonymous: true,
                excludeCredentials: true
            });
        },
        getAllProviders: _handleApiCall(ApiCfg.GET_ALL_PROVIDERS),
        getFroalaKey: _handleApiCall(ApiCfg.FROALA_KEY),
        getGcpKey : _handleApiCall(ApiCfg.GCP_KEY)
    };
})();

module.exports = Skilltron.app.StaticDataHelper;
