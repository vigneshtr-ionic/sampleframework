import { Component } from "react";

const learnerLandingModuleExplorationPopup = (WrapperComponent) => {
    return class extends Component {
        constructor(props) {
            super(props);

            this.state = {
                viewSource: "",
            }
        }

        componentDidMount () {
            if(this.props.openModuleExplorerPopup){
                        var moduleId = this.props.moduleId;
                        var viewSource = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_VIEW_SOURCE);
                        if (viewSource === Skilltron.model.Artifact.ViewSource.EMAIL) {
                                var category = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.RECOMMENDATION_CATEGORY);
                                var logData = {
                                action: Skilltron.model.ModuleActionTypes.CLICK,
                                viewSource: Skilltron.model.Artifact.ViewSource.EMAIL,
                                itemType: Skilltron.model.skill.SkillModule.UserEventLoggerItemType.MODULE,
                                itemId: this.props.moduleId,
                                category: category ? Skilltron.model.skill.SkillModule.getCategoryNameForLogging(parseInt(category)) : ""
                                };
                                Skilltron.app.AppHelper.logModuleAction(logData);
                                this.setState({
                                viewSource: viewSource
                                }, function () {
                                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_VIEW_SOURCE)
                                });
                        }
                }
        }


        renderExplorerPopup =  (moduleId) => {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: "Fetching detail..."});
            var getSharedModule = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}?batchId={1}".format(moduleId, this.props.batchId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var moduleResponse = JSON.parse(response);
                    if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillDetailedView.activitiesView.accessabilityNoPermission"),
                            okButtonClickHandler: function () {
                                var homeUrl = me.props.user.getStartPageForUser(me.props.userContext, false);
                                Skilltron.app.AppHelper.navigateToUrl(homeUrl);
                            }
                        });
                    } else if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NO_LEARNER_PERMISSION) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("skillDetailedView.activitiesView.noLearnerPermission"),
                            okButtonClickHandler: function () {
                                if (me.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER)) {
                                    userContext = Skilltron.app.AppHelper.UserContexts.SKILLMASTER
                                } else if (me.props.user.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR)) {
                                    userContext = Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR
                                }
                                var promise = new Promise(function (resolve, reject) {
                                    var homeUrl = me.props.user.getStartPageForUser(userContext, false);
                                    Skilltron.app.AppHelper.navigateToUrl(homeUrl);
                                    resolve();
                                })
                                promise.then(function () {
                                    if (userContext != Skilltron.app.AppHelper.UserContexts.LEARNER) {
                                        me.props.changeUserContext(userContext);
                                    }
                                })
                            }
                        });
                    } else {
                        var moduleData = new Skilltron.model.skill.LearnerSkillModule(moduleResponse.moduleData);
                        var batchData = null;
                        if (me.props.batchId !== 0 && (moduleResponse.invitedBatch && moduleResponse.invitedBatch.batchId !== 0)) {
                            batchData = new Skilltron.model.skill.ModuleBatch(moduleResponse.invitedBatch);
                        }
                        me.openEnrollmentPopup(moduleData, batchData);
                    }
    
                }
            });
            getSharedModule.submitRequest();
        }
    
        openEnrollmentPopup = (moduleData, batchData) => {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                        <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                    onPopupclose={this.onPopUpClose}
                                                                                    invitedBatch={batchData}
                                                                                    fromLandingPage={true}
                                                                                    userContext={this.props.userContext}
                                                                                    onEnrolled={this.state.viewSource === Skilltron.model.Artifact.ViewSource.EMAIL ?
                                                                                        this.logEnrollment : Utils.emptyFn}
                                                                                    onModuleOpen={Utils.emptyFn}
                                                                                    user={this.props.user}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
    
        logEnrollment = () => {
            var category = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.RECOMMENDATION_CATEGORY);
            var logData = {
                action: Skilltron.model.ModuleActionTypes.ENROLL,
                viewSource: Skilltron.model.Artifact.ViewSource.EMAIL,
                itemType: Skilltron.model.skill.SkillModule.UserEventLoggerItemType.MODULE,
                itemId: this.props.moduleId,
                category: category ? Skilltron.model.skill.SkillModule.getCategoryNameForLogging(parseInt(category)) : ""
            };
    
            Skilltron.app.AppHelper.logModuleAction(logData);
        }
    
        onPopUpClose = () => {
            Skilltron.app.AppHelper.navigateToUrl("/l/landingpage");
        }

        render() {
                return <WrapperComponent {...this.props}
                        renderExplorerPopup={this.renderExplorerPopup}/>
        }
    }

}

export default learnerLandingModuleExplorationPopup;

