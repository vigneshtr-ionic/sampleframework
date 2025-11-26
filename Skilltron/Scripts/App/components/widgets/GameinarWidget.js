Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");
//This component is for creating gameinar widget and to display plan/start button for ILT/Live module
SkilltronUI.util.GameinarWidget = React.createClass({
    propTypes: {
        moduleId: React.PropTypes.number,
        isScheduled: React.PropTypes.bool,
        batchId: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        metaInfo: React.PropTypes.any
    },
    getDefaultProps: function () {
        return {
            isScheduled: false,
            batchId:0
        }
    },
    getInitialState: function () {
        var metaInfo = this.props.metaInfo;
        return {
            loadingState: false,
            gameinarDetails: metaInfo.gameinarDetails || {
                gameinarSessionId: null,
                joinUrl: "",
                isDelivered: false,
                sessionPresenterUserId:0,
                sessionPresenterUserName:null
            }
        }
    },
    render: function () {
        var addSessionEle = "", linkEle = "";
        var disabledCls = this.props.isScheduled ? "" : "disabled";
        if(this.props.batchId){ // for batch level gameinar widget disabled by default as its moved to session level
            disabledCls = "disabled";
        }
        if (this.state.loadingState === SkilltronUI.util.GameinarWidget.LOADING_STATES.CREATING
            || this.state.loadingState === SkilltronUI.util.GameinarWidget.LOADING_STATES.REMOVING) {
            var loadingText = S.getLocaleText("skillDetailedView.liveModuleItem.basicView.creatingGameinarSession");
            if(this.state.loadingState === SkilltronUI.util.GameinarWidget.LOADING_STATES.REMOVING){
                loadingText = S.getLocaleText("skillDetailedView.liveModuleItem.basicView.removingGameinarSession");
            }
            addSessionEle = (
                <div className={"loader"}>
                    <div className={"loading-spinner"}>
                    </div>
                    <span>{loadingText}</span>
                </div>
            )
        }
        else {
            var info = "";
            if (!this.props.isScheduled) {
                var message = S.getLocaleText("skillDetailedView.liveModuleItem.basicView.scheduleModule")
                if (this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
                    message = S.getLocaleText("skillDetailedView.liveModuleItem.basicView.scheduleBatch")
                }
                info = (<span className={"info"}>
                             ({message})
                            </span>);
            }
            addSessionEle = (<span onClick={this.addGameinarSessionToModuleOrBatch} className={"checkbox-item"}>
                            <SkilltronUI.util.Checkbox
                                checked={(this.state.gameinarDetails.gameinarSessionId != null)}/>
                            <span className="publish-option-text">
                                {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.gameinarCheckboxLabel")}
                            </span>
                {info}
                        </span>)
            if (this.state.gameinarDetails.gameinarSessionId) {
                var startButtonLabel = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.startButton");
                if (this.state.gameinarDetails.isDelivered) {
                    startButtonLabel = S.getLocaleText("skillDetailedView.listing.liveModuleOperations.continueButton");
                }
                var buttons = "";
                if (this.props.isPresenter) {
                    buttons = (<div className={"buttons"}>
                        {!this.state.gameinarDetails.isDelivered && <AppButton
                            clickHandler={this.planSession}
                            buttonLabel={"skillDetailedView.listing.liveModuleOperations.planButtonLabel"}
                        />}
                        <AppButton buttonLabel={startButtonLabel}
                                   clickHandler={this.startSession}/>
                    </div>)
                }
                else {
                    buttons = (<div className={"info"}>
                        ({S.getLocaleText("skillDetailedView.liveModuleItem.basicView.infoOnNonPresenter")})
                    </div>)
                }
                linkEle = (<li className={"list-item link"}>
                    <div
                        className={"url-text"}>{S.getLocaleText("skillDetailedView.liveModuleItem.basicView.gameinarLink")}
                        :
                        <span className={"text"}>
                          {this.state.gameinarDetails.joinUrl}
                            {this.state.displayTransientCopiedMessage &&
                            <div
                                className="copied-transient-message">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.copyURLSuccess")}</div>}
                        </span>
                        <AppButton buttonCls={"copy-url "}
                                   tooltipText={S.getLocaleText("skillDetailedView.liveModuleItem.copyUrlLabel")}
                                   buttonIconCls="icon-run-in-bg"
                                   clickHandler={this.copyGuestUrlToClipboard}/>

                    </div>
                    {buttons}
                </li>)
            }
        }
        return (<div className={"gameinar-widget {0}".format(disabledCls)}>
            <div className={"input-item "}>
                <ul>
                    <li className={"list-item"}>
                        {addSessionEle}
                    </li>
                    {linkEle}
                </ul>
            </div>
        </div>)
    },
    copyGuestUrlToClipboard: function (e) {
        e.stopPropagation();
        copyToClipboard(this.state.gameinarDetails.joinUrl);
        this.setState({
            displayTransientCopiedMessage: true
        }, function () {
            var me = this;
            setTimeout(function () {
                me.setState({
                    displayTransientCopiedMessage: false
                });
            }, 4000);
        });
    },
    planSession: function () {
        Skilltron.app.AppHelper.navigateToUrl("/gameinar/prepare/{0}/{1}".format(this.props.moduleId, this.props.batchId));
    },
    startSession: function () {
        Skilltron.app.AppHelper.navigateToUrl("/gameinar/start/{0}/{2}".format(this.props.moduleId, this.props.batchId));
    },
    addGameinarSessionToModuleOrBatch: function () {
        if (this.props.isScheduled) {
            var me =this;
            var url = "api/livemodule/addGameinarSessionToModule?moduleId={0}";
            if(this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM){
                url = "api/livemodule/addGameinarSessionToBatch?moduleId={0}&batchId={1}";
            }

            if (!this.state.gameinarDetails.gameinarSessionId) {
                this.setState({
                    loadingState: SkilltronUI.util.GameinarWidget.LOADING_STATES.CREATING
                });
            }
            else {
                url = "api/livemodule/removeGameinarSessionFromModule?moduleId={0}";
                if(this.props.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM){
                    url = "api/livemodule/removeGameinarSessionFromBatch?moduleId={0}&batchId={1}";
                }
                this.setState({
                    loadingState: SkilltronUI.util.GameinarWidget.LOADING_STATES.REMOVING
                });
            }

            var gameinarSessionRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(url.format(this.props.moduleId, this.props.batchId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var sessionDetails = JSON.parse(data);
                    me.setState({
                        loadingState: SkilltronUI.util.GameinarWidget.LOADING_STATES.NONE,
                        gameinarDetails: sessionDetails
                    }, function () {
                        me.props.onSessionCreated(sessionDetails);
                    })
                }
            });
            gameinarSessionRequest.submitRequest();

        }
    }

});
SkilltronUI.util.GameinarWidget.LOADING_STATES={
    CREATING:1,
    REMOVING:2,
    NONE:3
}
