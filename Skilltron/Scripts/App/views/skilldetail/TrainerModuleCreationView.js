Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.skilldetail.TrainerModuleCreationView=React.createClass({
    propTypes:{
        skillId:React.PropTypes.number.isRequired,
        user:React.PropTypes.object,
        userContext:React.PropTypes.number
    },
    getInitialState:function(){
        return {
            viewState:0, //0-Module Type Selection, 1-Module Creation Form,
            moduleTypeForCreation:0
        }
    },
    render:function(){
        switch(this.state.viewState){
            case 0:
                return (
                    <SkilltronUI.view.skilldetail.ModuleTypeSelector
                    ctrCls="full-height"
                    user={this.props.user}
                    onSelect={this.enterModuleAddition}
                    onCancel={this.backToListing}/>
                );
            case 1:
                    return (
                        <SkilltronUI.view.skilldetail.ModuleCreationHelper
                        moduleType={this.state.moduleTypeForCreation}
                        skillId={this.props.skillId}
                        user={this.props.user}
                        onCreate={this.createModule}
                        onCancel={this.onFormClose}/>
                    );
        }
    },

    enterModuleAddition: function (moduleType) {
        this.setState({
            moduleTypeForCreation: moduleType,
            viewState: 1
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
                Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(me.props.skillId));
            }
        });
        createModuleOperation.submitRequest();
    },
    onFormClose:function(){
        this.setState({
            viewState:0
        });
    },
    backToListing:function(){
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId));
    }


});
