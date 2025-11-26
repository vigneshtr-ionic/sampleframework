import React, {Component, PropTypes} from "react";
import {
    changeListType,
    setDefaultFilter,
    setFilterOptions, setRefreshScreen
} from "../../redux/actions/searchAndFilter/SearchAndFilterActions";
import {
    addModules,
    setRefreshModule,
    toggleIsLiveModuleV1Enabled,
    setModerateAndPresentedModules,
    setModules,
    toggleLiveClassDashboard,
    setModuleIdToRemove
} from "../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
import withSearchAndFilter from "../../components/hoc/searchAndFilter/withSearchAndFilter";
import TRAINER_LIST_SCREEN_TYPE from "../../model/searchAndFilter/TrainerListScreenType";
import LIST_TYPE from "../../model/searchAndFilter/ListType";
import {LoadingState} from "../../model/enum/LoadingState";
import ModuleListView from "./ModuleListView";
import ModuleDeleteConfirmationModal from "./designer/ModuleDeleteConfirmationModal";
import withExportExcel from "../../components/hoc/progress/withExportExcel";

class CorpModulesView extends Component {
    constructor(props) {
        super(props);
        this.initialLoading = true;
        if (props?.refreshModule !== false) {
            this.resetModuleData();
        } else {
            this.initialLoading = false;
        }
        this.state = {
            isGameinarEnabled: false
        }
    }

    componentDidUpdate(prevProps, prevState, snapshot) {
        if (this.props.refreshModule !== false && prevProps.refreshModule !== this.props.refreshModule) {
            this.props.setRefreshScreen({
                user: this.props.user,
                refreshState: {
                    resetModules: false
                },
                includeFiltersInResponse: false
            });
        } else {
            if (!this.initialLoading || this.props.isSearchClear) {
                const isSortChanged = prevProps.sortBy?.value !== this.props.sortBy?.value;
                const isListTypeChanged = prevProps?.listType?.value !== this.props.listType?.value;
                const isSearchSubmit = this.props?.isSearchSubmit && prevProps?.isSearchSubmit !== this.props?.isSearchSubmit;
                const fetchingNewData = this.props.fetchingNewData && prevProps.fetchingNewData !== this.props.fetchingNewData
                if (isSortChanged || isListTypeChanged || fetchingNewData || isSearchSubmit || this.props.isSearchClear) {
                    this.getModules(this.props.refreshModule !== false ? false : this.props.isSearchSubmit);
                }
            }
        }
        this.initialLoading = false;
    }

    componentDidMount() {
        this.getMoocPartners();
    }

    resetModuleData = () => {
        this.initialLoading = false;
        const {defaultSortOptions, setDefaultFilter, user} = this.props;
        setDefaultFilter({
            user,
            defaultSortOptions,
            searchText: ''
        });
    }

    componentWillUnmount() {
        if (this.props.moderatableModules?.length > 0 || this.props.presentableModules?.length > 0) {
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateStart", this.fireLiveClassStart, this);
            Skilltron.app.LiveSessionsHelper.unbind("liveclass:moderateEnd", this.fireLiveClassEnd, this);
        }
    }

