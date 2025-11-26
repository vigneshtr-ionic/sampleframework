Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CompetencyLevelMapperForLearner = React.createClass({
    propTypes: {
        skillId: React.PropTypes.number,
        userId: React.PropTypes.number,
        competencyLevel: React.PropTypes.object,
        competencyLevels: React.PropTypes.array,
        onSelection: React.PropTypes.func,
        priorityCount:React.PropTypes.number,
        dbPointer:React.PropTypes.string
    },

    getInitialState: function () {
        return {
            currentCompetencyLevel: this.props.competencyLevel,
            updatingCompetency: false
        };
    },

    getDefaultProps: function () {
        return {
			onSelection: Utils.emptyFn,
            priorityCount:0,
            dbPointer:""
        };
    },

    render: function () {
        var onChange;
        if(this.props.dbPointer.toLowerCase() === "mnm" || this.props.dbPointer.toLowerCase() === "mnmqa"){
            onChange=this.validateAndSetSkillCompetency;
        }else{
            onChange=this.setSkillCompetencyLevelForUser;
        }
        return (
            <div className="competency-selector-ctr">
                <SelectControl
                    className={"competency-selector " + (this.state.updatingCompetency ? "updated" : "")}
                    placeholder={""}
                    backspaceToRemoveMessage=""
                    value={this.state.currentCompetencyLevel}
                    options={this.props.competencyLevels}
                    onChange={onChange}
                    disabled={this.state.updatingCompetency}/>
                <div className={"loading-spinner " + (this.state.updatingCompetency ? "" : "hide")}></div>
            </div>
        );
    },

    validateAndSetSkillCompetency:function(updatedCompetencyLevel){
        if(updatedCompetencyLevel.level===1){
            if(this.validateTotalPriority()){
                this.setSkillCompetencyLevelForUser(updatedCompetencyLevel);
            }else{
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: "Please note that you can only mark upto 5 {0} as Priority.".format(S.getLocaleText("common.skills"))
                });
            }
        }else{
            this.setSkillCompetencyLevelForUser(updatedCompetencyLevel);
        }
    },

    setSkillCompetencyLevelForUser: function (updatedCompetencyLevel) {
        var me = this;     
            var getRowData = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/setSkillCompetencyLevelForUser/{0}/{1}/{2}".format(this.props.skillId, updatedCompetencyLevel.value, this.props.userId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    if (data) {
                        me.setState({
                            currentCompetencyLevel: updatedCompetencyLevel,
                            updatingCompetency: false
                        }, function () {
                            me.props.onSelection(updatedCompetencyLevel.value, me.props.userId, me.props.skillId)
                        })
                    }
                }
            });
            me.setState({
                updatingCompetency: true
            })
            getRowData.submitRequest();
        
    },

	validateTotalPriority: function () {
		if (this.props.priorityCount <= 4) {
            return true;
        }
        return false;
    }

});
