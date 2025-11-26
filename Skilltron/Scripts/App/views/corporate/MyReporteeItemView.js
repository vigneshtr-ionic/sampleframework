import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import LearningProgressWidgetHelper from "../../helpers/LearningProgressWidgetHelper";
import { SearchVersions } from "../../model/enum/SearchVersions";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const MyReporteeItemView = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired,
        reporteeInfo: React.PropTypes.any,
        metaFields: React.PropTypes.any,
        canShowActionBtn: React.PropTypes.bool,
        renderModuleDetails: React.PropTypes.func,
        navigateToRoleScoreAnalytics: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            reporteeInfo:[],
            metaFields: [],
            canShowActionBtn: false,
            renderModuleDetails: Utils.emptyFn,
            navigateToRoleScoreAnalytics: Utils.emptyFn
        }
    },

    getInitialState: function(){
        return {
            roleScore:0,
            coachPeople: false,
            isExternalComponentLoaded: false,
            toShowUdfFields: false,
            unloadMicroApp: Utils.emptyFn,
            isFetching: true
        }
    },

    componentDidMount: function(){

        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var skillBasedAssessmentsEnabled = peopleEvalConfig.isSkillBasedAssessmentEnabled();
        var isRoleReadinessEnabled = this.props.user.isLxpEssentialsClient() && this.props?.user?.getLxpConfigurations()?.defaults?.roleReadinessConfig?.isEnabled;
        if(skillBasedAssessmentsEnabled === true || isRoleReadinessEnabled === true){
            this.getRoleScoreForReportee();
            this.getRoleReadinessScoreForReportee();
        }
        else {
            this.setState({
                roleScore: 0,
                isFetching: false
            })
        }
        
    },
    getRoleReadinessScoreForReportee:function(){
        if(!this.isRoleReadinessEnabled())
            return;
        var me = this;
        var getRoleReadinessScore = new Heuristix.AjaxCaller({
            serviceUrl:Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl('v1/skills/role-readiness-details/{0}'.format(this.props.reporteeInfo.userId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback:function(responseText){
                var response = JSON.parse(responseText);
                me.setState({
                    roleScore:response.roleReadinessPercentage ? parseInt(response.roleReadinessPercentage) : 0,
                    isFetching:false
                })
            }
        });
        getRoleReadinessScore.submitRequest();
    },
    getRoleScoreForReportee: function(){
        if(this.isRoleReadinessEnabled())
            return;
        var me= this;
        var getRoleScoresForLearner = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/roleScores?forUserId={0}".format(this.props.reporteeInfo.userId)),
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                me.setState({
                    roleScore: response.roleScore ? parseInt(response.roleScore) : 0,
                    isFetching: false
                })
            }
        })
        getRoleScoresForLearner.submitRequest();
    },

    render: function(){
        if(this.state.isFetching){
            return this.renderFetchingMypeopleList(this.props.reporteeInfo.userId);
        }
        return this.rendermyPeopleCard();
    },

    renderFetchingMypeopleList: function(key){
        return (<li className={"myPeopleCard corp-thumbnail-image loading-view"} key={key}>
                    <div className={"my-people-info show-loading-placeholder"}>
                        <div className={"profile-pic show-loading-placeholder"}></div>
                    </div>
                </li>)
    },

    getUdfFieldForUser: function(){
        var udfFieldList=[], reporteeInfo=this.props.reporteeInfo;
        

        udfFieldList.push(<div key={"username"} className="udf-field-item user-id-udf">
                            <div className="udf-key" data-dz-unique-id={`${this.getUniqueId()}-user-key`}>{S.getLocaleText("common.userName")}</div>
                            <div className="udf-value" data-dz-unique-id={`${this.getUniqueId()}-user-value`}>{reporteeInfo.userName}</div>
                        </div>)

        this.props.metaFields.forEach(function(udfField){
            var udfFieldValue = reporteeInfo[udfField.fieldId];
            udfFieldList.push(
                <div key={"udfField_" + udfField.fieldId} className="udf-field-item">
                    <div className="udf-key" data-dz-unique-id={`${this.getUniqueId()}-udf-field-key-${udfField.fieldId}`}>{udfField.fieldName}</div>
                    <div className={"udf-value {0}".format(udfFieldValue?"":"empty-field")} data-dz-unique-id={`${this.getUniqueId()}-udf-field-value-${udfField.fieldId}`}>{udfFieldValue||"-"}</div>
                </div>
            )
        }, this)

        return <div className="udf-field-list">{udfFieldList}</div>
    },

    coachUser: function(){
        var toRender="";
        if(this.state.coachPeople){
            toRender = <div ref={"myReporteeEle"} className={"full-screen micro-app-view"}>
                                {
                                    !this.state.isExternalComponentLoaded
                                        ? (
                                            <div className={"loading-container"}>
                                                <div className={"spinner"}/>
                                                <span>{S.getLocaleText("common.loading")}</span>
                                            </div>
                                        )
                                        : (null)
                                }

                        </div>
        }

        return toRender;
    },

    rendermyPeopleCard: function(){

        return (<li className ={"flip-card corp-thumbnail-image {0} {1}".format(this.state.toShowUdfFields?"show-back":"", !this.state.coachPeople?"add-perspective":"")} key={this.props.reporteeInfo.userId}>
                {this.coachUser()}
                <div className="flip-card-inner">
                    <div className="flip-card-front" data-dz-unique-id={`${this.getUniqueId()}-card-front-view`}>
                        {this.renderReporteInfo()}
                    </div>
                    <div className="flip-card-back" data-dz-unique-id={`${this.getUniqueId()}-card-back-view`}>
                        <div className={"udf-field"}>
                            <AppButton buttonCls="udf-close-btn" buttonIconCls="corp-close-icon" buttonIconCtrCls="close-icon-cls"
                                                clickHandler={this.hideUserAttributes} isNewIcon={true}/>
                            <Scrollbars>
                                {this.getUdfFieldForUser()}
                            </Scrollbars>
                        </div>
                    </div>
                </div>
            </li>)
    },

    renderUserAttributes: function(){
        this.setState({
            toShowUdfFields: true
        })
    },

    hideUserAttributes: function(){
        this.setState({
            toShowUdfFields: false
        })
    },

    renderKpiDetailsBtn: function(){
        var peopleStatus = this.props.reporteeInfo.peopleStatus;
        var toRender = "";
        if(peopleStatus === Skilltron.model.CoachingPeopleTypes.KPI_METRIC_FEATURE_DISABLE){
            toRender = "";
        }
        else if(peopleStatus === Skilltron.model.CoachingPeopleTypes.COACH_NOW){
            toRender = <AppButton buttonLabel={S.getLocaleText("coachingPeopleView.peopleStatus.coach")} 
                                    buttonCls="v2 coach-btn" 
                                    readonly={this.state.toShowUdfFields ? true: false}
                                    clickHandler={this.proceedToCoachReportee}/> 
        }
        else{
            var messageTxt = "", ctrCls = this.state.toShowUdfFields ? "default-cursor " : "", btnCls = "show-tooltip-btn", showTooltip = true;;
            switch(peopleStatus){

                case Skilltron.model.CoachingPeopleTypes.AWAIT_COACH:
                    messageTxt = S.getLocaleText("coachingPeopleView.peopleStatus.await");
                break;

                case Skilltron.model.CoachingPeopleTypes.ACCEPT_COACH:
                    messageTxt = S.getLocaleText("coachingPeopleView.peopleStatus.accept");
                break;
                
                case Skilltron.model.CoachingPeopleTypes.COACH_UNAVAILABLE:
                    ctrCls += "achiever-tooltip"
                    messageTxt = (<div className="unavailable-coaching">
                                         <div className="achiever-cls">
                                             <AppIcon iconCls="icon-achiever" ctrCls="achiever-icon-cls" isNewIcon={true}/>
                                             <div className="coach-type">{S.getLocaleText("coachingPeopleView.peopleStatus.achieverLbl")}</div>
                                         </div>
                                         <div className="coach-status">({S.getLocaleText("coachingPeopleView.peopleStatus.coachingPausedLbl")})</div>
                                     </div>)
                break;
                case Skilltron.model.CoachingPeopleTypes.VIEW_METRICS:
                    showTooltip = false;
                    btnCls=""
                    break;
            }
            toRender = (<div className="info-button">
                            <AppButton buttonLabel={S.getLocaleText("coachingPeopleView.viewMetricsBtn")}
                                    buttonCls={"v2 " + btnCls}
                                    readonly={this.state.toShowUdfFields ? true : false}
                                    clickHandler={this.proceedToCoachReportee}/>
                            {showTooltip && <div className="info-block">
                                <SkilltronUI.util.Tooltip message={messageTxt} position={"top"} ctrCls={ctrCls}>
                                    <AppIcon ctrCls="info-status-icon" iconCls={"icon-info"} buttonCls={"import-info"}/>
                                </SkilltronUI.util.Tooltip>
                            </div>} 
                        </div>)
        }

        return toRender;
    },
    isRoleReadinessEnabled: function(){
        return this.props.user.isLxpEssentialsClient() && this.props?.user?.getLxpConfigurations()?.defaults?.roleReadinessConfig?.isEnabled;
    },
    renderInfoCard: function(ctrClsObj, iconName, infoValue, infoName, onClick, uniqueId){
        const {infoBoxCtrCls = '', infoBoxIconCtrCls = '', infoValueCtrCls = '', infoNameCtrCls = ''} = ctrClsObj;
        const isRoleScoreTile = 
            infoName === S.getLocaleText("corpLandPageView.learnerProgressWidget.progressIndicatorView.roleScoreLbl") ||
            infoName === S.getLocaleText("corpLandPageView.learnerProgressWidget.progressIndicatorView.roleReadinessLbl");
        const isClickableRoleScoreTile = this.props.user.isLxpProClient() && isRoleScoreTile && !this.props.reporteeInfo.isUserPeer;
        
        const isClickable = isClickableRoleScoreTile;
        const uniqueIdForTile = `${this.getUniqueId()}-${uniqueId}`;
        return (
            <div 
                className={"info-box {0}".format(`${infoBoxCtrCls} ${isClickable ? "clickable" : ''}`)} 
                key={infoName} 
                data-dz-unique-id={uniqueIdForTile}
                onClick={isClickable && onClick}
            >
                <AppIcon ctrCls={`info-box-icon ${infoBoxIconCtrCls}`} iconCls={iconName} isNewIcon={true} />
                <div className={`info-value ${infoValueCtrCls}`} title={infoValue} data-dz-unique-id={`${uniqueIdForTile}-value`}>
                    {`${infoValue}${isRoleScoreTile && !this.isRoleReadinessEnabled() ? '/' : ''}`}
                    {isRoleScoreTile && !this.isRoleReadinessEnabled() && <span className="role-score-max">100</span>}
                </div>
                <div className={`info-name ${infoNameCtrCls}`} title={infoName} data-dz-unique-id={`${uniqueIdForTile}-info-name`}>{infoName}</div>
                {isClickable && <span className="info-clickable-icon">
                    <AppIcon iconCls={'icon-next-resp'} isNewIcon={true} />
                </span>}
            </div>
        )       
    },

    openRoleScoreAnalytics: function () {
        const { reporteeInfo, navigateToRoleScoreAnalytics } = this.props;
        navigateToRoleScoreAnalytics(reporteeInfo.userId)
    },
    getRoleCardText:function(){
        return  this.isRoleReadinessEnabled()
        ?
        "corpLandPageView.learnerProgressWidget.progressIndicatorView.roleReadinessLbl"
        :
        "corpLandPageView.learnerProgressWidget.progressIndicatorView.roleScoreLbl"
    },
    renderReporteInfo: function(){

        var me=this;
        var reporteeInfo = this.props.reporteeInfo;
        var canShowKpiMetrics = this.props.user.isKPIMetricsEnabled();
        var isRoleScorePresent = this.state.roleScore > 0, 
        isKpiScorePresent = canShowKpiMetrics && reporteeInfo?.kpiScore != null, 
        isKpiQualitativeScorePresent = canShowKpiMetrics && !!reporteeInfo.kpiQualitativeScore;

        var completedPercent = Math.floor((reporteeInfo.completionCount / reporteeInfo.moduleCount) * 100)  || 0;
        var skillCount = reporteeInfo.skillCount || 0;

        var actionToPerformBtn = "";
        if(this.props.canShowActionBtn){
            actionToPerformBtn = (<div className="perform-action text-center" data-dz-unique-id={`${this.getUniqueId()}-kpi-action`}>
                                    {this.renderKpiDetailsBtn()}
                                </div>)
        }

        return (<div className="myPeopleCard">
                    <div className="my-people-info">
                        <SkilltronUI.util.ThumbnailImage 
                            ctrCls = {"profile-pic {0}".format(!this.state.toShowUdfFields?"profile-pic-transition":"")}
                            imageUrl = {reporteeInfo.profilePic}
                            uniqueId={`${this.getUniqueId()}-user-thumbnail`}
                            renderText = {reporteeInfo.userFullName}/>
                        <AppButton buttonCls="more-btn" buttonIconCls="icon-menu"
                                    clickHandler={this.renderUserAttributes}
                                    isNewIcon={true}/>
                        <div className="people-name text-center" data-dz-unique-id={`${this.getUniqueId()}-user-name`} title={reporteeInfo.userFullName}>{reporteeInfo.userFullName}</div>
                        <div className={"people-info-container"}>
                            {this.renderInfoCard({infoBoxCtrCls: "completion-info"},"icon-people-completion","{0}%".format(completedPercent), S.getLocaleText("skillDetailedView.listing.completed"), Utils.emptyFn, "completion-percent")}
                            {this.renderInfoCard({infoBoxCtrCls: "skill-info"},"icon-people-skill",skillCount,S.getLocaleText("common.conditionalSkills"), Utils.emptyFn, "conditional-skill")}
                            {(isRoleScorePresent) && this.renderInfoCard(
                                {infoBoxCtrCls: "role-score-info", infoBoxIconCtrCls: 'role-score-icon', infoNameCtrCls: 'role-score-name'},
                                "icon-people-role-score",
                                this.isRoleReadinessEnabled() ? "{0}%".format(me.state.roleScore):me.state.roleScore,
                                S.getLocaleText(
                                    this.getRoleCardText()
                                ), 
                                this.openRoleScoreAnalytics,
                                "role-score"
                            )}
                            {isKpiScorePresent 
                                ? this.renderInfoCard({infoBoxCtrCls: "kpi-score-info"},"icon-people-kpi-score",LearningProgressWidgetHelper.getScoreWithValidDecimal(reporteeInfo.kpiScore),reporteeInfo.kpiMetricName, Utils.emptyFn, "kpi-score")
                                : isKpiQualitativeScorePresent 
                                    ? this.renderInfoCard({infoBoxCtrCls: "kpi-score-info"},"icon-people-kpi-score",reporteeInfo.kpiQualitativeScore,reporteeInfo.kpiMetricName, Utils.emptyFn, "kpi-score")
                                    : ""
                            }
                        </div>
                    </div>
                    {actionToPerformBtn}
                </div>)
    },

    proceedToCoachReportee: function(){
        var me = this;
        this.setState({
            coachPeople: true
        }, function () {
            Skilltron.app.AppImportHelper
                .importApp("coaching-web-app")
                .then(function (lib) {
                    var kpiConfig = me.props.user.getKPIConfig();
                    var propsToSend =  Skilltron.app.MicroAppHelper.getRequestConfig(me.props);
                    propsToSend.pageToLoad = SkilltronUI.view.corporate.MyReporteesWidget.PAGES.HOME_COACHING;
                    propsToSend.reportConfiguration = {
                        coachUserId: me.props.reporteeInfo.userId,
                        userMetricsDetails: me.props.reporteeInfo,
                        coachPeople: true,
                        kpiScoreLbl: S.getLocaleText("coachingPeopleView.kpiScoreLbl"),
                        canShowCoachingOnlyWhenKpiExists: me.props.user.canShowCoachingOnlyWhenKpiExists()
                    }
                    propsToSend.kpiConfiguration = {
                        ...kpiConfig
                    }
                    propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent; 
                    propsToSend.previewModuleToCoach = function(moduleToView) {
                        var moduleData = new Skilltron.model.skill.SkillModule(moduleToView);
                        me.props.renderModuleDetails(moduleData);
                    }
                    propsToSend.onClose = function () {
                        me.setState({
                            coachPeople: false,
                            isExternalComponentLoaded: false
                        }, function () {
                            this.state.unloadMicroApp();
                        })

                    }
                    propsToSend.learnerSearchPreference = me.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                    propsToSend.searchServiceUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
                    propsToSend.searchWebUrl = LogoLoader.getSearchWebUrl();
                    propsToSend.isArtifactSearchV2Enabled = me.props?.user?.isArtifactSearchV2Enabled();
                    propsToSend.isArtifactSearchEnabled = me.props?.user?.isArtifactSearchEnabled();
                    propsToSend.modularMonolithApiUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("");
                    me.setState({
                        isExternalComponentLoaded: true
                    }, () => {
                        //micro app default method is CreateApp which accepts
                        //node and props as parameters
                        const unloadMicroApp = lib.default(me.refs.myReporteeEle, propsToSend);
                        me.setState({
                            unloadMicroApp: unloadMicroApp
                        })
                    })
                })
                .catch(function (err) {
                    console.error(err);
                    throw 'Error while rendering micro app';
                });
        })

    },

    getUniqueId: function () {
        return `my-reportee-item-view-1743664735413-${this.props.reporteeInfo.userId}`
    }

})

SkilltronUI.view.corporate.MyReporteeItemView = withUniqueId(MyReporteeItemView)