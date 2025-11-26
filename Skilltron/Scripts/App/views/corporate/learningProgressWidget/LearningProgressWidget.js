import React, {Component, PropTypes} from "react";
import { connect } from 'react-redux';
import EvaluationAnalyticsModal from "./EvaluationAnalyticsModal";
import LearningProgressWidgetHelper from "../../../helpers/LearningProgressWidgetHelper";
import LxpSkillsWebExternalPageView from "../skills/LxpSkillsWebExternalPageView";
import DisprzDropdown from "../../../components/disprz-components/Dropdown/DisprzDropdown";
import DisprzBanner from "../../../components/disprz-components/Banner/DisprzBanner";
import { setLearningProgressWidgetData } from "../../../redux/actions/learningProgressWidget/learningProgressWidgetAction";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class LearningProgressWidget extends Component {
    constructor(props) {
        super(props);

        this.progressBar = null;
        this.isFetched = false;
        this.learningProgressWidgetConfiguration = LearningProgressWidgetHelper.getLearningProgressWidgetConfiguration(props.user);

        this.state = {
            show360AnalyticsModal: false,
            showSkillAssessmentAnalytics: false,
            evaluationInfo: {},
            showKpiMetricsMicroApp: false,
            isKpiMetricsMicroAppLoaded: false,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            widgetData: {},
            roleScore: 0,
            kpiMetrics: null,
            unloadMicroApp: Utils.emptyFn,
            overrideTilesConfig: null,
            show360AnalyticsForSkill: false,
            evaluationDataFor360Skill: {}
        }
        this.metricMicroAppOverlayRef = null;
    }

    componentDidMount() {
        Skilltron.app.AppHelper.bind("corporateflow:lxpSkillAssessmentCompletion", this.fetch360AnalyticsData, this);
        Skilltron.app.AppHelper.bind("corporateflow:unenrollFromModule", this.updateAnalyticsForLearner, this);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView, this);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.onNewModuleEnroll, this);
        Skilltron.app.AppHelper.bind('corporateflow:onCacheRefreshClick', this.onCacheRefresh, this);
        if (LearningProgressWidgetHelper.isSkillBasedAssessmentEnabled(this.props.user)) {
            this.fetch360AnalyticsData();
            this.fetchRoleScore();
        }
        if (typeof window.getOverrideTilesConfig === "function") {
            window.getOverrideTilesConfig(this.props, this.state).then(overrideTilesConfig => {
                this.setState({
                    overrideTilesConfig
                })
            })
        }
         if(this.props.isDashboardView){
            this.onWidgetInView("learningProgressIndicator");
         }

    }

    componentWillUnmount() {
        Skilltron.app.AppHelper.unbind("corporateflow:lxpSkillAssessmentCompletion", this.fetch360AnalyticsData, this);
        Skilltron.app.AppHelper.unbind("corporateflow:unenrollFromModule", this.updateAnalyticsForLearner, this);
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView, this);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.onNewModuleEnroll, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onCacheRefreshClick", this.onCacheRefresh, this);
        if (this.progressBar) {
            this.progressBar.destroy();
        };
    }

    componentDidUpdate(prevProps, prevState) {
        if (prevProps.selectedFilterValue !== this.props.selectedFilterValue && !!prevProps.selectedFilterValue) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            })
            this.onWidgetInView(Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS,true);
        }
    }

    onWidgetInView = (componentId,hasFilterUpdated = false) => {
        if (componentId === Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS) {
            if (!this.isFetched || hasFilterUpdated) {
                this.getLearningProgressWidgetData(this.props.user,hasFilterUpdated);
            }
        }
    }

    onCacheRefresh = (componentId) => {
        if (componentId === Skilltron.model.CorporateWidgetKeys.LEARNING_PROGRESS) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            }, function() {
                this.getLearningProgressWidgetData(this.props.user, false, true);
            });
        }
    }

    getLearningProgressWidgetData = (user,hasFilterUpdated = false, canIgnoreCache = false) => {
        this.isFetched = true;
        const {fromTimePeriod, toTimePeriod} = this.props;
        const {widgetData:prevWidgetData} = this.state;
        Promise.allSettled(LearningProgressWidgetHelper.getWidgetDataApis(user, this.learningProgressWidgetConfiguration,{fromTimePeriod, toTimePeriod},hasFilterUpdated, canIgnoreCache)).then((results)=>{
            const widgetData = results.reduce((acc, cur) => {
                if (cur.status == 'fulfilled') {
                  return {...acc, ...cur.value}
                } else {
                    return acc;
                }
            }, {})
            this.setState({
                widgetData:{...prevWidgetData,...widgetData},
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            }, this.getOtherTilesData);
        }).catch(function(error){
            console.log(error);
        });
    }

    onNewModuleEnroll = () => {
        const {fromTimePeriod, toTimePeriod} = this.state;
        LearningProgressWidgetHelper.getModuleAnalyticsData({fromTimePeriod, toTimePeriod}).then(moduleAnalyticsData => {
            this.setState({
                widgetData: {
                    ...this.state.widgetData,
                    ...moduleAnalyticsData
                }
            });
        });
    }

    updateAnalyticsForLearner = (updateModule) => {
        const widgetData = this.state.widgetData;
        widgetData.enrolledModulesCount -= 1;
        if (updateModule.isComplete) {
            widgetData.completedModulesCount -= 1;
        }
        this.setState({
            widgetData
        });
    }

    getOtherTilesData = () => {
        if (this.learningProgressWidgetConfiguration.isModuleAnalyticsEnabled) {
            this.renderAdditionalItems();
            setTimeout(() => {
                this.showCompletionRatioProgress();
            }, 100);
        } else {
            this.props.onRendered({
                additionalItemsToRender: null,
                gotLearningProgressData: false
            });
        }
        if (this.props.user.isKPIMetricsEnabled()) {
            this.fetchKPIMetricsForLearners();
        }
    }

    fetch360AnalyticsData = () => {
        if(!LearningProgressWidgetHelper.isSkillBasedAssessmentEnabled(this.props.user)) {
            return;
        }
        if (this.learningProgressWidgetConfiguration.isLxpEssentialsClient) {
            LearningProgressWidgetHelper.get360AnalyticsDataForEssentials().then(response => {
                this.setState({
                    evaluationInfo: {...this.state.evaluationInfo, ...response},
                })
            })
        }
        else {
            LearningProgressWidgetHelper.get360AnalyticsData().then(response => {
                this.setState({
                    evaluationInfo: {...this.state.evaluationInfo, ...response},
                })
            })
        }

    }

    fetchRoleScore = () => {
        LearningProgressWidgetHelper.getRoleScoresForLearner().then(response => {
            this.setState({
                roleScore: response,
            })
        });
    }

    fetchKPIMetricsForLearners = () => {
        LearningProgressWidgetHelper.getKPIMetricsForLearners(this.props.user).then(response => {
            this.setState({
                kpiMetrics: response,
            })
        })
    }

    renderAdditionalItems = () => {
        const learningCompletionProgressView = this.renderLearningCompletionProgressView();
        const additionalItemsToRender = [this.renderFilterDropdown()];
        const onRender = {
            additionalItemsToRender: additionalItemsToRender,
            gotLearningProgressData: true,
            renderLearningCompletionProgress: learningCompletionProgressView,
            additionalItemsForHeaderToRender: [learningCompletionProgressView]
        }
        this.props.onRendered(onRender);
    }

    getFilterOptions = () => Skilltron.app.AppHelper.getQuarterOptions();

    getTimePeriodFromQuarter = (value) =>  Skilltron.app.AppHelper.getTimePeriodFromQuarter(value);

    handleFilterApply = (filterData) => {
        const filterState =this.getTimePeriodFromQuarter(filterData?.value);
        this.props.setLearningProgressWidgetData({...filterState,selectedFilterValue:filterData?.value})
    };

    renderFilterDropdown = () => {
        return (
            <DisprzDropdown
            key = {`1717061746817`}
            uniqueId={1738613249595}
            ctrCls={`time-filter-drop-down`}
            placeholder={"Filter"}
            items={this.getFilterOptions()}
            value={this.props.selectedFilterValue}
            onChange={this.handleFilterApply}
            canShowTickIcon={true}
            isDisabled={false}
            menuPlacement={"bottom"}
        />
        );
    };

    showKpiMetricMicroApp = () => {
        this.setState({
            showKpiMetricsMicroApp: true
        }, () => {
            this.importKpiMetricsMicroApp();
        })
    }

    navigateToSkillAssessmentAnalyticsListing = () => {
        this.setState({
            showSkillAssessmentAnalytics: true,
        });
    }

    show360AnalyticsModal = (info) => {
        var me = this;

        me.setState({
            evaluationInfo: {...me.state.evaluationInfo, ...info},
        }, () => {
            me.setState({
                show360AnalyticsModal: true
            })
        });
    }

    close360AnalyticsModal = () => {
        this.setState({
            show360AnalyticsModal: false,
        })
    }

    close360AnalyticsModalAndGoHome = () => {
        this.setState({
            show360AnalyticsModal: false,
            showSkillAssessmentAnalytics: false
        })
    }

    getMicroAppPostData = () => {
        const {userImage} = this.props.user;
        let userInfo = this.state.kpiMetrics;
        userInfo["profilePic"] = userImage;

        const propsToSend = Skilltron.app.MicroAppHelper.getRequestConfig(this.props);
        propsToSend.pageToLoad = SkilltronUI.view.corporate.MyReporteesWidget.PAGES.HOME_COACHING;

        propsToSend.reportConfiguration = {
            reportId: "kpi-metrics",
            userMetricsDetails: userInfo,
            coachPeople: false,
            kpiScoreLbl: S.getLocaleText("coachingPeopleView.kpiScoreLbl"),
            canShowCoachingOnlyWhenKpiExists: this.props.user.canShowCoachingOnlyWhenKpiExists()
        }

        const kpiConfig = this.props.user.getKPIConfig();
        propsToSend.kpiConfiguration = {
            ...kpiConfig,
            isLearner: true,
        }

        propsToSend.onClose = () => {
            this.setState({
                showKpiMetricsMicroApp: false,
                isKpiMetricsMicroAppLoaded: false
            }, () => {
                this.state.unloadMicroApp();
            })
        }

        return propsToSend;
    }

    importKpiMetricsMicroApp = () => {
        Skilltron.app.AppImportHelper
            .importApp("coaching-web-app")
            .then((microApp) => {
                var props = this.getMicroAppPostData();
                props.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent;
                this.setState({
                    showKpiMetricsMicroApp: true,
                    isKpiMetricsMicroAppLoaded: true
                }, () => {
                    //micro app default method is CreateApp which accepts
                    //node and props as parameters
                    const unloadMicroApp = microApp.default(this.metricMicroAppOverlayRef, props);
                    this.setState({
                        unloadMicroApp: unloadMicroApp
                    })
                })
            })
            .catch((err) => {
                throw 'Error while rendering micro app';
            });
    }

    showCompletionRatioProgress = () => {
        const element = document.querySelector("#learner-progress-profile");
        if(!element) return null

        if (this.progressBar) {
            this.progressBar.destroy();
        }

        const themeList = new Skilltron.model.ThemeList();
        const accentColor = themeList.getCurrentAccentColor();
        this.progressBar = new ProgressBar.Circle(element, {
            strokeWidth: 8,
            easing: "easeInOut",
            duration: 1400,
            color: accentColor,
            trailColor: "#d7d7d7",
            svgStyle: {
                height: "47px",
                width: "47px"
            },
        });
        const fraction = this.state.widgetData.completionRatio / 100;
        this.progressBar.animate(fraction, {
            duration: 600
        });
    }

    renderLearningCompletionProgressView = () => {
        const isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        const animationCls = isLoading ? "show-loading-animation" : "";
        const {completionRatio = 0} = this.state.widgetData;
        return (
            <div className="completion-ctr">
                <div className={"learning-completion-ctr {0}".format(animationCls)}>
                    <div className={"completion-percentage-details {0}".format(isLoading ? "hide" : "")}>
                        <div className={"learner-progress-bar "} id={"learner-progress-profile"}>
                            <div className={"learner-percentage"}>
                                {`${Math.round(completionRatio)}%`}
                            </div>
                        </div>
                        <div className={"completion-heading"}>
                            {S.getLocaleText("corpLandPageView.learnerProgressWidget.learningCompletion")}
                        </div>
                    </div>
                </div>
            </div>
        );
    }

    closeSkillAssessmentAnalytics = () => {
        this.setState({
            showSkillAssessmentAnalytics: false
        })
    }
    close360AnalyticsForSkill = () => {
        this.setState({
            show360AnalyticsForSkill: false
        })
    }
    postToSkillTron=(type,data)=>{
        switch(type){
            case 'closeMySkillAssessment':
                this.closeSkillAssessmentAnalytics();
                break;
        }
    }
    renderLearnerSkillAssessmentAnalytics = () => {
        const {showSkillAssessmentAnalytics} = this.state;
        if (showSkillAssessmentAnalytics) {

            return (this.learningProgressWidgetConfiguration.isLxpEssentialsClient?
                <SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2
                user={this.props.user}
                userContext={this.props.userContext}
                landingPageRoute={SkilltronUI.view.corporate.skills.PersonalizedSkillWidgetV2.LandingPageRoutes.MY_SKILL_ASSESSMENT}
                postToSkillTron={this.postToSkillTron}
            />: <LxpSkillsWebExternalPageView
                    user={this.props.user}
                    userContext={this.props.userContext}
                    open360LearnerAnalytics={this.show360AnalyticsModal}
                    onCloseIframe={this.closeSkillAssessmentAnalytics}
                    routeToLoad={'learnerSkillAssessmentAnalytics'}
                    evaluationInfo={this.state.evaluationInfo}
                />
            );
        }
    }

    renderEvaluationAnalyticsModal = () => {
        const {
            show360AnalyticsModal,
            evaluationInfo,
        } = this.state;
        if (show360AnalyticsModal) {
            return (
                <EvaluationAnalyticsModal
                    user={this.props.user}
                    onClose={this.close360AnalyticsModal}
                    onClickHome={this.close360AnalyticsModalAndGoHome}
                    evaluationInfo={evaluationInfo}/>
            );
        }
    }

    renderCoachingMicroAppLoadingView = () => {
        const {showKpiMetricsMicroApp, isKpiMetricsMicroAppLoaded} = this.state;
        if (showKpiMetricsMicroApp) {
            return (
                <div ref={(component) => {
                    this.metricMicroAppOverlayRef = component
                }} className={"full-screen micro-app-view"}>
                    {!isKpiMetricsMicroAppLoaded &&
                        <div className={"loading-container"}>
                            <div className={"spinner"}/>
                            <span>{S.getLocaleText("common.loading")}</span>
                        </div>
                    }
                </div>
            )
        }
    }

    renderLearnerStatisticsTiles = (isLoading) => {
        const {widgetData, roleScore, kpiMetrics } = this.state;
        const topRowTiles = []
        const moduleAnalyticsConfig = this.learningProgressWidgetConfiguration.isModuleAnalyticsEnabled ? LearningProgressWidgetHelper.getModuleAnalyticsConfig(widgetData, isLoading) : [];
        const additionalConfig = LearningProgressWidgetHelper.getAdditionalLearnerStatisticsConfig(this.learningProgressWidgetConfiguration, widgetData, this.props.user);

        topRowTiles.push(this.renderGroupTiles(moduleAnalyticsConfig, 'module-combo-stats', 'module'));
        additionalConfig.forEach((config) => {
            topRowTiles.push(this.renderTile(config))
        })
        return topRowTiles;
    }

    renderBanner = () => {
        return (<DisprzBanner
            uniqueId={1739219693355}
            content={S.getLocaleText("learnerLanding.learningProgressWidget.bannerMsg")}
        />)
    }

    renderAdditionalStatisticsTiles = (isLoading) => {
        const {widgetData, roleScore, kpiMetrics, overrideTilesConfig,evaluationInfo} = this.state;
        const bottomRowTiles = []
        const skillAnalyticsConfig = LearningProgressWidgetHelper.getSkillAnalyticsConfig(widgetData, evaluationInfo, this.props.user, this.navigateToSkillAssessmentAnalyticsListing, isLoading , this.learningProgressWidgetConfiguration.isLxpGrowthClient);
        const additionalAnalyticsConfig = LearningProgressWidgetHelper.getAdditionalStatisticsConfig(this.learningProgressWidgetConfiguration, widgetData, roleScore, this.props.user, this.props.userContext, kpiMetrics, this.showKpiMetricMicroApp, isLoading);

        bottomRowTiles.push(this.renderGroupTiles(skillAnalyticsConfig, 'skill-combo-stats', 'skill'));
        additionalAnalyticsConfig.forEach((config) => {
            bottomRowTiles.push(this.renderTile(config))
        })
        if (Array.isArray(overrideTilesConfig) && overrideTilesConfig?.length > 0) {
            bottomRowTiles.push(this.renderGroupTiles(overrideTilesConfig, "social-combo-stats", 'override'));
        } else if (!!overrideTilesConfig && typeof overrideTilesConfig === 'object') {
            bottomRowTiles.push(this.renderTile(overrideTilesConfig))
        }
        return bottomRowTiles;
    }

    renderGroupTiles = (combo, ctrCls, key) => {
        const individualStats = combo.map(moduleStats => this.renderTile(moduleStats));
        if (individualStats.length > 0) {
            return (
                <div className={"combo-stat-card {0}".format(ctrCls)} key={key}>
                    {individualStats}
                </div>
            );
        }
    }

    showCalculationInfo = (e, embedUrl) => {
        e.stopPropagation();
        const infoVideo = <video src={embedUrl} width="100%" height="100%" controls/>;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay
                    ctrCls="live-class-alert-overlay contact-us-section survey-preview-overlay">
                    <AppButton buttonCls="close-alert-button floating-action-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={function () {
                                   Skilltron.app.AppHelper.hideUserAlert();
                               }}/>
                    {infoVideo}
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    }

    renderTimeNotaion = (timeNotation = null) => {
        return timeNotation ? <span className="time-notation">{timeNotation}</span> : ''
    }

    renderTitleWithIcon = (config, className, icon = null, uniqueId = "") => {
        let isQualitativeKpi =
            config?.conditionMetaData?.metricOptionTargetId?.length > 0;
        return (
            <div className={`count ${className}`} title={config.countTitle}>
                <span className={`${isQualitativeKpi ? 'qualitative-kpi-text' : ''}`}
                    data-dz-unique-id={`${uniqueId}-item-count`}>{config.count}{this.renderTimeNotaion(config?.timeNotation)} </span>

                {icon}
            </div>
        );
    };

    renderIcon = (config) => {
        return (
            <AppIcon ctrCls={config.textIconCtrCls}
                     iconCls={config.textIcon}
                     isNewIcon={config.isTextIconNew}/>
        )
    }

    renderTileContentContainer = (config, animationCls, uniqueId) => {
        if (config.hideCountDisplay) {
            return (
                <div className={"icon-ctr"}>
                    {this.renderIcon(config)}
                </div>
            );
        } else if (config.textIcon) {
            return this.renderTitleWithIcon(config, config.ctrCls, this.renderIcon(config), uniqueId);
        } else {
            return this.renderTitleWithIcon(config, animationCls, null, uniqueId);
        }
    }

    renderIconOrImage = (config) => {
        const {icon, imgSrc} = config;
        if (!!icon) {
            return <AppIcon
                ctrCls={"stat-icon"}
                iconCls={config.icon}
                isNewIcon={config.isNewIcon}/>
        } else if (!!imgSrc) {
            return <img src={config.imgSrc} className={"stat-icon"}/>
        }
    }

    renderTile = (config) => {
        let onClick = config.onClick || Utils.emptyFn;
        let clickableCls = onClick !== Utils.emptyFn ? "clickable" : "";
        const isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        const animationCls = isLoading ? "show-loading-animation" : "";

        return (
            <div key={config.statId}
                 className={`learning-progress-stat-card ${config.ctrCls} ${clickableCls}`}
                 onClick={onClick}
                 data-dz-unique-id={config.uniqueId}>
                {!config.hideTopRow && this.renderTileContentContainer(config, animationCls, config.uniqueId)}
                <div className={`icon-and-desc-ctr ${animationCls}`}>
                    {this.renderIconOrImage(config)}
                    <div className={`desc ${animationCls}`}
                        data-dz-unique-id={`${config.uniqueId}-name`}
                         title={config.textTitle}>
                        {config.text}
                        <div className="title-text">
                            {config.text}
                        </div>
                    </div>
                </div>
                {config.infoUrl &&
                    <AppButton
                        clickHandler={this.showCalculationInfo}
                        buttonData={config.infoUrl}
                        buttonIconCls="icon-info"/>}
                {config.infoButtonText && (
                    <SkilltronUI.util.Tooltip
                        message={config.infoButtonText}
                        position={"bottom"}
                    >
                        <AppIcon iconCls="icon-info" />
                    </SkilltronUI.util.Tooltip>
                )}
            </div>
        );
    };

    renderLearningProgressWidget = (isLoading) => {
        let ctrCls = this.props.user.isNewLearnerLandingPageEnabled() ? "with-left-bar" : "";
        const toRender = [this.renderWidgetSubsection(S.getLocaleText("learnerLanding.learningProgressWidget.learningStatistics"),isLoading,this.renderLearnerStatisticsTiles),
                          this.renderWidgetSubsection(S.getLocaleText("learnerLanding.learningProgressWidget.additionalStatistics"),isLoading,this.renderAdditionalStatisticsTiles)]
        if(toRender[1]?.length !== 0) {
            toRender.push(this.renderWidgetSubsection("",isLoading,this.renderBanner, "info-section"))
        }

        return (
            <div className="my-learning-progress-ctr">
                <div className={`card-stat-ctr ${ctrCls}`}>
                    {toRender}
                </div>
            </div>
        );
    }

    renderWidgetSubsection = (title,isLoading,renderFn, ctrCls="") => {
        const toRender = renderFn(isLoading);

        if(toRender.length === 0) return [] ;
        return [
                <div className="widget-subheading">
                    {title}
                </div>,
                <SkilltronUI.util.HorizontalScroller ctrCls={ctrCls}>
                    <div key={"applythedropdownvaluehere if required"} className="regular-ctr-with-overflow">
                        <div className="stat-row row-1">
                            {toRender}
                        </div>
                    </div>
                </SkilltronUI.util.HorizontalScroller>
        ]
    }

    render() {
        const isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        if (isLoading) {
            return this.renderLearningProgressWidget(isLoading);
        }
        return (
            <div className={"learning-analytics-ctr show-completed-courses"}>
                {this.renderCoachingMicroAppLoadingView()}
                {this.renderLearningProgressWidget(isLoading)}
                {this.renderLearnerSkillAssessmentAnalytics()}
                {this.renderEvaluationAnalyticsModal()}
            </div>
        );
    }
}

LearningProgressWidget.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    updateWidgetTitle: PropTypes.func,
    onRendered: PropTypes.func
}

LearningProgressWidget.defaultProps = {
    updateWidgetTitle: Utils.emptyFn,
    onRendered: Utils.emptyFn
}

const mapStateToProps = (state) => {
    const { fromTimePeriod,toTimePeriod, selectedFilterValue } = state.learningProgressWidgetReducer;

    return { fromTimePeriod,toTimePeriod, selectedFilterValue }
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setLearningProgressWidgetData: (data) => dispatch(setLearningProgressWidgetData(data)),
    destroyCurrentSessionStore: () => dispatch(destroyCurrentSessionStore())
})

export default connect(mapStateToProps, mapDispatchToProps)(withUniqueId(LearningProgressWidget, "learning-progress-widget-1743651076806"));
