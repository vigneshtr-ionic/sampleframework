Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.LeaderPointsOverrideComponent = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onPointsUpdate: React.PropTypes.func,
        moduleData: React.PropTypes.object,
    },

    getDefaultProps: function () {

    },

    render: function () {
        const { user, moduleData, onPointsUpdate} = this.props;
        const { moduleType, moduleLeaderboardPoints, isVersionEnabled } = moduleData;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();

        let leaderboardPointsSettingValue = user.getLeaderboardConfiguration();
        let learderBoardPoint = moduleLeaderboardPoints?.points;
        let blockLabel = "";

        if(moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED){
            if(typeof learderBoardPoint === 'undefined'){
                learderBoardPoint = leaderboardPointsSettingValue.pointsTable.selfPacedModuleCompletion;
            }
            blockLabel = (isVersionEnabled && versionConfig?.isVersionEnabled) ? 
                         S.getLocaleText("versioning.trainerView.versionSetting.leaderboardPointsCompletingLabel")
                         : S.getLocaleText("skillDetailedView.creation.leaderboardPoints.completing");
        }
        
        return <div className={"leaderboard-points-container"}>
            <div className={"leaderboard-points-form"}>
                <div className={"container-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.leaderboardPoints.title")}
                </div>
                <div className={"leaderboard-points-detail"}>
                    <div className={"points-row"}>
                        <div className="input-label-item">
                            {blockLabel}
                        </div>
                        <SkilltronUI.util.ActionInput ctrCls={"points-input"} allowDecimal={true}
                                                      value={learderBoardPoint}
                                                      onChange={onPointsUpdate}
                                                      allowOnlyNumbers={true}/>
                    </div>
                </div>
                <div className={"tool-tip-icon"}>
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("skillDetailedView.creation.leaderboardPoints.defaultInformation").format(leaderboardPointsSettingValue.pointsTable.selfPacedModuleCompletion)}
                        position={Skilltron.model.PositionTypes.BOTTOM}>
                        <AppIcon iconCls="icon-info" ctrCls=""/>
                    </SkilltronUI.util.Tooltip>
                </div>
            </div>
        </div>
    },
});