    getModules = (fromSearch = false) => {
        const apiUrl = this.getUrlWithParams("api/module/getModulesForTrainer?skillId={0}&".format(this.props.skillId));
        const getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: response => {
                const moduleResponse = JSON.parse(response);
                this.props.addModules({
                    moduleResponse,
                    fromSearch
                }).then(() => {
                    this.props.setFilterOptions({user: this.props.user})
                    if (this.props.user.isLiveFeatureEnabled()) {
                        this.checkAndPerformActionsForLiveModules();
                    }
                })
            }
        });
        getModulesOperation.submitRequest();
    }

    getUrlWithParams = (baseUrl) => {
        let params = "";
        params += "limit={0}".format(this.props.limit);
        params += "&offset={0}".format(this.props?.modules.length);
        params += "&createdBy={0}".format(this.props?.listType?.value || 'all');
        params += this.props?.sortBy ? "&sortBy={0}".format(this.props.sortBy?.value?.split("_")[0]) : "";
        params += "&order={0}".format(this.props?.orderBy || 'asc');
        params += "&searchText={0}".format(this.props.searchText);
        return baseUrl + params;
    }

    getMoocPartners = () => {
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(allMoocPartners => {
            const isLiveV1Enabled = allMoocPartners.some(partner => {
                return partner.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ;
            });
            var gameinarProvider = allMoocPartners.find(function (partner) {
                return partner.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
            });
            if(gameinarProvider){
                this.setState({
                    isGameinarEnabled: true
                });
            }
            if (isLiveV1Enabled !== this.props.isLiveV1Enabled) {
                this.props.toggleIsLiveModuleV1Enabled(isLiveV1Enabled)
            }
        });
    }

    showLiveClassDashBoard = () => {
        this.props.toggleLiveClassDashboard({showLiveClassDashBoard: true})
    }

    hideLiveClassDashboard = () => {
        this.props.toggleLiveClassDashboard({showLiveClassDashBoard: false})
    }

    checkAndPerformActionsForLiveModules = () => {
        const modules = this.props.modules.map(module => new Skilltron.model.skill.SkillModule(module))
        const liveModules = modules.filter((module) => {
            module = new Skilltron.model.skill.SkillModule(module)
            return module?.isLiveModule();
        });

        if (liveModules.length > 0) {
            this.setModerateAndPresentableModules(liveModules);
            const concludedLiveModules = liveModules.filter((module) => !module.isDraft());
            if (concludedLiveModules.length > 0) {
                const updateConcludedModulesOnState = (updatedLiveModules) => {
                    const mainList = this.props.modules;
                    updatedLiveModules.forEach((updatedModule, index) => {
                        const indexInMainList = mainList.findIndex((module) => {
                            return module.moduleId === updatedModule.moduleId
                        });
                        mainList[indexInMainList] = updatedModule;
                    });
                    this.props.setModules(mainList);
                };

                Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails(true,
                    concludedLiveModules, updateConcludedModulesOnState);
            }
            if (!Skilltron.app.LiveSessionsHelper.getSocketServerInstance() && this.state.isGameinarEnabled) {
                Skilltron.app.LiveSessionsHelper.init({
                    apiSocketServerUrl: (liveModules[0]) ? liveModules[0].liveClassConfig.communicationServerUrl : "",
                    userContext: Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                    isCorporate: true
                }, this.props.user);
            } else {
                Skilltron.app.LiveSessionsHelper.getSocketServerInstance().checkLiveSessions();
                Skilltron.app.LiveSessionsHelper.getSocketServerInstance().checkLiveSessionsForV2();
            }
        }
    }

    setModerateAndPresentableModules = (liveModules) => {
        const moderatableModules = [];
        const presentableModules = []
        const userId = this.props.user.userId;
        liveModules.forEach(liveModule => {
            if (!!liveModule?.metaInformation) {
                const meta = JSON.parse(liveModule.metaInformation);
                const moderators = typeof meta.moderators !== "undefined" ? meta.moderators : [];
                if (moderators.contains(userId)) {
                    moderatableModules.push(liveModule)
                }
                const presenter = typeof meta.sessionPresenterId !== "undefined" ? meta.sessionPresenterId : 0;
                if (presenter === userId) {
                    presentableModules.push(liveModule);
                }
            }
        })

        if (moderatableModules.length > 0 || presentableModules.length > 0) {
            this.bindModerateEvents();
            this.props.setModerateAndPresentedModules({
                moderatableModules,
                presentableModules,
            })
        }
    }

    bindModerateEvents = () => {
        Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateStart", this.fireLiveClassStart, this);
        Skilltron.app.LiveSessionsHelper.bind("liveclass:moderateEnd", this.fireLiveClassEnd, this);
    }

    fireLiveClassStart = liveClassDetail => {
        if (this.isLiveClassExistInPresentOrModerate(liveClassDetail)) { //This condition is needed to alarm notification bar only the user has presentable/moderatable modules.
            Skilltron.app.LiveSessionsHelper.fire("liveclass:started", liveClassDetail);
        }
    }

    fireLiveClassEnd = liveClassDetail => {
        if (this.isLiveClassExistInPresentOrModerate(liveClassDetail)) {
            Skilltron.app.LiveSessionsHelper.fire("liveclass:ended", liveClassDetail);
        }
    }

    isLiveClassExistInPresentOrModerate = (liveClassDetail) => {
        let isModerateOrPresentExist = false;
        const liveSessionIds = liveClassDetail.map(function (elem) {
            return elem.liveSessionId;
        });
        this.props.moderatableModules.map(function (module) {
            if (liveSessionIds.contains(module.moduleId)) {
                isModerateOrPresentExist = true;
            }
        });
        if (!isModerateOrPresentExist) {
            this.props.presentableModules.map(function (module) {
                if (liveSessionIds.contains(module.moduleId)) {
                    isModerateOrPresentExist = true;
                }
            });
        }
        return isModerateOrPresentExist;
    }

    onViewAllClick = (e) => {
        e.preventDefault();
        e.stopPropagation();
        this.props.changeListType({
            listType: {
                value: LIST_TYPE.ALL,
                label: S.getLocaleText("common.all")
            },
            searchText: ''
        })
    }

    onCreateNewModule = () => {
        const param = {
            skillId: this.props.skillId,
            skillName: this.props.skillName,
            programId: this.props.programId,
            programName: this.props.programName,
            skillPermissions: this.props.user.skillPermissions
        };
        const meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        Skilltron.app.AppHelper.navigateToUrl("/t/moduleTypeSelectorView/{0}".format(meta));
    }

    renderEmptyView = () => {
        const canCreateModule = this.props.user.canAddSelfPacedModules() || this.props.user.canScheduleLiveModules() || this.props.user.canAddMoocModules() || this.props.user.canAddClassroomModules();
        const canViewAllModules = this.props.totalCount > 0 && this.props.user.toIncludeOthersContent();
        const emptyMessage = canCreateModule ? S.getLocaleText("skillDetailedView.listing.emptyMessage.module")
            : S.getLocaleText("skillDetailedView.listing.emptyMessage.relevant");
        return (
            <div className="corp-empty-view empty-modules-view">
                <div className="corp-empty-content">
                    <AppIcon iconCls={"corp-empty-modules"}
                             ctrCls={"corp-empty-icon empty-skills-icon show-loading-placeholder"}/>
                    <div
                        className="corp-not-created-msg skill-not-created-msg msg">{emptyMessage}</div>
                    <div className="buttons-container">
                        {canCreateModule ? <AppButton buttonCls="new-btn create-new corp-empty-add-new"
                                                      clickHandler={this.onCreateNewModule}
                                                      buttonLabel={S.getLocaleText("skillDetailedView.listing.createNewModule")}/> : ""}
                        {canViewAllModules ? <AppButton buttonCls="new-btn create-new corp-empty-add-new view-all"
                                                        clickHandler={this.onViewAllClick}
                                                        buttonLabel={S.getLocaleText("skillDetailedView.listing.viewAllModules")}/> : ""}
                    </div>
                </div>
            </div>
        );
    }

    renderModerateButton = () => {
        if ((this.props.moderatableModules?.length > 0 || this.props.presentableModules?.length > 0) && this.props.isLiveV1Enabled) {
            return (<div className={"moderate-btn-container"}>
                <AppButton buttonCls="moderate-btn cta-button"
                           buttonLabel={S.getLocaleText("skillDetailedView.listing.moderatebuttontext")}
                           buttonIconCls="icon-whiteboard"
                           clickHandler={this.showLiveClassDashBoard}/>
            </div>);
        }
    };

    renderModerateLiveModulesView = () => {
        let filteredClasses = this.props.moderatableModules.map(module => {
            return module.lessonId;
        });
        const presentableClassIds = this.props.presentableModules.map(module => {
            return module.lessonId;
        });
        filteredClasses = filteredClasses.concat(presentableClassIds);
        return <div className={"dashboard-container " + this.props.ctrCls}>
            <div className={"col-xs-12 back-btn-container"}>
                <AppButton buttonCls="back-btn"
                           buttonLabel={S.getLocaleText("skillDetailedView.listing.backToModulesListing")}
                           buttonIconCls="icon-back"
                           clickHandler={this.hideLiveClassDashboard}/>
            </div>
            <SkilltronUI.view.admin.LiveClassesDashboardView user={this.props.user}
                                                             ctrCls={"full-width"}
                                                             classesToFilter={filteredClasses}
                                                             userContext={this.props.userContext}/>
        </div>
    }

    render() {
        const {
            loadingState,
            showLiveClassDashBoard,
            user,
            programId,
            userContext,
            skillId,
            skillName,
            activeModule,
            programName,
            moduleToRemove,
            errorCode,
            isDownloading,
            downloadExcelReport,
            programCategoryId
        } = this.props;

        if (showLiveClassDashBoard) {
            return this.renderModerateLiveModulesView();
        }

        if (loadingState === LoadingState.FETCHED_BUT_EMPTY) {
            return this.renderEmptyView();
        }

        const headerHeight = 103;
        const isLoading = loadingState === LoadingState.FETCHING;
        return (
            <div className={"full-width full-height"}
                 style={{height: isLoading ? `calc(100% - ${headerHeight}px)` : '100%'}}>
                {(moduleToRemove && errorCode) && <ModuleDeleteConfirmationModal isDownloading={isDownloading} downloadExcelReport={downloadExcelReport}/>}
                <ModuleListView skillId={skillId}
                                userContext={userContext}
                                user={user}
                                skillName={skillName}
                                activeModule={activeModule}
                                programId={programId}
                                programName={programName}
                                programCategoryId={programCategoryId}
                                />
            </div>
        )
    }
}

CorpModulesView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: React.PropTypes.number,
    programName: React.PropTypes.string,
    skillId: React.PropTypes.number.isRequired,
    skillName: React.PropTypes.string,
    breadCrumbRenderer: React.PropTypes.func,
    isSkillEditable: React.PropTypes.bool,
    programId: React.PropTypes.number
}

CorpModulesView.defaultProps = {
    ctrCls: "",
    skillName: "",
    breadCrumbRender: Utils.emptyFn,
    isSkillEditable: false
}

const mapStateToProps = state => {
    return state.module
}

const mapDispatchToProps = (dispatch, componentProps) => {
    const screen = TRAINER_LIST_SCREEN_TYPE.MODULE;
    return {
        setDefaultFilter: (data) => dispatch(setDefaultFilter(data, screen)),
        addModules: (data) => dispatch(addModules(data)),
        setRefreshModule: (data) => dispatch(setRefreshModule(data)),
        changeListType: data => dispatch(changeListType(data, screen)),
        setFilterOptions: data => dispatch(setFilterOptions(data, screen)),
        toggleIsLiveModuleV1Enabled: data => dispatch(toggleIsLiveModuleV1Enabled(data)),
        setModerateAndPresentedModules: data => dispatch(setModerateAndPresentedModules(data)),
        setModules: data => dispatch(setModules(data)),
        toggleLiveClassDashboard: data => dispatch(toggleLiveClassDashboard(data)),
        setRefreshScreen: data => dispatch(setRefreshScreen(data, screen)),
        setModuleIdToRemove: data => dispatch(setModuleIdToRemove(data))
    }
}

export default connect(mapStateToProps, mapDispatchToProps)(withExportExcel(withSearchAndFilter(CorpModulesView, TRAINER_LIST_SCREEN_TYPE.MODULE)));
